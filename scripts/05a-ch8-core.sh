#!/usr/bin/env bash
set -euo pipefail

export MAKEFLAGS="-j$(nproc)"
BUILD_DIR="/sources/build-ch8"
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

b_manpages() {
  cd "$BUILD_DIR" && tar -xf /sources/man-pages-6.15.tar.xz && cd man-pages-6.15
  rm -v man3/crypt*
  make -R GIT=false prefix=/usr install
}

b_ianaetc() {
  cd "$BUILD_DIR" && tar -xf /sources/iana-etc-20250807.tar.gz && cd iana-etc-20250807
  cp services protocols /etc
}

b_glibc() {
  cd "$BUILD_DIR" && tar -xf /sources/glibc-2.42.tar.xz && cd glibc-2.42
  patch -Np1 -i /sources/glibc-2.42-fhs-1.patch
  mkdir -v build && cd build
  echo "rootsbindir=/usr/sbin" > configparms
  ../configure --prefix=/usr \
               --disable-werror \
               --disable-nscd \
               libc_cv_slibdir=/usr/lib \
               --enable-stack-protector=strong \
               --enable-kernel=5.4
  make
  touch /etc/ld.so.conf
  sed '/test-installation/s@$(PERL)@echo not running@' -i ../Makefile
  make install
  sed '/RTLDLIST=/s@/usr@@g' -i /usr/bin/ldd

  localedef -i C -f UTF-8 C.UTF-8 || true
  localedef -i en_US -f UTF-8 en_US.UTF-8 || true
  localedef -i pt_BR -f UTF-8 pt_BR.UTF-8 || true

  cat > /etc/nsswitch.conf << 'EOF'
passwd: files systemd
group: files systemd
shadow: files systemd
hosts: mymachines resolve [!UNAVAIL=return] files myhostname dns
networks: files
protocols: files
services: files
ethers: files
rpc: files
EOF

  tar -xf /sources/tzdata2025b.tar.gz
  ZONEINFO=/usr/share/zoneinfo
  mkdir -pv $ZONEINFO/{posix,right}
  for tz in etcetera southamerica northamerica europe africa antarctica \
            asia australasia backward; do
    zic -L /dev/null   -d $ZONEINFO       ${tz}
    zic -L /dev/null   -d $ZONEINFO/posix ${tz}
    zic -L leapseconds -d $ZONEINFO/right ${tz}
  done
  cp -v zone.tab zone1970.tab iso3166.tab $ZONEINFO
  zic -d $ZONEINFO -p America/Sao_Paulo
  ln -sfv /usr/share/zoneinfo/America/Sao_Paulo /etc/localtime

  cat > /etc/ld.so.conf << 'EOF'
/usr/local/lib
/opt/lib
include /etc/ld.so.conf.d/*.conf
EOF
  mkdir -pv /etc/ld.so.conf.d
}

b_zlib() {
  cd "$BUILD_DIR" && tar -xf /sources/zlib-1.3.1.tar.gz && cd zlib-1.3.1
  ./configure --prefix=/usr
  make && make install
  rm -fv /usr/lib/libz.a
}

b_bzip2() {
  cd "$BUILD_DIR" && tar -xf /sources/bzip2-1.0.8.tar.gz && cd bzip2-1.0.8
  patch -Np1 -i /sources/bzip2-1.0.8-install_docs-1.patch
  sed -i 's@\(ln -s -f \)$(PREFIX)/bin/@\1@' Makefile
  sed -i "s@(PREFIX)/man@(PREFIX)/share/man@g" Makefile
  make -f Makefile-libbz2_so
  make clean
  make
  make PREFIX=/usr install
  cp -av libbz2.so.* /usr/lib
  ln -sfv libbz2.so.1.0.8 /usr/lib/libbz2.so
  cp -v bzip2-shared /usr/bin/bzip2
  for i in /usr/bin/{bzcat,bunzip2}; do ln -sfv bzip2 "$i"; done
  rm -fv /usr/lib/libbz2.a
}

b_xz() {
  cd "$BUILD_DIR" && tar -xf /sources/xz-5.8.1.tar.xz && cd xz-5.8.1
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/xz-5.8.1
  make && make install
}

b_lz4() {
  cd "$BUILD_DIR" && tar -xf /sources/lz4-1.10.0.tar.gz && cd lz4-1.10.0
  make BUILD_STATIC=no PREFIX=/usr
  make BUILD_STATIC=no PREFIX=/usr install
}

b_zstd() {
  cd "$BUILD_DIR" && tar -xf /sources/zstd-1.5.7.tar.gz && cd zstd-1.5.7
  make prefix=/usr
  make prefix=/usr install
  rm -v /usr/lib/libzstd.a
}

b_file() {
  cd "$BUILD_DIR" && tar -xf /sources/file-5.46.tar.gz && cd file-5.46
  ./configure --prefix=/usr
  make && make install
}

b_readline() {
  cd "$BUILD_DIR" && tar -xf /sources/readline-8.3.tar.gz && cd readline-8.3
  sed -i '/MV.*old/d' Makefile.in
  sed -i '/{OLDSUFF}/c:' support/shlib-install
  sed -i 's/-Wl,-rpath,[^ ]*//' support/shobj-conf
  ./configure --prefix=/usr --disable-static --with-curses --docdir=/usr/share/doc/readline-8.3
  make SHLIB_LIBS="-lncursesw"
  make install
}

