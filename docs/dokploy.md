# Dokploy (optional)

Not installed or running in the image. `ujust dokploy-install` runs the upstream installer
after checks. The base image works fully without it.

## What the installer does (read from the script, 853 lines)

- `docker swarm leave --force`, then `docker swarm init` (single-node swarm).
- Creates `dokploy-network`, services `dokploy`, `dokploy-postgres`, `dokploy-redis`, and a
  `dokploy-traefik` container publishing 80, 443 and 3000.
- State: `/etc/dokploy` and Docker volumes (`dokploy-postgres`, ...).
- The Dokploy service mounts the Docker socket. Installing it is a decision to give that
  panel root-equivalent access on the host.

## Guards in `fristad-dokploy`

- Requires `--yes`.
- Refuses if a swarm is already active (the installer would force-leave it).
- Pins version (`v0.32.3`) and the installer's SHA-256 in `usr/share/fristad-server/dokploy.pin`.
  The upstream script is not versioned, so when it changes the install fails until someone
  reads it and bumps the hash. No unverified `curl | sh`.
- Prints the exposure notice before running.

## Exposure

With the Server firewall (security PR), 3000 and the Traefik ports are not reachable from
the LAN/internet by default. Use an overlay (Tailscale/NetBird) or
`ssh -L 3000:127.0.0.1:3000 host`. Opening it to the public is an explicit
`/etc/nftables.d/` rule by the operator.

## Coexistence

Compose stacks and Dokploy share one Docker daemon. Keep them off ports 80/443/3000 (the installer
checks these). Dokploy manages its own containers; `fristad-stack` manages `/srv/stacks`.
Neither touches the other's.

## Uninstall

`ujust dokploy-uninstall` removes the services, Traefik and network, and leaves the swarm
only if no other swarm services exist. Data stays unless `--purge`. Compose stacks are not touched.

## Not verified

Only the guards are tested (`tests/dokploy.sh`, fake docker, local installer). The real installer
was never run, so: working panel, reboot survival, the update path and the uninstall on a real
install are untested. Updating is not built: rerun install with a new pin, which re-creates services.

## Open

- **Docker `live-restore` conflicts with swarm.** The runtime PR drops it for this reason.
- Backup/restore for `/etc/dokploy` and volumes is not in any recipe yet.
- Whether an agent may use the Dokploy API. Default: no, compose only.
- Proper update recipe (`docker service update --image`).
