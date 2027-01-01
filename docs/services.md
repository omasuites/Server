# Services: compose + ujust

Stacks are compose projects under `/srv/stacks/<name>/` (`compose.yaml`, `.env`, `data/`).
`/srv` is persistent state; it survives `bootc` rollback and is not part of the image.
Every recipe is a thin wrapper over `fristad-stack` (or `fristad-server-doctor`),
takes no prompts, and prints `OK: ...` or `FAIL: ...` with a matching exit code,
so a human and an agent run the same commands and check the same result.

## ujust

Server ships its own `/usr/bin/ujust` (runs `just` on `/usr/share/fristad-server/justfile`), because
Common has no ujust entrypoint. The justfile imports `server.just`, `access.just`, `agent.just` and
`dokploy.just` with `import?`, so each is optional. If Common adds its own `ujust` later, one of the
two has to yield. `tests/ujust.sh` checks the listing.

## Recipes (`usr/share/fristad/just/server.just`)

`stacks`, `stack-new`, `stack-up`, `stack-down`, `stack-ps`, `stack-logs`,
`stack-update`, `stack-enable`, `stack-disable`, `stack-backup`, `stack-restore`,
`server-doctor`, `server-update` (`bootc upgrade`).

Boot to running example:

```sh
ujust stack-new demo && ujust stack-up demo && ujust stack-enable demo
curl -fsS http://127.0.0.1:8080/
```

Recipes that need root (`stack-*`, writing `/srv/stacks`) are run with `sudo`.

## Start on boot

`stack-enable` enables `fristad-stack@<name>.service`. The unit runs
`docker compose up -d --wait`, so an unhealthy or exited service fails the unit and
`systemctl status` shows it. It reports start-up state only; a container that dies
later is handled by `restart: unless-stopped` and is not reflected in the unit.

## Secrets

`.env` files hold secrets. Keep them mode `0600`, out of git, and out of backups:
`stack-backup` excludes `.env` unless `--include-secrets` is passed, and then the
archive is mode `0600`. Backups cover the stack directory (including bind-mounted
`data/`), not Docker named volumes.

## Updates

`stack-update` saves `docker compose images` output to `<stack>/.previous-images`,
pulls, and recreates. It does not roll back automatically. To roll back, pin the
old image digests from that file in `compose.yaml` and run `stack-up`.
Host updates are separate: `server-update`.

## Tests

`tests/stack.sh` runs `fristad-stack` against a fake `docker`/`systemctl`. It does
not start containers.

## Open

- `stack-*` are not yet allowlisted for agent use (see the agent-layer issue).
- Git-tracking guidance for stack definitions, `.env` encryption, named-volume backups.
- `ujust` recipe names for tailscale/netbird/dokploy come with their own PRs.
