#!/bin/bash

extractor_info() {
  echo "type:appimage"
}

# Print the ELF machine of a file as x86_64 / aarch64 / unknown
appimage_elf_arch() {
  local machine
  machine=$(od -An -t u2 -j 18 -N 2 "$1" 2>/dev/null | tr -d ' ')
  case "$machine" in
    62) echo "x86_64" ;;
    183) echo "aarch64" ;;
    *) echo "unknown" ;;
  esac
}

# Print the byte offset of the filesystem image embedded in an AppImage (end of the ELF runtime)
appimage_payload_offset() {
  local shoff shentsize shnum
  shoff=$(od -An -t u8 -j 40 -N 8 "$1" | tr -d ' ')
  shentsize=$(od -An -t u2 -j 58 -N 2 "$1" | tr -d ' ')
  shnum=$(od -An -t u2 -j 60 -N 2 "$1" | tr -d ' ')
  echo $(( shoff + shentsize * shnum ))
}

# Extract an AppImage built for another architecture without executing its runtime
extract_foreign_appimage() {
  local archive="$1"
  local final_dest="$2"
  local offset magic

  offset=$(appimage_payload_offset "$archive")
  magic=$(dd if="$archive" bs=1 skip="$offset" count=4 2>/dev/null)

  case "$magic" in
    hsqs)
      log info "Extracting foreign-arch SquashFS AppImage at offset $offset with unsquashfs"
      unsquashfs -q -f -o "$offset" -d "$final_dest/squashfs-root" "$archive" > /dev/null
      ;;
    DWAR)
      if ! command -v dwarfsextract > /dev/null; then
        log error "AppImage $archive uses DwarFS; dwarfsextract is required to extract it on this host"
        return 1
      fi
      log info "Extracting foreign-arch DwarFS AppImage with dwarfsextract"
      mkdir -p "$final_dest/squashfs-root"
      dwarfsextract -i "$archive" -O auto -o "$final_dest/squashfs-root" 2> /dev/null
      ;;
    *)
      log error "Unknown filesystem image in AppImage $archive at offset $offset"
      return 1
      ;;
  esac
}

extract() {
  local archive="$1"
  local dest="$2"
  local type="$3"

  if [[ ! -f "$archive" ]]; then
    log error "File $archive not found"
    return 1
  fi

  local final_dest="$dest/$(basename $archive)-extracted"

  extract_cmd() {
    mkdir -p "$final_dest"
    chmod +x "$archive"
    cd "$final_dest" && "$archive" --appimage-extract
  }

  local appimage_arch
  appimage_arch=$(appimage_elf_arch "$archive")

  if [[ "$appimage_arch" != "unknown" && "$appimage_arch" != "$(uname -m)" ]]; then
    mkdir -p "$final_dest"
    extract_foreign_appimage "$archive" "$final_dest"
  else
    extract_cmd "$archive"
  fi

  if [[ ! -e "$final_dest/squashfs-root" ]]; then
    log error "AppImage $archive could not be extracted"
    return 1
  fi

  final_dest="$final_dest/squashfs-root"

  if [[ ! "$DRYRUN" == "true" ]]; then
    log info "Extraction successful, removing downloaded archive $archive"
    rm "$archive"
  else
    log info "Extraction successful, skipping downloaded archive remove for dry-run"
  fi

  log info "AppImage $archive was successfully extracted"
  echo "EXTRACTED_PATH=$final_dest"
  return 0
}
