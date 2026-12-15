#!/usr/bin/env bash
set -euo pipefail

export MAKEFLAGS="-j$(nproc)"
BUILD_DIR="/sources/build-ch8b"
STAMP_DIR="/sources/.stamps"
mkdir -p "$BUILD_DIR" "$STAMP_DIR"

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

b_gdbm() {
  cd "$BUILD_DIR" && tar -xf /sources/gdbm-1.26.tar.gz && cd gdbm-1.26
  ./configure --prefix=/usr --disable-static --enable-libgdbm-compat
  make && make install
}

b_gperf() {
  cd "$BUILD_DIR" && tar -xf /sources/gperf-3.3.tar.gz && cd gperf-3.3
  ./configure --prefix=/usr --docdir=/usr/share/doc/gperf-3.3
  make && make install
}

b_expat() {
  cd "$BUILD_DIR" && tar -xf /sources/expat-2.7.1.tar.xz && cd expat-2.7.1
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/expat-2.7.1
  make && make install
}

b_inetutils() {
  cd "$BUILD_DIR" && tar -xf /sources/inetutils-2.6.tar.xz && cd inetutils-2.6
  sed -i 's/def HAVE_TERMCAP_TGETENT/ 1/' telnet/telnet.c
  ./configure --prefix=/usr --bindir=/usr/bin --localstatedir=/var \
              --disable-logger --disable-whois --disable-rcp \
              --disable-rexec --disable-rlogin --disable-rsh --disable-servers
  make && make install
  mv -v /usr/{,s}bin/ifconfig
}

b_less() {
  cd "$BUILD_DIR" && tar -xf /sources/less-679.tar.gz && cd less-679
  ./configure --prefix=/usr --sysconfdir=/etc
  make && make install
}

b_perl() {
  cd "$BUILD_DIR" && tar -xf /sources/perl-5.42.0.tar.xz && cd perl-5.42.0
  export BUILD_ZLIB=False
  export BUILD_BZIP2=0
  sh Configure -des \
               -D prefix=/usr \
               -D vendorprefix=/usr \
               -D privlib=/usr/lib/perl5/5.42/core_perl \
               -D archlib=/usr/lib/perl5/5.42/core_perl \
               -D sitelib=/usr/lib/perl5/5.42/site_perl \
               -D sitearch=/usr/lib/perl5/5.42/site_perl \
               -D vendorlib=/usr/lib/perl5/5.42/vendor_perl \
               -D vendorarch=/usr/lib/perl5/5.42/vendor_perl \
               -D man1dir=/usr/share/man/man1 \
               -D man3dir=/usr/share/man/man3 \
               -D pager="/usr/bin/less -isR" \
               -D useshrplib \
               -D usethreads
  make && make install
  unset BUILD_ZLIB BUILD_BZIP2
}

b_xmlparser() {
  cd "$BUILD_DIR" && tar -xf /sources/XML-Parser-2.47.tar.gz && cd XML-Parser-2.47
  perl Makefile.PL
  make && make install
}

b_intltool() {
  cd "$BUILD_DIR" && tar -xf /sources/intltool-0.51.0.tar.gz && cd intltool-0.51.0
  sed -i 's:\\\${:\\\$\\{:' intltool-update.in
  ./configure --prefix=/usr
  make && make install
}

b_autoconf() {
  cd "$BUILD_DIR" && tar -xf /sources/autoconf-2.72.tar.xz && cd autoconf-2.72
  ./configure --prefix=/usr
  make && make install
}

b_automake() {
  cd "$BUILD_DIR" && tar -xf /sources/automake-1.18.1.tar.xz && cd automake-1.18.1
  ./configure --prefix=/usr --docdir=/usr/share/doc/automake-1.18.1
  make && make install
}

b_openssl() {
  cd "$BUILD_DIR" && tar -xf /sources/openssl-3.5.2.tar.gz && cd openssl-3.5.2
  ./config --prefix=/usr --openssldir=/etc/ssl --libdir=lib shared zlib-dynamic
  make
  sed -i '/INSTALL_LIBS/s/libcrypto.a libssl.a//' Makefile
  make MANSUFFIX=ssl install
}

b_libelf() {
  cd "$BUILD_DIR" && tar -xf /sources/elfutils-0.193.tar.bz2 && cd elfutils-0.193
  ./configure --prefix=/usr --disable-debuginfod --enable-libdebuginfod=dummy
  make
  make -C libelf install
  install -vm644 config/libelf.pc /usr/lib/pkgconfig
  rm -f /usr/lib/libelf.a
}

