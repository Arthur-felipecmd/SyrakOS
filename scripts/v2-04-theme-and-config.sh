#!/usr/bin/env bash
# SyrakOS 2.0 - Etapa 4: Identidade Visual Exata da Referencia (XFCE4 + Barra Superior Roxa + Dock Flutuante Roxo com Icones SVG Reais + Whisker Menu + Auto-Login Rapido)
set -euo pipefail

ROOTFS="/var/lib/syrakos-v2/rootfs"
REPO="/mnt/c/Users/arthur.almeida/Documents/MeuLinuxLFS"

if [ -f "$REPO/.env.local" ]; then
  # shellcheck disable=SC1090
  source <(tr -d '\r' < "$REPO/.env.local")
fi
PASS="${SYRAKOS_ROOT_PASS:-syrakos}"

# 1. Copiar branding e syrakfetch
mkdir -pv "$ROOTFS/usr/share/backgrounds/syrakos" "$ROOTFS/usr/share/pixmaps"
cp -fv "$REPO/branding/syrakos-wallpaper.png" "$ROOTFS/usr/share/backgrounds/syrakos/syrakos-wallpaper.png"
cp -fv "$REPO/branding/syrakos-logo.png"      "$ROOTFS/usr/share/backgrounds/syrakos/syrakos-logo.png"
cp -fv "$REPO/branding/syrakos-icon-28.png"   "$ROOTFS/usr/share/pixmaps/syrakos-icon-28.png"
cp -fv "$REPO/branding/syrakos-icon-64.png"   "$ROOTFS/usr/share/pixmaps/syrakos-icon-64.png"
tr -d '\r' < "$REPO/theme/syrakfetch" > "$ROOTFS/usr/local/bin/syrakfetch"
chmod +x "$ROOTFS/usr/local/bin/syrakfetch"

# 2. Identidade SyrakOS 2.0
cat > "$ROOTFS/etc/os-release" << 'EOF'
PRETTY_NAME="SyrakOS 2.0 Cyber Edition"
NAME="SyrakOS"
VERSION_ID="2.0"
VERSION="2.0 (Cyber Purple)"
ID=syrakos
ID_LIKE=debian
HOME_URL="https://github.com/Arthur-felipecmd/SyrakOS"
EOF

echo "syrakos" > "$ROOTFS/etc/hostname"
cat > "$ROOTFS/etc/hosts" << 'EOF'
127.0.0.1   localhost
127.0.1.1   syrakos
::1         localhost ip6-localhost ip6-loopback
EOF

cat > "$ROOTFS/etc/fstab" << 'EOF'
/dev/sda1   /   ext4   defaults,noatime   0   1
EOF

# 3. Lancador 9-pontos (App Grid) no extremo direito do Dock para abrir o Whisker Menu real!
cat > "$ROOTFS/usr/share/applications/syrakos-appgrid.desktop" << 'EOF'
[Desktop Entry]
Version=1.0
Type=Application
Name=Aplicativos SyrakOS
Comment=Abrir Menu Completo de Aplicativos e Pentest
Icon=appgrid
Exec=xfce4-popup-whiskermenu
Terminal=false
Categories=System;
EOF

# 4. Configurar XFCE4 padrao em /etc/skel (barra superior roxa fina + dock flutuante roxo com icones SVG reais + compositor OFF para velocidade maxima!)
install_xfce_profile() {
  local HOME_DIR="$1"
  mkdir -pv "$HOME_DIR/.config/xfce4/xfconf/xfce-perchannel-xml" \
            "$HOME_DIR/.config/xfce4/panel/launcher-10" \
            "$HOME_DIR/.config/xfce4/panel/launcher-11" \
            "$HOME_DIR/.config/xfce4/panel/launcher-12" \
            "$HOME_DIR/.config/xfce4/panel/launcher-13" \
            "$HOME_DIR/.config/xfce4/panel/launcher-14" \
            "$HOME_DIR/.config/xfce4/panel/launcher-15" \
            "$HOME_DIR/.config/xfce4/panel/launcher-16" \
            "$HOME_DIR/.config/xfce4/panel/launcher-17" \
            "$HOME_DIR/.config/xfce4/panel/launcher-18" \
            "$HOME_DIR/.config/xfce4/panel/launcher-19" \
            "$HOME_DIR/.config/xfce4/panel" \
            "$HOME_DIR/.config/xfce4/terminal" \
            "$HOME_DIR/.config/gtk-3.0" \
            "$HOME_DIR/.config/autostart"

  # GTK3 CSS: Barra superior roxa (#4C1D95) + Dock inferior flutuante roxo (#240B4E) arredondado + Whisker Menu dark
  cat > "$HOME_DIR/.config/gtk-3.0/gtk.css" << 'EOFCSS'
#XfcePanelWindow.panel-1,
.xfce4-panel#XfcePanelWindow.panel-1 {
  background-color: #4C1D95;
  color: #F8FAFC;
  border-bottom: 1px solid #6D28D9;
  font-weight: 600;
}

