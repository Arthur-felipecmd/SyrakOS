#!/usr/bin/env bash
set -euo pipefail

export MAKEFLAGS="-j$(nproc)"
BUILD_DIR="/sources/build-ch7"
STAMP_DIR="/sources/.stamps"
mkdir -p "$BUILD_DIR" "$STAMP_DIR"

# 7.5 Creating Directories
if [ ! -f "$STAMP_DIR/ch7-00-dirs.done" ]; then
  mkdir -pv /{boot,home,mnt,opt,srv}
  mkdir -pv /etc/{opt,sysconfig}
  mkdir -pv /lib/firmware
  mkdir -pv /media/{floppy,cdrom}
  mkdir -pv /usr/{,local/}{include,src}
  mkdir -pv /usr/lib/locale
  mkdir -pv /usr/local/{bin,lib,sbin}
  mkdir -pv /usr/{,local/}share/{color,dict,doc,info,locale,man}
  mkdir -pv /usr/{,local/}share/{misc,terminfo,zoneinfo}
  mkdir -pv /usr/{,local/}share/man/man{1..8}
  mkdir -pv /var/{cache,local,log,mail,opt,spool}
  mkdir -pv /var/lib/{color,misc,locate}
  ln -sfv /run /var/run
  ln -sfv /run/lock /var/lock
  install -dv -m 0750 /root
  install -dv -m 1777 /tmp /var/tmp

  # 7.6 Creating Essential Files and Symlinks
  ln -sfv /proc/self/mounts /etc/mtab

  cat > /etc/hosts << 'EOF'
127.0.0.1  localhost meulinux
::1        localhost
EOF

  cat > /etc/passwd << 'EOF'
root:x:0:0:root:/root:/bin/bash
bin:x:1:1:bin:/dev/null:/usr/bin/false
daemon:x:6:6:Daemon User:/dev/null:/usr/bin/false
messagebus:x:18:18:D-Bus Message Daemon User:/run/dbus:/usr/bin/false
systemd-journal-gateway:x:73:73:systemd Journal Gateway:/:/usr/bin/false
systemd-journal-remote:x:74:74:systemd Journal Remote:/:/usr/bin/false
systemd-journal-upload:x:75:75:systemd Journal Upload:/:/usr/bin/false
systemd-network:x:76:76:systemd Network Management:/:/usr/bin/false
systemd-resolve:x:77:77:systemd Resolver:/:/usr/bin/false
systemd-timesync:x:78:78:systemd Time Synchronization:/:/usr/bin/false
systemd-coredump:x:79:79:systemd Core Dumper:/:/usr/bin/false
uuidd:x:80:80:UUID Generation Daemon User:/dev/null:/usr/bin/false
systemd-oom:x:81:81:systemd Out Of Memory Daemon:/:/usr/bin/false
nobody:x:65534:65534:Unprivileged User:/dev/null:/usr/bin/false
EOF

  cat > /etc/group << 'EOF'
root:x:0:
bin:x:1:daemon
sys:x:2:
kmem:x:3:
tape:x:4:
tty:x:5:
daemon:x:6:
floppy:x:7:
disk:x:8:
lp:x:9:
dialout:x:10:
audio:x:11:
video:x:12:
utmp:x:13:
cdrom:x:15:
adm:x:16:
messagebus:x:18:
systemd-journal:x:23:
input:x:24:
mail:x:34:
kvm:x:61:
systemd-journal-gateway:x:73:
systemd-journal-remote:x:74:
systemd-journal-upload:x:75:
systemd-network:x:76:
systemd-resolve:x:77:
systemd-timesync:x:78:
systemd-coredump:x:79:
uuidd:x:80:
systemd-oom:x:81:
wheel:x:97:
users:x:999:
nogroup:x:65534:
EOF

  echo "tester:x:101:101::/home/tester:/bin/bash" >> /etc/passwd
  echo "tester:x:101:" >> /etc/group
  install -o tester -d /home/tester

  touch /var/log/{btmp,lastlog,faillog,wtmp}
  chgrp -v utmp /var/log/lastlog
  chmod -v 664  /var/log/lastlog
  chmod -v 600  /var/log/btmp

  touch "$STAMP_DIR/ch7-00-dirs.done"