b_m4() {
  cd "$BUILD_DIR" && tar -xf /sources/m4-1.4.20.tar.xz && cd m4-1.4.20
  ./configure --prefix=/usr
  make && make install
}

b_bc() {
  cd "$BUILD_DIR" && tar -xf /sources/bc-7.0.3.tar.xz && cd bc-7.0.3
  CC='gcc -std=c99' ./configure --prefix=/usr -G -O3 -r
  make && make install
}

b_flex() {
  cd "$BUILD_DIR" && tar -xf /sources/flex-2.6.4.tar.gz && cd flex-2.6.4
  ./configure --prefix=/usr --docdir=/usr/share/doc/flex-2.6.4 --disable-static
  make && make install
  ln -sfv flex /usr/bin/lex
  ln -sfv flex.1 /usr/share/man/man1/lex.1
}

b_tcl() {
  cd "$BUILD_DIR" && tar -xf /sources/tcl8.6.16-src.tar.gz && cd tcl8.6.16
  SRCDIR=$(pwd)
  cd unix
  ./configure --prefix=/usr --mandir=/usr/share/man --disable-rpath
  make
  sed -e "s|$SRCDIR/unix|/usr/lib|" -e "s|$SRCDIR|/usr/include|" -i tclConfig.sh
  sed -e "s|$SRCDIR/unix/pkgs/tdbc1.1.10|/usr/lib/tdbc1.1.10|" \
      -e "s|$SRCDIR/pkgs/tdbc1.1.10/generic|/usr/include|" \
      -e "s|$SRCDIR/pkgs/tdbc1.1.10/library|/usr/lib/tcl8.6|" \
      -e "s|$SRCDIR/pkgs/tdbc1.1.10|/usr/include|" -i pkgs/tdbc1.1.10/tdbcConfig.sh
  sed -e "s|$SRCDIR/unix/pkgs/itcl4.3.2|/usr/lib/itcl4.3.2|" \
      -e "s|$SRCDIR/pkgs/itcl4.3.2/generic|/usr/include|" \
      -e "s|$SRCDIR/pkgs/itcl4.3.2|/usr/include|" -i pkgs/itcl4.3.2/itclConfig.sh
  unset SRCDIR
  make install
  chmod -v u+w /usr/lib/libtcl8.6.so
  make install-private-headers
  ln -sfv tclsh8.6 /usr/bin/tclsh
}

b_expect() {
  cd "$BUILD_DIR" && tar -xf /sources/expect5.45.4.tar.gz && cd expect5.45.4
  patch -Np1 -i /sources/expect-5.45.4-gcc15-1.patch
  ./configure --prefix=/usr --with-tcl=/usr/lib --enable-shared --disable-rpath --mandir=/usr/share/man --with-tclinclude=/usr/include
  make && make install
  ln -sfv expect5.45.4/libexpect5.45.4.so /usr/lib
}

b_dejagnu() {
  cd "$BUILD_DIR" && tar -xf /sources/dejagnu-1.6.3.tar.gz && cd dejagnu-1.6.3
  mkdir -v build && cd build
  ../configure --prefix=/usr
  make && make install
}

b_pkgconf() {
  cd "$BUILD_DIR" && tar -xf /sources/pkgconf-2.5.1.tar.xz && cd pkgconf-2.5.1
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/pkgconf-2.5.1
  make && make install
  ln -sfv pkgconf /usr/bin/pkg-config
  ln -sfv pkgconf.1 /usr/share/man/man1/pkg-config.1
}

b_binutils() {
  cd "$BUILD_DIR" && tar -xf /sources/binutils-2.45.tar.xz && cd binutils-2.45
  mkdir -v build && cd build
  ../configure --prefix=/usr \
               --sysconfdir=/etc \
               --enable-ld=default \
               --enable-plugins \
               --enable-shared \
               --disable-werror \
               --enable-64-bit-bfd \
               --enable-new-dtags \
               --with-system-zlib \
               --enable-default-hash-style=gnu
  make tooldir=/usr
  make tooldir=/usr install
  rm -rfv /usr/lib/lib{bfd,ctf,ctf-nobfd,gprofng,opcodes,sframe}.a /usr/share/doc/gprofng/
}

