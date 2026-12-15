#!/usr/bin/env bash
# SyrakOS 2.0 - Etapa 1: Base limpa Debian Trixie amd64 via debootstrap
set -euo pipefail

export DEBIAN_FRONTEND=noninteractive
apt-get update -qq
apt-get install -y -qq debootstrap squashfs-tools xorriso grub-pc-bin grub-efi-amd64-bin grub2-common mtools parted e2fsprogs rsync curl ca-certificates gnupg

ROOTFS="/var/lib/syrakos-v2/rootfs"
mkdir -pv /var/lib/syrakos-v2

if [ ! -f "$ROOTFS/bin/bash" ]; then
  rm -rf "$ROOTFS"
  echo ">>> Criando rootfs base SyrakOS 2.0 (Debian Trixie amd64)..."
  debootstrap --arch=amd64 --variant=minbase \
    --include=systemd,systemd-sysv,udev,dbus,ca-certificates,curl,gnupg,locales,sudo,iproute2,iputils-ping,network-manager \
    trixie "$ROOTFS" http://deb.debian.org/debian
fi

cat > "$ROOTFS/etc/apt/sources.list" << 'EOF'
deb http://deb.debian.org/debian trixie main contrib non-free non-free-firmware
deb http://deb.debian.org/debian-security trixie-security main contrib non-free non-free-firmware
deb http://deb.debian.org/debian trixie-updates main contrib non-free non-free-firmware
EOF

echo "=== ETAPA 1 (DEBOOTSTRAP SYRAKOS 2.0) CONCLUIDA ==="
