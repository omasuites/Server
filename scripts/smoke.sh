#!/usr/bin/env bash
# Container-level smoke test of a built image. Usage: smoke.sh <image> <server|nvidia>
# This proves files and binaries. It does NOT prove boot, systemd units, GPU, or firewall.
set -uo pipefail
img="${1:?image}"; variant="${2:?variant}"
RUN="${RUNTIME:-docker}"
fail=0
check() { # name cmd...
  local name="$1"; shift
  if "$RUN" run --rm --entrypoint "" "$img" "$@" >/dev/null 2>&1; then echo "PASS $name"; else echo "FAIL $name"; fail=1; fi
}
check "release stamp has VARIANT=$variant" sh -c "grep -qx VARIANT=$variant /usr/lib/fristad-server-release"
check "docker binary" docker --version
check "compose plugin" docker compose version
check "just binary" just --version
check "nft binary" nft --version
check "sshd refuses passwords" sh -c "/usr/bin/ssh-keygen -A >/dev/null 2>&1; /usr/bin/sshd -T 2>/dev/null | grep -qx 'passwordauthentication no'"
check "docker.service enabled" test -L /usr/lib/systemd/system/multi-user.target.wants/docker.service
check "no desktop stack (fristad/ subtree absent)" sh -c '! test -e /usr/share/fristad/quickshell && ! test -e /usr/share/themes/fristad'
check "uupd binary" sh -c "command -v uupd"
check "tailscale binary" sh -c "command -v tailscale"
check "no ufw" sh -c '! test -e /etc/systemd/system/ufw.service && ! pacman -Q ufw'
check "no .gitkeep left" sh -c '! find /etc /usr -name .gitkeep | grep -q .'
if [ "$variant" = nvidia ]; then
  check "nvidia-ctk present" sh -c "command -v nvidia-ctk"
fi
echo
echo "NOT PROVEN HERE: boot, systemd unit start, firewall behavior, bootc upgrade/rollback$([ "$variant" = nvidia ] && echo ', GPU (nvidia-smi needs a GPU host)')."
exit "$fail"
