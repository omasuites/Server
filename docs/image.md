# Image

Two variants from one `Containerfile`: `fristad-server` (`VARIANT=server`) and
`fristad-server-nvidia` (`VARIANT=nvidia`).

## Inputs

`inputs.env` holds `BASE_IMAGE` (Images base) and `COMMON_IMAGE` (Common layer).
Both must be `name@sha256:<64 hex>`. `scripts/check-pins.sh` enforces this, and
the `Containerfile` runs the same check, so an unset or floating input fails the build.

```sh
set -a; . ./inputs.env; set +a
scripts/check-pins.sh
podman build --build-arg BASE_IMAGE --build-arg COMMON_IMAGE \
  --build-arg VARIANT=server --build-arg SOURCE_COMMIT="$(git rev-parse HEAD)" \
  -t fristad-server .
```

Both inputs are taken from their `:stable` channel (a promotion of an older, proven digest),
not `:testing`. Server `:stable` is a retag of Server `:testing`, so its inputs must already be stable.

Common is consumed as documented there: only `/system_files/shared/` is copied.
Verify its signature (`cosign verify`, see Common `docs/consuming.md`) before bumping the pin.

## What is baked in

docker, docker-compose, docker-buildx, openssh, nftables, just, jq, tailscale.
No ufw (removed if the base has it; Common's `ufw.service` is deleted). No netbird.
uupd is assumed to come from the Images base; the smoke test checks for it. Anything
deliverable by compose or brew stays out. The nvidia variant adds
`nvidia-open-dkms` and `nvidia-container-toolkit`.

## Release stamp

`/usr/lib/fristad-server-release` records `VARIANT`, `SOURCE_COMMIT`, `BASE_IMAGE`
and `COMMON_IMAGE`. It has no channel: `:stable` is a retag of a tested `:testing`
digest, so a build-time channel would be wrong after promotion. The channel is the
tag shown by `bootc status`.

## Open

- No Images base digest exists yet, and Common's package is not readable without
  auth, so no digest is pinned and the image has not been built.
- nvidia: package source, version pinning, and whether `nvidia-open-dkms` works on the
  base kernel (DKMS needs kernel headers in the image).
- Kernel choice and update cadence.
- Size budget.
- First-boot user/SSH-key/hostname setup (installer-driven vs first-boot unit vs seed).
