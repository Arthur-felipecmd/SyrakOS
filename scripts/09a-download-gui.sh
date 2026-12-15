#!/usr/bin/env bash
# SyrakOS BLFS GUI Stack Downloader (Xorg + fbdev/evdev + Fluxbox + Feh + XTerm)
set -euo pipefail

DEST="/mnt/lfs/sources/gui"
mkdir -pv "$DEST"
cd "$DEST"

dl() {
  local file="$1"
  local url="$2"
  if [ ! -s "$file" ]; then
    echo ">>> Baixando $file..."
    curl -4 -fL --retry 3 --connect-timeout 20 "$url" -o "$file"
  else
    echo ">>> [OK] $file ja existe"
  fi
}

XORG="https://www.x.org/pub/individual"

# Core image/font/xml/input libs
dl libpng-1.6.47.tar.xz        "https://downloads.sourceforge.net/libpng/libpng-1.6.47.tar.xz"
dl freetype-2.13.3.tar.xz      "https://downloads.sourceforge.net/freetype/freetype-2.13.3.tar.xz"
dl fontconfig-2.16.0.tar.xz    "https://www.freedesktop.org/software/fontconfig/release/fontconfig-2.16.0.tar.xz"
dl pixman-0.44.2.tar.gz        "https://www.cairographics.org/releases/pixman-0.44.2.tar.gz"
dl libpciaccess-0.18.1.tar.xz  "$XORG/lib/libpciaccess-0.18.1.tar.xz"
dl libevdev-1.13.3.tar.xz      "https://www.freedesktop.org/software/libevdev/libevdev-1.13.3.tar.xz"
dl mtdev-1.1.7.tar.bz2         "https://bitmath.org/code/mtdev/mtdev-1.1.7.tar.bz2"
dl imlib2-1.12.3.tar.xz        "https://downloads.sourceforge.net/enlightenment/imlib2-1.12.3.tar.xz"
dl dejavu-fonts-ttf-2.37.tar.bz2 "https://downloads.sourceforge.net/dejavu/dejavu-fonts-ttf-2.37.tar.bz2"

# Xorg protos & macros
dl util-macros-1.20.2.tar.xz   "$XORG/util/util-macros-1.20.2.tar.xz"
dl xorgproto-2024.1.tar.xz     "$XORG/proto/xorgproto-2024.1.tar.xz"
dl xcb-proto-1.17.0.tar.xz     "https://xorg.freedesktop.org/archive/individual/proto/xcb-proto-1.17.0.tar.xz"

# Xorg libs
dl libXau-1.0.12.tar.xz        "$XORG/lib/libXau-1.0.12.tar.xz"
dl libXdmcp-1.1.5.tar.xz       "$XORG/lib/libXdmcp-1.1.5.tar.xz"
dl libxcb-1.17.0.tar.xz        "https://xorg.freedesktop.org/archive/individual/lib/libxcb-1.17.0.tar.xz"
dl xtrans-1.5.2.tar.xz         "$XORG/lib/xtrans-1.5.2.tar.xz"
dl libX11-1.8.11.tar.xz        "$XORG/lib/libX11-1.8.11.tar.xz"
dl libXext-1.3.6.tar.xz        "$XORG/lib/libXext-1.3.6.tar.xz"
dl libICE-1.1.2.tar.xz         "$XORG/lib/libICE-1.1.2.tar.xz"
dl libSM-1.2.5.tar.xz          "$XORG/lib/libSM-1.2.5.tar.xz"
dl libXt-1.3.1.tar.xz          "$XORG/lib/libXt-1.3.1.tar.xz"
dl libXmu-1.2.1.tar.xz         "$XORG/lib/libXmu-1.2.1.tar.xz"
dl libXpm-3.5.17.tar.xz        "$XORG/lib/libXpm-3.5.17.tar.xz"
dl libXaw-1.0.16.tar.xz        "$XORG/lib/libXaw-1.0.16.tar.xz"
dl libXfixes-6.0.1.tar.xz      "$XORG/lib/libXfixes-6.0.1.tar.xz"
dl libXrender-0.9.12.tar.xz    "$XORG/lib/libXrender-0.9.12.tar.xz"
dl libXrandr-1.5.4.tar.xz      "$XORG/lib/libXrandr-1.5.4.tar.xz"
dl libXinerama-1.1.5.tar.xz    "$XORG/lib/libXinerama-1.1.5.tar.xz"
dl libXft-2.3.8.tar.xz         "$XORG/lib/libXft-2.3.8.tar.xz"
dl libXi-1.8.2.tar.xz          "$XORG/lib/libXi-1.8.2.tar.xz"
dl libXcursor-1.2.3.tar.xz     "$XORG/lib/libXcursor-1.2.3.tar.xz"
dl libXdamage-1.1.6.tar.xz     "$XORG/lib/libXdamage-1.1.6.tar.xz"
dl libXtst-1.2.5.tar.xz        "$XORG/lib/libXtst-1.2.5.tar.xz"
dl libxkbfile-1.1.3.tar.xz     "$XORG/lib/libxkbfile-1.1.3.tar.xz"
dl libfontenc-1.1.8.tar.xz     "$XORG/lib/libfontenc-1.1.8.tar.xz"
dl libXfont2-2.0.7.tar.xz      "$XORG/lib/libXfont2-2.0.7.tar.xz"
dl libxcvt-0.1.3.tar.xz        "$XORG/lib/libxcvt-0.1.3.tar.xz"

# Xorg apps, keyboard data, server & drivers
dl xkbcomp-1.4.7.tar.xz        "$XORG/app/xkbcomp-1.4.7.tar.xz"
dl xauth-1.1.3.tar.xz          "$XORG/app/xauth-1.1.3.tar.xz"
dl xinit-1.4.3.tar.xz          "$XORG/app/xinit-1.4.3.tar.xz"
dl xrdb-1.2.2.tar.xz           "$XORG/app/xrdb-1.2.2.tar.xz"
dl xbitmaps-1.1.3.tar.xz       "$XORG/data/xbitmaps-1.1.3.tar.xz"
dl xsetroot-1.1.3.tar.xz       "$XORG/app/xsetroot-1.1.3.tar.xz"
dl xkeyboard-config-2.44.tar.xz "$XORG/data/xkeyboard-config/xkeyboard-config-2.44.tar.xz"
dl font-util-1.4.1.tar.xz      "$XORG/font/font-util-1.4.1.tar.xz"
dl libdrm-2.4.124.tar.xz       "https://dri.freedesktop.org/libdrm/libdrm-2.4.124.tar.xz"
dl xorg-server-21.1.16.tar.xz  "$XORG/xserver/xorg-server-21.1.16.tar.xz"
dl xf86-video-fbdev-0.5.1.tar.xz "$XORG/driver/xf86-video-fbdev-0.5.1.tar.xz"
dl xf86-input-evdev-2.11.0.tar.xz "$XORG/driver/xf86-input-evdev-2.11.0.tar.xz"

# Desktop: Fluxbox + Feh + XTerm
dl fluxbox-1.3.7.tar.xz        "https://downloads.sourceforge.net/fluxbox/fluxbox-1.3.7.tar.xz"
dl feh-3.10.3.tar.bz2          "https://feh.finalrewind.org/feh-3.10.3.tar.bz2"
dl xterm-397.tgz               "https://invisible-mirror.net/archives/xterm/xterm-397.tgz"

echo "=== TODOS OS FONTES DO STACK GRAFICO BAIXADOS ==="
