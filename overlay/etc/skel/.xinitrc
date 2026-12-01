#!/bin/sh
# X session for Slate: matchbox is only here to give windows focus and
# fullscreen geometry. The browser is the only real client.

# WebKit's sandbox talks to a session bus through xdg-dbus-proxy. Whatever
# launched us (live-config's tty1 helper, startx by hand), make sure a bus
# exists before the browser starts. dbus-run-session sets
# DBUS_SESSION_BUS_ADDRESS for the child, so this re-exec happens once.
if [ -z "${DBUS_SESSION_BUS_ADDRESS:-}" ] \
        && command -v dbus-run-session >/dev/null 2>&1; then
    exec dbus-run-session -- "$0" "$@"
fi

# Without a DRM device WebKit's DMA-BUF renderer cannot allocate buffers.
# The software path is slower but works on old GPUs and some VMs.
if [ ! -d /dev/dri ]; then
    export WEBKIT_DISABLE_DMABUF_RENDERER=1
fi

xset s off 2>/dev/null || true
xset -dpms 2>/dev/null || true
xsetroot -solid '#000000' 2>/dev/null || true

matchbox-window-manager -use_titlebar no -use_desktop_mode plain >/dev/null 2>&1 &
sleep 0.4

exec /usr/local/bin/slate-shell
