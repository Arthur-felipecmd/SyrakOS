#!/usr/bin/env bash
# SyrakOS - Fase BLFS: Desktop XFCE + LightDM + Tema Dark Indigo-Purple (Kali + Arch)
# Executar dentro do SyrakOS apos o primeiro boot e instalacao do Xorg + XFCE + LightDM (BLFS).
set -euo pipefail

echo ">>> Aplicando tema SyrakOS Dark Indigo-Purple (Kali + Arch + Cicada 3301)..."

# 1. GTK3 global override
mkdir -pv /etc/gtk-3.0 /root/.config/gtk-3.0
cp -fv /etc/syrakos/theme/gtk-cyber-purple.css /root/.config/gtk-3.0/gtk.css
cat > /etc/gtk-3.0/settings.ini << 'EOF'
[Settings]
gtk-application-prefer-dark-theme=1
gtk-font-name=JetBrainsMono Nerd Font 10
gtk-icon-theme-name=Papirus-Dark
EOF

# 2. LightDM Greeter (tela de login ultra-dark indigo/roxo com wallpaper + emblema mariposa)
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

# 3. Terminal XFCE translucido com paleta dark indigo-roxo + azul Kali
mkdir -pv /root/.config/xfce4/terminal
cat > /root/.config/xfce4/terminal/terminalrc << 'EOF'
[Configuration]
BackgroundMode=TERMINAL_BACKGROUND_TRANSPARENT
BackgroundDarkness=0.92
ColorBackground=#06060D
ColorForeground=#E2E8F0
ColorCursor=#8A7CFF
ColorSelectionBackground=#5E4AE3
ColorPalette=#06060D;#FF2A6D;#00F5D4;#F9C74F;#2D7FF9;#5E4AE3;#00D4FF;#E2E8F0;#1E223A;#FF4D8D;#52FFE8;#FFD166;#4D96FF;#8A7CFF;#5CE1FF;#FFFFFF
FontName=Monospace 11
MiscMenubarDefault=FALSE
ScrollingBar=TERMINAL_SCROLLBAR_NONE
EOF

echo "=== Tema grafico SyrakOS Dark Indigo-Purple aplicado com sucesso ==="
