#!/usr/bin/env bash
# Tests the daemon.json merge (defaults + operator overrides).
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0; bad() { echo "FAILED: $*" >&2; fail=1; }
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
export DEFAULTS="$PWD/system_files/usr/lib/fristad-server/docker/daemon.json" OVERRIDES="$t/o" OUT="$t/out/daemon.json"
S=system_files/usr/libexec/fristad-docker-config
mkdir "$t/o"

$S || bad "no overrides should succeed"
jq -e '."no-new-privileges" == true' "$OUT" >/dev/null || bad "defaults missing"

echo '{"dns":["1.1.1.1"],"log-opts":{"max-size":"1m"}}' >"$t/o/10-a.json"
echo '{"no-new-privileges":false}' >"$t/o/20-b.json"
$S || bad "overrides should succeed"
jq -e '.dns==["1.1.1.1"] and ."log-opts"["max-size"]=="1m" and ."log-opts"["max-file"]=="5" and ."no-new-privileges"==false' "$OUT" >/dev/null || bad "merge wrong: $(cat "$OUT")"
[ "$(stat -c %a "$OUT")" = 600 ] || bad "output not 0600"

echo '{"hosts":["tcp://0.0.0.0:2375"]}' >"$t/o/30-tcp.json"
$S 2>/dev/null && bad "TCP listener accepted"
rm "$t/o/30-tcp.json"; echo '{bad' >"$t/o/40.json"
$S 2>/dev/null && bad "invalid JSON accepted"

[ "$fail" = 0 ] && echo "ok: docker config tests passed"
exit "$fail"
