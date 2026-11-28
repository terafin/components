#!/bin/bash
# Build GZDoom g4.14.2 for Linux aarch64 from the last Flathub manifest before
# the app was end-of-lifed (flathub/org.zdoom.GZDoom @ 796fdf8, the build the
# x86_64 rd_assets/gzdoom_release was taken from), and package /app with the
# layout gzdoom/component_recipe.json expects under rd_assets/gzdoom_release:
#   bin/gzdoom  bin/gzdoom.sh  share/games/doom/  shared-libs/  doc/
# (the x86_64 asset's lib/ only holds static libs and cmake/pkgconfig files,
# which Flathub's cleanup removes and nothing loads at runtime).
#
# Must run on an aarch64 host with flatpak-builder (for example inside
# ghcr.io/flathub-infra/flatpak-github-actions:freedesktop-25.08).
#
# Output: <output_dir>/gzdoom-<GZDOOM_VERSION>-linux-aarch64.tar.gz
#
# Usage: build_gzdoom.sh <output_dir>
set -euo pipefail

GZDOOM_VERSION="${GZDOOM_VERSION:-4.14.2}"
FLATHUB_COMMIT="${FLATHUB_COMMIT:-796fdf8a923e5901b386babae44b18d5b245a376}"

out_dir="$(mkdir -p "$1" && cd "$1" && pwd)"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

git clone --quiet https://github.com/flathub/org.zdoom.GZDoom.git "$work/manifest"
git -C "$work/manifest" checkout --quiet "$FLATHUB_COMMIT"
git -C "$work/manifest" submodule update --quiet --init --recursive

flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak-builder --user --arch=aarch64 --disable-rofiles-fuse --force-clean \
  --install-deps-from=flathub \
  --state-dir="$work/state" "$work/build" "$work/manifest/org.zdoom.GZDoom.yaml"

app="$work/build/files"
"$script_dir/is_aarch64_elf.sh" "$app/bin/gzdoom"

stage="$work/stage"
mkdir -p "$stage/bin" "$stage/share" "$stage/shared-libs" "$stage/doc"
cp -a "$app/bin/." "$stage/bin/"
# RetroDECK's wrapper replaces the Flathub one-liner (same as the x86_64 asset)
install -m755 "$script_dir/../../gzdoom/rd_assets/gzdoom.sh" "$stage/bin/gzdoom.sh"
cp -a "$app/share/games" "$stage/share/"
# Shared objects built by the manifest (zmusic, fluidsynth, libinstpatch,
# libsndfile, libgme), which the Flatpak runtime does not ship
find "$app/lib" -maxdepth 2 -name '*.so*' \( -type f -o -type l \) -exec cp -a {} "$stage/shared-libs/" \;
ls "$stage/shared-libs"/libzmusic.so.1 >/dev/null
for d in gzdoom fluidsynth game-music-emu libinstpatch libsndfile; do
  [[ -d "$app/share/doc/$d" ]] && cp -a "$app/share/doc/$d" "$stage/doc/"
done
[[ -d "$stage/doc/gzdoom" ]] || { mkdir -p "$stage/doc/gzdoom"; curl -fsSL -o "$stage/doc/gzdoom/LICENSE" "https://raw.githubusercontent.com/ZDoom/gzdoom/g$GZDOOM_VERSION/LICENSE"; }

tar -czf "$out_dir/gzdoom-$GZDOOM_VERSION-linux-aarch64.tar.gz" -C "$stage" .
echo "$out_dir/gzdoom-$GZDOOM_VERSION-linux-aarch64.tar.gz"
