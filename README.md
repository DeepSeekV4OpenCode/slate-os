# Slate

A Debian-based live OS with exactly two things: **a terminal and a browser**.

The browser is a full-screen WebKit view with a single, small URL bar. Links are
deliberately inert: left-clicking a link does nothing. To follow a link you
right-click it and choose **“Open the selected URL”**.

```
┌──────────────────────────────────────────────────────────────┐
│  ┌────────────────────────────────────────────────────────┐  │
│  │ https://example.com                                    │  │
│  └────────────────────────────────────────────────────────┘  │
├──────────────────────────────────────────────────────────────┤
│                                                              │
│                     the page fills the rest                  │
│                                                              │
│        left-click links: ignored                             │
│        right-click → “Open the selected URL”                 │
│                                                              │
└──────────────────────────────────────────────────────────────┘
```

Press **F1** (or **Ctrl+Alt+T**) for a full-screen terminal. Exit or detach
`tmux` to get the browser back.

**Download:** prebuilt ISOs are attached to the
[releases](https://github.com/DeepSeekV4OpenCode/slate-os/releases) — pick
`slate-0.1-amd64.iso` for 64-bit machines (BIOS and UEFI) and
`slate-0.1-i386.iso` for 32-bit ones (BIOS only).

---

## What is in the box

| Piece | Choice | Why |
|---|---|---|
| Base | Debian 12 “bookworm”, `minbase` bootstrap | Stable, still supports i386 |
| Graphics | Xorg + `matchbox-window-manager` | Tiny, runs on very old GPUs; no Wayland requirement |
| Browser engine | WebKitGTK 4.1 (via `python3-gi`) | Modern enough for real sites, available on **both amd64 and i386** |
| Browser shell | `slate-shell` (Python + GTK 3) | ~500 lines, no Electron, no Chromium |
| Fonts | DejaVu + Liberation, Noto CJK, Noto color emoji | Real pages are full of CJK text and emoji; without them you get empty boxes |
| Terminal | `xterm` + `tmux` | Rock solid, works on anything with a framebuffer/X |
| Networking | NetworkManager + `nmtui` | Wi-Fi/Ethernet without a GUI applet |
| Low RAM | `zram-tools` (50 % compressed swap) | Keeps the browser alive on 1 GB machines |
| Firmware | common Intel/Realtek/Atheros/Broadcom Wi-Fi + AMD/NVIDIA/other GPU firmware | Boots on random laptops and desktops |
| Boot | BIOS (both ISOs) + UEFI (amd64 ISO) | Old PCs and new PCs from one build |
| Architectures | **amd64** (64-bit) and **i386** (32-bit) | No ARM, as requested |

There is **no** desktop environment, no app menu, no file manager, no settings
app, no package center. Just the browser and a shell. (A real text console is
still available with `Ctrl+Alt+F2` — useful if the graphical session dies.)

---

## The click rule (how it actually works)

Three layers, so it holds up on real sites:

1. **Capture-phase DOM guard** (injected at document start into every frame).
   `pointerdown` / `mousedown` / `click` / `auxclick` listeners on `<a href>`
   elements call `preventDefault()` and `stopImmediatePropagation()` for
   left/middle buttons. This also blocks sites that navigate from JavaScript
   click handlers.
2. **Navigation policy**. `WebKitWebView::decide-policy` refuses any
   `LINK_CLICKED` navigation, as a belt-and-braces second layer.
3. **Custom context menu**. `context-menu` replaces WebKit’s menu with a single
   item, **Open the selected URL**, built from WebKit’s hit-test result. It
   loads the URI in the same view. Right-clicking plain text or empty space
   shows nothing.

Middle-click is blocked too. `target="_blank"` and `window.open()` are
suppressed. The URL bar, browser history (`Alt+←`/`→`), reload and zoom keep
working normally.

---

## Build

The ISO has to be built on **Linux** (live-build needs root, `chroot`, and
mounts). macOS can’t do it locally; use a Debian/Ubuntu machine, a VM, Docker,
or the included GitHub Actions workflow.

### On Debian/Ubuntu

```sh
sudo apt update
sudo apt install -y live-build debootstrap squashfs-tools xorriso \
    isolinux syslinux-common syslinux-utils mtools dosfstools \
    grub-efi-amd64-bin

sudo ./build.sh amd64     # 64-bit ISO
sudo ./build.sh i386      # 32-bit ISO
```

Output lands in `dist/`:

```
dist/slate-0.1-amd64.iso
dist/slate-0.1-amd64.iso.sha256
dist/slate-0.1-i386.iso
dist/slate-0.1-i386.iso.sha256
```

The first build downloads roughly 1.1 GB of packages. Expect 10–30 minutes on a
normal Linux machine. The ISO comes out around 650–700 MB; the exact size
depends on how much firmware and font data gets pulled in.

### With Docker (on any host, including this Mac)

Docker is **not** installed here, but if you install Docker Desktop / Colima:

```sh
./scripts/docker-build.sh amd64
./scripts/docker-build.sh i386
```

The helper runs `debian:bookworm` privileged on an amd64 container and copies
the project into the container first: live-build needs to create device nodes
inside its chroot, which macOS bind mounts refuse. On Apple Silicon, Colima
with `--vz-rosetta` gives near-native amd64 speed; plain QEMU emulation is much
slower. Files in `dist/` may end up owned by root.

### Without a Linux machine: GitHub Actions

Push the repo to GitHub and run the **build** workflow
(`.github/workflows/build.yml`). It builds both architectures in parallel and
uploads the ISOs as downloadable artifacts. No local Linux needed.

---

## Run it

### QEMU

```sh
./scripts/run-qemu.sh dist/slate-0.1-amd64.iso
./scripts/run-qemu.sh dist/slate-0.1-i386.iso i386
```

Uses KVM on Linux, HVF on macOS. On an ARM Mac, x86 emulation works but is
slow; 2 GB RAM is allocated by default (override with `SLATE_RAM=4096`).

### Real hardware

Write the ISO to a USB stick (it is a hybrid ISO):

```sh
sudo dd if=dist/slate-0.1-amd64.iso of=/dev/sdX bs=4M status=progress oflag=sync
```

or use Rufus / balenaEtcher. The boot menu waits five seconds, then boots the
live system. On machines with Secure Boot, turn Secure Boot off first (the ISO
is not signed).

Minimum realistic hardware: **x86 CPU, 1 GB RAM, 4 GB USB stick**. 512 MB boots
but WebKit will be painful. Measured on the final amd64 image with 1 GB and the
start page open: ~460 MB in use, ~500 MB available, zram untouched — 2 GB is
the comfortable setting. The 32-bit ISO uses the non-PAE `686` kernel, so
CPUs without PAE work; Debian 12 itself still needs an i686-class CPU (no
486/586).

---

## Using it

| Action | Key |
|---|---|
| Focus URL bar | `Ctrl+L` or `F6` |
| Go to URL | type, then `Enter` |
| Back / forward | `Alt+←` / `Alt+→` |
| Reload | `Ctrl+R` or `F5` |
| Zoom | `Ctrl++` / `Ctrl+-` / `Ctrl+0` |
| Terminal | `F1` or `Ctrl+Alt+T` |
| Leave terminal | `exit`, or `Ctrl+B` then `d` (tmux detach) |
| Restart browser | `Ctrl+Shift+Q` (X restarts it automatically) |
| Text console | `Ctrl+Alt+F2` (already logged in as `user`) |

In the terminal:

```sh
wifi        # sudo nmtui — join a Wi-Fi network
off         # power off
restart     # reboot
```

The live user is `user`. live-config autologins it on tty1–tty6; its password
is `live` (useful for `su`) and `sudo` needs no password. tty1 starts the
browser, tty2–tty6 give you a plain text shell.

The session is launched by live-config's tty1 helper; `.xinitrc` re-execs
itself under `dbus-run-session` so WebKit's sandbox and audio have a session
bus. If you close the browser, X exits and the helper starts it again.

The start page is `file:///usr/share/slate/home.html`.

---

## Project layout

```
slate-os/
├── build.sh                     # live-build wrapper, takes amd64|i386
├── Makefile                     # make check / make amd64 / make i386
├── packages/
│   ├── base.list                # everything the image needs
│   ├── firmware.list            # Wi-Fi + GPU firmware
│   └── amd64.list               # CPU microcode
├── overlay/                     # copied verbatim into the root filesystem
│   ├── etc/skel/                # .bashrc, .bash_profile, .xinitrc
│   ├── etc/tmux.conf
│   ├── usr/local/bin/slate-shell         # the browser (Python/GTK/WebKit)
│   ├── usr/local/bin/slate-terminal      # tmux session
│   ├── usr/local/bin/slate-wifi
│   ├── usr/local/bin/slate-off
│   ├── usr/local/bin/slate-reboot
│   ├── usr/local/lib/slate/uri.py        # URL normalisation
│   └── usr/share/slate/home.html         # start page
├── hooks/0100-slate.hook.chroot # hostname, X, sudo, zram, permissions
├── scripts/
│   ├── run-qemu.sh
│   └── docker-build.sh
├── tests/test_uri.py
├── tools/lint.py
└── .github/workflows/build.yml
```

`build.sh` runs `lb config` fresh every time, copies in the package lists,
overlay and hook, then runs `lb build`. Build trees live in `build/` and are
disposable.

---

## Known limits (honest ones)

- **No ARM**, as requested. Only `amd64` and `i386`.
- **No persistence and no installer.** This is a live image; changes vanish on
  reboot. Adding persistence means an extra partition and the `persistence`
  boot parameter.
- **i386 is BIOS-only.** 32-bit UEFI is vanishingly rare and not worth the
  extra bootloader; the 64-bit ISO does UEFI + BIOS.
- **WebKit needs RAM.** 1 GB is the practical floor, 2 GB is comfortable.
  zram helps but does not work miracles. A truly ancient 256 MB machine would
  need a different engine (NetSurf/Dillo) and would lose modern TLS/JS.
- **Sites that ignore DOM click handling.** A tiny number of pages navigate
  from `pointerdown` or synthetic events. The policy layer catches real link
  navigations, but a page that calls `location = ...` from an unrelated handler
  can still move. That is a page bug, not a browser feature.
- **No media codecs beyond Debian’s free set.** H.264 is provided by
  `gstreamer1.0-libav`; DRM-protected video (Netflix, Spotify) will not work.
- **No download shelf.** WebKit may save downloads to `~/Downloads`, but Slate
  has no UI for them; use the terminal to look.
- **Secure Boot must be disabled.** The ISO is built with
  `--uefi-secure-boot disable`; it boots UEFI with Secure Boot off.
- **WebKit’s sandbox is left enabled.** It needs unprivileged user namespaces;
  the image enables them and ships `bubblewrap` and `xdg-dbus-proxy`.

---

## Renaming / tweaking

“Slate” appears in `build.sh`, `hooks/0100-slate.hook.chroot`, the overlay
paths, and the start page. Change those strings and the ISO labels; nothing
else depends on the name.

To make the browser less locked-down, remove the DOM guard in
`overlay/usr/local/bin/slate-shell` (`_install_click_guard`) and the
`LINK_CLICKED` branch in `on_decide_policy`.

To preinstall extra packages, append them to `packages/base.list` and rebuild.

---

MIT licensed. Copyright (c) 2026 DeepSeekV4.1 and brojang-studios.

Debian is a registered trademark of Software in the Public Interest, Inc.
Slate is an independent project, not affiliated with Debian.
