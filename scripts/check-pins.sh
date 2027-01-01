#!/usr/bin/env bash
# Fail unless BASE_IMAGE and COMMON_IMAGE are set and pinned by sha256 digest.
# Reads the env, or the file given as $1 (default: inputs.env).
set -euo pipefail
cd "$(dirname "$0")/.."

if [ -z "${BASE_IMAGE:-}" ] && [ -z "${COMMON_IMAGE:-}" ] && [ -f "${1:-inputs.env}" ]; then
  set -a
  # shellcheck disable=SC1090
  . "${1:-inputs.env}"
  set +a
fi

fail=0
for v in BASE_IMAGE COMMON_IMAGE; do
  val="${!v:-}"
  if [ -z "$val" ]; then
    echo "ERROR: $v is not set" >&2; fail=1
  elif ! printf '%s' "$val" | grep -Eq '@sha256:[0-9a-f]{64}$'; then
    echo "ERROR: $v is not pinned by digest: $val" >&2; fail=1
  fi
done
exit "$fail"
