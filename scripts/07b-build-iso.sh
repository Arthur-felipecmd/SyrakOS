#!/usr/bin/env bash
# Gera a ISO Live bootavel SyrakOS-1.0-x86_64.iso (BIOS + UEFI via grub-mkrescue + squashfs + overlayfs)
set -euo pipefail

export LFS=/mnt/lfs
WORK=/var/lib/syrakos/iso-build
ISO_ROOT="$WORK/iso"
INITRD_DIR="$WORK/initrd"
BRAND_SRC=/mnt/c/Users/arthur.almeida/Documents/MeuLinuxLFS/branding
OUT_ISO=/mnt/c/Users/arthur.almeida/Documents/MeuLinuxLFS/SyrakOS-1.0-x86_64.iso

# 1. Instalar ferramentas de ISO no host Debian WSL2
export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq squashfs-tools xorriso mtools grub-pc-bin grub-efi-amd64-bin grub2-common grub-common busybox-static cpio

# 2. Garantir SquashFS + OverlayFS + ISO9660 + SR + Loop no Kernel 6.16.1
if ! grep -q '^CONFIG_SQUASHFS=y' "$LFS/boot/config-6.16.1" || ! grep -q '^CONFIG_OVERLAY_FS=y' "$LFS/boot/config-6.16.1"; then
  echo ">>> Habilitando SquashFS, OverlayFS, ISO9660 e CD-ROM no Kernel 6.16.1..."
  chroot "$LFS" /usr/bin/env -i HOME=/root PATH=/usr/bin:/usr/sbin MAKEFLAGS="-j$(nproc)" /bin/bash -c '
    set -euo pipefail
    mkdir -p /sources/build-kernel-iso
    rm -rf /sources/build-kernel-iso/*
    cd /sources/build-kernel-iso
    tar -xf /sources/linux-6.16.1.tar.xz
    cd linux-6.16.1
    cp /boot/config-6.16.1 .config
    ./scripts/config --enable CONFIG_SQUASHFS
    ./scripts/config --enable CONFIG_SQUASHFS_XZ
    ./scripts/config --enable CONFIG_SQUASHFS_ZSTD
    ./scripts/config --enable CONFIG_OVERLAY_FS
    ./scripts/config --enable CONFIG_ISO9660_FS
    ./scripts/config --enable CONFIG_JOLIET
    ./scripts/config --enable CONFIG_ZISOFS
    ./scripts/config --enable CONFIG_BLK_DEV_SR
    ./scripts/config --enable CONFIG_BLK_DEV_LOOP
    ./scripts/config --enable CONFIG_BLK_DEV_INITRD
    ./scripts/config --enable CONFIG_RD_GZIP
    make olddefconfig
    make
    make modules_install
    cp -fv arch/x86/boot/bzImage /boot/vmlinuz-6.16.1-lfs-12.4-systemd
    cp -fv .config /boot/config-6.16.1
    rm -rf /sources/build-kernel-iso/*
  '
fi

# 3. Preparar estrutura da ISO
rm -rf "$WORK"
mkdir -pv "$ISO_ROOT"/{boot/grub,live} "$INITRD_DIR"/{bin,sbin,etc,proc,sys,dev,mnt/iso,mnt/squash,mnt/overlay,newroot}

# 4. Compactar rootfs do SyrakOS em SquashFS
echo ">>> Gerando filesystem.squashfs do SyrakOS..."
mksquashfs "$LFS" "$ISO_ROOT/live/filesystem.squashfs" \
  -comp zstd -Xcompression-level 6 -noappend \
  -e dev proc sys run tmp sources boot/vmlinuz* boot/System.map* boot/config*

# 5. Construir initramfs minimo para montar a ISO Live com OverlayFS
cp -v /bin/busybox "$INITRD_DIR/bin/busybox"
for cmd in sh mount umount mkdir sleep switch_root blkid ls cat echo mknod; do
  ln -sf busybox "$INITRD_DIR/bin/$cmd"
done

cat > "$INITRD_DIR/init" << 'EOF'
#!/bin/sh
export PATH=/bin:/sbin
mount -t proc proc /proc
mount -t sysfs sysfs /sys
mount -t devtmpfs devtmpfs /dev

echo ">>> SyrakOS 1.0 Live Init: procurando midia SYRAKOS_LIVE..."
LIVE_DEV=""
for i in 1 2 3 4 5 6 7 8 9 10; do
  for d in /dev/sr0 /dev/sr1 /dev/cdrom /dev/sda /dev/sda1 /dev/sdb /dev/sdb1 /dev/vda /dev/vdb; do
    [ -b "$d" ] || continue
    if mount -o ro "$d" /mnt/iso 2>/dev/null; then
      if [ -f /mnt/iso/live/filesystem.squashfs ]; then
        LIVE_DEV="$d"
        break 2
      fi
      umount /mnt/iso 2>/dev/null
    fi
  done
  sleep 1
done

if [ -z "$LIVE_DEV" ]; then
  echo "ERRO: Midia SyrakOS Live nao encontrada! Abrindo shell de emergencia..."
  exec /bin/sh
fi

mount -t squashfs -o ro /mnt/iso/live/filesystem.squashfs /mnt/squash
mount -t tmpfs tmpfs /mnt/overlay
mkdir -p /mnt/overlay/upper /mnt/overlay/work
mount -t overlay overlay -o lowerdir=/mnt/squash,upperdir=/mnt/overlay/upper,workdir=/mnt/overlay/work /newroot

mkdir -p /newroot/dev /newroot/proc /newroot/sys /newroot/run /newroot/tmp
# Remover /etc/fstab de disco fixo no modo Live para nao bloquear boot buscando /dev/sda1
echo "# SyrakOS Live Mode (OverlayFS in RAM)" > /newroot/etc/fstab

umount /proc /sys
exec switch_root /newroot /sbin/init
EOF
chmod +x "$INITRD_DIR/init"

(cd "$INITRD_DIR" && find . -print0 | cpio --null -ov --format=newc | gzip -9 > "$ISO_ROOT/boot/initrd.img")

# 6. Copiar Kernel e GRUB grafico da ISO
cp -fv "$LFS/boot/vmlinuz-6.16.1-lfs-12.4-systemd" "$ISO_ROOT/boot/vmlinuz"
cp -fv "$BRAND_SRC/syrakos-wallpaper.png" "$ISO_ROOT/boot/grub/syrakos-wallpaper.png"
[ -f /usr/share/grub/unicode.pf2 ] && cp -fv /usr/share/grub/unicode.pf2 "$ISO_ROOT/boot/grub/unicode.pf2"

cat > "$ISO_ROOT/boot/grub/grub.cfg" << 'EOF'
set default=0
set timeout=5

insmod all_video
insmod gfxterm
insmod png
insmod iso9660

if loadfont /boot/grub/unicode.pf2 ; then
  set gfxmode=1024x768x32,1024x768,auto
  set gfxpayload=keep
  terminal_output gfxterm
  background_image /boot/grub/syrakos-wallpaper.png
fi

set menu_color_normal=light-magenta/black
set menu_color_highlight=white/magenta
set color_normal=light-magenta/black

menuentry "SyrakOS 1.0 Live // Dark Indigo Cyber Edition (Linux 6.16.1)" {
    linux /boot/vmlinuz quiet
    initrd /boot/initrd.img
}

menuentry "SyrakOS 1.0 Live (Verbose / Debug)" {
    linux /boot/vmlinuz
    initrd /boot/initrd.img
}
EOF

# 7. Gerar ISO hibrida bootavel (BIOS + UEFI)
echo ">>> Gerando $OUT_ISO..."
grub-mkrescue -o "$OUT_ISO" "$ISO_ROOT" -- -volid SYRAKOS_LIVE

ls -lh "$OUT_ISO"
echo "=== ISO BOOTAVEL SyrakOS-1.0-x86_64.iso GERADA COM SUCESSO ==="
