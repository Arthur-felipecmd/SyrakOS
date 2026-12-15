#!/usr/bin/env bash
set -euo pipefail

export LFS=/mnt/lfs
SCRIPT_NAME="${1:?Informe 05a-ch8-core.sh ou 05b-ch8-system.sh}"

mountpoint -q "$LFS/dev"     || mount -v --bind /dev "$LFS/dev"
mountpoint -q "$LFS/dev/pts" || mount -vt devpts devpts -o gid=5,mode=0620 "$LFS/dev/pts"
mountpoint -q "$LFS/proc"    || mount -vt proc proc "$LFS/proc"
mountpoint -q "$LFS/sys"     || mount -vt sysfs sysfs "$LFS/sys"
mountpoint -q "$LFS/run"     || mount -vt tmpfs tmpfs "$LFS/run"

tr -d '\r' < "/mnt/c/Users/arthur.almeida/Documents/MeuLinuxLFS/scripts/$SCRIPT_NAME" > "$LFS/sources/$SCRIPT_NAME"
chmod +x "$LFS/sources/$SCRIPT_NAME"

chroot "$LFS" /usr/bin/env -i \
    HOME=/root \
    TERM="${TERM:-xterm}" \
    PS1='(lfs chroot) \u:\w\$ ' \
    PATH=/usr/bin:/usr/sbin \
    MAKEFLAGS="-j$(nproc)" \
    TESTSUITEFLAGS="-j$(nproc)" \
    /bin/bash "/sources/$SCRIPT_NAME"
