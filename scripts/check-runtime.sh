#!/usr/bin/env bash
# Static checks for the Docker runtime config. Exit 1 on any violation.
set -euo pipefail
cd "$(dirname "$0")/.."
f=system_files/etc/docker/daemon.json
fail=0
err() { echo "ERROR: $*" >&2; fail=1; }

jq -e . "$f" >/dev/null || err "$f is not valid JSON"
jq -e '."log-opts"["max-size"] and ."log-opts"["max-file"]' "$f" >/dev/null || err "log rotation missing"
jq -e '."live-restore" == true' "$f" >/dev/null || err "live-restore must be true"
jq -e '."no-new-privileges" == true' "$f" >/dev/null || err "no-new-privileges must be true"
jq -e 'has("hosts") | not' "$f" >/dev/null || err "daemon must not listen on TCP (no hosts key)"

# Daemon is enabled by a symlink in /usr, not by first-boot state.
for u in docker containerd; do
  [ -L "system_files/usr/lib/systemd/system/multi-user.target.wants/$u.service" ] || err "$u.service not enabled"
done
exit "$fail"
