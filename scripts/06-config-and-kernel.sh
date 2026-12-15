#!/usr/bin/env bash
set -euo pipefail

export MAKEFLAGS="-j$(nproc)"
STAMP_DIR="/sources/.stamps"
mkdir -p "$STAMP_DIR"

# === CAPITULO 9: CONFIGURACAO DO SISTEMA ===
if [ ! -f "$STAMP_DIR/ch9-config.done" ]; then
  echo ">>> Configurando sistema base (LFS 12.4 systemd)..."

  # Rede automatica via systemd-networkd (DHCP em qualquer interface Ethernet)
  mkdir -pv /etc/systemd/network
  cat > /etc/systemd/network/10-ether-dhcp.network << 'EOF'
[Match]
Name=en* eth*

[Network]
DHCP=yes
EOF

  # DNS via systemd-resolved (stub ou fallback publico)
  cat > /etc/resolv.conf << 'EOF'
nameserver 1.1.1.1
nameserver 8.8.8.8
EOF

  # Hostname
  echo "syrakos" > /etc/hostname

  # Hosts
  cat > /etc/hosts << 'EOF'
127.0.0.1 localhost
127.0.1.1 syrakos
::1       localhost ip6-localhost ip6-loopback
EOF

  # Relogio, teclado e locale
  cat > /etc/adjtime << 'EOF'
0.0 0 0.0
0
LOCAL
EOF

  cat > /etc/vconsole.conf << 'EOF'
KEYMAP=br-abnt2
FONT=Lat2-Terminus16
EOF

  cat > /etc/locale.conf << 'EOF'
LANG=pt_BR.UTF-8
EOF

  cat > /etc/inputrc << 'EOF'
set horizontal-scroll-mode Off
set meta-flag On
set input-meta On
set convert-meta Off
set output-meta On
set bell-style none
"\eOd": backward-word
"\eOc": forward-word
"\e[1~": beginning-of-line
"\e[4~": end-of-line
"\e[5~": beginning-of-history
"\e[6~": end-of-history
"\e[3~": delete-char
"\e[2~": quoted-insert
"\eOH": beginning-of-line
"\eOF": end-of-line
"\e[H": beginning-of-line
"\e[F": end-of-line
EOF

  cat > /etc/shells << 'EOF'
/bin/sh
/bin/bash
EOF

  cat > /etc/fstab << 'EOF'
# file system  mount-point    type     options             dump  fsck
/dev/sda1      /              ext4     defaults            1     1
EOF

  cat > /etc/os-release << 'EOF'
