#!/bin/bash
# Build OpenBOR for Linux aarch64 and package it with the same layout the
# x86_64 recipe pulls out of the upstream AppImage (extraction_type appimage),
# at the archive root:
#   usr/bin/OpenBOR
#   usr/lib/libSDL2_gfx-1.0.so.0*   (recipe "libs" entry)
#   usr/lib/libvpx.so.*             (recipe "libs" entry; soname varies by distro)
#
# Upstream's generic BUILD_LINUX target hardcodes -m32/-m64 and x86 MMX code;
# BUILD_LINUX_LE_arm is its architecture-neutral Linux target, so it is used
# here with OpenGL enabled to match the x86_64 build.
#
# Native on an aarch64 host needs: build-essential git pkg-config
#   libsdl2-dev libsdl2-gfx-dev libvorbis-dev libpng-dev libvpx-dev zlib1g-dev
# To cross-compile, export CROSS_PREFIX (for example aarch64-linux-gnu-),
# PKG_CONFIG for the target and LIB_DIR (target multiarch lib dir).
#
# Output: <output_dir>/openbor-<OPENBOR_TAG>-linux-aarch64.tar.gz
#
# Usage: build_openbor.sh <output_dir>
set -euo pipefail

OPENBOR_TAG="${OPENBOR_TAG:-v7533}"
CROSS_PREFIX="${CROSS_PREFIX:-}"
PKG_CONFIG="${PKG_CONFIG:-pkg-config}"
LIB_DIR="${LIB_DIR:-/usr/lib/$(${CROSS_PREFIX}gcc -dumpmachine)}"

out_dir="$(mkdir -p "$1" && cd "$1" && pwd)"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

# Full history: version.sh stamps the build number from `git rev-list --count`.
git clone --quiet --branch "$OPENBOR_TAG" https://github.com/DCurrent/openbor.git "$work/src"

cd "$work/src/engine"
bash version.sh
# v7533 predates GCC 13; its new -Wenum-int-mismatch/-Waddress/deprecated
# mallinfo warnings would fail the build under the Makefile's -Werror.
# Keep the warnings, drop the promotion to errors.
sed -i 's/ -Werror / /' Makefile

# The Makefile shells out to plain `pkg-config sdl2`
mkdir -p "$work/bin"
ln -s "$(command -v "$PKG_CONFIG")" "$work/bin/pkg-config"
export PATH="$work/bin:$PATH"

make -j"$(nproc)" \
  BUILD_LINUX_LE_arm=1 \
  BUILD_OPENGL=1 BUILD_LOADGL=1 \
  CC="${CROSS_PREFIX}gcc" \
  LNXDEV="$(dirname "$(command -v "${CROSS_PREFIX}strip")")" \
  PREFIX="$CROSS_PREFIX" \
  SDKPATH=""

"$script_dir/is_aarch64_elf.sh" OpenBOR

stage="$work/stage"
mkdir -p "$stage/usr/bin" "$stage/usr/lib"
install -m755 OpenBOR "$stage/usr/bin/OpenBOR"
cp -a "$LIB_DIR"/libSDL2_gfx-1.0.so.0* "$stage/usr/lib/"
vpx_soname="$(${CROSS_PREFIX}readelf -d OpenBOR | sed -n 's/.*NEEDED.*\[\(libvpx\.so\.[0-9]*\)\].*/\1/p')"
cp -a "$LIB_DIR/$vpx_soname"* "$stage/usr/lib/"
echo "Bundled $vpx_soname" >&2

tar -czf "$out_dir/openbor-$OPENBOR_TAG-linux-aarch64.tar.gz" -C "$stage" usr
echo "$out_dir/openbor-$OPENBOR_TAG-linux-aarch64.tar.gz"