#XfcePanelWindow.panel-2,
.xfce4-panel#XfcePanelWindow.panel-2 {
  background-color: #240B4E;
  border: 1px solid #7C3AED;
  border-radius: 12px;
  padding: 2px 6px;
}

#whiskermenu-window {
  background-color: #14141D;
  color: #F1F5F9;
  border: 1px solid #7C3AED;
}

#whiskermenu-window button:checked,
#whiskermenu-window button:hover,
#whiskermenu-window treeview:selected {
  background-color: #5B21B6;
  color: #FFFFFF;
}
EOFCSS

  cat > "$HOME_DIR/.config/gtk-3.0/settings.ini" << 'EOF'
[Settings]
gtk-theme-name=Arc-Dark
gtk-icon-theme-name=Papirus-Dark
gtk-font-name=DejaVu Sans 10
gtk-application-prefer-dark-theme=1
EOF

  # xsettings.xml (Tema Arc-Dark + Icones Papirus-Dark)
  cat > "$HOME_DIR/.config/xfce4/xfconf/xfce-perchannel-xml/xsettings.xml" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xsettings" version="1.0">
  <property name="Net" type="empty">
    <property name="ThemeName" type="string" value="Arc-Dark"/>
    <property name="IconThemeName" type="string" value="Papirus-Dark"/>
  </property>
  <property name="Gtk" type="empty">
    <property name="FontName" type="string" value="DejaVu Sans 10"/>
    <property name="MonospaceFontName" type="string" value="JetBrains Mono 10"/>
  </property>
</channel>
EOF

  # xfwm4.xml: Compositor DESATIVADO (use_compositing=false) -> desempenho instantaneo sem lag na VM!
  cat > "$HOME_DIR/.config/xfce4/xfconf/xfce-perchannel-xml/xfwm4.xml" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfwm4" version="1.0">
  <property name="general" type="empty">
    <property name="theme" type="string" value="Arc-Dark"/>
    <property name="title_font" type="string" value="DejaVu Sans Bold 9"/>
    <property name="use_compositing" type="bool" value="false"/>
    <property name="workspace_count" type="int" value="4"/>
  </property>
</channel>
EOF

  # xfce4-desktop.xml: Wallpaper onda roxa + mariposa em todos os monitores e sem icones poluindo a area de trabalho (igual a foto!)
  cat > "$HOME_DIR/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-desktop.xml" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-desktop" version="1.0">
  <property name="desktop-icons" type="empty">
    <property name="style" type="int" value="0"/>
  </property>
  <property name="backdrop" type="empty">
    <property name="screen0" type="empty">
      <property name="monitor0" type="empty">
        <property name="image-path" type="string" value="/usr/share/backgrounds/syrakos/syrakos-wallpaper.png"/>
        <property name="last-image" type="string" value="/usr/share/backgrounds/syrakos/syrakos-wallpaper.png"/>
        <property name="image-style" type="int" value="5"/>
        <property name="workspace0" type="empty">
          <property name="last-image" type="string" value="/usr/share/backgrounds/syrakos/syrakos-wallpaper.png"/>
          <property name="image-style" type="int" value="5"/>
        </property>
        <property name="workspace1" type="empty">
          <property name="last-image" type="string" value="/usr/share/backgrounds/syrakos/syrakos-wallpaper.png"/>
          <property name="image-style" type="int" value="5"/>
        </property>
      </property>
      <property name="monitorVirtual1" type="empty">
        <property name="workspace0" type="empty">
          <property name="last-image" type="string" value="/usr/share/backgrounds/syrakos/syrakos-wallpaper.png"/>
          <property name="image-style" type="int" value="5"/>
        </property>
        <property name="workspace1" type="empty">
          <property name="last-image" type="string" value="/usr/share/backgrounds/syrakos/syrakos-wallpaper.png"/>
          <property name="image-style" type="int" value="5"/>
        </property>
      </property>
      <property name="monitorVirtual-1" type="empty">
        <property name="workspace0" type="empty">
          <property name="last-image" type="string" value="/usr/share/backgrounds/syrakos/syrakos-wallpaper.png"/>
          <property name="image-style" type="int" value="5"/>
        </property>
      </property>
    </property>
  </property>
