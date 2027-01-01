#!/usr/bin/env bash
# Tests fristad-dokploy guards with a fake docker and a local installer. Installs nothing.
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0
bad() { echo "FAILED: $*" >&2; fail=1; }
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
mkdir -p "$t/bin"
cat >"$t/bin/docker" <<'F'
#!/usr/bin/env bash
echo "docker $*" >>"$FAKE_LOG"
if [ "$1 $2" = "info --format" ]; then echo "${SWARM:-inactive}"; fi
exit 0
F
chmod +x "$t/bin/docker"
export PATH="$t/bin:$PATH" FAKE_LOG="$t/log"
printf '#!/bin/bash\necho "installer ran version=$DOKPLOY_VERSION" >>"$FAKE_LOG"\n' >"$t/install.sh"
sum=$(sha256sum "$t/install.sh" | awk '{print $1}')
printf 'DOKPLOY_VERSION=v9.9.9\nDOKPLOY_INSTALLER_URL=file://%s\nDOKPLOY_INSTALLER_SHA256=%s\n' "$t/install.sh" "$sum" >"$t/pin"
export PIN_FILE="$t/pin"
D=system_files/usr/bin/fristad-dokploy

$D install >/dev/null 2>&1 && bad "install without --yes succeeded"
SWARM=active $D install --yes >/dev/null 2>&1 && bad "install over an active swarm succeeded"
grep -q 'installer ran' "$t/log" 2>/dev/null && bad "installer ran despite guard"
printf 'DOKPLOY_VERSION=v9.9.9\nDOKPLOY_INSTALLER_URL=file://%s\nDOKPLOY_INSTALLER_SHA256=%064d\n' "$t/install.sh" 0 >"$t/badpin"
PIN_FILE="$t/badpin" $D install --yes >/dev/null 2>&1 && bad "hash mismatch accepted"
grep -q 'installer ran' "$t/log" 2>/dev/null && bad "installer ran despite hash mismatch"
$D install --yes >/dev/null 2>&1 || bad "valid install failed"
grep -q 'installer ran version=v9.9.9' "$t/log" || bad "installer not run with pinned version"

: >"$t/log"; $D uninstall >/dev/null
grep -q 'stack\|compose' "$t/log" && bad "uninstall touched compose stacks"
grep -q 'volume rm' "$t/log" && bad "uninstall without --purge removed volumes"

[ "$fail" = 0 ] && echo "ok: dokploy tests passed"
exit "$fail"
