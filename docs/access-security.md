# Access and security

## SSH

`/etc/ssh/sshd_config.d/10-fristad-server.conf`: public-key only, no passwords, no
keyboard-interactive, root login off, 3 auth tries. `tests/access.sh` checks the
effective config with `sshd -T`. `sshd.service` is enabled.

Key rotation (as the login user, no prompts):

```sh
ujust ssh-key-add new.pub       # add the new key
ujust ssh-keys                  # list fingerprints
ujust ssh-key-remove SHA256:... # revoke the old one
```

Keys get onto a fresh box through first-boot/installer seeding (see the image issue).

## Firewall (`/etc/nftables.conf`)

Only the table `inet fristad_server` is replaced; the file never flushes the ruleset,
because that would delete Docker's tables.

- `input`: drop by default. Allowed: loopback, established, ICMP, DHCP replies,
  TCP 22, the overlay interfaces (`tailscale0`, `wt0`), and DNS from container bridges.
- `forward` (priority -10, before Docker's rules): new connections DNAT'd to a container
  (i.e. published ports) are dropped unless they arrive on loopback, a container bridge
  or an overlay. Without this, `ports: "8080:80"` is public despite the input policy.
- To expose a published port to the LAN on purpose, add to `/etc/nftables.d/<name>.nft`:

  ```
  add rule inet fristad_server docker_published_allow ct original proto-dst 8080 accept
  ```

  After DNAT the destination port is the container's, hence `ct original proto-dst`.

**Not verified:** the ruleset loads (twice, so it is idempotent) inside a network
namespace and `nft -c` passes, but no packet test was run with real Docker. The
acceptance item "a published port is not reachable from outside" still needs a test
on a booted box.

## Overlays

`ujust tailscale-up|netbird-up <keyfile|->` runs `fristad-overlay`. The key comes from
a 0600 file or stdin, never an argument, so it stays out of shell history and `ps`.
No exit node or subnet router is enabled. Neither overlay is required.

**Not verified:** the `--auth-key=file:` (tailscale) and `--setup-key-file` (netbird)
flags are written from memory of their docs and must be checked against the versions
we ship. The packages are not in the image yet; the recipe fails with a clear message if
missing.

## Audit

journald is persistent (`20-fristad-server.conf`), so sshd and sudo events survive reboot.
Privileged `ujust` actions go through `sudo`, so they are in the same journal.

## Open

- Add `tailscale` and `netbird` packages to the image (or install via another source) and pin versions.
- fail2ban or equivalent: baked in, opt-in, or skipped (key-only SSH makes it less necessary).
- Root login is `no`; allowed-users list and a non-default port are not set.
- Bridge-to-host access is limited to DNS. Containers that need host services must be allowed explicitly.
- Common ships `ufw.service`; make sure only one firewall is enabled on Server.
- Automatic updates: auto-stage vs manual, reboot policy, notification.
- Disk encryption (LUKS + TPM2 / recovery key) and unattended reboot.
- Audit retention size and whether agent actions get their own log.
