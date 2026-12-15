#!/usr/bin/env bash
# SyrakOS BLFS GUI Builder (Xorg 21.1 + fbdev/evdev + Fluxbox + Feh + XTerm + Tema Dark Indigo-Purple)
set -euo pipefail

export MAKEFLAGS="-j$(nproc)"
export PKG_CONFIG_PATH="/usr/lib/pkgconfig:/usr/share/pkgconfig"
SRC="/sources/gui"
BUILD="/sources/build-gui"
STAMPS="/sources/.stamps"
mkdir -p "$BUILD" "$STAMPS"

run_step() {
  local name="$1"
  shift
  if [ -f "$STAMPS/$name.done" ]; then
    echo ">>> [SKIP] $name ja compilado"
    return 0
  fi
  echo ">>> [GUI] Compilando $name ($(date '+%H:%M:%S'))..."
  rm -rf "$BUILD"/*
  "$@"
  rm -rf "$BUILD"/*
  touch "$STAMPS/$name.done"
  echo ">>> [OK] $name ($(date '+%H:%M:%S'))"
}

b_auto() {
  local tarball="$1"
  local dir="$2"
  shift 2
  cd "$BUILD" && tar -xf "$SRC/$tarball" && cd "$dir"
  ./configure --prefix=/usr --sysconfdir=/etc --localstatedir=/var --disable-static "$@"
  make && make install
}

b_meson() {
  local tarball="$1"
  local dir="$2"
  shift 2
  cd "$BUILD" && tar -xf "$SRC/$tarball" && cd "$dir"
  mkdir -p build && cd build
  meson setup .. --prefix=/usr --buildtype=release "$@"
  ninja && ninja install
}

# === 1. Libs base graficas ===
run_step gui-01-libpng      b_auto  libpng-1.6.47.tar.xz       libpng-1.6.47
run_step gui-02-freetype    b_auto  freetype-2.13.3.tar.xz     freetype-2.13.3 --enable-freetype-config --without-harfbuzz
run_step gui-03-fontconfig  b_auto  fontconfig-2.16.0.tar.xz   fontconfig-2.16.0 --disable-docs
run_step gui-04-pixman      b_meson pixman-0.44.2.tar.gz       pixman-0.44.2 -D tests=disabled -D demos=disabled
run_step gui-05-pciaccess   b_meson libpciaccess-0.18.1.tar.xz libpciaccess-0.18.1
run_step gui-06-libevdev    b_meson libevdev-1.13.3.tar.xz     libevdev-1.13.3 -D documentation=disabled -D tests=disabled
run_step gui-07-mtdev       b_auto  mtdev-1.1.7.tar.bz2        mtdev-1.1.7

# Fontes DejaVu TTF
b_dejavu() {
  cd "$BUILD" && tar -xf "$SRC/dejavu-fonts-ttf-2.37.tar.bz2"
  mkdir -pv /usr/share/fonts/dejavu
  cp -fv dejavu-fonts-ttf-2.37/ttf/*.ttf /usr/share/fonts/dejavu/
  fc-cache -fv
}
run_step gui-08-dejavu b_dejavu

# === 2. Xorg Protos & Libs ===
run_step gui-09-utilmacros  b_auto  util-macros-1.20.2.tar.xz  util-macros-1.20.2
run_step gui-10-xorgproto   b_meson xorgproto-2024.1.tar.xz    xorgproto-2024.1
run_step gui-11-xcbproto    b_auto  xcb-proto-1.17.0.tar.xz    xcb-proto-1.17.0
run_step gui-12-libXau      b_auto  libXau-1.0.12.tar.xz       libXau-1.0.12
run_step gui-13-libXdmcp    b_auto  libXdmcp-1.1.5.tar.xz      libXdmcp-1.1.5
run_step gui-14-libxcb      b_auto  libxcb-1.17.0.tar.xz       libxcb-1.17.0 --without-doxygen
run_step gui-15-xtrans      b_auto  xtrans-1.5.2.tar.xz        xtrans-1.5.2
run_step gui-16-libX11      b_auto  libX11-1.8.11.tar.xz       libX11-1.8.11 --disable-specs --disable-xf86bigfont
run_step gui-17-libXext     b_auto  libXext-1.3.6.tar.xz       libXext-1.3.6 --disable-specs
run_step gui-18-libICE      b_auto  libICE-1.1.2.tar.xz        libICE-1.1.2 --disable-specs
run_step gui-19-libSM       b_auto  libSM-1.2.5.tar.xz         libSM-1.2.5 --disable-docs
run_step gui-20-libXt       b_auto  libXt-1.3.1.tar.xz         libXt-1.3.1 --disable-specs
run_step gui-21-libXmu      b_auto  libXmu-1.2.1.tar.xz        libXmu-1.2.1 --disable-docs
run_step gui-22-libXpm      b_auto  libXpm-3.5.17.tar.xz       libXpm-3.5.17
run_step gui-23-libXaw      b_auto  libXaw-1.0.16.tar.xz       libXaw-1.0.16 --disable-specs
run_step gui-24-libXfixes   b_auto  libXfixes-6.0.1.tar.xz     libXfixes-6.0.1
run_step gui-25-libXrender  b_auto  libXrender-0.9.12.tar.xz   libXrender-0.9.12
run_step gui-26-libXrandr   b_auto  libXrandr-1.5.4.tar.xz     libXrandr-1.5.4
run_step gui-27-libXinerama b_auto  libXinerama-1.1.5.tar.xz   libXinerama-1.1.5
run_step gui-28-libXft      b_auto  libXft-2.3.8.tar.xz        libXft-2.3.8
run_step gui-29-libXi       b_auto  libXi-1.8.2.tar.xz         libXi-1.8.2 --disable-specs
run_step gui-30-libXcursor  b_auto  libXcursor-1.2.3.tar.xz    libXcursor-1.2.3
run_step gui-31-libXdamage  b_auto  libXdamage-1.1.6.tar.xz    libXdamage-1.1.6
run_step gui-32-libXtst     b_auto  libXtst-1.2.5.tar.xz       libXtst-1.2.5 --disable-specs
run_step gui-33-libxkbfile  b_auto  libxkbfile-1.1.3.tar.xz    libxkbfile-1.1.3
run_step gui-34-libfontenc  b_auto  libfontenc-1.1.8.tar.xz    libfontenc-1.1.8
run_step gui-35-libXfont2   b_auto  libXfont2-2.0.7.tar.xz     libXfont2-2.0.7
run_step gui-36-libxcvt     b_meson libxcvt-0.1.3.tar.xz       libxcvt-0.1.3
run_step gui-37-imlib2      b_auto  imlib2-1.12.3.tar.xz       imlib2-1.12.3 --without-x-shm-fd

# === 3. Xorg Apps, Keyboard, Server & Drivers ===
run_step gui-38-xkbcomp     b_auto  xkbcomp-1.4.7.tar.xz       xkbcomp-1.4.7
run_step gui-39-xauth       b_auto  xauth-1.1.3.tar.xz         xauth-1.1.3
run_step gui-40-xinit       b_auto  xinit-1.4.3.tar.xz         xinit-1.4.3
run_step gui-41-xrdb        b_auto  xrdb-1.2.2.tar.xz          xrdb-1.2.2
run_step gui-41b-xbitmaps   b_auto  xbitmaps-1.1.3.tar.xz      xbitmaps-1.1.3
run_step gui-42-xsetroot    b_auto  xsetroot-1.1.3.tar.xz      xsetroot-1.1.3
run_step gui-43-xkbcfg      b_meson xkeyboard-config-2.44.tar.xz xkeyboard-config-2.44
run_step gui-44-fontutil    b_auto  font-util-1.4.1.tar.xz     font-util-1.4.1
run_step gui-44b-libdrm     b_meson libdrm-2.4.124.tar.xz      libdrm-2.4.124 -D udev=true -D valgrind=disabled -D man-pages=disabled -D tests=false

b_xorg_server() {
  cd "$BUILD" && tar -xf "$SRC/xorg-server-21.1.16.tar.xz" && cd xorg-server-21.1.16
  mkdir -p build && cd build
  meson setup .. \
    --prefix=/usr \
    --localstatedir=/var \
    --buildtype=release \
    -D xorg=true \
    -D glx=false \
    -D glamor=false \
    -D dri1=false \
    -D dri2=false \
    -D dri3=false \
    -D udev=true \
    -D secure-rpc=false \
    -D systemd_logind=false \
    -D suid_wrapper=true \
    -D xkb_output_dir=/var/lib/xkb \
    -D xephyr=false \
    -D xvfb=false \
    -D xnest=false
  ninja && ninja install
  mkdir -pv /etc/X11/xorg.conf.d
}
run_step gui-45-xorgserver b_xorg_server

run_step gui-46-fbdev       b_auto  xf86-video-fbdev-0.5.1.tar.xz  xf86-video-fbdev-0.5.1
run_step gui-47-evdev       b_auto  xf86-input-evdev-2.11.0.tar.xz xf86-input-evdev-2.11.0

# === 4. Desktop: Fluxbox + Feh + XTerm ===
b_fluxbox() {
  cd "$BUILD" && tar -xf "$SRC/fluxbox-1.3.7.tar.xz" && cd fluxbox-1.3.7
  sed -i 's/text_prop.value > 0/text_prop.value != 0/' util/fluxbox-remote.cc
  CXXFLAGS="-O2 -std=gnu++14" ./configure --prefix=/usr --enable-imlib2 --enable-xft --enable-xinerama
  make && make install
}
run_step gui-48-fluxbox b_fluxbox

b_feh() {
  cd "$BUILD" && tar -xf "$SRC/feh-3.10.3.tar.bz2" && cd feh-3.10.3
  make PREFIX=/usr exif=0 curl=0
  make PREFIX=/usr exif=0 curl=0 install
}
run_step gui-49-feh b_feh

b_xterm() {
  cd "$BUILD" && tar -xf "$SRC/xterm-397.tgz" && cd xterm-397
  TERMINFO=/usr/share/terminfo ./configure --prefix=/usr --with-app-defaults=/etc/X11/app-defaults --enable-256-color --enable-wide-chars --enable-freetype
  make && make install
}
run_step gui-50-xterm b_xterm

# === 5. Configuracao Xorg + Tema SyrakOS Dark Indigo-Purple (Kali+Arch) ===
cat > /etc/X11/xorg.conf.d/10-syrakos.conf << 'EOF'
Section "Device"
    Identifier "SyrakOS Framebuffer"
    Driver     "fbdev"
EndSection

Section "InputClass"
    Identifier "SyrakOS Evdev All"
    MatchDevicePath "/dev/input/event*"
    Driver "evdev"
EndSection

Section "InputClass"
    Identifier "SyrakOS Keyboard"
    MatchIsKeyboard "on"
    Option "XkbLayout" "br"
    Option "XkbVariant" "abnt2"
EndSection
EOF

# Xresources: XTerm ultra-dark indigo-roxo + azul Kali
cat > /root/.Xresources << 'EOF'
XTerm*faceName: DejaVu Sans Mono
XTerm*faceSize: 11
XTerm*background: #06060D
XTerm*foreground: #E2E8F0
XTerm*cursorColor: #8A7CFF
XTerm*scrollBar: false
XTerm*saveLines: 4096
XTerm*loginShell: true
XTerm*color0:  #06060D
XTerm*color1:  #FF2A6D
XTerm*color2:  #00F5D4
XTerm*color3:  #F9C74F
XTerm*color4:  #2D7FF9
XTerm*color5:  #5E4AE3
XTerm*color6:  #00D4FF
XTerm*color7:  #E2E8F0
XTerm*color8:  #1E223A
XTerm*color9:  #FF4D8D
XTerm*color10: #52FFE8
XTerm*color11: #FFD166
XTerm*color12: #4D96FF
XTerm*color13: #8A7CFF
XTerm*color14: #5CE1FF
XTerm*color15: #FFFFFF
EOF

# Fluxbox Theme: SyrakOS-Cyber (Dark Indigo-Purple + Kali Blue)
mkdir -pv /root/.fluxbox/styles /usr/share/fluxbox/styles
cat > /usr/share/fluxbox/styles/SyrakOS-Cyber << 'EOF'
! SyrakOS 1.0 - Dark Indigo-Purple Cyber Style (Kali + Arch + Cicada 3301)

toolbar: flat
toolbar.color: #06060D
toolbar.borderWidth: 1
toolbar.borderColor: #5E4AE3
toolbar.height: 28
toolbar.clock: flat
toolbar.clock.color: #0D0E1B
toolbar.clock.textColor: #00D4FF
toolbar.clock.font: DejaVu Sans Mono-10:bold
toolbar.workspace: flat
toolbar.workspace.color: #0D0E1B
toolbar.workspace.textColor: #8A7CFF
toolbar.workspace.font: DejaVu Sans Mono-10:bold
toolbar.iconbar.empty: flat
toolbar.iconbar.empty.color: #06060D
toolbar.iconbar.focused: flat
toolbar.iconbar.focused.color: #15172B
toolbar.iconbar.focused.borderWidth: 1
toolbar.iconbar.focused.borderColor: #5E4AE3
toolbar.iconbar.focused.textColor: #E2E8F0
toolbar.iconbar.unfocused: flat
toolbar.iconbar.unfocused.color: #06060D
toolbar.iconbar.unfocused.textColor: #8B95B0
toolbar.button: flat
toolbar.button.color: #0D0E1B
toolbar.button.picColor: #8A7CFF

window.title.height: 24
window.title.focus: flat
window.title.focus.color: #0D0E1B
window.title.unfocus: flat
window.title.unfocus.color: #06060D
window.label.focus: flat
window.label.focus.color: #0D0E1B
window.label.focus.textColor: #8A7CFF
window.label.focus.font: DejaVu Sans Mono-10:bold
window.label.unfocus: flat
window.label.unfocus.color: #06060D
window.label.unfocus.textColor: #8B95B0
window.button.focus: flat
window.button.focus.color: #0D0E1B
window.button.focus.picColor: #00D4FF
window.button.unfocus: flat
window.button.unfocus.color: #06060D
window.button.unfocus.picColor: #5E4AE3
window.frame.focusColor: #5E4AE3
window.frame.unfocusColor: #1E223A
window.borderWidth: 2
window.borderColor: #5E4AE3
window.handleWidth: 3
window.handle.focus: flat
window.handle.focus.color: #5E4AE3
window.handle.unfocus: flat
window.handle.unfocus.color: #1E223A
window.grip.focus: flat
window.grip.focus.color: #2D7FF9
window.grip.unfocus: flat
window.grip.unfocus.color: #1E223A

menu.title: flat
menu.title.color: #0D0E1B
menu.title.textColor: #8A7CFF
menu.title.font: DejaVu Sans Mono-10:bold
menu.frame: flat
menu.frame.color: #06060D
menu.frame.textColor: #E2E8F0
menu.frame.font: DejaVu Sans Mono-10
menu.hilite: flat
menu.hilite.color: #5E4AE3
menu.hilite.textColor: #FFFFFF
menu.borderWidth: 1
menu.borderColor: #5E4AE3
EOF

# Fluxbox init (barra no topo estilo Kali/Arch, 4 workspaces, tema SyrakOS-Cyber)
cat > /root/.fluxbox/init << 'EOF'
session.screen0.workspaces: 4
session.screen0.workspaceNames: 01::MAIN, 02::RECON, 03::NET, 04::SYS
session.screen0.toolbar.placement: TopCenter
session.screen0.toolbar.widthPercent: 100
session.screen0.toolbar.height: 28
session.screen0.toolbar.tools: workspacename, iconbar, systemtray, clock
session.screen0.strftimeFormat: %H:%M  |  %d/%m/%Y
session.styleFile: /usr/share/fluxbox/styles/SyrakOS-Cyber
EOF

# Menu Hacker do botao direito (Kali Security Toolkit + Sistema)
cat > /root/.fluxbox/menu << 'EOF'
[begin] (SyrakOS 1.0 // CICADA 3301)
  [exec] (Terminal SyrakOS) {xterm -title "SyrakOS Terminal"}
  [exec] (SyrakFetch) {xterm -title "SyrakFetch" -e bash -lc "syrakfetch; exec bash"}
  [separator]
  [submenu] (Kali Security Toolkit)
    [exec] (Nmap - Scan Local) {xterm -title "Nmap" -e bash -lc "echo 'Exemplo: nmap -sV 127.0.0.1'; nmap --version; exec bash"}
    [exec] (Tcpdump - Sniffer) {xterm -title "Tcpdump" -e bash -lc "tcpdump --version; ip -brief addr; exec bash"}
    [exec] (Sqlmap) {xterm -title "Sqlmap" -e bash -lc "sqlmap --version; exec bash"}
    [exec] (Nikto Web Scanner) {xterm -title "Nikto" -e bash -lc "nikto -Version; exec bash"}
    [exec] (Portas Abertas - ss) {xterm -title "Portas" -e bash -lc "ss -tulnp; exec bash"}
    [exec] (Curl / Recon Web) {xterm -title "Curl" -e bash -lc "curl --version | head -n 2; exec bash"}
  [end]
  [submenu] (Sistema)
    [exec] (Monitor CPU/RAM - top) {xterm -title "Syrak Monitor" -e top}
    [exec] (Interfaces de Rede) {xterm -title "Rede" -e bash -lc "ip a; echo ''; ip route; exec bash"}
    [exec] (Editor Vim) {xterm -title "Vim" -e vim}
    [reconfig] (Recarregar Fluxbox)
  [end]
  [separator]
  [exec] (Reiniciar) {systemctl reboot}
  [exec] (Desligar) {systemctl poweroff}
  [exit] (Sair para Terminal)
[end]
EOF

# .xinitrc: aplica wallpaper mariposa, paleta XTerm, abre 1 terminal com syrakfetch e sobe Fluxbox
cat > /root/.xinitrc << 'EOF'
#!/bin/sh
xrdb -merge /root/.Xresources
if [ -f /usr/share/backgrounds/syrakos/syrakos-wallpaper.png ]; then
  feh --bg-fill /usr/share/backgrounds/syrakos/syrakos-wallpaper.png &
else
  xsetroot -solid "#06060D"
fi
(sleep 1 && xterm -geometry 100x28+80+70 -title "SyrakOS // Terminal") &
exec startfluxbox
EOF
chmod +x /root/.xinitrc

# Auto-startx no tty1 ao fazer login como root (sem exec, para nunca entrar em loop se X falhar)
sed -i '/# Inicia interface grafica SyrakOS/,+4d' /etc/profile
cat >> /etc/profile << 'EOF'

# Inicia interface grafica SyrakOS automaticamente no tty1
if [ -z "${DISPLAY:-}" ] && [ "$(tty 2>/dev/null)" = "/dev/tty1" ] && command -v startx >/dev/null 2>&1; then
  startx >/var/log/syrakos-xorg.log 2>&1 || echo "Aviso: Xorg falhou — veja /var/log/syrakos-xorg.log"
fi
EOF

echo "=== INTERFACE GRAFICA SYRAKOS (XORG + FLUXBOX + FEH + XTERM) CONCLUIDA ==="
