#!/bin/bash
# Build XRoar for Linux aarch64 from the RetroDECK/XRoar fork, the same way that
# fork's publish_release.yaml builds the x86_64 xroar.tar.gz:
#   ./configure --prefix=$PWD/out && make && make install
#   tar -czf xroar.tar.gz -C out .
# so the archive root holds bin/xroar and share/{info,man}.
#
# Native on an aarch64 host needs: build-essential libgtk-3-dev libpulse-dev libpng-dev.
# To cross-compile, export XROAR_HOST (for example aarch64-linux-gnu) plus
# PKG_CONFIG for the target.
#
# Output: <output_dir>/xroar-<XROAR_VERSION>-linux-aarch64.tar.gz
#
# Usage: build_xroar.sh <output_dir>
set -euo pipefail

XROAR_VERSION="${XROAR_VERSION:-1.12.1}"

out_dir="$(mkdir -p "$1" && cd "$1" && pwd)"
script_dir="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
work="$(mktemp -d)"
trap 'rm -rf "$work"' EXIT

git clone --quiet --depth 1 --branch "xroar-$XROAR_VERSION" https://github.com/RetroDECK/XRoar.git "$work/src"
# git checkout gives every file the same mtime, which makes the generated
# autotools files look stale and triggers aclocal/automake. Restore the
# order a release tarball has so the shipped configure is used as-is.
(
  cd "$work/src"
  touch aclocal.m4
  sleep 1
  touch configure config.h.in
  find . -name Makefile.in -exec touch {} +
  # Shipped outputs of tools/win2rc (needs perl Text::Iconv to regenerate)
  touch src/windows32/resources.h src/windows32/resources.rc
  # Shipped texinfo outputs (makeinfo is not needed to rebuild them)
  touch doc/version.texi doc/stamp-vti
  sleep 1
  touch doc/xroar.info
  # Shipped GResource sources: regenerating them needs xmllint and the .raw icon
  # files a release tarball doesn't carry either.
  touch src/gtk2/gtk2.gresource.c src/gtk3/gtk3.gresource.c
)

host_args=()
if [[ -n "${XROAR_HOST:-}" ]]; then
  host_args=(--host="$XROAR_HOST")
fi

(
  cd "$work/src"
  ./configure --prefix="$work/out" "${host_args[@]}"
  make -j"$(nproc)"
  make install
)

"$script_dir/is_aarch64_elf.sh" "$work/out/bin/xroar"
chmod +x "$work/out/bin/xroar"

tar -czf "$out_dir/xroar-$XROAR_VERSION-linux-aarch64.tar.gz" -C "$work/out" .
echo "$out_dir/xroar-$XROAR_VERSION-linux-aarch64.tar.gz"
