# Login shell on a text console.
#
# /etc/profile has already run /etc/profile.d/*.sh. On a live boot that
# includes live-config's tty1 launcher, which starts (and restarts) the
# browser in a loop. Here we only need a usable shell: aliases live in
# .bashrc, which login shells skip unless we source it.

[ -f "$HOME/.bashrc" ] && . "$HOME/.bashrc"

# Fallback for a non-live boot or if live-config's launcher is absent:
# start the browser ourselves on the first console.
if [ -z "${DISPLAY:-}" ] && [ -z "${WAYLAND_DISPLAY:-}" ] \
        && [ "$(tty 2>/dev/null)" = "/dev/tty1" ] \
        && [ ! -e /etc/profile.d/zz-live-config_xinit.sh ]; then
    exec startx -- -nolisten tcp
fi

true