b_gmp() {
  cd "$BUILD_DIR" && tar -xf /sources/gmp-6.3.0.tar.xz && cd gmp-6.3.0
  sed -i '/long long t1;/,+1s/()/(...)/' configure
  ./configure --prefix=/usr --enable-cxx --disable-static --docdir=/usr/share/doc/gmp-6.3.0
  make && make install
}

b_mpfr() {
  cd "$BUILD_DIR" && tar -xf /sources/mpfr-4.2.2.tar.xz && cd mpfr-4.2.2
  ./configure --prefix=/usr --disable-static --enable-thread-safe --docdir=/usr/share/doc/mpfr-4.2.2
  make && make install
}

b_mpc() {
  cd "$BUILD_DIR" && tar -xf /sources/mpc-1.3.1.tar.gz && cd mpc-1.3.1
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/mpc-1.3.1
  make && make install
}

b_attr() {
  cd "$BUILD_DIR" && tar -xf /sources/attr-2.5.2.tar.gz && cd attr-2.5.2
  ./configure --prefix=/usr --disable-static --sysconfdir=/etc --docdir=/usr/share/doc/attr-2.5.2
  make && make install
}

b_acl() {
  cd "$BUILD_DIR" && tar -xf /sources/acl-2.3.2.tar.xz && cd acl-2.3.2
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/acl-2.3.2
  make && make install
}

b_libcap() {
  cd "$BUILD_DIR" && tar -xf /sources/libcap-2.76.tar.xz && cd libcap-2.76
  sed -i '/install -m.*STA/d' libcap/Makefile
  make prefix=/usr lib=lib
  make prefix=/usr lib=lib install
}

b_libxcrypt() {
  cd "$BUILD_DIR" && tar -xf /sources/libxcrypt-4.4.38.tar.xz && cd libxcrypt-4.4.38
  ./configure --prefix=/usr --enable-hashes=strong,glibc --enable-obsolete-api=no --disable-static --disable-failure-tokens
  make && make install
}

b_shadow() {
  cd "$BUILD_DIR" && tar -xf /sources/shadow-4.18.0.tar.xz && cd shadow-4.18.0
  sed -i 's/groups$(EXEEXT) //' src/Makefile.in
  find man -name Makefile.in -exec sed -i 's/groups\.1 / /'   {} \;
  find man -name Makefile.in -exec sed -i 's/getspnam\.3 / /' {} \;
  find man -name Makefile.in -exec sed -i 's/passwd\.5 / /'   {} \;
  sed -e 's:#ENCRYPT_METHOD DES:ENCRYPT_METHOD YESCRYPT:' \
      -e 's:/var/spool/mail:/var/mail:' \
      -e '/PATH=/{s@/sbin:@@;s@/bin:@@}' \
      -i etc/login.defs
  touch /usr/bin/passwd
  ./configure --sysconfdir=/etc --disable-static --with-{b,yes}crypt --without-libbsd --with-group-name-max-length=32
  make
  make exec_prefix=/usr install
  pwconv
  grpconv
  mkdir -p /etc/default
  useradd -D --gid 999
}

