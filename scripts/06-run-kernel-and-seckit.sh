#!/usr/bin/env bash
set -euo pipefail

export LFS=/mnt/lfs
REPO=/mnt/c/Users/arthur.almeida/Documents/MeuLinuxLFS

if [ -f "$REPO/.env.local" ]; then
  # shellcheck disable=SC1090
  source <(tr -d '\r' < "$REPO/.env.local")
fi

mountpoint -q "$LFS/dev"     || mount -v --bind /dev "$LFS/dev"
mountpoint -q "$LFS/dev/pts" || mount -vt devpts devpts -o gid=5,mode=0620 "$LFS/dev/pts"
mountpoint -q "$LFS/proc"    || mount -vt proc proc "$LFS/proc"
mountpoint -q "$LFS/sys"     || mount -vt sysfs sysfs "$LFS/sys"
mountpoint -q "$LFS/run"     || mount -vt tmpfs tmpfs "$LFS/run"

tr -d '\r' < "$REPO/scripts/06-config-and-kernel.sh" > "$LFS/sources/06-config-and-kernel.sh"
tr -d '\r' < "$REPO/scripts/06b-kali-tools.sh"       > "$LFS/sources/06b-kali-tools.sh"
chmod +x "$LFS/sources/06-config-and-kernel.sh" "$LFS/sources/06b-kali-tools.sh"

chroot "$LFS" /usr/bin/env -i \
    HOME=/root \
    TERM="${TERM:-xterm}" \
    PATH=/usr/bin:/usr/sbin \
    MAKEFLAGS="-j$(nproc)" \
    SYRAKOS_ROOT_PASS="${SYRAKOS_ROOT_PASS:-syrakos}" \
    /bin/bash -c "/sources/06-config-and-kernel.sh && /sources/06b-kali-tools.sh"
