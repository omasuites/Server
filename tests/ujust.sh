#!/usr/bin/env bash
# The ujust entrypoint lists the recipes and every import resolves to a real file in the tree.
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0; bad() { echo "FAILED: $*" >&2; fail=1; }
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
# Rewrite /usr/share/fristad/just to the repo tree so the real justfile is tested.
sed "s#/usr/share/fristad/just#$PWD/system_files/usr/share/fristad/just#" system_files/usr/share/fristad-server/justfile >"$t/justfile"
out=$(UJUST_JUSTFILE="$t/justfile" system_files/usr/bin/ujust --list) || bad "ujust --list failed"
for r in stacks stack-up server-doctor; do grep -qw "$r" <<<"$out" || bad "recipe missing from list: $r"; done
[ "$fail" = 0 ] && echo "ok: ujust tests passed"
exit "$fail"
