#!/usr/bin/env bash
set -euo pipefail

export LFS=/mnt/lfs
mkdir -pv "$LFS"/{etc,var,sources,tools} "$LFS"/usr/{bin,lib,sbin}
chmod -v a+wt "$LFS/sources"

for i in bin lib sbin; do
  ln -sfn "usr/$i" "$LFS/$i"
done
mkdir -pv "$LFS/lib64"

if ! id -u lfs >/dev/null 2>&1; then
  groupadd lfs || true
  useradd -s /bin/bash -g lfs -m -k /dev/null lfs
fi

chown -v lfs "$LFS"/{usr{,/*},var,etc,tools,lib64}

cat > /home/lfs/.bash_profile << 'EOF'
exec env -i HOME=$HOME TERM=$TERM PS1='\u:\w\$ ' /bin/bash
EOF

cat > /home/lfs/.bashrc << 'EOF'
set +h
umask 022
LFS=/mnt/lfs
LC_ALL=POSIX
LFS_TGT=$(uname -m)-lfs-linux-gnu
PATH=/usr/bin
if [ ! -L /bin ]; then PATH=/bin:$PATH; fi
PATH=$LFS/tools/bin:$PATH
CONFIG_SITE=$LFS/usr/share/config.site
MAKEFLAGS=-j$(nproc)
export LFS LC_ALL LFS_TGT PATH CONFIG_SITE MAKEFLAGS
EOF

chown -v lfs:lfs /home/lfs/.bash_profile /home/lfs/.bashrc
[ ! -e /etc/bash.bashrc ] || mv -v /etc/bash.bashrc /etc/bash.bashrc.NOUSE

cd "$LFS/sources"
curl -fLsS https://www.linuxfromscratch.org/lfs/view/12.4-systemd/wget-list-systemd -o wget-list-systemd
curl -fLsS https://www.linuxfromscratch.org/lfs/view/12.4-systemd/md5sums -o md5sums

echo "Total de arquivos na lista: $(wc -l < wget-list-systemd)"
# Parallel download with xargs for speed, fallback to sequential wget for retries
xargs -P 6 -n 1 wget --continue --directory-prefix="$LFS/sources" --tries=3 --timeout=30 --no-verbose < wget-list-systemd || \
  wget --input-file=wget-list-systemd --continue --directory-prefix="$LFS/sources" --tries=3 --timeout=30 --no-verbose

echo "Validando MD5SUMS..."
md5sum -c md5sums
chown root:root "$LFS/sources"/*
echo "=== ETAPA 01 CONCLUIDA COM SUCESSO ==="
