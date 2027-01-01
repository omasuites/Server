# CI

| Workflow | Trigger | What it does |
|---|---|---|
| `ci.yml` | PR, main | `validate` runs `scripts/check-*.sh` and `tests/*.sh`; `build` builds both variants from `inputs.env` and runs `scripts/smoke.sh`. |
| `publish.yml` | main | Builds once and pushes by digest as `candidate-<sha>`, smoke-tests that exact digest, signs it (keyless cosign), then tags `:testing` to the same digest. SBOM, max provenance, evidence in the run summary and image labels. Trivy HIGH/CRITICAL findings open one deduplicated issue (warn, not a failure). |
| `promote.yml` | manual | Verifies the signature, retags the exact `:testing` digest as `:stable` (no rebuild), keeps the old stable as `:stable-prev`, asserts digests are equal. |
| `e2e.yml` | manual | Calls the Testsuite reusable workflow to boot a digest in QEMU/OVMF. Needs a `server` suite in Testsuite (its issue #6). |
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
prints this list on every run. Promotion requires the operator to tick "booted", a human attestation, until `e2e.yml` can run a
`server` Testsuite suite and gate promotion.

## Rollback

`promote.yml` keeps the previous stable digest as `:stable-prev` and prints it in the run summary.
To move a host to a known digest:

```sh
sudo bootc switch --transport registry ghcr.io/omasuites/fristad-server@sha256:<digest>
sudo systemctl reboot
```

Rollback is documented but not tested.

## Open

- Candidate tags (`candidate-<sha>`) accumulate; a cleanup policy is not written.
- Promotion criteria: manual only today. Gated-automatic (soak time, smoke history) is not built.
- Scanner policy: Trivy is warn-only (issue, no red). Whether any severity should gate is undecided; align with Images. The action is not pinned yet (Renovate will pin it).
- Retention: only `:stable-prev` is kept explicitly. How many testing/stable digests to keep is undecided.
- Drift covers Common only; the Images base has no published image to compare.
- `ci.yml` cannot be proven green yet: there are no pinned inputs.
