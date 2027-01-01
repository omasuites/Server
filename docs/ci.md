# CI

| Workflow | Trigger | What it does |
|---|---|---|
| `ci.yml` | PR, main | `validate` runs `scripts/check-*.sh` and `tests/*.sh`; `build` builds both variants from `inputs.env` and runs `scripts/smoke.sh`. |
| `publish.yml` | main | Rebuilds and smoke-tests, pushes `:testing` for both images, signs by digest (keyless cosign), attaches SBOM and max provenance, writes evidence to the run summary and image labels. |
| `promote.yml` | manual | Verifies the signature, retags the exact `:testing` digest as `:stable` (no rebuild), keeps the old stable as `:stable-prev`, asserts digests are equal. |
| `drift.yml` | weekly | Opens one issue if Common `:testing` is ahead of the pinned digest. |

Images: `ghcr.io/omasuites/fristad-server`, `ghcr.io/omasuites/fristad-server-nvidia`.

## Honesty rules

- `scripts/check-honest-ci.sh` fails CI if a workflow contains `continue-on-error`, `|| true`, `if: always()` or `set +e`.
- `scripts/check-pins.sh` runs first in `build` and `publish`: an unset or floating input is a red check.
- The build is red if the image does not build. It stays red until `inputs.env` holds real digests.

## What CI proves and does not prove

Proven: the image builds from pinned inputs; files and binaries exist; sshd refuses passwords; the
variant stamp is right; signatures verify at promotion.

**Not proven in CI:** boot, systemd units, firewall behavior with Docker, `bootc upgrade`/rollback,
and GPU (no GPU runners; `nvidia-smi` in a container needs a hardware test host). The smoke output
prints this list on every run. Promotion requires the operator to tick "booted" after trying
the digest on a host, which is a human attestation, not a check.

## Rollback

`promote.yml` keeps the previous stable digest as `:stable-prev` and prints it in the run summary.
To move a host to a known digest:

```sh
sudo bootc switch --transport registry ghcr.io/omasuites/fristad-server@sha256:<digest>
sudo systemctl reboot
```

Rollback is documented but not tested.

## Open

- Promotion criteria: manual only today. Gated-automatic (soak time, smoke history) is not built.
- Scanners: SBOM and provenance are attached; no vulnerability scanner, so no warn-vs-gate policy yet. Align with Images policy.
- Retention: only `:stable-prev` is kept explicitly. How many testing/stable digests to keep is undecided.
- Drift covers Common only; the Images base has no published image to compare.
- Bit-identical `:stable` is asserted at promotion, but `publish.yml` builds twice (candidate for smoke, then push). The pushed digest is the tested content only if the build is reproducible; a build-once-and-test-the-pushed-image flow would be stricter.
- `ci.yml` cannot be proven green yet: there are no pinned inputs.