fi

run_step() {
  local name="$1"
  shift
  if [ -f "$STAMP_DIR/$name.done" ]; then
    echo ">>> [SKIP] $name ja concluido"
    return 0
  fi
  echo ">>> [BUILD] Iniciando $name ($(date '+%H:%M:%S'))..."
  rm -rf "$BUILD_DIR"/*
  "$@"
  rm -rf "$BUILD_DIR"/*
  touch "$STAMP_DIR/$name.done"
  echo ">>> [OK] $name concluido ($(date '+%H:%M:%S'))"
}

build_gettext() {
  cd "$BUILD_DIR" && tar -xf /sources/gettext-0.26.tar.xz && cd gettext-0.26
  ./configure --disable-shared
  make
  cp -v gettext-tools/src/{msgfmt,msgmerge,xgettext} /usr/bin
}

build_bison() {
  cd "$BUILD_DIR" && tar -xf /sources/bison-3.8.2.tar.xz && cd bison-3.8.2
  ./configure --prefix=/usr --docdir=/usr/share/doc/bison-3.8.2
  make && make install
}

build_perl() {
  cd "$BUILD_DIR" && tar -xf /sources/perl-5.42.0.tar.xz && cd perl-5.42.0
  sh Configure -des \
               -D prefix=/usr \
               -D vendorprefix=/usr \
               -D useshrplib \
               -D privlib=/usr/lib/perl5/5.42/core_perl \
               -D archlib=/usr/lib/perl5/5.42/core_perl \
               -D sitelib=/usr/lib/perl5/5.42/site_perl \
               -D sitearch=/usr/lib/perl5/5.42/site_perl \
               -D vendorlib=/usr/lib/perl5/5.42/vendor_perl \
               -D vendorarch=/usr/lib/perl5/5.42/vendor_perl
  make && make install
}

build_python() {
  cd "$BUILD_DIR" && tar -xf /sources/Python-3.13.7.tar.xz && cd Python-3.13.7
  ./configure --prefix=/usr --enable-shared --without-ensurepip --without-static-libpython
  make && make install
}

build_texinfo() {
  cd "$BUILD_DIR" && tar -xf /sources/texinfo-7.2.tar.xz && cd texinfo-7.2
  ./configure --prefix=/usr
  make && make install
}

build_utillinux() {
  cd "$BUILD_DIR" && tar -xf /sources/util-linux-2.41.1.tar.xz && cd util-linux-2.41.1
  mkdir -pv /var/lib/hwclock
  ./configure --libdir=/usr/lib \
              --runstatedir=/run \
              --disable-chfn-chsh \
              --disable-login \
              --disable-nologin \
              --disable-su \
              --disable-setpriv \
              --disable-runuser \
              --disable-pylibmount \
              --disable-static \
              --disable-liblastlog2 \
              --without-python \
              ADJTIME_PATH=/var/lib/hwclock/adjtime \
              --docdir=/usr/share/doc/util-linux-2.41.1
  make && make install
}

run_step ch7-01-gettext   build_gettext
run_step ch7-02-bison     build_bison
run_step ch7-03-perl      build_perl
run_step ch7-04-python    build_python
run_step ch7-05-texinfo   build_texinfo
run_step ch7-06-utillinux build_utillinux

# 7.13 Cleaning up temporary files
rm -rf /usr/share/{info,man,doc}/*
find /usr/{lib,libexec} -name \*.la -delete
rm -rf /tools
echo "=== CAPITULO 7 (CHROOT TEMP TOOLS) CONCLUIDO ==="
