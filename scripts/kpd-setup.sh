#!/usr/bin/env bash
# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

# Initialises a Key Protect Dedicated instance and creates one PKCS #11 keystore with its SO and normal user.
# Environment: KP_INSTANCE_ID, KP_TARGET_ADDR, KEY_DIR, KEYSTORE_NAME, KEYSTORE_LABEL, CRYPTO_UNITS.
# Standard input: JSON object with keys admin, keyshare, so, user.
# Each step is skipped when the platform already reports it done, so the script can be run again.
set -euo pipefail
umask 077

secrets=$(cat)
pw() { jq -r ".$1" <<<"$secrets"; }

err=$(mktemp)
trap 'rm -f "$err"' EXIT

# Runs an ibmcloud kp command, repeating it while the service reports a temporary error.
kp() {
  local attempt
  for attempt in 1 2 3 4 5; do
    ibmcloud kp "$@" 2>"$err" && return 0
    grep -q 'try again later' "$err" || break
    sleep 10
  done
  cat "$err" >&2
  return 1
}

units() { kp crypto-units | awk '$1 ~ /^[0-9a-f][0-9a-f]*-[0-9a-f][0-9a-f]*-/ {print $1, $3}'; }
count_state() { units | awk -v s="$1" '$2 == s' | wc -l | tr -d ' '; }

for _ in $(seq 1 40); do
  [ "$(units | wc -l | tr -d ' ')" -ge "$CRYPTO_UNITS" ] && break
  sleep 15
done
[ "$(units | wc -l | tr -d ' ')" -ge "$CRYPTO_UNITS" ] || { echo "fewer than $CRYPTO_UNITS crypto units listed after 10 minutes" >&2; exit 1; }

mkdir -p "$KEY_DIR"
admin_key="$KEY_DIR/admin.key"
auth="$KEY_DIR/auth.json"
shares="[\"$KEY_DIR/keyshare-1.key#$(pw keyshare)\", \"$KEY_DIR/keyshare-2.key#$(pw keyshare)\"]"

if [ ! -f "$admin_key" ]; then
  kp crypto-unit sig-key generate --file "$admin_key" --passphrase "$(pw admin)" --algo RSA-2048 >/dev/null
fi
printf '[{"ADMIN": "%s#%s"}]' "$admin_key" "$(pw admin)" >"$auth"

if [ "$(count_state reserved)" -gt 0 ]; then
  kp crypto-unit claim --credential "$admin_key" >/dev/null
fi

if [ "$(count_state claimed)" -gt 0 ]; then
  if [ ! -f "$KEY_DIR/keyshare-1.key" ]; then
    kp crypto-unit master-key generate --keyshare-files "$shares" --keyshare-minimum 2 \
      --algo AES-256 --key-name seal --auth "@$auth" >/dev/null
  fi
  kp crypto-unit master-key import --keyshare-files "$shares" --auth "@$auth" >/dev/null
fi

if [ "$(count_state kms-initialized)" -lt "$(units | wc -l | tr -d ' ')" ]; then
  kp crypto-unit user add --type kmsCryptoUser --auth "@$auth" >/dev/null
fi

keystore_id() { kp keystores -o json | jq -r --arg n "$KEYSTORE_NAME" '.[]? | select(.name == $n) | .id'; }
if [ -z "$(keystore_id)" ]; then
  kp keystore create --name "$KEYSTORE_NAME" --label "$KEYSTORE_LABEL" >/dev/null
fi
ks=$(keystore_id)
[ -n "$ks" ] || { echo "keystore not found after create" >&2; exit 1; }

user_name() { kp crypto-unit users | awk -v p="$1" -v k="KEYSTORE_ID=$ks" '$1 ~ p && index($0, k) {print $1}' | sort -u | head -1; }

# The CLI reads the new password only from a terminal, so the change runs under script(1).
change_password() {
  local user=$1 old=$2 new=$3 authfile
  authfile=$(mktemp "$KEY_DIR/.auth.XXXXXX")
  printf '%s#%s' "$user" "$old" >"$authfile"
  local cmd=(ibmcloud kp crypto-unit user update-password --auth "@$authfile")
  local out
  if [ "$(uname)" = Darwin ]; then
    out=$( (sleep 8; printf '%s\n' "$new"; sleep 4; printf '%s\n' "$new"; sleep 40) | script -q /dev/null "${cmd[@]}" 2>&1) || true
  else
    out=$( (sleep 8; printf '%s\n' "$new"; sleep 4; printf '%s\n' "$new"; sleep 40) | script -qec "${cmd[*]}" /dev/null 2>&1) || true
  fi
  rm -f "$authfile"
  grep -q 'HMAC password updated successfully' <<<"$out" || { echo "password change failed for $user" >&2; exit 1; }
}

add_user() {
  local type=$1 prefix=$2 final=$3 marker="$KEY_DIR/.$1.done"
  [ -f "$marker" ] && [ -n "$(user_name "^$prefix")" ] && return 0
  local temp
  temp=$(LC_ALL=C tr -dc 'A-Za-z0-9' </dev/urandom | head -c 24 || true)
  if [ -z "$(user_name "^$prefix")" ]; then
    kp crypto-unit user add --type "$type" --keystore-id "$ks" --credential "$temp" --auth "@$auth" >/dev/null
    printf '%s' "$temp" >"$KEY_DIR/.$type.temp"
  fi
  change_password "$(user_name "^$prefix")" "$(cat "$KEY_DIR/.$type.temp")" "$final"
  rm -f "$KEY_DIR/.$type.temp"
  : >"$marker"
}

add_user keystoreSO SO_ "$(pw so)"
add_user keystoreUser USR_ "$(pw user)"

echo "initialised: units=$(count_state kms-initialized) keystore=$ks so=$(user_name '^SO_') user=$(user_name '^USR_')"
