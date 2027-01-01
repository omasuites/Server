# fristad-server image. One Containerfile, two variants (VARIANT=server|nvidia).
#
# Both inputs are required and must be digest-pinned. There are no defaults on
# purpose: a missing or floating input fails the build instead of falling back
# to whatever a tag points at today. See docs/image.md and inputs.env.
ARG BASE_IMAGE
ARG COMMON_IMAGE

FROM ${COMMON_IMAGE} AS common

FROM ${BASE_IMAGE}
ARG BASE_IMAGE
ARG COMMON_IMAGE
ARG VARIANT=server
ARG SOURCE_COMMIT=unknown

# Fail loudly on unpinned inputs or an unknown variant.
COPY scripts/check-pins.sh /tmp/check-pins.sh
RUN BASE_IMAGE="${BASE_IMAGE}" COMMON_IMAGE="${COMMON_IMAGE}" /tmp/check-pins.sh \
    && case "${VARIANT}" in server|nvidia) ;; *) echo "unknown VARIANT: ${VARIANT}" >&2; exit 1 ;; esac \
    && rm /tmp/check-pins.sh

# Common layer: copy the shared subtree only. Never fristad/ (desktop).
COPY --from=common /system_files/shared/ /

# Headless operator/agent box: only what cannot be delivered later by
# compose (services) or brew (agent CLIs) is baked in.
RUN pacman -Sy --noconfirm --needed \
        docker docker-compose docker-buildx \
        openssh nftables just jq tailscale \
    && pacman -Scc --noconfirm

# One firewall only: nftables (system_files/etc/nftables.conf). Common ships a ufw
# unit and the base may ship the package; remove both rather than disable.
RUN rm -f /etc/systemd/system/ufw.service \
    && if pacman -Q ufw >/dev/null 2>&1; then pacman -Rns --noconfirm ufw; fi

# NVIDIA variant: GPU for container workloads only (no inference stack).
# Driver/toolkit versions are not pinned yet; see docs/image.md "Open".
RUN if [ "${VARIANT}" = nvidia ]; then \
        pacman -Sy --noconfirm --needed nvidia-open-dkms nvidia-container-toolkit \
        && pacman -Scc --noconfirm; \
    fi

# Server-only files (applied after Common so Server can override it).
COPY system_files/ /
RUN find /etc /usr -name .gitkeep -delete

# Evidence: what this image was built from. Channel is deliberately absent:
# stable is a retag of a tested testing digest, so the image cannot know it.
RUN printf 'VARIANT=%s\nSOURCE_COMMIT=%s\nBASE_IMAGE=%s\nCOMMON_IMAGE=%s\n' \
        "${VARIANT}" "${SOURCE_COMMIT}" "${BASE_IMAGE}" "${COMMON_IMAGE}" \
        > /usr/lib/fristad-server-release

LABEL containers.bootc=1
