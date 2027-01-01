#!/usr/bin/env bash
# Checks the agent boundary in the compose file and the key handling in fristad-agent.
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0
bad() { echo "FAILED: $*" >&2; fail=1; }
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT
C=system_files/usr/share/fristad-server/agent/compose.yaml

python3 - "$C" <<'P' || fail=1
import sys, yaml
d = yaml.safe_load(open(sys.argv[1]))
s = d["services"]["agent"]
errs = []
if s.get("privileged") is not False: errs.append("privileged must be false")
if s.get("cap_drop") != ["ALL"]: errs.append("cap_drop must be [ALL]")
if "cap_add" in s: errs.append("cap_add not allowed")
if not s.get("read_only"): errs.append("read_only must be true")
if "no-new-privileges:true" not in s.get("security_opt", []): errs.append("no-new-privileges missing")
u = str(s.get("user", "0"))
if u.split(":")[0] in ("0", "root", ""): errs.append("must not run as root")
for v in s.get("volumes", []):
    if "docker.sock" in str(v) or str(v).startswith("/:"): errs.append(f"forbidden mount: {v}")
if s.get("network_mode") == "host": errs.append("host network not allowed")
if "pid" in s or "ipc" in s or "devices" in s: errs.append("pid/ipc/devices not allowed")
for k in ("pids_limit", "mem_limit", "cpus"):
    if k not in s: errs.append(f"{k} missing")
if "environment" in s: errs.append("keys must come from env_file, not inline environment")
for e in errs: print("FAILED:", e, file=sys.stderr)
sys.exit(1 if errs else 0)
P

A=system_files/usr/bin/fristad-agent
export AGENT_DIR="$t/agent"; mkdir -p "$AGENT_DIR"
printf 'ANTHROPIC_API_KEY=x\n' | $A key-set - >/dev/null || bad "key-set failed"
[ "$(stat -c %a "$AGENT_DIR/keys.env")" = 600 ] || bad "keys.env not 0600"
echo 'not a kv line' | $A key-set - >/dev/null 2>&1 && bad "malformed keys accepted"
: | $A key-set - >/dev/null 2>&1 && bad "empty keys accepted"
AGENT_IMAGE=ghcr.io/x/agent:latest $A up >/dev/null 2>&1 && bad "unpinned AGENT_IMAGE accepted"
AGENT_IMAGE= $A up >/dev/null 2>&1 && bad "missing AGENT_IMAGE accepted"
grep -q 'AGENT_IMAGE:?' "$C" || bad "compose must require AGENT_IMAGE"

[ "$fail" = 0 ] && echo "ok: agent tests passed"
exit "$fail"
