English | [中文](README.zh-CN.md) | [日本語](README.ja.md) | [한국어](README.ko.md)

# Termux Linux Guide — Run Linux on Android Without Root

[![Tested on Samsung Galaxy A15](https://img.shields.io/badge/tested%20on-Galaxy%20A15%20(SM--A155N)-3DDC84?logo=android&logoColor=white)](#tested-environment)
[![No Root](https://img.shields.io/badge/root-not%20required-brightgreen)](#tested-environment)
[![Ubuntu 24.04 LTS](https://img.shields.io/badge/Ubuntu-24.04%20LTS-E95420?logo=ubuntu&logoColor=white)](#step-3--install-and-launch-ubuntu-2404)
[![License: MIT](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

A complete, beginner-friendly, **copy-paste-ready** guide to installing a real Linux userland on an Android phone with **Termux + proot-distro** — no root, no custom ROM, no PC required.

Every command here was actually run on a **Samsung Galaxy A15** running **Android 17 (One UI 9)**. The main path installs **Ubuntu 24.04 LTS (ARM64)**, and the guide also covers Debian, Arch Linux ARM and Kali NetHunter (rootless).

> Tested: December 2026 · Termux 0.118.x · proot-distro 5.x · Ubuntu 24.04 LTS (arm64)

---

## Table of Contents

- [Tested environment](#tested-environment)
- [How it works](#how-it-works)
- [Step 1 — Install Termux properly](#step-1--install-termux-properly)
- [Step 2 — Update Termux & install proot-distro](#step-2--update-termux--install-proot-distro)
- [Step 3 — Install and launch Ubuntu 24.04](#step-3--install-and-launch-ubuntu-2404)
- [Step 4 — Optional: Desktop GUI (Termux:X11 + XFCE4)](#step-4--optional-desktop-gui-termuxx11--xfce4)
- [Step 5 — Other popular distros](#step-5--other-popular-distros)
- [Step 6 — Common fixes & tips (Android 12–17)](#step-6--common-fixes--tips-android-1217)
- [Helper script](#helper-script)
- [License](#license)

---

## Tested environment

| Item | Details |
|---|---|
| Device | Samsung Galaxy A15 (SM-A155N) |
| SoC | MediaTek Helio G99 (2× Cortex-A76 + 6× Cortex-A55) |
| RAM | 6 GB |
| Storage | 128 GB |
| Android | Android 17 · One UI 9 |
| Root | **No root** — stock firmware, bootloader untouched |
| Termux | 0.118.x from F-Droid / GitHub Releases (**not** the Play Store build) |
| Container | proot-distro 5.x · Ubuntu 24.04 LTS (Noble Numbat), arm64 |
| Inside Ubuntu | glibc 2.39, kernel string `6.17.0-PRoot-Distro`, `neofetch` works |

> [!IMPORTANT]
> **Late-2026 note:** proot-distro **5.x** (a Python rewrite released in May 2026) now pulls official **Docker/OCI images** instead of distributing its own rootfs files. That is why this guide pins **`ubuntu:24.04`** instead of a bare `ubuntu` — an untagged `ubuntu` pulls `latest`, which in December 2026 is a non-LTS development release (27.04) that the proot-distro maintainers warn may hit proot incompatibilities.

---

## How it works

```
Android (no root)
└── Termux app  ← terminal + Linux userland for Android (Proot, pkg, bash…)
    └── proot-distro  ← downloads a Linux image and enters it using proot
        └── Ubuntu 24.04 (arm64)  ← real apt, glibc, bash, compilers, XFCE…
              └── Termux:X11  ← optional X server that shows the Linux desktop in an app
```

- **proot** fakes a `chroot` and `root` (uid 0) using `ptrace`, entirely in user space. Nothing touches Android's `/system`, and it cannot break your phone.
- **proot-distro** manages the containers (install / login / list / backup / remove) and wraps the long `proot` command line for you. Its short alias is `pd`.
- Because this is proot and not a real VM, there is **no systemd**, no kernel modules and no real root — normal for any rootless setup.
- Everything stays inside Termux. Uninstalling Termux removes all of it.

---

## Step 1 — Install Termux properly

> [!WARNING]
> **Do NOT install Termux from Google Play.** The Play Store build is an experimental, deprecated fork with an old code base (roughly equivalent to v0.108): it misses years of bug and security fixes, has reduced permissions and missing features, and Play may try to "update" an F-Droid install and fail. The Termux team recommends **F-Droid** or **GitHub Releases** only.

Pick **one** source and install all Termux apps from that same source (APKs from different sources are signed with different keys and cannot be mixed):

- **F-Droid** (recommended for most users): <https://f-droid.org/en/packages/com.termux/> — download the APK, or add `https://f-droid.org/repo` in the F-Droid app and install `Termux`.
- **GitHub Releases** (fastest updates, smaller arm64-v8a APK): <https://github.com/termux/termux-app/releases> — pick `termux-app_v0.118.x+apt-android-7-github-debug_arm64-v8a.apk`. (The GitHub APKs are signed with a community test key, as the Termux team documents; F-Droid builds are signed and built by F-Droid.)

Already have an old Play Store Termux? Uninstall Termux **and** all Termux plugin apps first, then install from F-Droid or GitHub.

**Optional desktop companion (needed for Step 4):** install the **Termux:X11** app from its nightly release:
<https://github.com/termux/termux-x11/releases/tag/nightly> → download `termux-x11-default-release.apk` and install it. Use `default-release` with F-Droid/GitHub Termux builds.

Also useful on a phone:

- Swipe in from the left edge of the terminal (or menu **⋮ → Toggle extra keys**, or hardware **Volume Down + Q**) to show the extra key row: `ESC`, `CTRL`, `ALT`, arrows. You need it to press `Ctrl+C` and to use `nano`.
- A USB or Bluetooth keyboard makes life much easier, but it is not required.
- Optional add-ons from the same source: `Termux:API` (Android features), `Termux:Widget`.

Open Termux. On first start it sets up its bootstrap (takes a minute). You should see a prompt like `~ $`.

---

## Step 2 — Update Termux & install proot-distro

Copy and paste this into Termux:

```bash
pkg update -y && pkg upgrade -y && pkg install -y proot-distro
```

- If `pkg upgrade` asks about replacing config files (usually `Y/I/N/O/D/Z [default=N]`), just press **Enter** to accept the default for each one.
- `proot-distro` is the only package you need. Its dependencies (including `proot`, `python` and `python-pip`) are installed automatically.
- Downloads are slow? Run `termux-change-repo`, choose a nearby mirror, then run the command again.

Check that it worked:

```bash
proot-distro --version
```

You should see a version in the **5.x** series.

---

## Step 3 — Install and launch Ubuntu 24.04

### 3.1 Install and log in

```bash
proot-distro install ubuntu:24.04
proot-distro login ubuntu
```

- `ubuntu:24.04` is the official Docker Hub image, pinned to the LTS release verified in this guide. The container is named **`ubuntu`** (the name comes from the image name without the tag).
- Installation downloads only the base image layers (a few dozen MB, not a 4 GB ISO). It takes a few minutes on Wi-Fi.
- The first time you log in you become **`root@localhost:~#`** *inside the container*. That is proot's fake root: you can run `apt` freely, but it has no power over Android itself.
- To return to Termux at any time, type `exit` (or press `Ctrl+D`). Come back later with `proot-distro login ubuntu`.

### 3.2 First setup inside Ubuntu

```bash
apt update && apt upgrade -y
apt install -y neofetch sudo nano curl git
neofetch
```

> `neofetch` was last updated in 2021 (upstream is archived). It still works on Ubuntu 24.04. If a future Ubuntu release drops it, use `fastfetch` instead: `apt install -y fastfetch && fastfetch`.

**About the `debconf: unable to initialize frontend: Dialog` line:** this is normal, not an error. The minimal Docker image has no `dialog` program, so `tzdata` falls back to the plain `Readline` prompt. Later you can silence it with `apt install -y dialog`.

### 3.3 The `tzdata` timezone prompt (what you will see)

During the first `apt upgrade` (or when `tzdata` is configured) Ubuntu asks for your timezone with three prompts. Real screenshots from the Galaxy A15:

<p align="center">
  <img src="assets/tzdata-region.jpg" width="30%" alt="tzdata: Geographic area prompt listing 1 Africa … 5 Asia … 12 Legacy">
  <img src="assets/tzdata-city-list.jpg" width="30%" alt="tzdata: list of Asian cities 1–57 with a [More] paging prompt">
  <img src="assets/tzdata-seoul.jpg" width="30%" alt="tzdata: last page of cities, [More] prompt, and the final Time zone prompt">
</p>

1. **`Geographic area:`** — type `5` and press Enter (Asia). (Use `8` for Europe, `2` for America, `1` for Africa, `7` for Australia.)
2. **`[More]`** — the city list is simply **paged**. Press **Enter** at every `[More]` until the list finishes. Typing a number at `[More]` only advances the pager — it does not pick anything (in the third screenshot, `68` typed at `[More]` was ignored). Pressing `q` skips the rest of the paging.
3. **`Time zone:`** — now type the number of your city and press Enter.

City numbers for Asia (area `5`):

| City | Number | City | Number |
|---|---|---|---|
| Seoul | `68` | Shanghai | `69` |
| Tokyo | `78` | Taipei | `72` |
| Singapore | `70` | Hong Kong | `31` |
| Bangkok | `12` | Jakarta | `35` |
| Manila | `52` | Kuala Lumpur | `46` |
| Kolkata | `44` | Dhaka | `22` |
| Dubai | `24` | Karachi | `40` |

Afterwards, confirm it took effect:

```bash
date
cat /etc/timezone
```

Want to skip the prompt entirely? Set the timezone non-interactively:

```bash
ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime
echo "Asia/Seoul" > /etc/timezone
# or re-apply after the fact:
dpkg-reconfigure -f noninteractive tzdata
```

Change `Asia/Seoul` to your own zone, e.g. `Asia/Shanghai`, `Asia/Tokyo`, `Asia/Singapore`, `Europe/Berlin`, `America/New_York`.

### 3.4 Result on the Galaxy A15

`neofetch` inside Ubuntu 24.04 (ARM64) — look at the Ubuntu logo and the root prompt; this is a full Ubuntu userland running on an unrooted phone:

<p align="center">
  <img src="assets/ubuntu-neofetch.jpg" width="42%" alt="neofetch running inside Ubuntu 24.04 ARM64 in Termux on a Galaxy A15">
</p>

Useful commands inside the container:

```bash
lsb_release -a          # Ubuntu 24.04 LTS
uname -m                # aarch64
exit                    # back to Termux
```

---

## Step 4 — Optional: Desktop GUI (Termux:X11 + XFCE4)

You can show a real Linux desktop in a window on your phone. **XFCE4 is the recommended choice** on 6 GB RAM devices like the Galaxy A15: it is far lighter than GNOME or KDE Plasma, boots in seconds, and needs no GPU acceleration (expect software rendering).

**On the Galaxy A15, XFCE4 works well for terminals, editors, file manager and light apps. Don't expect a fast desktop browser — see the tip at the end.**

### 4.1 Install the X server in Termux

Exit Ubuntu first (`exit`), or open a new Termux session. Then:

```bash
pkg install -y x11-repo
pkg update -y
pkg install -y termux-x11-nightly
```

Make sure the **Termux:X11** app from Step 1 is installed.

### 4.2 Install XFCE4 inside Ubuntu

```bash
proot-distro login ubuntu
apt install -y xfce4 xfce4-terminal dbus-x11
exit
```

This pulls in around 300–500 MB of packages. Press **Enter** on any config-file prompts.

### 4.3 Start the desktop

In **Termux** (not inside Ubuntu):

```bash
export XDG_RUNTIME_DIR=${TMPDIR}
termux-x11 :0 -ac &
sleep 2
```

1. Open the **Termux:X11** app (tap its notification, or the app icon).
2. Return to Termux and start the desktop inside Ubuntu with a shared `/tmp`:

```bash
proot-distro login ubuntu --shared-tmp -- env DISPLAY=:0 startxfce4
```

- `--shared-tmp` binds Termux's temp directory to `/tmp` in Ubuntu, so the X server socket and temporary files are shared.
- When Termux:X11 has no "extra keys" visible, use the app's own controls for Ctrl/Esc.
- To stop: close Termux:X11, then press `Ctrl+C` in Termux (or `exit` inside XFCE).

**Launcher script (optional).** Put the whole thing behind one command:

```bash
cat > ~/start-xfce.sh <<'EOF'
#!/data/data/com.termux/files/usr/bin/bash
export XDG_RUNTIME_DIR=${TMPDIR}
termux-x11 :0 -ac >/dev/null 2>&1 &
sleep 2
am start -n com.termux.x11/com.termux.x11.MainActivity >/dev/null 2>&1
exec proot-distro login ubuntu --shared-tmp -- env DISPLAY=:0 startxfce4
EOF
chmod +x ~/start-xfce.sh
~/start-xfce.sh
```

### Tips for the desktop

- **Sound (optional):** `pkg install -y pulseaudio` in Termux and `apt install -y pulseaudio` inside Ubuntu; start `pulseaudio --start` in Termux before launching and use `export PULSE_SERVER=127.0.0.1` inside Ubuntu. Skip it if you don't need audio.
- **Browsers:** Ubuntu's `firefox` and `chromium` packages are Snap wrappers and Snap does **not** work in proot (no systemd). Install `firefox-esr` from Mozilla's APT repository inside Ubuntu, or just use your Android browser. Lightweight alternatives that work well: `xfce4-terminal`, `mousepad`, `thunar`, `geany`.
- **Performance:** keep only one container running, close unused apps, and avoid GNOME/KDE on 6 GB RAM.

---

## Step 5 — Other popular distros

All of these are installed the same way with proot-distro 5.x: it downloads an image from Docker Hub and gives you a container. You can keep several side by side.

### 5.1 Debian 13 “Trixie” (arm64)

```bash
proot-distro install debian:13
proot-distro login debian
```

Inside:

```bash
apt update && apt upgrade -y
apt install -y neofetch sudo nano curl git
```

- `debian:13` is the current stable release (Debian 13 “Trixie”); use `debian:12` for “Bookworm” or `debian:13-slim` for a smaller base image.
- Debian images are minimized: run `unminimize` inside if you want man pages and docs.

### 5.2 Arch Linux ARM

The official `archlinux` Docker image is **x86_64 only**, which would run through slow QEMU emulation on a phone. Install a community **ARM64** image instead:

```bash
proot-distro search archlinuxarm            # browse available ARM64 images on Docker Hub
proot-distro install menci/archlinuxarm     # actively updated multi-arch (arm64 + amd64) community image
proot-distro login archlinuxarm
```

Inside:

```bash
pacman -Syu --noconfirm
pacman -S --noconfirm nano curl git
```

- Community images are unofficial: you are trusting their maintainer. Check the image's Docker Hub page before installing.
- `proot-distro install danhunsaker/archlinuxarm` is another community ARM image (the one shown in the proot-distro documentation examples).
- On Arch, proot-related quirks can appear after updates; if pacman complains about running as root, you are `root` inside the container by design.

### 5.3 Kali NetHunter (rootless)

Kali publishes a dedicated rootless installer for under-rooted Android phones — it is a **proot** environment under Termux (`kali-arm64`), not proot-distro. Follow the official documentation: <https://www.kali.org/docs/nethunter/nethunter-rootless/>

```bash
termux-setup-storage                                  # allow access to phone storage
pkg install -y wget
wget -O install-nethunter-termux https://offs.ec/2MceZWr
chmod +x install-nethunter-termux
./install-nethunter-termux
```

- The installer asks which image you want (`full`, `minimal`, `nano`). The **full** image needs several GB (~8 GB+); on a 128 GB phone, `minimal` or `nano` is a sensible choice.
- If the script stops while downloading its checksum file ("Getting SHA") or right after the image download, the Kali download server's layout has changed — check the Kali docs for the current installer. (This happened with the 2026.1/2026.2 image layout changes.)
- Everyday use:

```bash
nethunter                # or: nh                 → Kali command-line shell
nethunter kex passwd     # set the KeX (desktop) password once
nethunter kex &          # start the Kali desktop → open the NetHunter KeX app
nethunter kex stop       # stop it
```

**Customising the proot launch script.** The installer creates the launcher `$PREFIX/bin/nethunter` (a bash script that ends in one big `proot …` command). Edit it with `nano $PREFIX/bin/nethunter` to see or change the bind mounts:

<p align="center">
  <img src="assets/nethunter-proot-script.jpg" width="46%" alt="Editing the nethunter launcher script in nano, showing the proot command line with -r kali-arm64 and bind mounts for /dev, /proc, $TMPDIR:/tmp, /sdcard and /dev/shm">
</p>

```bash
cmdline="proot \
        --link2symlink \
        -0 \
        -r kali-arm64 \
        -b /dev \
        -b /proc \
        -b $TMPDIR:/tmp \
        -b /sdcard \
        -b kali-arm64$home:/dev/shm \
        -w $home \
        /usr/bin/env -i \
        HOME=$home \
        PATH=/usr/local/sbin:/usr/local/bin:... \
        TERM=$TERM \
        LANG=C.UTF-8 \
        $start"
```

What the key options do:

| Option | Purpose |
|---|---|
| `--link2symlink` | Emulates hard links on Android storage (needed by many packages). |
| `-0` | Pretend to be uid 0 (fake root) inside Kali. |
| `-r kali-arm64` | Use the `kali-arm64` directory as the root filesystem. |
| `-b /dev`, `-b /proc` | Expose Android's `/dev` and `/proc`. |
| `-b $TMPDIR:/tmp` | Bind Termux's writable temp directory onto `/tmp` inside Kali — added in the screenshot; useful for tools that expect a real `/tmp`. |
| `-b /sdcard` | Make phone storage (`/sdcard`, after `termux-setup-storage`) available inside Kali. |
| `-b kali-arm64$home:/dev/shm` | Map Kali's home directory onto `/dev/shm` so tools that need shared memory (e.g. databases, some frameworks) have a writable location. |

- After editing with `nano`: save with `Ctrl+O` → Enter, exit with `Ctrl+X`. Then run `nethunter` (or `nh`).
- **Backup the Kali rootfs** (stop all NetHunter sessions first):

```bash
tar -cJf kali-arm64.tar.xz kali-arm64 && mv kali-arm64.tar.xz storage/downloads
```

> [!CAUTION]
> Kali NetHunter is for **authorized security testing and learning only**. Only test networks and devices you own or have explicit written permission to test.

---

## Step 6 — Common fixes & tips (Android 12–17)

### 6.1 `[Process completed (signal 9)]` — the phantom process killer

Android 12+ silently limits how many child processes an app may run (**32 system-wide**). Build something big (`apt upgrade`, `proot-distro install`, an XFCE session) and Android kills Termux's child processes with `SIGKILL` — Termux shows `[Process completed (signal 9) - press Enter]`.

**Android 14–17 (including One UI 9):**

1. Enable Developer options: **Settings → About phone → Software information → tap “Build number” 7 times**.
2. **Settings → Developer options → “Disable child process restrictions”** → ON.
3. Reboot.

**If the toggle doesn't stick (reported on some Android 17 devices) or you are on Android 12/12L/13 (no toggle):** use ADB from a PC, or on-device ADB apps (e.g. LADB or Shizuku-based tools) over **Wireless debugging**:

```bash
adb shell settings put global settings_enable_monitor_phantom_procs false
adb shell settings get global settings_enable_monitor_phantom_procs   # → 0
```

- Turning Developer options off re-enables the limit on Android 14+; some system updates may also reset it.
- This disables the limit for **all apps** on the phone, which slightly increases background battery use — that is the trade-off.
- Termux also has a notification action to stop the phantom killer only for Termux on some builds; the toggle/ADB route above is the reliable one.

### 6.2 Battery optimisation & background killing

- **Settings → Apps → Termux → Battery → Unrestricted.**
- Samsung also has **Battery → Background usage limits**: make sure Termux is **not** in “Sleeping apps” or “Deep sleeping apps”.
- Before a long install or an XFCE session, run this in Termux: `termux-wake-lock` (acquire a wake lock so the CPU keeps running). Undo with `termux-wake-unlock`.
- Keep Termux in the recent-apps list; don't swipe it away while a job is running.

### 6.3 Accessing phone storage

```bash
termux-setup-storage
```

Grant the Android permission prompt. Then in Termux:

- `~/storage/shared` → internal storage (`/sdcard`)
- `~/storage/downloads` → Download folder

Inside a proot-distro container, `/sdcard` and `/storage/emulated/0` are mounted **by default** (v5). To add another folder, bind it at login:

```bash
proot-distro login ubuntu --bind /sdcard/Download:/mnt/phone
```

### 6.4 `apt` and proot error messages

| Message | Meaning / fix |
|---|---|
| `debconf: unable to initialize frontend: Dialog … falling back to frontend: Readline` | Normal in a minimal image (no `dialog` installed). Ignore it, or `apt install -y dialog`. |
| `E: Could not get lock /var/lib/dpkg/lock-frontend` | Another `apt` is running in another session. Close it, or list sessions with `proot-distro ps` and stop them with `proot-distro kill`. If nothing is running: `dpkg --configure -a`. |
| `sudo: The "no new privileges" flag is set, which prevents sudo from running as root` | You are a **non-root** user inside proot. The default login is root (no sudo needed); as a normal user, switch with `su -` instead. |
| `Temporary failure resolving 'archive.ubuntu.com'` | DNS hiccup. As root inside Ubuntu: `echo "nameserver 1.1.1.1" > /etc/resolv.conf` (or 8.8.8.8), then retry. |
| `tzdata` prompts keep appearing | Set it non-interactively: `ln -sf /usr/share/zoneinfo/Asia/Seoul /etc/localtime && echo Asia/Seoul > /etc/timezone`. |
| `No space left on device` | `apt clean` inside; `proot-distro clear-cache` in Termux frees the downloaded image cache; `proot-distro list --image` shows cache usage. |
| `command not found: man` | Docker images are minimized. Run `unminimize` inside the container. |

### 6.5 Performance tips for 6 GB RAM (Galaxy A15)

- Use **XFCE4**, not GNOME/KDE. Close the desktop when you only need a terminal.
- Install one distro at a time; `proot-distro list` shows what you have, `proot-distro remove <name>` deletes it.
- Prefer light apps: `xfce4-terminal`, `mousepad`, `thunar`, `htop`, `curl`, `python3`.
- `neofetch` is archived/unmaintained; `fastfetch` is the actively maintained equivalent.

### 6.6 Managing containers (proot-distro 5.x)

```bash
proot-distro list                         # installed containers (short: pd ls)
proot-distro login ubuntu                 # enter (short: pd login ubuntu)
proot-distro backup ubuntu --output ubuntu.tar.xz   # back up a container
proot-distro restore ubuntu.tar.xz        # restore it
proot-distro reset ubuntu                 # reinstall from scratch (DELETES data)
proot-distro remove ubuntu                # delete the container (DELETES data)
proot-distro ps                           # running sessions
proot-distro kill                         # stop background sessions
```

> `reset` and `remove` erase everything inside the container. Back up first if you care about the data.

---

## Helper script

`scripts/setup-ubuntu.sh` automates Steps 2–3 in a safe, re-runnable way: it updates Termux, installs `proot-distro`, installs the pinned `ubuntu:24.04` container if it doesn't exist yet, and prints the login command. It never uses root and never deletes or resets an existing container.

```bash
# in Termux, from the repository root (after Step 1)
bash scripts/setup-ubuntu.sh
```

---

## License

[MIT](LICENSE) © 2026 [@9070GRE](https://github.com/9070GRE)

Contributions are welcome — open an issue or a pull request if a command stops working or a translation can be improved. If this guide helped you, a ⭐ is appreciated.
