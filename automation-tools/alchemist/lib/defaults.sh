#!/bin/bash

export FLATPAK_USER_ROOT="$HOME/.local/share/flatpak"
export FLATPAK_SYSTEM_ROOT="/var/lib/flatpak"
export FLATPAK_DEFAULT_INSTALL_MODE="user"
export FLATHUB_REPO="https://flathub.org/repo/flathub.flatpakrepo"
export DEFAULT_WORKDIR="$(mktemp -d)"
export DESIRED_VERSIONS="$SCRIPT_DIR/desired_versions.sh"

# Target architecture for the artifact being built (x86_64 | aarch64).
# Defaults to the host architecture; set RD_ARCH to cross-build (e.g. RD_ARCH=aarch64).
RD_ARCH="${RD_ARCH:-$(uname -m)}"
case "$RD_ARCH" in
  amd64) RD_ARCH="x86_64" ;;
  arm64) RD_ARCH="aarch64" ;;
esac
export RD_ARCH
export RD_SUPPORTED_ARCHES="x86_64 aarch64"
