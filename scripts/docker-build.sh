#!/bin/sh
#
# Build Slate inside a privileged Debian bookworm container.
# Requires Docker (Desktop, Colima, podman-docker, ...).
#
#   ./scripts/docker-build.sh amd64
#   ./scripts/docker-build.sh i386
#
# The project is copied into the container before building: live-build needs
# mknod/chown inside its chroot, which macOS bind mounts (virtiofs) refuse.
#
set -eu

ROOT="$(cd "$(dirname "$0")/.." && pwd)"
ARCH="${1:-amd64}"

case "$ARCH" in
    amd64|i386) ;;
    *) echo "usage: $0 [amd64|i386]" >&2; exit 2 ;;
esac

if ! command -v docker >/dev/null 2>&1; then
    echo "error: docker not found." >&2
    echo "       Install Docker Desktop/Colima, or build on a Linux host / via CI." >&2
    exit 1
fi

# Pin the build to amd64 so live-build behaves identically on ARM hosts.
exec docker run --rm --privileged --platform linux/amd64 \
    -e SLATE_ARCH="$ARCH" \
    -v "$ROOT":/host \
    -w /build \
    debian:bookworm \
    bash -lc '
        set -e
        export DEBIAN_FRONTEND=noninteractive
        apt-get update
        apt-get install -y --no-install-recommends \
            live-build debootstrap squashfs-tools xorriso \
            isolinux syslinux-common syslinux-utils mtools dosfstools \
            grub-efi-amd64-bin

        # Work on the container filesystem, not the shared folder.
        mkdir -p /build
        cp -a /host/build.sh /host/packages /host/overlay /host/hooks /build/
        ./build.sh "$SLATE_ARCH"

        mkdir -p /host/dist
        cp -a /build/dist/. /host/dist/
        chmod 0644 /host/dist/* 2>/dev/null || true
    '
