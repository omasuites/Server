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

## First-boot seed

The Installer has no SSH-key or overlay-key step (its identity step is user, locale, timezone,
keyboard), so Server defines its own seed. Put files in `/etc/fristad-server/seed/`:

| File | Effect |
|---|---|
| `authorized_keys` | One public key per line, added to the first normal user's `~/.ssh/authorized_keys`. |
| `tailscale.key` | Tailscale auth key; joins the tailnet. |

`fristad-server-seed.service` runs at boot when the directory is non-empty. A file is deleted once
consumed (so revoking a key is not undone by the next boot); a failing file stays for retry.
`ujust seed-status` shows what is pending. Who writes these files (Installer change, operator, or a
provisioning tool) is open.

## Firewall (`/etc/nftables.conf`)

Only the table `inet fristad_server` is replaced; the file never flushes the ruleset,
because that would delete Docker's tables.

- `input`: drop by default. Allowed: loopback, established, ICMP, DHCP replies,
  TCP 22, the overlay interfaces (`tailscale0`), and DNS from container bridges.
- `forward` (priority -10, before Docker's rules): new connections DNAT'd to a container
  (i.e. published ports) are dropped unless they arrive on loopback, a container bridge
  or Tailscale. Without this, `ports: "8080:80"` is public despite the input policy.
- To expose a published port to the LAN on purpose, add to `/etc/nftables.d/<name>.nft`:

  ```
  add rule inet fristad_server docker_published_allow ct original proto-dst 8080 accept
  ```

  After DNAT the destination port is the container's, hence `ct original proto-dst`.

**Not verified:** the ruleset loads (twice, so it is idempotent) inside a network
namespace and `nft -c` passes, but no packet test was run with real Docker. The
acceptance item "a published port is not reachable from outside" still needs a test
on a booted box.

## Tailscale (only overlay)

Tailscale is in the image and `tailscaled` is enabled; it joins nothing until given a key.
NetBird is not shipped. `ujust tailscale-up <keyfile|->` runs `fristad-overlay`; the key comes from a
0600 file or stdin, never an argument, so it stays out of shell history and `ps`. No exit node or
subnet router. The box is fully manageable over LAN SSH without it.

**Not verified:** `tailscale up --auth-key=file:...` is written from memory of its docs; check it
against the shipped version.

## Updates (uupd)

`uupd.timer` is enabled and `/etc/uupd/config.json` disables the brew, distrobox and flatpak modules
and the hardware checks (battery/CPU/network gates make no sense on a server). The system module
stages the new image. uupd does not reboot; when to reboot is the operator's decision
(`systemctl reboot`, or `bootc rollback` then reboot). Assumes uupd ships in the Images base with
its timer; the smoke test checks for the binary.

## Audit

journald is persistent (`20-fristad-server.conf`), so sshd and sudo events survive reboot.
Privileged `ujust` actions go through `sudo`, so they are in the same journal.

## Open

- Disk encryption (LUKS, TPM2/recovery) is chosen by the user in the Installer; nothing to do here.
  A LUKS box without TPM2 needs someone at the console after every reboot.
- Who writes the seed files (Installer change vs operator vs provisioning).
- fail2ban or equivalent: baked in, opt-in, or skipped (key-only SSH makes it less necessary).
- Allowed-users list and a non-default SSH port are not set.
- Bridge-to-host access is limited to DNS. Containers that need host services must be allowed explicitly.
- How the operator learns a staged update is waiting (`notify-staged` is off; there is no desktop).
- Audit retention size and whether agent actions get their own log.
