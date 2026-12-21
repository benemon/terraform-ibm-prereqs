#!/usr/bin/env bash
# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

# Sourced by the other kpd scripts. Environment: KP_INSTANCE_ID, KP_TARGET_ADDR, KEY_DIR.
set -euo pipefail
umask 077

err=$(mktemp)
cu=""
trap 'rm -f "$err" "$cu"' EXIT

auth="$KEY_DIR/auth.json"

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

# Prints "<crypto unit ID> <state>" for each crypto unit of the instance.
units() { kp crypto-units | awk '$1 ~ /^[0-9a-f][0-9a-f]*-[0-9a-f][0-9a-f]*-/ {print $1, $3}'; }

keystore_id() { kp keystores -o json | jq -r --arg n "$1" '.[]? | select(.name == $n) | .id'; }