b_libffi() {
  cd "$BUILD_DIR" && tar -xf /sources/libffi-3.5.2.tar.gz && cd libffi-3.5.2
  ./configure --prefix=/usr --disable-static --with-gcc-arch=native
  make && make install
}

b_python() {
  cd "$BUILD_DIR" && tar -xf /sources/Python-3.13.7.tar.xz && cd Python-3.13.7
  ./configure --prefix=/usr --enable-shared --with-system-expat --enable-optimizations --without-static-libpython
  make && make install
  cat > /etc/pip.conf << 'EOF'
[global]
root-user-action = ignore
disable-pip-version-check = true
EOF
}

b_flitcore() {
  cd "$BUILD_DIR" && tar -xf /sources/flit_core-3.12.0.tar.gz && cd flit_core-3.12.0
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps "$PWD"
  pip3 install --no-index --find-links dist flit_core
}

b_packaging() {
  cd "$BUILD_DIR" && tar -xf /sources/packaging-25.0.tar.gz && cd packaging-25.0
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps "$PWD"
  pip3 install --no-index --find-links dist packaging
}

b_wheel() {
  cd "$BUILD_DIR" && tar -xf /sources/wheel-0.46.1.tar.gz && cd wheel-0.46.1
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps "$PWD"
  pip3 install --no-index --find-links dist wheel
}

b_setuptools() {
  cd "$BUILD_DIR" && tar -xf /sources/setuptools-80.9.0.tar.gz && cd setuptools-80.9.0
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps "$PWD"
  pip3 install --no-index --find-links dist setuptools
}

b_ninja() {
  cd "$BUILD_DIR" && tar -xf /sources/ninja-1.13.1.tar.gz && cd ninja-1.13.1
  python3 configure.py --bootstrap --verbose
  install -vm755 ninja /usr/bin/
}

b_meson() {
  cd "$BUILD_DIR" && tar -xf /sources/meson-1.8.3.tar.gz && cd meson-1.8.3
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps "$PWD"
  pip3 install --no-index --find-links dist meson
}

b_kmod() {
  cd "$BUILD_DIR" && tar -xf /sources/kmod-34.2.tar.xz && cd kmod-34.2
  mkdir -p build && cd build
  meson setup --prefix=/usr .. --buildtype=release -D manpages=false
  ninja && ninja install
}

b_coreutils() {
  cd "$BUILD_DIR" && tar -xf /sources/coreutils-9.7.tar.xz && cd coreutils-9.7
  patch -Np1 -i /sources/coreutils-9.7-upstream_fix-1.patch
  patch -Np1 -i /sources/coreutils-9.7-i18n-1.patch
  autoreconf -fv
  automake -af
  FORCE_UNSAFE_CONFIGURE=1 ./configure --prefix=/usr --enable-no-install-program=kill,uptime
  make && make install
  mv -v /usr/bin/chroot /usr/sbin
  mv -v /usr/share/man/man1/chroot.1 /usr/share/man/man8/chroot.8
  sed -i 's/"1"/"8"/' /usr/share/man/man8/chroot.8
}

b_diffutils() {
  cd "$BUILD_DIR" && tar -xf /sources/diffutils-3.12.tar.xz && cd diffutils-3.12
  ./configure --prefix=/usr
  make && make install
}

b_gawk() {
  cd "$BUILD_DIR" && tar -xf /sources/gawk-5.3.2.tar.xz && cd gawk-5.3.2
  sed -i 's/extras//' Makefile.in
  ./configure --prefix=/usr
  make && rm -f /usr/bin/gawk-5.3.2 && make install
}

b_findutils() {
  cd "$BUILD_DIR" && tar -xf /sources/findutils-4.10.0.tar.xz && cd findutils-4.10.0
  ./configure --prefix=/usr --localstatedir=/var/lib/locate
  make && make install
}

b_groff() {
  cd "$BUILD_DIR" && tar -xf /sources/groff-1.23.0.tar.gz && cd groff-1.23.0
  PAGE=A4 ./configure --prefix=/usr
  make && make install
}

b_grub() {
  cd "$BUILD_DIR" && tar -xf /sources/grub-2.12.tar.xz && cd grub-2.12
  echo depends bli part_gpt > grub-core/extra_deps.lst
  unset {C,CPP,CXX,LD}FLAGS
  ./configure --prefix=/usr --sysconfdir=/etc --disable-efiemu --disable-werror
  make && make install
  mv -v /etc/bash_completion.d/grub /usr/share/bash-completion/completions || true
}

