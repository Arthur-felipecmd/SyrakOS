#!/usr/bin/env bash
# SyrakOS 2.0 - Etapa 5: Gera Disco Bootavel (.img -> .vdi) e ISO Live Hibrida (BIOS + UEFI)
set -euo pipefail

ROOTFS="/var/lib/syrakos-v2/rootfs"
WORK="/var/lib/syrakos-v2/build"
IMG_PATH="$WORK/SyrakOS-2.0.img"
MNT_IMG="/mnt/syrakos-v2-img"
REPO="/mnt/c/Users/arthur.almeida/Documents/MeuLinuxLFS"
BRAND_SRC="$REPO/branding"
OUT_IMG="$REPO/SyrakOS-1.0.img"
OUT_ISO="$REPO/SyrakOS-1.0-x86_64.iso"

mkdir -pv "$WORK" "$MNT_IMG"

# Desmontar binds do chroot antes de empacotar
for mp in "$ROOTFS/dev/pts" "$ROOTFS/dev" "$ROOTFS/proc" "$ROOTFS/sys" "$ROOTFS/run"; do
  umount -lf "$mp" 2>/dev/null || true
done

VMLINUZ=$(ls "$ROOTFS"/boot/vmlinuz-* | sort -V | tail -n1)
INITRD=$(ls "$ROOTFS"/boot/initrd.img-* | sort -V | tail -n1)
KVER=$(basename "$VMLINUZ" | sed 's/^vmlinuz-//')
echo ">>> Kernel detectado: $KVER"

# === PARTE A: IMAGEM DE DISCO 16 GB PARA VIRTUALBOX (.VDI) ===
rm -f "$IMG_PATH"
truncate -s 16G "$IMG_PATH"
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

mkfs.ext4 -F -L SYRAKOS "$LOOP_PART"
mount "$LOOP_PART" "$MNT_IMG"

echo ">>> Copiando SyrakOS 2.0 para imagem de disco..."
rsync -aHAX --numeric-ids \
  --exclude='/dev/*' --exclude='/proc/*' --exclude='/sys/*' --exclude='/run/*' --exclude='/tmp/*' \
  "$ROOTFS/" "$MNT_IMG/"

mkdir -pv "$MNT_IMG"/{dev,proc,sys,run,tmp,boot/grub}
chmod 1777 "$MNT_IMG/tmp"

UUID=$(blkid -s UUID -o value "$LOOP_PART")
echo "UUID=$UUID   /   ext4   defaults,noatime   0   1" > "$MNT_IMG/etc/fstab"

cp -fv "$BRAND_SRC/syrakos-wallpaper.png" "$MNT_IMG/boot/grub/syrakos-wallpaper.png"
[ -f /usr/share/grub/unicode.pf2 ] && cp -fv /usr/share/grub/unicode.pf2 "$MNT_IMG/boot/grub/unicode.pf2"

cat > "$MNT_IMG/boot/grub/grub.cfg" << EOF
set default=0
set timeout=2

insmod part_msdos
insmod ext2
insmod all_video
insmod gfxterm
insmod png

search --no-floppy --fs-uuid --set=root $UUID

if loadfont /boot/grub/unicode.pf2 ; then
  set gfxmode=1280x800x32,1024x768x32,auto
  set gfxpayload=keep
  terminal_output gfxterm
  background_image /boot/grub/syrakos-wallpaper.png
fi

set menu_color_normal=light-magenta/black
set menu_color_highlight=white/magenta

menuentry "SyrakOS 2.1 // Cyber Purple Edition (Linux $KVER)" {
    linux /boot/vmlinuz-$KVER root=UUID=$UUID rw quiet splash net.ifnames=0 biosdevname=0
    initrd /boot/initrd.img-$KVER
}
EOF

/usr/sbin/grub-install --target=i386-pc \
  --boot-directory="$MNT_IMG/boot" \
  --modules="part_msdos ext2 normal biosdisk search search_fs_uuid all_video gfxterm png" \
  --force "$LOOP_DISK"

sync
umount "$MNT_IMG"
losetup -d "$LOOP_PART"
losetup -d "$LOOP_DISK"
trap - EXIT

cp -fv "$IMG_PATH" "$OUT_IMG"
rm -f "$IMG_PATH"
echo ">>> Imagem de disco copiada para $OUT_IMG"

# === PARTE B: ISO LIVE HIBRIDA (BIOS + UEFI) ===
ISO_DIR="$WORK/iso"
rm -rf "$ISO_DIR"
mkdir -pv "$ISO_DIR"/{boot/grub,live}

# Instalar live-boot temporariamente apenas para gerar o initrd Live da ISO
mount --bind /dev "$ROOTFS/dev"
mount -t proc proc "$ROOTFS/proc"
mount -t sysfs sysfs "$ROOTFS/sys"
chroot "$ROOTFS" /usr/bin/env -i HOME=/root PATH=/usr/sbin:/usr/bin:/sbin:/bin DEBIAN_FRONTEND=noninteractive \
  apt-get install -y --no-install-recommends live-boot live-boot-initramfs-tools
chroot "$ROOTFS" /usr/bin/env -i HOME=/root PATH=/usr/sbin:/usr/bin:/sbin:/bin update-initramfs -u -k "$KVER"
umount -lf "$ROOTFS/dev" "$ROOTFS/proc" "$ROOTFS/sys" 2>/dev/null || true

cp -fv "$ROOTFS/boot/vmlinuz-$KVER" "$ISO_DIR/live/vmlinuz"
cp -fv "$ROOTFS/boot/initrd.img-$KVER" "$ISO_DIR/live/initrd.img"

echo ">>> Compactando SyrakOS 2.0 em SquashFS para a ISO Live..."
mksquashfs "$ROOTFS" "$ISO_DIR/live/filesystem.squashfs" \
  -comp zstd -Xcompression-level 6 -noappend \
  -e dev proc sys run tmp boot/vmlinuz* boot/initrd.img*

cp -fv "$BRAND_SRC/syrakos-wallpaper.png" "$ISO_DIR/boot/grub/syrakos-wallpaper.png"
[ -f /usr/share/grub/unicode.pf2 ] && cp -fv /usr/share/grub/unicode.pf2 "$ISO_DIR/boot/grub/unicode.pf2"

cat > "$ISO_DIR/boot/grub/grub.cfg" << 'EOF'
set default=0
set timeout=3

insmod all_video
insmod gfxterm
insmod png
insmod iso9660

if loadfont /boot/grub/unicode.pf2 ; then
  set gfxmode=1280x800x32,1024x768x32,auto
  set gfxpayload=keep
  terminal_output gfxterm
  background_image /boot/grub/syrakos-wallpaper.png
fi

set menu_color_normal=light-magenta/black
set menu_color_highlight=white/magenta

menuentry "SyrakOS 2.1 Live // Cyber Purple Edition" {
    linux /live/vmlinuz boot=live components quiet splash
    initrd /live/initrd.img
}
EOF

grub-mkrescue -o "$OUT_ISO" "$ISO_DIR" -- -volid SYRAKOS_2_LIVE
rm -rf "$ISO_DIR"
ls -lh "$OUT_ISO"
echo "=== SYRAKOS 2.0 DISCO + ISO LIVE GERADOS COM SUCESSO ==="
