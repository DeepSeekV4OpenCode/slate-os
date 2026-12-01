#!/bin/sh
#
# Boot a Slate ISO in QEMU.
#
#   ./scripts/run-qemu.sh dist/slate-0.1-amd64.iso
#   ./scripts/run-qemu.sh dist/slate-0.1-i386.iso i386
#   SLATE_RAM=4096 ./scripts/run-qemu.sh ...
#
set -eu

ISO="${1:-}"
ARCH="${2:-amd64}"
RAM="${SLATE_RAM:-2048}"

if [ -z "$ISO" ] || [ ! -f "$ISO" ]; then
    echo "usage: $0 <path-to-iso> [amd64|i386]" >&2
    exit 2
fi

case "$ARCH" in
    amd64) QEMU="qemu-system-x86_64" ;;
    i386)  QEMU="qemu-system-i386" ;;
    *)     echo "unknown arch: $ARCH" >&2; exit 2 ;;
esac

# Some QEMU builds (notably Homebrew's) only ship the x86_64 system binary;
# it boots 32-bit guests fine.
if [ "$ARCH" = "i386" ] && ! command -v "$QEMU" >/dev/null 2>&1; then
    QEMU="qemu-system-x86_64"
fi

if ! command -v "$QEMU" >/dev/null 2>&1; then
    echo "error: $QEMU not found. Install qemu." >&2
    exit 1
fi

ACCEL=""
HOST_ARCH="$(uname -m)"
if [ "$(uname -s)" = "Linux" ] && [ -w /dev/kvm ] && [ "$HOST_ARCH" = "x86_64" ]; then
    ACCEL="-accel kvm"
elif [ "$(uname -s)" = "Darwin" ] && [ "$HOST_ARCH" = "x86_64" ]; then
    ACCEL="-accel hvf"
else
    # Cross-architecture emulation (e.g. x86 ISO on an Apple Silicon Mac).
    ACCEL="-accel tcg,thread=multi"
fi

echo "==> $QEMU $ACCEL ${RAM}MB"
# $ACCEL is intentionally a list of arguments.
# shellcheck disable=SC2086
exec "$QEMU" \
    $ACCEL \
    -m "$RAM" \
    -smp 2 \
    -cdrom "$ISO" \
    -boot d \
    -vga std \
    -device qemu-xhci \
    -usb \
    -device usb-tablet \
    -display default
