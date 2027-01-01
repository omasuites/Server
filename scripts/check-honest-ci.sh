#!/usr/bin/env bash
# Fail if any workflow can turn a failure into a green check.
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0
if grep -nE 'continue-on-error|\|\| *(true|:)\b|if: *always\(\)|set \+e' .github/workflows/*.yml; then
  echo "ERROR: workflow masks failures (matches above)" >&2; fail=1
fi
exit "$fail"
