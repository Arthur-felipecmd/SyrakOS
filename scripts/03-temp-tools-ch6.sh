#!/usr/bin/env bash
set -euo pipefail

set +h
umask 022
export LFS=/mnt/lfs
export LC_ALL=POSIX
export LFS_TGT=$(uname -m)-lfs-linux-gnu
export PATH=$LFS/tools/bin:/usr/bin:/bin
export CONFIG_SITE=$LFS/usr/share/config.site
export MAKEFLAGS="-j$(nproc)"

BUILD_DIR="$LFS/sources/build-ch6"
mkdir -p "$BUILD_DIR"
STAMP_DIR="$LFS/sources/.stamps"
mkdir -p "$STAMP_DIR"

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

build_m4() {
  cd "$BUILD_DIR" && tar -xf "$LFS/sources/m4-1.4.20.tar.xz" && cd m4-1.4.20
  ./configure --prefix=/usr --host="$LFS_TGT" --build="$(build-aux/config.guess)"
  make && make DESTDIR="$LFS" install
}

build_ncurses() {
  cd "$BUILD_DIR" && tar -xf "$LFS/sources/ncurses-6.5-20250809.tgz" && cd ncurses-6.5-20250809
  mkdir build
  pushd build
    ../configure --prefix="$LFS/tools" AWK=gawk
    make -C include
    make -C progs tic
    install progs/tic "$LFS/tools/bin"
  popd
  ./configure --prefix=/usr \
              --host="$LFS_TGT" \
              --build="$(./config.guess)" \
              --mandir=/usr/share/man \
              --with-manpage-format=normal \
              --with-shared \
              --without-normal \
              --with-cxx-shared \
              --without-debug \
              --without-ada \
              --disable-stripping \
              AWK=gawk
  make
  make DESTDIR="$LFS" install
  ln -sfv libncursesw.so "$LFS/usr/lib/libncurses.so"
  sed -e 's/^#if.*XOPEN.*$/#if 1/' -i "$LFS/usr/include/curses.h"
}

build_bash() {
  cd "$BUILD_DIR" && tar -xf "$LFS/sources/bash-5.3.tar.gz" && cd bash-5.3
  ./configure --prefix=/usr \
              --build="$(sh support/config.guess)" \
              --host="$LFS_TGT" \
              --without-bash-malloc
  make && make DESTDIR="$LFS" install
  ln -sfv bash "$LFS/bin/sh"
}

build_coreutils() {
  cd "$BUILD_DIR" && tar -xf "$LFS/sources/coreutils-9.7.tar.xz" && cd coreutils-9.7
  ./configure --prefix=/usr \
              --host="$LFS_TGT" \
              --build="$(build-aux/config.guess)" \
              --enable-install-program=hostname \
              --enable-no-install-program=kill,uptime
  make && make DESTDIR="$LFS" install
  mv -v "$LFS/usr/bin/chroot" "$LFS/usr/sbin"
  mkdir -pv "$LFS/usr/share/man/man8"
  mv -v "$LFS/usr/share/man/man1/chroot.1" "$LFS/usr/share/man/man8/chroot.8"
  sed -i 's/"1"/"8"/' "$LFS/usr/share/man/man8/chroot.8"
}

build_diffutils() {
  cd "$BUILD_DIR" && tar -xf "$LFS/sources/diffutils-3.12.tar.xz" && cd diffutils-3.12
  ./configure --prefix=/usr --host="$LFS_TGT" gl_cv_func_strcasecmp_works=y --build="$(./build-aux/config.guess)"
  make && make DESTDIR="$LFS" install
}

build_file() {
  cd "$BUILD_DIR" && tar -xf "$LFS/sources/file-5.46.tar.gz" && cd file-5.46
  mkdir build
  pushd build
    ../configure --disable-bzlib --disable-libseccomp --disable-xzlib --disable-zlib
    make
  popd
  ./configure --prefix=/usr --host="$LFS_TGT" --build="$(./config.guess)"
  make FILE_COMPILE="$(pwd)/build/src/file"
  make DESTDIR="$LFS" install
  rm -v "$LFS/usr/lib/libmagic.la"
}

build_findutils() {
  cd "$BUILD_DIR" && tar -xf "$LFS/sources/findutils-4.10.0.tar.xz" && cd findutils-4.10.0
  ./configure --prefix=/usr --localstatedir=/var/lib/locate --host="$LFS_TGT" --build="$(build-aux/config.guess)"
  make && make DESTDIR="$LFS" install
}

build_gawk() {
  cd "$BUILD_DIR" && tar -xf "$LFS/sources/gawk-5.3.2.tar.xz" && cd gawk-5.3.2
  sed -i 's/extras//' Makefile.in
  ./configure --prefix=/usr --host="$LFS_TGT" --build="$(build-aux/config.guess)"
  make && make DESTDIR="$LFS" install
}

build_grep() {
  cd "$BUILD_DIR" && tar -xf "$LFS/sources/grep-3.12.tar.xz" && cd grep-3.12
  ./configure --prefix=/usr --host="$LFS_TGT" --build="$(./build-aux/config.guess)"
  make && make DESTDIR="$LFS" install
}