b_gcc() {
  cd "$BUILD_DIR" && tar -xf /sources/gcc-15.2.0.tar.xz && cd gcc-15.2.0
  case $(uname -m) in
    x86_64) sed -e '/m64=/s/lib64/lib/' -i.orig gcc/config/i386/t-linux64 ;;
  esac
  mkdir -v build && cd build
  ../configure --prefix=/usr \
               LD=ld \
               --enable-languages=c,c++ \
               --enable-default-pie \
               --enable-default-ssp \
               --enable-host-pie \
               --disable-multilib \
               --disable-bootstrap \
               --disable-fixincludes \
               --with-system-zlib
  make
  make install
  ln -svr /usr/bin/cpp /usr/lib
  ln -sfv gcc.1 /usr/share/man/man1/cc.1
  ln -sfv ../../libexec/gcc/"$(gcc -dumpmachine)"/15.2.0/liblto_plugin.so /usr/lib/bfd-plugins/
  echo 'int main(){}' > dummy.c
  cc dummy.c -v -Wl,--verbose &> dummy.log
  readelf -l a.out | grep ': /lib'
  rm -v dummy.c a.out dummy.log
  mkdir -pv /usr/share/gdb/auto-load/usr/lib
  mv -v /usr/lib/*gdb.py /usr/share/gdb/auto-load/usr/lib
}

b_ncurses() {
  cd "$BUILD_DIR" && tar -xf /sources/ncurses-6.5-20250809.tgz && cd ncurses-6.5-20250809
  ./configure --prefix=/usr \
              --mandir=/usr/share/man \
              --with-shared \
              --without-debug \
              --without-normal \
              --with-cxx-shared \
              --enable-pc-files \
              --with-pkg-config-libdir=/usr/lib/pkgconfig
  make
  make DESTDIR="$PWD/dest" install
  install -vm755 dest/usr/lib/libncursesw.so.6.5 /usr/lib
  rm -v dest/usr/lib/libncursesw.so.6.5
  sed -e 's/^#if.*XOPEN.*$/#if 1/' -i dest/usr/include/curses.h
  cp -av dest/* /
  for lib in ncurses form panel menu ; do
    ln -sfv lib${lib}w.so /usr/lib/lib${lib}.so
    ln -sfv ${lib}w.pc    /usr/lib/pkgconfig/${lib}.pc
  done
  ln -sfv libncursesw.so /usr/lib/libcurses.so
}

b_sed() {
  cd "$BUILD_DIR" && tar -xf /sources/sed-4.9.tar.xz && cd sed-4.9
  ./configure --prefix=/usr
  make && make install
}

b_psmisc() {
  cd "$BUILD_DIR" && tar -xf /sources/psmisc-23.7.tar.xz && cd psmisc-23.7
  ./configure --prefix=/usr
  make && make install
}

b_gettext() {
  cd "$BUILD_DIR" && tar -xf /sources/gettext-0.26.tar.xz && cd gettext-0.26
  ./configure --prefix=/usr --disable-static --docdir=/usr/share/doc/gettext-0.26
  make && make install
  chmod -v 0755 /usr/lib/preloadable_libintl.so
}

b_bison() {
  cd "$BUILD_DIR" && tar -xf /sources/bison-3.8.2.tar.xz && cd bison-3.8.2
  ./configure --prefix=/usr --docdir=/usr/share/doc/bison-3.8.2
  make && make install
}

b_grep() {
  cd "$BUILD_DIR" && tar -xf /sources/grep-3.12.tar.xz && cd grep-3.12
  sed -i "s/echo/#echo/" src/egrep.sh
  ./configure --prefix=/usr
  make && make install
}

b_bash() {
  cd "$BUILD_DIR" && tar -xf /sources/bash-5.3.tar.gz && cd bash-5.3
  ./configure --prefix=/usr --without-bash-malloc --with-installed-readline --docdir=/usr/share/doc/bash-5.3
  make && make install
}

b_libtool() {
  cd "$BUILD_DIR" && tar -xf /sources/libtool-2.5.4.tar.xz && cd libtool-2.5.4
  ./configure --prefix=/usr
  make && make install
  rm -fv /usr/lib/libltdl.a
}

run_step ch8-01-manpages  b_manpages
run_step ch8-02-ianaetc   b_ianaetc
run_step ch8-03-glibc     b_glibc
run_step ch8-04-zlib      b_zlib
run_step ch8-05-bzip2     b_bzip2
run_step ch8-06-xz        b_xz
run_step ch8-07-lz4       b_lz4
run_step ch8-08-zstd      b_zstd
run_step ch8-09-file      b_file
run_step ch8-10-readline  b_readline
run_step ch8-11-m4        b_m4
run_step ch8-12-bc        b_bc
run_step ch8-13-flex      b_flex
run_step ch8-14-tcl       b_tcl
run_step ch8-15-expect    b_expect
run_step ch8-16-dejagnu   b_dejagnu
run_step ch8-17-pkgconf   b_pkgconf
run_step ch8-18-binutils  b_binutils
run_step ch8-19-gmp       b_gmp
run_step ch8-20-mpfr      b_mpfr
run_step ch8-21-mpc       b_mpc
run_step ch8-22-attr      b_attr
run_step ch8-23-acl       b_acl
run_step ch8-24-libcap    b_libcap
run_step ch8-25-libxcrypt b_libxcrypt
run_step ch8-26-shadow    b_shadow
run_step ch8-27-gcc       b_gcc
run_step ch8-28-ncurses   b_ncurses
run_step ch8-29-sed       b_sed
run_step ch8-30-psmisc    b_psmisc
run_step ch8-31-gettext   b_gettext
run_step ch8-32-bison     b_bison
run_step ch8-33-grep      b_grep
run_step ch8-34-bash      b_bash
run_step ch8-35-libtool   b_libtool

echo "=== CAPITULO 8 (PARTE 1/2 - CORE) CONCLUIDO ==="