</channel>
EOF

  # Whisker Menu config (icone da Mariposa SyrakOS + busca + categorias com icones reais!)
  cat > "$HOME_DIR/.config/xfce4/panel/whiskermenu-1.rc" << 'EOF'
button-title= SyrakOS
button-icon=/usr/share/pixmaps/syrakos-icon-28.png
show-button-title=true
show-button-icon=true
launcher-show-name=true
launcher-show-description=true
category-show-name=true
menu-width=620
menu-height=460
menu-opacity=100
position-search-alternate=true
position-categories-alternate=true
favorites=firefox-esr.desktop,brave-browser.desktop,xfce4-terminal.desktop,thunar.desktop,org.wireshark.Wireshark.desktop,syrakos-nmap.desktop,syrakos-sqlmap.desktop,syrakos-nikto.desktop,syrakos-hydra.desktop,xfce4-taskmanager.desktop
EOF

  # Copiar os 10 .desktop reais para os launchers do Dock Flutuante Inferior (panel-2)
  cp -fv /var/lib/syrakos-v2/rootfs/usr/share/applications/brave-browser.desktop           "$HOME_DIR/.config/xfce4/panel/launcher-10/10.desktop" 2>/dev/null || true
  cp -fv /var/lib/syrakos-v2/rootfs/usr/share/applications/firefox-esr.desktop             "$HOME_DIR/.config/xfce4/panel/launcher-11/11.desktop" 2>/dev/null || true
  cp -fv /var/lib/syrakos-v2/rootfs/usr/share/applications/xfce4-terminal.desktop          "$HOME_DIR/.config/xfce4/panel/launcher-12/12.desktop" 2>/dev/null || true
  cp -fv /var/lib/syrakos-v2/rootfs/usr/share/applications/thunar.desktop                  "$HOME_DIR/.config/xfce4/panel/launcher-13/13.desktop" 2>/dev/null || true
  cp -fv /var/lib/syrakos-v2/rootfs/usr/share/applications/org.wireshark.Wireshark.desktop "$HOME_DIR/.config/xfce4/panel/launcher-14/14.desktop" 2>/dev/null || \
    cp -fv /var/lib/syrakos-v2/rootfs/usr/share/applications/wireshark.desktop             "$HOME_DIR/.config/xfce4/panel/launcher-14/14.desktop" 2>/dev/null || true
  cp -fv /var/lib/syrakos-v2/rootfs/usr/share/applications/syrakos-nmap.desktop            "$HOME_DIR/.config/xfce4/panel/launcher-15/15.desktop"
  cp -fv /var/lib/syrakos-v2/rootfs/usr/share/applications/syrakos-sqlmap.desktop          "$HOME_DIR/.config/xfce4/panel/launcher-16/16.desktop"
  cp -fv /var/lib/syrakos-v2/rootfs/usr/share/applications/syrakos-hydra.desktop           "$HOME_DIR/.config/xfce4/panel/launcher-17/17.desktop"
  cp -fv /var/lib/syrakos-v2/rootfs/usr/share/applications/xfce4-taskmanager.desktop       "$HOME_DIR/.config/xfce4/panel/launcher-18/18.desktop" 2>/dev/null || true
  cp -fv /var/lib/syrakos-v2/rootfs/usr/share/applications/syrakos-appgrid.desktop         "$HOME_DIR/.config/xfce4/panel/launcher-19/19.desktop"

  # xfce4-panel.xml: Panel 1 (Barra Superior Roxa Fina com Menu + Relogio Central + Systray) + Panel 2 (Dock Inferior Flutuante Centralizado com Icones SVG Reais!)
  cat > "$HOME_DIR/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml" << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-panel" version="1.0">
  <property name="configver" type="int" value="2"/>
  <property name="panels" type="array">
    <value type="int" value="1"/>
    <value type="int" value="2"/>
    <property name="dark-mode" type="bool" value="true"/>
    <property name="panel-1" type="empty">
      <property name="position" type="string" value="p=6;x=0;y=0"/>
      <property name="length" type="uint" value="100"/>
      <property name="position-locked" type="bool" value="true"/>
      <property name="icon-size" type="uint" value="18"/>
      <property name="size" type="uint" value="28"/>
      <property name="plugin-ids" type="array">
        <value type="int" value="1"/>
        <value type="int" value="2"/>
        <value type="int" value="3"/>
        <value type="int" value="4"/>
        <value type="int" value="5"/>
        <value type="int" value="6"/>
        <value type="int" value="7"/>
      </property>
    </property>
    <property name="panel-2" type="empty">
      <property name="position" type="string" value="p=10;x=0;y=0"/>
      <property name="size" type="uint" value="48"/>
      <property name="icon-size" type="uint" value="36"/>
      <property name="length" type="uint" value="1"/>
      <property name="length-adjust" type="bool" value="true"/>
      <property name="position-locked" type="bool" value="true"/>
      <property name="plugin-ids" type="array">
        <value type="int" value="10"/>
        <value type="int" value="11"/>
        <value type="int" value="12"/>
        <value type="int" value="13"/>
        <value type="int" value="14"/>
        <value type="int" value="15"/>
        <value type="int" value="16"/>
        <value type="int" value="17"/>
        <value type="int" value="18"/>
        <value type="int" value="19"/>
      </property>
    </property>
  </property>
  <property name="plugins" type="empty">
    <property name="plugin-1" type="string" value="whiskermenu"/>
    <property name="plugin-2" type="string" value="pager"/>
    <property name="plugin-3" type="string" value="separator">
      <property name="expand" type="bool" value="true"/>
      <property name="style" type="uint" value="0"/>
    </property>
    <property name="plugin-4" type="string" value="clock">
      <property name="digital-layout" type="uint" value="3"/>
      <property name="digital-time-format" type="string" value="%d de %b  %H:%M"/>
    </property>
    <property name="plugin-5" type="string" value="separator">
      <property name="expand" type="bool" value="true"/>
      <property name="style" type="uint" value="0"/>
    </property>
    <property name="plugin-6" type="string" value="systray">
      <property name="square-icons" type="bool" value="true"/>
    </property>
    <property name="plugin-7" type="string" value="actions"/>
    <property name="plugin-10" type="string" value="launcher">
      <property name="items" type="array"><value type="string" value="10.desktop"/></property>
    </property>
    <property name="plugin-11" type="string" value="launcher">
      <property name="items" type="array"><value type="string" value="11.desktop"/></property>
    </property>
    <property name="plugin-12" type="string" value="launcher">
      <property name="items" type="array"><value type="string" value="12.desktop"/></property>
    </property>
    <property name="plugin-13" type="string" value="launcher">
      <property name="items" type="array"><value type="string" value="13.desktop"/></property>
    </property>
    <property name="plugin-14" type="string" value="launcher">
      <property name="items" type="array"><value type="string" value="14.desktop"/></property>
    </property>
    <property name="plugin-15" type="string" value="launcher">
      <property name="items" type="array"><value type="string" value="15.desktop"/></property>
    </property>
    <property name="plugin-16" type="string" value="launcher">
      <property name="items" type="array"><value type="string" value="16.desktop"/></property>
    </property>
    <property name="plugin-17" type="string" value="launcher">
      <property name="items" type="array"><value type="string" value="17.desktop"/></property>
    </property>
    <property name="plugin-18" type="string" value="launcher">
      <property name="items" type="array"><value type="string" value="18.desktop"/></property>
    </property>
    <property name="plugin-19" type="string" value="launcher">
      <property name="items" type="array"><value type="string" value="19.desktop"/></property>
    </property>
  </property>