NAME="SyrakOS"
VERSION="1.0 (LFS 12.4)"
ID=syrakos
PRETTY_NAME="SyrakOS 1.0 (Linux From Scratch 12.4)"
VERSION_CODENAME="syrakos"
HOME_URL="https://github.com/Arthur-felipecmd"
EOF

  cat > /etc/issue << 'EOF'

  [1;35m        /\             /\
         /  \   _____   /  \
        / /\ \ /     \ / /\ \
       / /  \ V  o o  V /  \ \
      /_/  __\ \  V  / /__  \_\
          /   \_\___/_/   \
         /  /\   | |   /\  \
        /__/  \  | |  /  \__\
               \_|_|_/
  [0m
  [1;35mSyrakOS 1.0[0m  (Linux \r on \m)  |  LFS 12.4 Cyber Edition

EOF
  sed -i 's/\[1;35m/\x1b[1;35m/g; s/\[0m/\x1b[0m/g' /etc/issue

  cat > /etc/profile << 'EOF'
export PATH=/usr/bin:/usr/sbin
export LANG=pt_BR.UTF-8
export TERM=${TERM:-linux}

# Prompt estilo Kali/Arch em roxo azulado (Dark Indigo + Kali Blue)
if [ "$(id -u)" -eq 0 ]; then
  PS1='\[\e[38;5;63m\]┌──(\[\e[38;5;33m\]\u\[\e[38;5;63m\]@\[\e[38;5;99m\]\h\[\e[38;5;63m\])-[\[\e[1;37m\]\w\[\e[38;5;63m\]]\n└─\[\e[38;5;33m\]#\[\e[0m\] '
else
  PS1='\[\e[38;5;63m\]┌──(\[\e[38;5;45m\]\u\[\e[38;5;63m\]@\[\e[38;5;99m\]\h\[\e[38;5;63m\])-[\[\e[1;37m\]\w\[\e[38;5;63m\]]\n└─\[\e[38;5;45m\]$\[\e[0m\] '
fi
export PS1
alias ll='ls -la --color=auto'
alias ls='ls --color=auto'
alias grep='grep --color=auto'
alias ports='ss -tulnp'
alias myip='ip -4 -brief addr'
alias routes='ip route'
alias sysinfo='syrakfetch'
alias clear='clear && syrakfetch'

# Exibe syrakfetch automaticamente em sessoes interativas
if [[ $- == *i* ]] && [ -x /usr/bin/syrakfetch ]; then
  syrakfetch
fi
EOF

  # Senha do root vem de variavel de ambiente SYRAKOS_ROOT_PASS (.env.local fora do Git)
  echo "root:${SYRAKOS_ROOT_PASS:-syrakos}" | chpasswd

  touch "$STAMP_DIR/ch9-config.done"
  echo ">>> [OK] Configuracao do sistema concluida"
fi

# === CAPITULO 10: COMPILACAO DO KERNEL LINUX 6.16.1 ===
if [ ! -f "$STAMP_DIR/ch10-kernel.done" ]; then
  echo ">>> [BUILD] Compilando Kernel Linux 6.16.1 ($(date '+%H:%M:%S'))..."
  mkdir -p /sources/build-kernel
  rm -rf /sources/build-kernel/*
  cd /sources/build-kernel
  tar -xf /sources/linux-6.16.1.tar.xz
  cd linux-6.16.1

  make mrproper
  make x86_64_defconfig

  # Garantir opcoes essenciais para LFS systemd + VirtualBox (AHCI/SATA, PIIX, e1000, VirtIO, ext4, devtmpfs, cgroups)
  ./scripts/config --enable CONFIG_DEVTMPFS
  ./scripts/config --enable CONFIG_DEVTMPFS_MOUNT
  ./scripts/config --enable CONFIG_TMPFS
  ./scripts/config --enable CONFIG_TMPFS_POSIX_ACL
  ./scripts/config --enable CONFIG_EXT4_FS
  ./scripts/config --enable CONFIG_CGROUPS
  ./scripts/config --enable CONFIG_INOTIFY_USER
  ./scripts/config --enable CONFIG_SIGNALFD
  ./scripts/config --enable CONFIG_TIMERFD
  ./scripts/config --enable CONFIG_EPOLL
  ./scripts/config --enable CONFIG_NET
  ./scripts/config --enable CONFIG_UNIX
  ./scripts/config --enable CONFIG_INET
  ./scripts/config --enable CONFIG_AUTOFS_FS
  ./scripts/config --enable CONFIG_FHANDLE
  ./scripts/config --enable CONFIG_DMIID
  ./scripts/config --enable CONFIG_PSI
  ./scripts/config --enable CONFIG_ATA
  ./scripts/config --enable CONFIG_SATA_AHCI
  ./scripts/config --enable CONFIG_ATA_PIIX
  ./scripts/config --enable CONFIG_BLK_DEV_SD
  ./scripts/config --enable CONFIG_E1000
  ./scripts/config --enable CONFIG_E1000E
  ./scripts/config --enable CONFIG_PCNET32
  ./scripts/config --enable CONFIG_VIRTIO
  ./scripts/config --enable CONFIG_VIRTIO_PCI
  ./scripts/config --enable CONFIG_VIRTIO_BLK
  ./scripts/config --enable CONFIG_VIRTIO_NET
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

  cp -iv arch/x86/boot/bzImage /boot/vmlinuz-6.16.1-lfs-12.4-systemd
  cp -iv System.map /boot/System.map-6.16.1
  cp -iv .config /boot/config-6.16.1

  # Configuracao do GRUB
  mkdir -pv /boot/grub
  cat > /boot/grub/grub.cfg << 'EOF'
set default=0
set timeout=5

insmod part_msdos
insmod ext2

set root=(hd0,msdos1)

menuentry "SyrakOS 1.0 (Linux 6.16.1)" {
    linux /boot/vmlinuz-6.16.1-lfs-12.4-systemd root=/dev/sda1 ro
}
EOF

  rm -rf /sources/build-kernel/*
  touch "$STAMP_DIR/ch10-kernel.done"
  echo ">>> [OK] Kernel Linux 6.16.1 compilado e instalado ($(date '+%H:%M:%S'))"
fi

echo "=== CAPITULOS 9 E 10 CONCLUIDOS ==="
