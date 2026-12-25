#!/usr/bin/env bash
# Copyright IBM Corp. 2026
# SPDX-License-Identifier: MPL-2.0

# Waits until a new Secrets Manager instance's address resolves from this machine. The instance is reported
# ready before its address is published, and a resolver can hold the failed lookup for minutes afterwards.
# Environment: SM_HOST. Arguments: attempts (default 120), seconds between them (default 15).
set -uo pipefail

command -v curl >/dev/null || { echo "curl is not installed" >&2; exit 1; }

attempts=${1:-120}
interval=${2:-15}

for _ in $(seq 1 "$attempts"); do
  curl -s -o /dev/null --max-time 10 "https://$SM_HOST/api/v2/secret_groups"
  # 6 is curl's "could not resolve host". Any other result, an HTTP refusal included, means the name resolves.
  [ $? -ne 6 ] && exit 0
  sleep "$interval"
done

echo "$SM_HOST did not resolve after $attempts attempts" >&2
exit 1
