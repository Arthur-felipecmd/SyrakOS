#!/usr/bin/env bash
set -euo pipefail

export LFS=/mnt/lfs
IMG_DIR=/var/lib/syrakos
IMG_PATH="$IMG_DIR/SyrakOS-1.0.img"
MNT_IMG=/mnt/syrakos-img
BRAND_SRC=/mnt/c/Users/arthur.almeida/Documents/MeuLinuxLFS/branding

mkdir -pv "$IMG_DIR" "$MNT_IMG"

# Garantir grub-pc-bin + grub2-common no host Debian para instalar o MBR no disco virtual
if [ ! -x /usr/sbin/grub-install ] || [ ! -d /usr/lib/grub/i386-pc ]; then
  export DEBIAN_FRONTEND=noninteractive
  apt-get update -qq
  apt-get install -y -qq grub-pc-bin grub2-common grub-common
fi

# Copiar branding, apps graficos Kali-style e tema hacker para dentro do sistema SyrakOS
THEME_SRC=/mnt/c/Users/arthur.almeida/Documents/MeuLinuxLFS/theme
APPS_SRC=/mnt/c/Users/arthur.almeida/Documents/MeuLinuxLFS/apps
SCRIPTS_SRC=/mnt/c/Users/arthur.almeida/Documents/MeuLinuxLFS/scripts
mkdir -pv "$LFS/usr/share/backgrounds/syrakos" "$LFS/usr/share/pixmaps" "$LFS/etc/syrakos/theme"
cp -fv "$BRAND_SRC/syrakos-wallpaper.png" "$LFS/usr/share/backgrounds/syrakos/syrakos-wallpaper.png"
cp -fv "$BRAND_SRC/syrakos-logo.png"      "$LFS/usr/share/backgrounds/syrakos/syrakos-logo.png"
cp -fv "$BRAND_SRC/syrakos-icon-28.png"   "$LFS/usr/share/backgrounds/syrakos/syrakos-icon-28.png"
cp -fv "$BRAND_SRC/syrakos-icon-64.png"   "$LFS/usr/share/backgrounds/syrakos/syrakos-icon-64.png"
cp -fv "$BRAND_SRC/syrakos-logo.png"      "$LFS/usr/share/pixmaps/syrakos-logo.png"
tr -d '\r' < "$THEME_SRC/syrakfetch" > "$LFS/usr/bin/syrakfetch"
chmod +x "$LFS/usr/bin/syrakfetch"

for app in syrak-panel syrak-hub syrak-files; do
  if [ -f "$APPS_SRC/$app.py" ]; then
    tr -d '\r' < "$APPS_SRC/$app.py" > "$LFS/usr/bin/$app"
    chmod +x "$LFS/usr/bin/$app"
  fi
done

# Configurar Fluxbox sem toolbar antiga (substituida pelo SyrakOS Kali Panel no topo)
if [ -d "$LFS/root/.fluxbox" ]; then
  sed -i '/toolbar.visible/d' "$LFS/root/.fluxbox/init"
  echo "session.screen0.toolbar.visible: false" >> "$LFS/root/.fluxbox/init"
fi

# Atualizar .xinitrc para subir xcompmgr + nova Mariposa v2 + SyrakOS Kali Panel + Terminal
cat > "$LFS/root/.xinitrc" << 'EOF'
#!/bin/sh
xrdb -merge /root/.Xresources
if command -v xcompmgr >/dev/null 2>&1; then
  xcompmgr -c -f -D 4 &
fi
if [ -f /usr/share/backgrounds/syrakos/syrakos-wallpaper.png ]; then
  feh --bg-fill /usr/share/backgrounds/syrakos/syrakos-wallpaper.png &
else
  xsetroot -solid "#06060D"
fi
if [ -x /usr/bin/syrak-panel ]; then
  (sleep 1 && syrak-panel) &
fi
(sleep 2 && xterm -geometry 96x25+40+60 -title "SyrakOS // Terminal") &
exec startfluxbox
EOF
chmod +x "$LFS/root/.xinitrc"

