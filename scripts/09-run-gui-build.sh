#!/usr/bin/env bash
set -euo pipefail

export LFS=/mnt/lfs
REPO=/mnt/c/Users/arthur.almeida/Documents/MeuLinuxLFS

mountpoint -q "$LFS/dev"     || mount -v --bind /dev "$LFS/dev"
mountpoint -q "$LFS/dev/pts" || mount -vt devpts devpts -o gid=5,mode=0620 "$LFS/dev/pts"
mountpoint -q "$LFS/proc"    || mount -vt proc proc "$LFS/proc"
mountpoint -q "$LFS/sys"     || mount -vt sysfs sysfs "$LFS/sys"
mountpoint -q "$LFS/run"     || mount -vt tmpfs tmpfs "$LFS/run"

tr -d '\r' < "$REPO/scripts/09b-build-gui.sh" > "$LFS/sources/09b-build-gui.sh"
chmod +x "$LFS/sources/09b-build-gui.sh"

chroot "$LFS" /usr/bin/env -i \
    HOME=/root \
    TERM="${TERM:-xterm}" \
    PATH=/usr/bin:/usr/sbin \
    MAKEFLAGS="-j$(nproc)" \
    /bin/bash /sources/09b-build-gui.sh