b_gzip() {
  cd "$BUILD_DIR" && tar -xf /sources/gzip-1.14.tar.xz && cd gzip-1.14
  ./configure --prefix=/usr
  make && make install
}

b_iproute2() {
  cd "$BUILD_DIR" && tar -xf /sources/iproute2-6.16.0.tar.xz && cd iproute2-6.16.0
  sed -i /ARPD/d Makefile
  rm -fv man/man8/arpd.8
  make NETNS_RUN_DIR=/run/netns
  make SBINDIR=/usr/sbin install
}

b_kbd() {
  cd "$BUILD_DIR" && tar -xf /sources/kbd-2.8.0.tar.xz && cd kbd-2.8.0
  patch -Np1 -i /sources/kbd-2.8.0-backspace-1.patch
  sed -i '/RESIZECONS_PROGS=/s/yes/no/' configure
  sed -i 's/resizecons.8 //' docs/man/man8/Makefile.in
  ./configure --prefix=/usr --disable-vlock
  make && make install
}

b_libpipeline() {
  cd "$BUILD_DIR" && tar -xf /sources/libpipeline-1.5.8.tar.gz && cd libpipeline-1.5.8
  ./configure --prefix=/usr
  make && make install
}

b_make() {
  cd "$BUILD_DIR" && tar -xf /sources/make-4.4.1.tar.gz && cd make-4.4.1
  ./configure --prefix=/usr
  make && make install
}

b_patch() {
  cd "$BUILD_DIR" && tar -xf /sources/patch-2.8.tar.xz && cd patch-2.8
  ./configure --prefix=/usr
  make && make install
}

b_tar() {
  cd "$BUILD_DIR" && tar -xf /sources/tar-1.35.tar.xz && cd tar-1.35
  FORCE_UNSAFE_CONFIGURE=1 ./configure --prefix=/usr
  make && make install
}

