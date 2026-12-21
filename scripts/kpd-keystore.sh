#!/usr/bin/env bash
# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

# Prints {"id": "<keystore ID, or empty>"} for the named keystore.
# Arguments: instance GUID, instance API endpoint, keystore name.
set -euo pipefail

export KP_INSTANCE_ID=$1 KP_TARGET_ADDR=$2

ibmcloud kp keystores -o json | jq -c --arg n "$3" '{id: ([.[]? | select(.name == $n) | .id][0] // "")}'
