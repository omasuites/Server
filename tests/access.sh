#!/usr/bin/env bash
# Static + offline tests for SSH, firewall and key tooling. No root, no network.
set -euo pipefail
cd "$(dirname "$0")/.."
fail=0
bad() { echo "FAILED: $*" >&2; fail=1; }
t=$(mktemp -d); trap 'rm -rf "$t"' EXIT

# sshd: the effective config must refuse passwords. Uses sshd -T on a test config.
ssh-keygen -q -t ed25519 -N '' -f "$t/hostkey"
cat >"$t/sshd_config" <<C
HostKey $t/hostkey
Include $PWD/system_files/etc/ssh/sshd_config.d/*.conf
C
out=$(/usr/bin/sshd -T -f "$t/sshd_config" -C user=x,host=h,addr=127.0.0.1 2>&1) || bad "sshd -T failed: $out"
for want in "passwordauthentication no" "kbdinteractiveauthentication no" "permitrootlogin no" "authenticationmethods publickey"; do
  grep -qi "^$want\$" <<<"$out" || bad "sshd config missing: $want"
done

# nftables: ruleset parses
if unshare -rn true 2>/dev/null; then
  unshare -rn nft -c -f system_files/etc/nftables.conf || bad "nftables.conf does not parse"
  grep -v '^[[:space:]]*#' system_files/etc/nftables.conf | grep -q 'flush ruleset' && bad "nftables.conf must not flush ruleset (breaks Docker)"
else echo "skip: no user namespaces, nftables parse not checked"; fi

# ssh key tool
export AUTH_FILE="$t/ak/authorized_keys"
K=system_files/usr/bin/fristad-ssh-key
ssh-keygen -q -t ed25519 -N '' -f "$t/k1"; ssh-keygen -q -t ed25519 -N '' -f "$t/k2"
$K add "$t/k1.pub" >/dev/null; $K add "$t/k2.pub" >/dev/null; $K add "$t/k1.pub" | grep -q 'already present' || bad "duplicate add not detected"
[ "$(wc -l <"$AUTH_FILE")" = 2 ] || bad "expected 2 keys"
[ "$(stat -c %a "$AUTH_FILE")" = 600 ] || bad "authorized_keys not 0600"
f1=$(ssh-keygen -lf "$t/k1.pub" | awk '{print $2}')
$K remove "$f1" >/dev/null
[ "$(wc -l <"$AUTH_FILE")" = 1 ] || bad "remove did not remove"
$K remove "$f1" >/dev/null 2>&1 && bad "removing a missing key should fail"
echo "not a key" | $K add - >/dev/null 2>&1 && bad "invalid key accepted"

[ "$fail" = 0 ] && echo "ok: access tests passed"
exit "$fail"
