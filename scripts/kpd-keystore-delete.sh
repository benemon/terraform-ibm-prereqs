#!/usr/bin/env bash
# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

# Removes one PKCS #11 keystore and its users. The platform refuses to delete an instance that has a keystore.
# Environment: KP_INSTANCE_ID, KP_TARGET_ADDR, KEY_DIR (holding the admin key and auth file), KEYSTORE_NAME.
# A user is removed from one crypto unit at a time, so a run that stopped part way can be repeated.
source "$(dirname "$0")/kpd-common.sh"

ks=$(keystore_id "$KEYSTORE_NAME")
if [ -z "$ks" ]; then
  echo "keystore $KEYSTORE_NAME: already absent"
  exit 0
fi

cu=$(mktemp "$KEY_DIR/.cu.XXXXXX")
unit_ids=$(units | awk '{print $1}')
users=$(kp crypto-unit users)

for user in $(awk -v k="KEYSTORE_ID=$ks" 'index($0, k) {print $1}' <<<"$users" | sort -u); do
  for unit in $unit_ids; do
    jq -n --arg u "$unit" --slurpfile a "$auth" '[{CryptoUnitId: $u, Auth: $a[0]}]' >"$cu"
    kp crypto-unit user remove -u "$user" --cu "@$cu" >/dev/null || grep -q 'user does not exist' "$err"
  done
done
kp keystore delete "$ks" --force >/dev/null
rm -f "$KEY_DIR/.$ks.keystoreSO.done" "$KEY_DIR/.$ks.keystoreUser.done"

[ -z "$(keystore_id "$KEYSTORE_NAME")" ]
echo "keystore $KEYSTORE_NAME: removed"
