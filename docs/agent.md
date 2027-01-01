# Agent layer

The agent runs in a container, never as a host process. Cloud models only; BYO keys.

## Boundary (`usr/share/fristad-server/agent/compose.yaml`)

Non-root user (10001), `cap_drop: [ALL]`, `no-new-privileges`, read-only root fs,
tmpfs `/tmp` (noexec), not privileged, no Docker socket, no host network/pid/ipc/devices,
pids/memory/cpu limits. Mounts only `/srv/agent/workspace` and `/srv/agent/home`.
`tests/agent.sh` fails if any of this changes.

The image is `${AGENT_IMAGE}`, required and digest-pinned. `fristad-agent up` refuses
an unpinned or missing value. No agent image is chosen yet.

## Keys

`ujust agent-key-set <file|->` writes `/srv/agent/keys.env` (0600, `KEY=value` lines)
from a file or stdin, never an argument. The container reads it as `env_file`, so keys are
not in the compose file, git or the image. Rotating: run `agent-key-set` again, then `agent-up`
(recreates the container). Removing: empty or delete the file; the next `agent-up` refuses to start.

## Review

- What changed: `ujust agent-diff` (git status/diff in `/srv/agent/workspace`; the workspace must be a git repo).
- What it did: `ujust agent-logs` (container stdout/stderr, rotated by the Docker log settings).

## Persistence

`/srv/agent/home` is agent state, `/srv/agent/workspace` is work product; both are under
`/srv`, so they survive `bootc` rollback. `ujust agent-reset` clears home only.

## Host actions

The agent has no path to the host. It edits files in its workspace; a human applies
changes (`ujust stack-*`). An allowlisted `ujust` route for agents is not built.

## Not verified

Nothing was run against Docker: the compose file is checked statically
(`tests/agent.sh`, needs `python3-yaml`), and no container was started.

## Open

- **Which agent CLIs and which image.** The issue says agents are installed with brew
  and also run only in a container. These conflict unless brew installs a launcher that
  runs the container. Which do you want, and which CLIs?
- Egress: the container can reach the LAN through the default bridge. A per-network
  nftables rule to allow only model APIs is not written.
- Agent-to-host requests: proposal-for-approval vs a `ujust` allowlist.
- Per-agent keys (one `keys.env` today).
- Backup inclusion of `/srv/agent` (keys are excluded from `stack-backup`; agent dir is not covered by it).
- Resource limits (4g, 2 cpus) are guesses.
