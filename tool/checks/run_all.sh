#!/usr/bin/env bash
# BK-038 · Runs every CI guard check; exits non-zero if any fails. Same command locally and in CI.
# Needs: bash, git (optional), jq, grep with -E.
set -uo pipefail
dir="$(cd "$(dirname "$0")" && pwd)"
status=0
for check in arb_parity no_hex_colors dependency_rules secret_scan fictional_data_scan; do
  if ! "$dir/$check.sh"; then status=1; fi
done
if [[ $status -eq 0 ]]; then echo "All guard checks passed."; else echo "Guard checks FAILED." >&2; fi
exit $status
