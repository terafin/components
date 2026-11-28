#!/bin/bash
# Exit 0 when every argument is an aarch64 ELF (e_machine 0xb7), using only od
# so it works in minimal build containers without `file`.
set -euo pipefail
for f in "$@"; do
  magic="$(od -An -tx1 -N4 "$f" | tr -d ' \n')"
  machine="$(od -An -tx1 -j18 -N2 "$f" | tr -d ' \n')"
  if [[ "$magic" != "7f454c46" || "$machine" != "b700" ]]; then
    echo "$f: not an aarch64 ELF (magic=$magic e_machine=$machine)" >&2
    exit 1
  fi
  echo "$f: aarch64 ELF"
done
