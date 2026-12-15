#!/usr/bin/env bash
# Corrige drivers de video/framebuffer do Kernel 6.16.1 (VMSVGA + VBoxVideo + DRM_FBDEV_EMULATION + SimpleFB)
# e atualiza /etc/profile + imagem de disco + ISO Live.
set -euo pipefail

export LFS=/mnt/lfs
REPO=/mnt/c/Users/arthur.almeida/Documents/MeuLinuxLFS

mountpoint -q "$LFS/dev"     || mount -v --bind /dev "$LFS/dev"
mountpoint -q "$LFS/dev/pts" || mount -vt devpts devpts -o gid=5,mode=0620 "$LFS/dev/pts"
mountpoint -q "$LFS/proc"    || mount -vt proc proc "$LFS/proc"
mountpoint -q "$LFS/sys"     || mount -vt sysfs sysfs "$LFS/sys"
mountpoint -q "$LFS/run"     || mount -vt tmpfs tmpfs "$LFS/run"

# 1. Recompilar Kernel 6.16.1 com DRM_VMWGFX + DRM_VBOXVIDEO + DRM_FBDEV_EMULATION + SimpleFB
chroot "$LFS" /usr/bin/env -i HOME=/root PATH=/usr/bin:/usr/sbin MAKEFLAGS="-j$(nproc)" /bin/bash -c '
  set -euo pipefail
  echo ">>> Recompilando Kernel 6.16.1 com drivers de video/fbdev completos..."
  mkdir -p /sources/build-kernel-fix
  rm -rf /sources/build-kernel-fix/*
  cd /sources/build-kernel-fix
  tar -xf /sources/linux-6.16.1.tar.xz
  cd linux-6.16.1
  cp /boot/config-6.16.1 .config

  ./scripts/config --enable CONFIG_FB
  ./scripts/config --enable CONFIG_FB_VESA
  ./scripts/config --enable CONFIG_FB_EFI
  ./scripts/config --enable CONFIG_FB_SIMPLE
  ./scripts/config --enable CONFIG_SYSFB
  ./scripts/config --enable CONFIG_SYSFB_SIMPLEFB
  ./scripts/config --enable CONFIG_FRAMEBUFFER_CONSOLE
  ./scripts/config --enable CONFIG_DRM
  ./scripts/config --enable CONFIG_DRM_FBDEV_EMULATION
  ./scripts/config --enable CONFIG_DRM_VBOXVIDEO
  ./scripts/config --enable CONFIG_DRM_VMWGFX
  ./scripts/config --enable CONFIG_DRM_BOCHS
  ./scripts/config --enable CONFIG_INPUT_EVDEV
  ./scripts/config --enable CONFIG_SQUASHFS
  ./scripts/config --enable CONFIG_SQUASHFS_XZ
  ./scripts/config --enable CONFIG_SQUASHFS_ZSTD
  ./scripts/config --enable CONFIG_OVERLAY_FS
  ./scripts/config --enable CONFIG_ISO9660_FS
  ./scripts/config --enable CONFIG_BLK_DEV_SR
  ./scripts/config --enable CONFIG_BLK_DEV_LOOP
  ./scripts/config --disable CONFIG_WERROR

  make olddefconfig
  make
  make modules_install
  cp -fv arch/x86/boot/bzImage /boot/vmlinuz-6.16.1-lfs-12.4-systemd
  cp -fv System.map /boot/System.map-6.16.1
  cp -fv .config /boot/config-6.16.1
  rm -rf /sources/build-kernel-fix/*

  # Verificar opcoes ativas
  grep -E "CONFIG_(DRM_VMWGFX|DRM_VBOXVIDEO|DRM_FBDEV_EMULATION|FB_SIMPLE|SYSFB_SIMPLEFB|FB_VESA)=" /boot/config-6.16.1

  # Atualizar /etc/profile sem exec startx (evita loop de login se Xorg falhar)
  sed -i "/# Inicia interface grafica SyrakOS/,+5d" /etc/profile
  cat >> /etc/profile << "EOF"

# Inicia interface grafica SyrakOS automaticamente no tty1
if [ -z "${DISPLAY:-}" ] && [ "$(tty 2>/dev/null)" = "/dev/tty1" ] && command -v startx >/dev/null 2>&1; then
  startx >/var/log/syrakos-xorg.log 2>&1 || echo "Aviso: Xorg falhou — veja /var/log/syrakos-xorg.log"
fi
EOF
'

# 2. Regerar imagem de disco bootavel e ISO Live
tr -d '\r' < "$REPO/scripts/07-build-disk-image.sh" | bash
tr -d '\r' < "$REPO/scripts/07b-build-iso.sh" | bash
echo "=== KERNEL FBDEV/VMSVGA + IMAGEM + ISO ATUALIZADOS ==="