</channel>
EOF

  # XFCE4 Terminal charcoal limpo sem menubar igual a foto!
  cat > "$HOME_DIR/.config/xfce4/terminal/terminalrc" << 'EOF'
[Configuration]
ColorBackground=#1C1C22
ColorForeground=#E2E8F0
ColorCursor=#A855F7
ColorPalette=#1C1C22;#F43F5E;#22C55E;#FACC15;#38BDF8;#A855F7;#22D3EE;#E2E8F0;#475569;#FB7185;#4ADE80;#FDE047;#60A5FA;#C084FC;#67E8F9;#FFFFFF
FontName=JetBrains Mono 10
MiscMenubarDefault=FALSE
MiscBordersDefault=TRUE
ScrollingBar=TERMINAL_SCROLLBAR_NONE
MiscDefaultGeometry=88x24
EOF

  # Autostart: garantir wallpaper via feh + abrir 1 terminal limpo com syrakfetch igual a foto!
  cat > "$HOME_DIR/.config/autostart/syrakos-welcome.desktop" << 'EOF'
[Desktop Entry]
Type=Application
Name=SyrakOS Welcome Terminal
Exec=sh -c "feh --bg-fill /usr/share/backgrounds/syrakos/syrakos-wallpaper.png 2>/dev/null; xfce4-terminal --geometry=86x23+70+85"
Terminal=false
X-GNOME-Autostart-enabled=true
EOF

  # .bashrc com prompt Kali/Arch roxo-ciano e syrakfetch
  cat > "$HOME_DIR/.bashrc" << 'EOF'
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
alias ll='ls -la --color=auto'
alias ls='ls --color=auto'
alias grep='grep --color=auto'
alias ports='ss -tulnp'
alias myip='ip -4 -brief addr'