build_gzip() {
  cd "$BUILD_DIR" && tar -xf "$LFS/sources/gzip-1.14.tar.xz" && cd gzip-1.14
  ./configure --prefix=/usr --host="$LFS_TGT"
  make && make DESTDIR="$LFS" install
}

build_make() {
  cd "$BUILD_DIR" && tar -xf "$LFS/sources/make-4.4.1.tar.gz" && cd make-4.4.1
  ./configure --prefix=/usr --without-guile --host="$LFS_TGT" --build="$(build-aux/config.guess)"
  make && make DESTDIR="$LFS" install
}

build_patch() {
  cd "$BUILD_DIR" && tar -xf "$LFS/sources/patch-2.8.tar.xz" && cd patch-2.8
  ./configure --prefix=/usr --host="$LFS_TGT" --build="$(build-aux/config.guess)"
  make && make DESTDIR="$LFS" install
}

build_sed() {
  cd "$BUILD_DIR" && tar -xf "$LFS/sources/sed-4.9.tar.xz" && cd sed-4.9
  ./configure --prefix=/usr --host="$LFS_TGT" --build="$(./build-aux/config.guess)"
  make && make DESTDIR="$LFS" install
}

build_tar() {
  cd "$BUILD_DIR" && tar -xf "$LFS/sources/tar-1.35.tar.xz" && cd tar-1.35
  ./configure --prefix=/usr --host="$LFS_TGT" --build="$(build-aux/config.guess)"
  make && make DESTDIR="$LFS" install
}

build_xz() {
  cd "$BUILD_DIR" && tar -xf "$LFS/sources/xz-5.8.1.tar.xz" && cd xz-5.8.1
  ./configure --prefix=/usr --host="$LFS_TGT" --build="$(build-aux/config.guess)" --disable-static --docdir=/usr/share/doc/xz-5.8.1
  make && make DESTDIR="$LFS" install
  rm -v "$LFS/usr/lib/liblzma.la"
}

build_binutils_p2() {
  cd "$BUILD_DIR" && tar -xf "$LFS/sources/binutils-2.45.tar.xz" && cd binutils-2.45
  sed '6031s/$add_dir//' -i ltmain.sh
  mkdir -v build && cd build
  ../configure --prefix=/usr \
               --build="$(../config.guess)" \
               --host="$LFS_TGT" \
               --disable-nls \
               --enable-shared \
               --enable-gprofng=no \
               --disable-werror \
               --enable-64-bit-bfd \
               --enable-new-dtags \
               --enable-default-hash-style=gnu
  make && make DESTDIR="$LFS" install
  rm -v "$LFS"/usr/lib/lib{bfd,ctf,ctf-nobfd,opcodes,sframe}.{a,la}
}

build_gcc_p2() {
  cd "$BUILD_DIR" && tar -xf "$LFS/sources/gcc-15.2.0.tar.xz" && cd gcc-15.2.0
  tar -xf "$LFS/sources/mpfr-4.2.2.tar.xz" && mv -v mpfr-4.2.2 mpfr
  tar -xf "$LFS/sources/gmp-6.3.0.tar.xz" && mv -v gmp-6.3.0 gmp
  tar -xf "$LFS/sources/mpc-1.3.1.tar.gz" && mv -v mpc-1.3.1 mpc

  case $(uname -m) in
    x86_64)
      sed -e '/m64=/s/lib64/lib/' -i.orig gcc/config/i386/t-linux64
    ;;
  esac

  sed '/thread_header =/s/@.*@/gthr-posix.h/' -i libgcc/Makefile.in libstdc++-v3/include/Makefile.in

  mkdir -v build && cd build
  ../configure \
      --build="$(../config.guess)" \
      --host="$LFS_TGT" \
      --target="$LFS_TGT" \
      LDFLAGS_FOR_TARGET="-L$PWD/$LFS_TGT/libgcc" \
      --prefix=/usr \
      --with-build-sysroot="$LFS" \
      --enable-default-pie \
      --enable-default-ssp \
      --disable-nls \
      --disable-multilib \
      --disable-libatomic \
      --disable-libgomp \
      --disable-libquadmath \
      --disable-libsanitizer \
      --disable-libssp \
      --disable-libvtv \
      --enable-languages=c,c++
  make && make DESTDIR="$LFS" install
  ln -sfv gcc "$LFS/usr/bin/cc"
}

run_step ch6-01-m4          build_m4
run_step ch6-02-ncurses     build_ncurses
run_step ch6-03-bash        build_bash
run_step ch6-04-coreutils   build_coreutils
run_step ch6-05-diffutils   build_diffutils
run_step ch6-06-file        build_file
run_step ch6-07-findutils   build_findutils
run_step ch6-08-gawk        build_gawk
run_step ch6-09-grep        build_grep
run_step ch6-10-gzip        build_gzip
run_step ch6-11-make        build_make
run_step ch6-12-patch       build_patch
run_step ch6-13-sed         build_sed
run_step ch6-14-tar         build_tar
run_step ch6-15-xz          build_xz
run_step ch6-16-binutils-p2 build_binutils_p2
run_step ch6-17-gcc-p2      build_gcc_p2

echo "=== CAPITULO 6 (FERRAMENTAS TEMPORARIAS) CONCLUIDO ==="
