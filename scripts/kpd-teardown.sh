#!/usr/bin/env bash
# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

# Removes every PKCS #11 keystore and its users; the platform refuses to delete an instance that has a keystore.
# Environment: KP_INSTANCE_ID, KP_TARGET_ADDR, KEY_DIR (holding the admin key and auth file the setup wrote).
# A user is removed from one crypto unit at a time, so a run that stopped part way can be repeated.
set -euo pipefail
umask 077

err=$(mktemp)
cu=""
trap 'rm -f "$err" "$cu"' EXIT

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

keystores=$(kp keystores -o json | jq -r '.[]?.id')
if [ -z "$keystores" ]; then
  echo "keystores left: 0"
  exit 0
fi

cu=$(mktemp "$KEY_DIR/.cu.XXXXXX")
units=$(kp crypto-units | awk '$1 ~ /^[0-9a-f][0-9a-f]*-[0-9a-f][0-9a-f]*-/ {print $1}')
users=$(kp crypto-unit users)

for ks in $keystores; do
  for user in $(awk -v k="KEYSTORE_ID=$ks" 'index($0, k) {print $1}' <<<"$users" | sort -u); do
    for unit in $units; do
      jq -n --arg u "$unit" --slurpfile a "$KEY_DIR/auth.json" '[{CryptoUnitId: $u, Auth: $a[0]}]' >"$cu"
      kp crypto-unit user remove -u "$user" --cu "@$cu" >/dev/null || grep -q 'user does not exist' "$err"
    done
  done
  kp keystore delete "$ks" --force >/dev/null
done

left=$(kp keystores -o json | jq 'length')
echo "keystores left: $left"
[ "$left" -eq 0 ]
