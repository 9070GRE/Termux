#!/data/data/com.termux/files/usr/bin/bash
# setup-ubuntu.sh - install Ubuntu 24.04 LTS (ARM64) in Termux with proot-distro.
#
# What it does
#   1. Updates Termux packages (pkg update / pkg upgrade)
#   2. Installs proot-distro
#   3. Installs the Ubuntu 24.04 container as "ubuntu" (skipped if it exists)
#   4. Prints the login command and the first steps inside Ubuntu
#
# Safety
#   - Never asks for or uses root (su/sudo). proot runs fully in user space.
#   - Never deletes, resets or overwrites an existing container.
#   - Safe to run again at any time.
#
# Usage (inside Termux, from the repository root):
#   bash scripts/setup-ubuntu.sh
#
set -euo pipefail

UBUNTU_IMAGE="ubuntu:24.04"   # Pinned: the version verified on a Galaxy A15.
CONTAINER="ubuntu"            # proot-distro names the container after the image.

log()  { printf '\033[1;32m[+]\033[0m %s\n' "$*"; }
warn() { printf '\033[1;33m[!]\033[0m %s\n' "$*"; }
die()  { printf '\033[1;31m[x]\033[0m %s\n' "$*" >&2; exit 1; }

# --- 1. Sanity checks -------------------------------------------------------
if [ -z "${PREFIX:-}" ] || [ ! -d "${PREFIX}/bin" ] || ! command -v pkg >/dev/null 2>&1; then
  die "This script must be run inside Termux on Android (the 'pkg' command was not found)."
fi

if [ "$(id -u)" -eq 0 ]; then
  die "Do not run this script as root. Termux and proot need no root - run it as the normal Termux user."
fi

case "$(uname -m)" in
  aarch64|arm64)
    ;;
  *)
    warn "Detected architecture '$(uname -m)'. This guide is tested on arm64 (aarch64) phones; other architectures may work but are untested."
    ;;
esac

# --- 2. Update Termux and install proot-distro ------------------------------
log "Updating Termux packages (this can take a few minutes)..."
pkg update -y
pkg upgrade -y

log "Installing proot-distro..."
pkg install -y proot-distro

if ! command -v proot-distro >/dev/null 2>&1; then
  die "proot-distro was not found after installation. Try: pkg install -y proot-distro"
fi

PD_VERSION="$(proot-distro --version 2>/dev/null | head -n 1 || true)"
log "proot-distro ready${PD_VERSION:+: ${PD_VERSION}}"

# --- 3. Install Ubuntu 24.04 (idempotent) -----------------------------------
if proot-distro list -q 2>/dev/null | grep -qx "${CONTAINER}"; then
  log "Container '${CONTAINER}' already exists - leaving it untouched."
else
  log "Installing ${UBUNTU_IMAGE} (pulls the official Ubuntu image from Docker Hub)..."
  if ! proot-distro install "${UBUNTU_IMAGE}"; then
    # If the name already exists, install fails on purpose; keep the existing data.
    if proot-distro list -q 2>/dev/null | grep -qx "${CONTAINER}"; then
      log "Container '${CONTAINER}' is already installed - leaving it untouched."
    else
      die "proot-distro install failed. Fix the error above and run the script again."
    fi
  fi
fi

# --- 4. Next steps ----------------------------------------------------------
cat <<EOF

$(log "Done. Ubuntu 24.04 LTS is installed as the container '${CONTAINER}'.")

Enter Ubuntu:
    proot-distro login ${CONTAINER}

First steps inside Ubuntu:
    apt update && apt upgrade -y
    apt install -y neofetch sudo nano curl git
    neofetch

Leave Ubuntu:
    exit

Re-running this script is safe: it never deletes or resets your container.
EOF
