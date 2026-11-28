#!/bin/bash
# Build the Solarus engine and launcher v2.1.3 for Linux aarch64 with
# solarus/org.solarus_games.solarus.Launcher.yaml, then package /app with the
# layout solarus/component_recipe.json takes from the upstream x86_64 AppImage
# (archive root):
#   usr/bin/solarus-launcher
#   usr/lib/libsolarus.so.2.1.3 libluajit-5.1.so.2 libmodplug.so.1
#           libphysfs.so.3.0.2 libSDL2_image-2.0.so.0 libSDL2_ttf-2.0.so.0
# No usr/plugins: the launcher is built against org.kde.Platform 6.9, so the
# runtime's own Qt plugins are used instead of AppImage-bundled ones, and the
# x86_64-only rd_assets/libdeflate.so.0 (needed by the AppImage's bundled
# libtiff) is not needed either.
#
# Must run on an aarch64 host with flatpak-builder (for example inside
# ghcr.io/flathub-infra/flatpak-github-actions:kde-6.9).
#
# Output: <output_dir>/solarus-<SOLARUS_VERSION>-linux-aarch64.tar.gz
#
# Usage: build_solarus.sh <output_dir>
set -euo pipefail

SOLARUS_VERSION="${SOLARUS_VERSION:-v2.1.3}"

out_dir="$(mkdir -p "$1" && cd "$1" && pwd)"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

flatpak remote-add --user --if-not-exists flathub https://dl.flathub.org/repo/flathub.flatpakrepo
flatpak-builder --user --arch=aarch64 --disable-rofiles-fuse --force-clean \
  --install-deps-from=flathub \
  --state-dir="$work/state" "$work/build" "$script_dir/solarus/org.solarus_games.solarus.Launcher.yaml"

app="$work/build/files"
"$script_dir/is_aarch64_elf.sh" "$app/bin/solarus-launcher" "$app/lib/libsolarus.so.2.1.3"

stage="$work/stage"
mkdir -p "$stage/usr/bin" "$stage/usr/lib"
install -m755 "$app/bin/solarus-launcher" "$stage/usr/bin/"
find "$app/lib" -maxdepth 2 -name '*.so*' \( -type f -o -type l \) -exec cp -a {} "$stage/usr/lib/" \;

for lib in libsolarus.so.2.1.3 libluajit-5.1.so.2 libmodplug.so.1 libphysfs.so.3.0.2 \
           libSDL2_image-2.0.so.0 libSDL2_ttf-2.0.so.0; do
  [[ -e "$stage/usr/lib/$lib" ]] || { echo "missing $lib" >&2; ls -l "$stage/usr/lib" >&2; exit 1; }
done

tar -czf "$out_dir/solarus-$SOLARUS_VERSION-linux-aarch64.tar.gz" -C "$stage" usr
echo "$out_dir/solarus-$SOLARUS_VERSION-linux-aarch64.tar.gz"