if [ "$(id -u)" -eq 0 ]; then
  PS1='\[\e[38;5;99m\]┌──(\[\e[38;5;39m\]\u\[\e[38;5;99m\]@\[\e[38;5;135m\]\h\[\e[38;5;99m\])-[\[\e[1;37m\]\w\[\e[38;5;99m\]]\n└─\[\e[38;5;39m\]#\[\e[0m\] '
else
  PS1='\[\e[38;5;99m\]┌──(\[\e[38;5;45m\]\u\[\e[38;5;99m\]@\[\e[38;5;135m\]\h\[\e[38;5;99m\])-[\[\e[1;37m\]\w\[\e[38;5;99m\]]\n└─\[\e[38;5;135m\]$\[\e[0m\] '
fi

if [[ $- == *i* ]] && [ -x /usr/local/bin/syrakfetch ] && [ -z "${SYRAKFETCH_SHOWN:-}" ]; then
  export SYRAKFETCH_SHOWN=1
  syrakfetch
fi
EOF
}

install_xfce_profile "$ROOTFS/etc/skel"
install_xfce_profile "$ROOTFS/root"

# 5. Criar usuario arthur (com sudo NOPASSWD + senha definida), configurar root e LightDM auto-login rapido!
mountpoint -q "$ROOTFS/dev"  || mount --bind /dev "$ROOTFS/dev"
mountpoint -q "$ROOTFS/proc" || mount -t proc proc "$ROOTFS/proc"
mountpoint -q "$ROOTFS/sys"  || mount -t sysfs sysfs "$ROOTFS/sys"
cp -L /etc/resolv.conf "$ROOTFS/etc/resolv.conf"

chroot "$ROOTFS" /usr/bin/env -i \
  HOME=/root TERM=xterm PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
  PASS="$PASS" \
  /bin/bash -c '
set -euo pipefail

echo "root:$PASS" | chpasswd

if ! id -u arthur >/dev/null 2>&1; then
  useradd -m -s /bin/bash -G sudo,netdev,audio,video,plugdev,wireshark arthur || useradd -m -s /bin/bash -G sudo arthur
fi
echo "arthur:$PASS" | chpasswd
echo "arthur ALL=(ALL) NOPASSWD: ALL" > /etc/sudoers.d/arthur
chmod 0440 /etc/sudoers.d/arthur

cp -a /etc/skel/. /home/arthur/
cp -fv /usr/share/pixmaps/syrakos-icon-64.png /home/arthur/.face
chown -R arthur:arthur /home/arthur

export DEBIAN_FRONTEND=noninteractive
apt-get install -y librsvg2-common
/usr/lib/x86_64-linux-gnu/gdk-pixbuf-2.0/gdk-pixbuf-query-loaders --update-cache || true
gtk-update-icon-cache -f /usr/share/icons/Papirus || true
gtk-update-icon-cache -f /usr/share/icons/Papirus-Dark || true
apt-get clean

# LightDM com tema dark + wallpaper SyrakOS + auto-login instantaneo no desktop XFCE!
mkdir -pv /etc/lightdm/lightdm.conf.d
cat > /etc/lightdm/lightdm.conf.d/50-syrakos.conf << "EOFLDM"
[Seat:*]
autologin-user=arthur
autologin-user-timeout=0
user-session=xfce
greeter-session=lightdm-gtk-greeter
EOFLDM

cat > /etc/lightdm/lightdm-gtk-greeter.conf << "EOFGRT"
[greeter]
background=/usr/share/backgrounds/syrakos/syrakos-wallpaper.png
default-user-image=/usr/share/pixmaps/syrakos-icon-64.png
theme-name=Arc-Dark
icon-theme-name=Papirus-Dark
font-name=DejaVu Sans 10
EOFGRT

systemctl enable NetworkManager || true
systemctl enable lightdm || true
update-initramfs -u -k all
'

echo "=== ETAPA 4 (VISUAL IDENTICO A FOTO + MENU REAL + AUTO-LOGIN) CONCLUIDA ==="
