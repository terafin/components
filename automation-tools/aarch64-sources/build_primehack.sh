#!/bin/bash
# Build PrimeHack for Linux aarch64 from RetroDECK's own Flatpak manifest
# (RetroDECK/io.github.shiiion.primehack @ PRIMEHACK_TAG, the repo whose
# x86_64 RetroDECK-primehack-Artifact.tar.gz the recipe consumes), unchanged
# apart from --arch=aarch64, and package the flatpak-builder build dir exactly
# like that repo's build_artifacts.yml does:
#   tar -czf RetroDECK-primehack-Artifact.tar.gz -C primehack-build-dir .
# so the archive root holds files/bin/primehack and files/share/primehack.
#
# Must run on an aarch64 host with flatpak-builder (for example inside
# ghcr.io/flathub-infra/flatpak-github-actions:kde-6.7).
#
# Output: <output_dir>/primehack-<PRIMEHACK_TAG>-linux-aarch64.tar.gz
#
# Usage: build_primehack.sh <output_dir>
set -euo pipefail

PRIMEHACK_TAG="${PRIMEHACK_TAG:-master-230724.27}"

out_dir="$(mkdir -p "$1" && cd "$1" && pwd)"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

git clone --quiet --depth 1 --branch "$PRIMEHACK_TAG" \
  https://github.com/RetroDECK/io.github.shiiion.primehack.git "$work/manifest"
git -C "$work/manifest" submodule update --quiet --init --recursive

git config --global protocol.file.allow always
flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak-builder --user --arch=aarch64 --disable-rofiles-fuse --force-clean \
  --install-deps-from=flathub \
  --state-dir="$work/state" "$work/build" "$work/manifest/io.github.shiiion.primehack.yml"

"$script_dir/is_aarch64_elf.sh" "$work/build/files/bin/primehack"
[[ -d "$work/build/files/share/primehack" ]]

tar -czf "$out_dir/primehack-$PRIMEHACK_TAG-linux-aarch64.tar.gz" -C "$work/build" .
echo "$out_dir/primehack-$PRIMEHACK_TAG-linux-aarch64.tar.gz"
