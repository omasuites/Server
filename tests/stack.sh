#!/usr/bin/env bash
# Tests fristad-stack with a fake docker/systemctl. No daemon needed.
set -euo pipefail
cd "$(dirname "$0")/.."
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
mkdir -p "$t/bin" "$t/stacks"
cat >"$t/bin/docker" <<'F'
#!/usr/bin/env bash
echo "docker $*" >>"$FAKE_LOG"
[ -n "${FAKE_FAIL:-}" ] && [[ "$*" == *"$FAKE_FAIL"* ]] && exit 1
exit 0
F
cat >"$t/bin/systemctl" <<'F'
#!/usr/bin/env bash
echo "systemctl $*" >>"$FAKE_LOG"
F
chmod +x "$t/bin/"*
export PATH="$t/bin:$PATH" FAKE_LOG="$t/log" STACKS_DIR="$t/stacks" \
  EXAMPLES_DIR="$PWD/system_files/usr/share/fristad-server/stacks"
S=system_files/usr/bin/fristad-stack
fail=0
bad() { echo "FAILED: $*" >&2; fail=1; }
must_ok() { "$@" >/dev/null 2>&1 || bad "expected success: $*"; }
must_fail() { "$@" >/dev/null 2>&1 && bad "expected failure: $*"; true; }

must_ok $S new web
[ -f "$t/stacks/web/compose.yaml" ] || bad "compose.yaml not created"
must_fail $S new web
must_fail $S new 'Bad Name'
must_fail $S new ../x
must_ok $S up web
grep -q -- '--project-name web up -d --wait' "$t/log" || bad "up args wrong"
must_fail $S up nope
must_ok $S enable web
grep -q 'enable fristad-stack@web.service' "$t/log" || bad "enable unit wrong"

# .env excluded from backup by default, included on request
echo SECRET=1 >"$t/stacks/web/.env"
must_ok $S backup "$t/b1.tgz"
must_ok $S backup "$t/b2.tgz" --include-secrets
tar -tzf "$t/b1.tgz" | grep -q '\.env' && bad ".env leaked into backup"
tar -tzf "$t/b2.tgz" | grep -q '\.env' || bad ".env missing with --include-secrets"
must_fail $S backup "$t/b1.tgz"
[ "$(stat -c %a "$t/b1.tgz")" = 600 ] || bad "backup not 0600"

# a failing compose up is reported as failure
FAKE_FAIL="up -d --wait" must_fail $S up web

[ "$fail" = 0 ] && echo "ok: stack tests passed"
exit "$fail"
