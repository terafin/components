#!/bin/bash
# Build Floating IPS (Flips) for Linux aarch64 and package it with the same
# layout as flips/tmp_assets/flips-linux.zip: flips, COPYING, COPYING.gpl3 at
# the archive root.
#
# Native on an aarch64 host needs: build-essential pkg-config libgtk-3-dev.
# To cross-compile, export CXX and PKG_CONFIG for the target (for example
# CXX=aarch64-linux-gnu-g++ PKG_CONFIG=aarch64-linux-gnu-pkg-config).
#
# Output: <output_dir>/flips-<FLIPS_VERSION>-linux-aarch64.zip
#
# Usage: build_flips.sh <output_dir>
set -euo pipefail

FLIPS_VERSION="${FLIPS_VERSION:-198}"
FLIPS_COMMIT="${FLIPS_COMMIT:-359d414cff73b3e0400871d3c288a59b36564834}"

out_dir="$(mkdir -p "$1" && cd "$1" && pwd)"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

git clone --quiet https://github.com/Alcaro/Flips.git "$work/src"
git -C "$work/src" checkout --quiet "$FLIPS_COMMIT"
# The Makefile stamps the version from `git rev-list --count master`
git -C "$work/src" branch --quiet --force master "$FLIPS_COMMIT"

export CXX="${CXX:-g++}"
export PKG_CONFIG="${PKG_CONFIG:-pkg-config}"
(cd "$work/src" && mkdir -p obj && ./make-linux.sh --profile=no)

"$script_dir/is_aarch64_elf.sh" "$work/src/flips"

stage="$work/stage"
mkdir -p "$stage"
cp "$work/src/flips" "$work/src/COPYING" "$work/src/COPYING.gpl3" "$stage/"
rm -f "$out_dir/flips-$FLIPS_VERSION-linux-aarch64.zip"
(cd "$stage" && zip -q "$out_dir/flips-$FLIPS_VERSION-linux-aarch64.zip" flips COPYING COPYING.gpl3)
echo "$out_dir/flips-$FLIPS_VERSION-linux-aarch64.zip"
