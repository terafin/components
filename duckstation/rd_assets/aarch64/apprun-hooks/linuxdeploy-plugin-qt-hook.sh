#!/bin/bash
# The upstream DuckStation arm64 AppImage ships no apprun-hooks; component_launcher.sh sources this
# file in their place. It applies the same settings as the hooks bundled with the x64 AppImage.

if [[ -z "$I_WANT_A_BROKEN_WAYLAND_UI" ]]; then
  export QT_QPA_PLATFORM=xcb
fi

case "${XDG_CURRENT_DESKTOP}" in
  *GNOME*|*gnome*|*XFCE*)
    export QT_QPA_PLATFORMTHEME=gtk3
    ;;
esac
