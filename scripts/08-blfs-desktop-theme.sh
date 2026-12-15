#!/usr/bin/env bash
# SyrakOS - Fase BLFS: Desktop XFCE + LightDM + Tema Cyber Purple (Kali + Arch)
# Executar dentro do SyrakOS apos o primeiro boot e instalacao do Xorg + XFCE + LightDM (BLFS).
set -euo pipefail

echo ">>> Aplicando tema SyrakOS Cyber Purple (Kali + Arch + Cicada 3301)..."

# 1. GTK3 global override
mkdir -pv /etc/gtk-3.0 /root/.config/gtk-3.0
cp -fv /etc/syrakos/theme/gtk-cyber-purple.css /root/.config/gtk-3.0/gtk.css
cat > /etc/gtk-3.0/settings.ini << 'EOF'
[Settings]
gtk-application-prefer-dark-theme=1
gtk-font-name=JetBrainsMono Nerd Font 10
gtk-icon-theme-name=Papirus-Dark
EOF

# 2. LightDM Greeter (tela de login cyber-roxa com wallpaper + emblema mariposa)
mkdir -pv /etc/lightdm
cat > /etc/lightdm/lightdm-gtk-greeter.conf << 'EOF'
[greeter]
background=/usr/share/backgrounds/syrakos/syrakos-wallpaper.png
default-user-image=/usr/share/backgrounds/syrakos/syrakos-logo.png
theme-name=Adwaita-dark
font-name=Sans 10
position=50%,center 55%,center
indicators=~host;~spacer;~clock;~spacer;~session;~power
clock-format=%H:%M:%S  |  %d/%m/%Y
EOF

# 3. Terminal XFCE translucido com paleta hacker roxo/ciano
mkdir -pv /root/.config/xfce4/terminal
cat > /root/.config/xfce4/terminal/terminalrc << 'EOF'
[Configuration]
BackgroundMode=TERMINAL_BACKGROUND_TRANSPARENT
BackgroundDarkness=0.88
ColorBackground=#0A0812
ColorForeground=#EDE7F6
ColorCursor=#C77DFF
ColorSelectionBackground=#7B2CBF
ColorPalette=#0A0812;#FF2A6D;#00F5D4;#F9C74F;#7B2CBF;#9D4EDD;#48CAE4;#EDE7F6;#3C1E6E;#FF4D8D;#52FFE8;#FFD166;#9D4EDD;#C77DFF;#90E0EF;#FFFFFF
FontName=Monospace 11
MiscMenubarDefault=FALSE
ScrollingBar=TERMINAL_SCROLLBAR_NONE
EOF

echo "=== Tema grafico SyrakOS aplicado com sucesso ==="
