#!/usr/bin/env bash
# SyrakOS 2.0 - Etapa 2: Kernel, Xorg (driver acelerado VMware/VMSVGA), XFCE4, Whisker Menu, Papirus Icons, Firefox e Brave
set -euo pipefail

ROOTFS="/var/lib/syrakos-v2/rootfs"

mountpoint -q "$ROOTFS/dev"     || mount --bind /dev "$ROOTFS/dev"
mountpoint -q "$ROOTFS/dev/pts" || mount -t devpts devpts -o gid=5,mode=0620 "$ROOTFS/dev/pts"
mountpoint -q "$ROOTFS/proc"    || mount -t proc proc "$ROOTFS/proc"
mountpoint -q "$ROOTFS/sys"     || mount -t sysfs sysfs "$ROOTFS/sys"
mountpoint -q "$ROOTFS/run"     || mount -t tmpfs tmpfs "$ROOTFS/run"

cp -L /etc/resolv.conf "$ROOTFS/etc/resolv.conf"

# Evitar que servicos tentem iniciar durante apt-get dentro do chroot
cat > "$ROOTFS/usr/sbin/policy-rc.d" << 'EOF'
#!/bin/sh
exit 101
EOF
chmod +x "$ROOTFS/usr/sbin/policy-rc.d"

chroot "$ROOTFS" /usr/bin/env -i \
  HOME=/root TERM=xterm PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
  DEBIAN_FRONTEND=noninteractive \
  /bin/bash -c '
set -euo pipefail

# Locales PT-BR e EN-US
sed -i "s/# pt_BR.UTF-8 UTF-8/pt_BR.UTF-8 UTF-8/" /etc/locale.gen
sed -i "s/# en_US.UTF-8 UTF-8/en_US.UTF-8 UTF-8/" /etc/locale.gen
locale-gen
update-locale LANG=pt_BR.UTF-8

apt-get update -qq

echo ">>> Instalando Kernel Linux, Xorg (driver VMSVGA acelerado), XFCE4, Whisker Menu, Papirus Icons e Firefox..."
apt-get install -y --no-install-recommends \
  linux-image-amd64 initramfs-tools firmware-linux-free \
  xorg xserver-xorg-video-vmware xserver-xorg-video-fbdev xserver-xorg-video-vesa xserver-xorg-input-all \
  dbus-x11 x11-xserver-utils mesa-utils libgl1-mesa-dri feh \
  xfce4 xfwm4 xfce4-panel xfce4-session xfdesktop4 xfce4-settings xfconf xfce4-appfinder \
  xfce4-whiskermenu-plugin xfce4-terminal xfce4-taskmanager xfce4-screenshooter \
  thunar thunar-volman gvfs-backends \
  lightdm lightdm-gtk-greeter \
  network-manager-gnome pulseaudio pavucontrol \
  papirus-icon-theme arc-theme adwaita-icon-theme librsvg2-common \
  fonts-jetbrains-mono fonts-dejavu fonts-noto-color-emoji \
  firefox-esr firefox-esr-l10n-pt-br \
  fastfetch htop btop tmux ranger vim nano git wget curl unzip zip p7zip-full

echo ">>> Adicionando repositorio oficial do Brave Browser..."
curl -4 -fsSLo /usr/share/keyrings/brave-browser-archive-keyring.gpg https://brave-browser-apt-release.s3.brave.com/brave-browser-archive-keyring.gpg
echo "deb [signed-by=/usr/share/keyrings/brave-browser-archive-keyring.gpg arch=amd64] https://brave-browser-apt-release.s3.brave.com/ stable main" > /etc/apt/sources.list.d/brave-browser-release.list
apt-get update -qq
apt-get install -y --no-install-recommends brave-browser

# Wrapper inteligente para Brave funcionar tanto com usuario normal quanto como root (--no-sandbox se uid=0)
cat > /usr/local/bin/brave-syrakos << "EOFBRAVE"
#!/usr/bin/env bash
if [ "$(id -u)" -eq 0 ]; then
  exec /usr/bin/brave-browser --no-sandbox --test-type "$@"
else
  exec /usr/bin/brave-browser "$@"
fi
EOFBRAVE
chmod +x /usr/local/bin/brave-syrakos

# Atualizar .desktop do Brave para usar o wrapper inteligente
if [ -f /usr/share/applications/brave-browser.desktop ]; then
  sed -i "s|/usr/bin/brave-browser-stable|/usr/local/bin/brave-syrakos|g; s|/usr/bin/brave-browser|/usr/local/bin/brave-syrakos|g" /usr/share/applications/brave-browser.desktop
fi

apt-get clean
'

rm -f "$ROOTFS/usr/sbin/policy-rc.d"
echo "=== ETAPA 2 (XFCE4 + FIREFOX + BRAVE) CONCLUIDA ==="
