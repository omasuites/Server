# Docker runtime

Docker Engine and the Compose plugin are baked into the image. `docker.service`
and `containerd.service` are enabled by symlinks under `/usr/lib/systemd/system/`.

## Decisions (proposed, please confirm)

**Rootful daemon.** Human stacks, Dokploy, and GPU need it. The agent is not given
the daemon: it runs in a constrained container (see the agent-layer issue) with no
Docker socket, no `--privileged`, dropped capabilities and a non-root user.

Threat model: anyone who can reach `/var/run/docker.sock` is root on the host.
Therefore:

- The `docker` group has no members by default. The operator uses `sudo docker`
  or is added explicitly by the operator on purpose.
- The agent never gets the socket. It proposes compose changes for a human, or
  calls an allowlisted `ujust` recipe.
- The daemon does not listen on TCP (`hosts` is unset; `scripts/check-runtime.sh` enforces it).

## Defaults in `/etc/docker/daemon.json`

| Key | Why |
|---|---|
| `log-driver: json-file`, `max-size: 10m`, `max-file: 5` | A chatty container cannot fill the disk (50 MB per container). |
| `userland-proxy: false` | Use iptables/nftables NAT directly, no per-port proxy process. |
| `no-new-privileges` | Containers cannot gain privileges through setuid binaries by default. |
| `runtimes.nvidia` | Registers the NVIDIA runtime. Unused on the non-nvidia variant. |

This file replaces the one from Common. Common also sets `bip` and `dns`
(172.17.0.1); those are desktop-oriented and are left out here. Confirm that is wanted.

`live-restore` is deliberately off: Docker refuses to run in swarm mode with it, and the
optional Dokploy install initializes a swarm.

## State

- `/var/lib/docker` (default data-root) is persistent state and is not part of the
  image. It survives `bootc` rollback and is not rolled back with it. Back it up.
- Stacks live under the stacks directory (see the services issue).

## Open

- Whether the operator should be in the `docker` group by default (currently no).
- Whether the agent needs a separate rootless Docker instance rather than
  constraints on the rootful one.
- Storage driver: overlay2 on the bootc filesystem layout is assumed, not tested.
- nvidia: `nvidia-container-toolkit` is installed by the image, but a CDI or
  `--gpus` smoke test has not run anywhere.
- Published ports bypass host firewall rules; handled in the security issue.
