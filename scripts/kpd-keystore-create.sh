#!/usr/bin/env bash
# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

# Creates one PKCS #11 keystore with its SO and normal user on an initialised Key Protect Dedicated instance.
# Environment: KP_INSTANCE_ID, KP_TARGET_ADDR, KEY_DIR (holding the admin key and auth file), KEYSTORE_NAME,
# KEYSTORE_LABEL. Standard input: JSON object with keys so and user.
# Each step is skipped when the platform already reports it done, so the script can be run again.
source "$(dirname "$0")/kpd-common.sh"

secrets=$(cat)
pw() { jq -r ".$1" <<<"$secrets"; }

if [ -z "$(keystore_id "$KEYSTORE_NAME")" ]; then
  kp keystore create --name "$KEYSTORE_NAME" --label "$KEYSTORE_LABEL" >/dev/null
fi
ks=$(keystore_id "$KEYSTORE_NAME")
[ -n "$ks" ] || { echo "keystore not found after create" >&2; exit 1; }

user_name() { kp crypto-unit users | awk -v p="$1" -v k="KEYSTORE_ID=$ks" '$1 ~ p && index($0, k) {print $1}' | sort -u | head -1; }

# The CLI reads the new password only from a terminal, so the change runs under script(1).
change_password() {
  local user=$1 old=$2 new=$3 authfile out
  authfile=$(mktemp "$KEY_DIR/.auth.XXXXXX")
  printf '%s#%s' "$user" "$old" >"$authfile"
  local cmd=(ibmcloud kp crypto-unit user update-password --auth "@$authfile")
  if [ "$(uname)" = Darwin ]; then
    out=$( (sleep 8; printf '%s\n' "$new"; sleep 4; printf '%s\n' "$new"; sleep 40) | script -q /dev/null "${cmd[@]}" 2>&1) || true
  else
    out=$( (sleep 8; printf '%s\n' "$new"; sleep 4; printf '%s\n' "$new"; sleep 40) | script -qec "${cmd[*]}" /dev/null 2>&1) || true
  fi
  rm -f "$authfile"
  grep -q 'HMAC password updated successfully' <<<"$out" || { echo "password change failed for $user" >&2; exit 1; }
}

add_user() {
  local type=$1 prefix=$2 final=$3 marker="$KEY_DIR/.$ks.$1.done" temp="$KEY_DIR/.$ks.$1.temp"
  [ -f "$marker" ] && [ -n "$(user_name "^$prefix")" ] && return 0
  if [ -z "$(user_name "^$prefix")" ]; then
    (LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c 24 || true) >"$temp"
    kp crypto-unit user add --type "$type" --keystore-id "$ks" --credential "$(cat "$temp")" --auth "@$auth" >/dev/null
  fi
  change_password "$(user_name "^$prefix")" "$(cat "$temp")" "$final"
  rm -f "$temp"
  : >"$marker"
}

add_user keystoreSO SO_ "$(pw so)"
add_user keystoreUser USR_ "$(pw user)"

echo "keystore ready: id=$ks so=$(user_name '^SO_') user=$(user_name '^USR_')"
