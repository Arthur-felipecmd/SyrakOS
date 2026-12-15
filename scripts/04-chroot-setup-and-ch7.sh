#!/usr/bin/env bash
set -euo pipefail

export LFS=/mnt/lfs

# 7.2 Changing Ownership
chown --from lfs -R root:root "$LFS"/{usr,lib,var,etc,bin,sbin,tools}
case $(uname -m) in
  x86_64) chown --from lfs -R root:root "$LFS/lib64" ;;
esac

# 7.3 Preparing Virtual Kernel File Systems
mkdir -pv "$LFS"/{dev,proc,sys,run}

mountpoint -q "$LFS/dev"     || mount -v --bind /dev "$LFS/dev"
mountpoint -q "$LFS/dev/pts" || mount -vt devpts devpts -o gid=5,mode=0620 "$LFS/dev/pts"
mountpoint -q "$LFS/proc"    || mount -vt proc proc "$LFS/proc"
mountpoint -q "$LFS/sys"     || mount -vt sysfs sysfs "$LFS/sys"
mountpoint -q "$LFS/run"     || mount -vt tmpfs tmpfs "$LFS/run"

if [ -h "$LFS/dev/shm" ]; then
  install -v -d -m 1777 "$LFS$(realpath /dev/shm)"
else
  mountpoint -q "$LFS/dev/shm" || mount -vt tmpfs -o nosuid,nodev tmpfs "$LFS/dev/shm"
fi

# Copy inner script into chroot
tr -d '\r' < /mnt/c/Users/arthur.almeida/Documents/MeuLinuxLFS/scripts/04b-inside-ch7.sh > "$LFS/sources/04b-inside-ch7.sh"
chmod +x "$LFS/sources/04b-inside-ch7.sh"

# 7.4 Entering Chroot and running Chapter 7
chroot "$LFS" /usr/bin/env -i \
    HOME=/root \
    TERM="${TERM:-xterm}" \
    PS1='(lfs chroot) \u:\w\$ ' \
    PATH=/usr/bin:/usr/sbin \
    MAKEFLAGS="-j$(nproc)" \
    TESTSUITEFLAGS="-j$(nproc)" \
    /bin/bash /sources/04b-inside-ch7.sh

echo "=== CAPITULO 7 CONCLUIDO ==="
