#!/bin/bash
#
# Build a Slate live ISO.
#
#   sudo ./build.sh amd64
#   sudo ./build.sh i386
#
# Must run on Linux as root: live-build needs chroot and loop mounts.
#
set -euo pipefail

ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
ARCH="${1:-amd64}"
VERSION="${SLATE_VERSION:-0.1}"

case "$ARCH" in
    amd64|i386) ;;
    *)
        echo "usage: $0 [amd64|i386]" >&2
        exit 2
        ;;
esac

if [ "$(uname -s)" != "Linux" ]; then
    echo "error: Slate must be built on Linux (live-build needs root and chroot)." >&2
    echo "       Use a Debian/Ubuntu host, scripts/docker-build.sh, or the GitHub Actions workflow." >&2
    exit 1
fi

if [ "$(id -u)" -ne 0 ]; then
    echo "error: run as root: sudo $0 $ARCH" >&2
    exit 1
fi

missing=""
for tool in lb debootstrap mksquashfs xorriso; do
    command -v "$tool" >/dev/null 2>&1 || missing="$missing $tool"
done
if [ -n "$missing" ]; then
    echo "error: missing build tools:$missing" >&2
    echo "       sudo apt install -y live-build debootstrap squashfs-tools xorriso \\" >&2
    echo "           isolinux syslinux-common syslinux-utils mtools dosfstools grub-efi-amd64-bin" >&2
    exit 1
fi

WORK="$ROOT/build/$ARCH"
DIST="$ROOT/dist"

mkdir -p "$DIST"
rm -rf "$WORK"
mkdir -p "$WORK"
cd "$WORK"

if [ "$ARCH" = "amd64" ]; then
    BOOTLOADERS="syslinux,grub-efi"
    FLAVOUR="amd64"
else
    # Non-PAE 686 kernel also runs on PAE-capable CPUs, so it is the most
    # compatible choice for 32-bit hardware.
    BOOTLOADERS="syslinux"
    FLAVOUR="686"
fi

echo "==> configuring Slate $VERSION for $ARCH"

lb config noauto \
    --architectures "$ARCH" \
    --distribution bookworm \
    --archive-areas "main contrib non-free non-free-firmware" \
    --binary-images iso-hybrid \
    --bootloaders "$BOOTLOADERS" \
    --linux-flavours "$FLAVOUR" \
    --linux-packages linux-image \
    --debian-installer none \
    --memtest none \
    --apt-recommends false \
    --firmware-chroot false \
    --initramfs-compression gzip \
    --uefi-secure-boot disable \
    --iso-application "Slate" \
    --iso-publisher "Slate OS" \
    --iso-volume "SLATE_${ARCH}" \
    --bootappend-live "boot=live components hostname=slate username=user consoleblank=0 quiet"

mkdir -p config/package-lists config/includes.chroot config/hooks/normal \
    config/bootloaders/isolinux config/bootloaders/grub-pc

# Boot without waiting for a keypress: live-build's menu defaults to
# "timeout 0" (wait forever). Syslinux counts tenths of a second.
cat > config/bootloaders/isolinux/isolinux.cfg <<'EOF'
include menu.cfg
default vesamenu.c32
prompt 0
timeout 50
EOF

# GRUB (UEFI, and BIOS on some firmware) defaults to no timeout either,
# which leaves the machine sitting at the menu. Five seconds, then boot.
cat > config/bootloaders/grub-pc/config.cfg <<'EOF'
set default=0
set timeout=5
set timeout_style=menu

if [ x$feature_default_font_path = xy ] ; then
    font=unicode
else
    font=$prefix/unicode.pf2
fi

# Copied from the netinst image
if loadfont $font ; then
    set gfxmode=800x600
    set gfxpayload=keep
    insmod efi_gop
    insmod efi_uga
    insmod video_bochs
    insmod video_cirrus
else
    set gfxmode=auto
    insmod all_video
fi

insmod gfxterm
insmod png

source /boot/grub/theme.cfg

terminal_output gfxterm

insmod play
play 960 440 1 0 4 440 1
EOF

install -m 0644 "$ROOT/packages/base.list"     config/package-lists/10-base.list.chroot
install -m 0644 "$ROOT/packages/firmware.list" config/package-lists/20-firmware.list.chroot
if [ -f "$ROOT/packages/$ARCH.list" ]; then
    install -m 0644 "$ROOT/packages/$ARCH.list" "config/package-lists/30-$ARCH.list.chroot"
fi

cp -a "$ROOT/overlay/." config/includes.chroot/

for hook in "$ROOT"/hooks/*.hook.chroot; do
    [ -e "$hook" ] || continue
    install -m 0755 "$hook" config/hooks/normal/
done

echo "==> building (downloads packages; 10-30 minutes)"
lb build 2>&1 | tee "$WORK/build.log"

ISO="$WORK/live-image-$ARCH.hybrid.iso"
if [ ! -f "$ISO" ]; then
    echo "error: build finished but $ISO is missing; see $WORK/build.log" >&2
    exit 1
fi

OUT="$DIST/slate-$VERSION-$ARCH.iso"
mv -f "$ISO" "$OUT"
(
    cd "$DIST"
    sha256sum "$(basename "$OUT")" > "$(basename "$OUT").sha256"
)

# A sudo build should not leave root-owned ISOs in the user's tree.
if [ -n "${SUDO_UID:-}" ] && [ -n "${SUDO_GID:-}" ]; then
    chown "$SUDO_UID:$SUDO_GID" "$OUT" "$OUT.sha256" 2>/dev/null || true
fi

echo
echo "==> done: $OUT"
du -h "$OUT"