cp -fv "$THEME_SRC/syrakos-palette.conf"  "$LFS/etc/syrakos/theme/syrakos-palette.conf"
cp -fv "$THEME_SRC/gtk-cyber-purple.css"  "$LFS/etc/syrakos/theme/gtk-cyber-purple.css"
tr -d '\r' < "$SCRIPTS_SRC/08-blfs-desktop-theme.sh" > "$LFS/etc/syrakos/apply-desktop-theme.sh"
chmod +x "$LFS/etc/syrakos/apply-desktop-theme.sh"

# Criar imagem de disco raw de 12 GB (sparse) com tabela MBR + 1 particao ext4 bootavel
rm -f "$IMG_PATH"
truncate -s 12G "$IMG_PATH"
parted -s "$IMG_PATH" mklabel msdos
parted -s "$IMG_PATH" mkpart primary ext4 1MiB 100%
parted -s "$IMG_PATH" set 1 boot on

LOOP_DISK=$(losetup --find --show "$IMG_PATH")
LOOP_PART=$(losetup --find --show --offset $((2048*512)) "$IMG_PATH")

cleanup() {
  set +e
  umount "$MNT_IMG" 2>/dev/null || true
  losetup -d "$LOOP_PART" 2>/dev/null || true
  losetup -d "$LOOP_DISK" 2>/dev/null || true
}
trap cleanup EXIT

echo ">>> Formatando particao ext4 em $LOOP_PART..."
mkfs.ext4 -F -L SYRAKOS "$LOOP_PART"
mount "$LOOP_PART" "$MNT_IMG"

echo ">>> Copiando sistema SyrakOS (/mnt/lfs -> imagem bootavel)..."
rsync -aHAX --numeric-ids \
  --exclude='/dev/*' \
  --exclude='/proc/*' \
  --exclude='/sys/*' \
  --exclude='/run/*' \
  --exclude='/tmp/*' \
  --exclude='/sources/*' \
  "$LFS/" "$MNT_IMG/"

mkdir -pv "$MNT_IMG"/{dev,proc,sys,run,tmp}
chmod 1777 "$MNT_IMG/tmp"

# Garantir grub.cfg com fundo grafico SyrakOS e tema roxo cyber
mkdir -pv "$MNT_IMG/boot/grub"
cp -fv "$BRAND_SRC/syrakos-wallpaper.png" "$MNT_IMG/boot/grub/syrakos-wallpaper.png"
if [ -f /usr/share/grub/unicode.pf2 ]; then
  cp -fv /usr/share/grub/unicode.pf2 "$MNT_IMG/boot/grub/unicode.pf2"
fi

cat > "$MNT_IMG/boot/grub/grub.cfg" << 'EOF'
set default=0
set timeout=5

insmod part_msdos
insmod ext2
insmod all_video
insmod gfxterm
insmod png

set root=(hd0,msdos1)

if loadfont /boot/grub/unicode.pf2 ; then
  set gfxmode=1024x768x32,1024x768,auto
  set gfxpayload=keep
  terminal_output gfxterm
  background_image /boot/grub/syrakos-wallpaper.png
fi

set menu_color_normal=light-magenta/black
set menu_color_highlight=white/magenta
set color_normal=light-magenta/black

menuentry "SyrakOS 1.0 // Cyber Purple Edition (Linux 6.16.1)" {
    linux /boot/vmlinuz-6.16.1-lfs-12.4-systemd root=/dev/sda1 ro
}
EOF

echo ">>> Instalando GRUB (i386-pc MBR) em $LOOP_DISK..."
/usr/sbin/grub-install --target=i386-pc \
  --boot-directory="$MNT_IMG/boot" \
  --modules="part_msdos ext2 normal biosdisk all_video gfxterm png" \
  --force "$LOOP_DISK"

sync
echo ">>> Copiando imagem raw para o Windows..."
cp -fv "$IMG_PATH" /mnt/c/Users/arthur.almeida/Documents/MeuLinuxLFS/SyrakOS-1.0.img
echo "=== IMAGEM BOOTAVEL SyrakOS-1.0.img GERADA COM SUCESSO ==="