b_texinfo() {
  cd "$BUILD_DIR" && tar -xf /sources/texinfo-7.2.tar.xz && cd texinfo-7.2
  sed 's/! $output_file eq/$output_file ne/' -i tp/Texinfo/Convert/*.pm || true
  ./configure --prefix=/usr
  make && make install
}

b_vim() {
  cd "$BUILD_DIR" && tar -xf /sources/vim-9.1.1629.tar.gz && cd vim-9.1.1629
  echo '#define SYS_VIMRC_FILE "/etc/vimrc"' >> src/feature.h
  ./configure --prefix=/usr
  make && make install
  ln -sfv vim /usr/bin/vi
}

b_markupsafe() {
  cd "$BUILD_DIR" && tar -xf /sources/markupsafe-3.0.2.tar.gz && cd markupsafe-3.0.2
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps "$PWD"
  pip3 install --no-index --find-links dist Markupsafe
}

b_jinja2() {
  cd "$BUILD_DIR" && tar -xf /sources/jinja2-3.1.6.tar.gz && cd jinja2-3.1.6
  pip3 wheel -w dist --no-cache-dir --no-build-isolation --no-deps "$PWD"
  pip3 install --no-index --find-links dist Jinja2
}

b_systemd() {
  cd "$BUILD_DIR" && tar -xf /sources/systemd-257.8.tar.gz && cd systemd-257.8
  sed -e 's/GROUP="render"/GROUP="video"/' \
      -e 's/GROUP="sgx", //' \
      -i rules.d/50-udev-default.rules.in
  mkdir -p build && cd build
  meson setup .. \
        --prefix=/usr \
        --buildtype=release \
        -D default-dnssec=no \
        -D firstboot=false \
        -D install-tests=false \
        -D ldconfig=false \
        -D sysusers=false \
        -D rpmmacrosdir=no \
        -D homed=disabled \
        -D userdb=false \
        -D man=disabled \
        -D mode=release \
        -D pamconfdir=no \
        -D dev-kvm-mode=0660 \
        -D nobody-group=nogroup \
        -D sysupdate=disabled \
        -D ukify=disabled \
        -D docdir=/usr/share/doc/systemd-257.8
  ninja && ninja install
  systemd-machine-id-setup
  systemctl preset-all
}

b_dbus() {
  cd "$BUILD_DIR" && tar -xf /sources/dbus-1.16.2.tar.xz && cd dbus-1.16.2
  mkdir -p build && cd build
  meson setup --prefix=/usr --buildtype=release --wrap-mode=nofallback ..
  ninja && ninja install
  ln -sfv /etc/machine-id /var/lib/dbus
}

b_mandb() {
  cd "$BUILD_DIR" && tar -xf /sources/man-db-2.13.1.tar.xz && cd man-db-2.13.1
  ./configure --prefix=/usr \
              --docdir=/usr/share/doc/man-db-2.13.1 \
              --sysconfdir=/etc \
              --disable-setuid \
              --enable-cache-owner=bin \
              --with-browser=/usr/bin/lynx \
              --with-vgrind=/usr/bin/vgrind \
              --with-grap=/usr/bin/grap
  make && make install
}

b_procps() {
  cd "$BUILD_DIR" && tar -xf /sources/procps-ng-4.0.5.tar.xz && cd procps-ng-4.0.5
  ./configure --prefix=/usr \
              --docdir=/usr/share/doc/procps-ng-4.0.5 \
              --disable-static \
              --disable-kill \
              --enable-watch8bit \
              --with-systemd
  make && make install
}

b_utillinux() {
  cd "$BUILD_DIR" && tar -xf /sources/util-linux-2.41.1.tar.xz && cd util-linux-2.41.1
  ./configure --bindir=/usr/bin \
              --libdir=/usr/lib \
              --runstatedir=/run \
              --sbindir=/usr/sbin \
              --disable-chfn-chsh \
              --disable-login \
              --disable-nologin \
              --disable-su \
              --disable-setpriv \
              --disable-runuser \
              --disable-pylibmount \
              --disable-liblastlog2 \
              --disable-static \
              --without-python \
              ADJTIME_PATH=/var/lib/hwclock/adjtime \
              --docdir=/usr/share/doc/util-linux-2.41.1
  make && make install
}

b_e2fsprogs() {
  cd "$BUILD_DIR" && tar -xf /sources/e2fsprogs-1.47.3.tar.gz && cd e2fsprogs-1.47.3
  mkdir -v build && cd build
  ../configure --prefix=/usr --sysconfdir=/etc --enable-elf-shlibs \
               --disable-libblkid --disable-libuuid --disable-uuidd --disable-fsck
  make && make install
  rm -fv /usr/lib/{libcom_err,libe2p,libext2fs,libss}.a
}

run_step ch8-36-gdbm        b_gdbm
run_step ch8-37-gperf       b_gperf
run_step ch8-38-expat       b_expat
run_step ch8-39-inetutils   b_inetutils
run_step ch8-40-less        b_less
run_step ch8-41-perl        b_perl
run_step ch8-42-xmlparser   b_xmlparser
run_step ch8-43-intltool    b_intltool
run_step ch8-44-autoconf    b_autoconf
run_step ch8-45-automake    b_automake
run_step ch8-46-openssl     b_openssl
run_step ch8-47-libelf      b_libelf
run_step ch8-48-libffi      b_libffi
run_step ch8-49-python      b_python
run_step ch8-50-flitcore    b_flitcore
run_step ch8-51-packaging   b_packaging
run_step ch8-52-wheel       b_wheel
run_step ch8-53-setuptools  b_setuptools
run_step ch8-54-ninja       b_ninja
run_step ch8-55-meson       b_meson
run_step ch8-56-kmod        b_kmod
run_step ch8-57-coreutils   b_coreutils
run_step ch8-58-diffutils   b_diffutils
run_step ch8-59-gawk        b_gawk
run_step ch8-60-findutils   b_findutils
run_step ch8-61-groff       b_groff
run_step ch8-62-grub        b_grub
run_step ch8-63-gzip        b_gzip
run_step ch8-64-iproute2    b_iproute2
run_step ch8-65-kbd         b_kbd
run_step ch8-66-libpipeline b_libpipeline
run_step ch8-67-make        b_make
run_step ch8-68-patch       b_patch
run_step ch8-69-tar         b_tar
run_step ch8-70-texinfo     b_texinfo
run_step ch8-71-vim         b_vim
run_step ch8-72-markupsafe  b_markupsafe
run_step ch8-73-jinja2      b_jinja2
run_step ch8-74-systemd     b_systemd
run_step ch8-75-dbus        b_dbus
run_step ch8-76-mandb       b_mandb
run_step ch8-77-procps      b_procps
run_step ch8-78-utillinux   b_utillinux
run_step ch8-79-e2fsprogs   b_e2fsprogs

rm -rf /tmp/{*,.*} 2>/dev/null || true
find /usr/lib /usr/libexec -name \*.la -delete
find /usr -depth -name "$(uname -m)-lfs-linux-gnu*" | xargs rm -rf
userdel -r tester 2>/dev/null || true

echo "=== CAPITULO 8 (PARTE 2/2 - SISTEMA COMPLETO) CONCLUIDO ==="
