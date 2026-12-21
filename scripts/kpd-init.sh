#!/usr/bin/env bash
# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

# Initialises the crypto units of a Key Protect Dedicated instance: signature key, claim, master key, service user.
# Environment: KP_INSTANCE_ID, KP_TARGET_ADDR, KEY_DIR, CRYPTO_UNITS.
# Standard input: JSON object with keys admin and keyshare.
# Each step is skipped when the platform already reports it done, so the script can be run again.
source "$(dirname "$0")/kpd-common.sh"

secrets=$(cat)
pw() { jq -r ".$1" <<<"$secrets"; }
count_state() { units | awk -v s="$1" '$2 == s' | wc -l | tr -d ' '; }

for _ in $(seq 1 40); do
  [ "$(units | wc -l | tr -d ' ')" -ge "$CRYPTO_UNITS" ] && break
  sleep 15
done
[ "$(units | wc -l | tr -d ' ')" -ge "$CRYPTO_UNITS" ] || { echo "fewer than $CRYPTO_UNITS crypto units listed after 10 minutes" >&2; exit 1; }

mkdir -p "$KEY_DIR"
admin_key="$KEY_DIR/admin.key"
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
      --algo AES-256 --key-name master --auth "@$auth" >/dev/null
  fi
  kp crypto-unit master-key import --keyshare-files "$shares" --auth "@$auth" >/dev/null
fi

if [ "$(count_state kms-initialized)" -lt "$(units | wc -l | tr -d ' ')" ]; then
  kp crypto-unit user add --type kmsCryptoUser --auth "@$auth" >/dev/null
fi

# The key API answers "no healthy upstream" for some minutes after the units are initialised.
for _ in $(seq 1 60); do
  ibmcloud kp keys >/dev/null 2>"$err" && break
  sleep 15
done
ibmcloud kp keys >/dev/null 2>"$err" || { cat "$err" >&2; exit 1; }

echo "initialised: units=$(count_state kms-initialized)"
