# Agent stack (draft)

Server does not pick or install an agent. It ships a draft compose template for a sandboxed agent
container; you choose the image and the agent, and you own the setup. It is a normal stack under
`/srv/stacks`, so the stack recipes (`stack-up`, `stack-logs`, `stack-backup`, ...) work on it.

```sh
ujust agent-new myagent          # copies the template to /srv/stacks/myagent (needs the services recipes)
sudoedit /srv/stacks/myagent/.env   # AGENT_IMAGE=name@sha256:..., plus your own API keys
ujust stack-up myagent
```

## Sandbox in the template

Non-root user, `cap_drop: [ALL]`, `no-new-privileges`, read-only root fs, tmpfs `/tmp` (noexec),
not privileged, no Docker socket, no host network/pid/ipc/devices, pids/memory/cpu limits. It mounts
only `./workspace` and `./home` inside its own stack directory. `tests/agent.sh` fails if any of
that is weakened. `AGENT_IMAGE` is required (compose refuses to start without it).

## Keys

Bring your own, in the stack's `.env` (`agent-new` sets it to 0600). Not in the compose file, git or the
image. `stack-backup` leaves `.env` out by default. Rotate by editing `.env` and `stack-up` again.

## Review

`ujust stack-logs myagent`, and `git diff` inside `./workspace` if you keep it as a repo.

## Not verified

No container was run. The compose file is parsed and its boundary checked (`tests/agent.sh`, needs
`python3-yaml`). `agent-new` depends on `fristad-stack` from the services PR.

## Open

- Egress: the default bridge can reach the LAN; limiting it to model APIs needs an nftables rule.
- How an agent asks for host actions. Default: it cannot; a human applies changes.
- Whether to ship a tested reference agent image. None is chosen.
- Resource limits (4g, 2 cpus) are guesses.
