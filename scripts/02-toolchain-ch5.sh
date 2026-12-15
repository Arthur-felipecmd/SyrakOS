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

BUILD_DIR="$LFS/sources/build-ch5"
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

build_binutils_p1() {
  cd "$BUILD_DIR"
  tar -xf "$LFS/sources/binutils-2.45.tar.xz"
  cd binutils-2.45
  mkdir -v build && cd build
  ../configure --prefix="$LFS/tools" \
               --with-sysroot="$LFS" \
               --target="$LFS_TGT" \
               --disable-nls \
               --enable-gprofng=no \
               --disable-werror \
               --enable-new-dtags \
               --enable-default-hash-style=gnu
  make
  make install
}

build_gcc_p1() {
  cd "$BUILD_DIR"
  tar -xf "$LFS/sources/gcc-15.2.0.tar.xz"
  cd gcc-15.2.0
  tar -xf "$LFS/sources/mpfr-4.2.2.tar.xz" && mv -v mpfr-4.2.2 mpfr
  tar -xf "$LFS/sources/gmp-6.3.0.tar.xz" && mv -v gmp-6.3.0 gmp
  tar -xf "$LFS/sources/mpc-1.3.1.tar.gz" && mv -v mpc-1.3.1 mpc

  case $(uname -m) in
    x86_64)
      sed -e '/m64=/s/lib64/lib/' -i.orig gcc/config/i386/t-linux64
    ;;
  esac

  mkdir -v build && cd build
  ../configure \
      --target="$LFS_TGT" \
      --prefix="$LFS/tools" \
      --with-glibc-version=2.42 \
      --with-sysroot="$LFS" \
      --with-newlib \
      --without-headers \
      --enable-default-pie \
      --enable-default-ssp \
      --disable-nls \
      --disable-shared \
      --disable-multilib \
      --disable-threads \
      --disable-libatomic \
      --disable-libgomp \
      --disable-libquadmath \
      --disable-libssp \
      --disable-libvtv \
      --disable-libstdcxx \
      --enable-languages=c,c++
  make
  make install
  cd ..
  cat gcc/limitx.h gcc/glimits.h gcc/limity.h > \
    "$(dirname "$("$LFS_TGT"-gcc -print-libgcc-file-name)")/include/limits.h"
}

build_linux_headers() {
  cd "$BUILD_DIR"
  tar -xf "$LFS/sources/linux-6.16.1.tar.xz"
  cd linux-6.16.1
  make mrproper
  make headers
  find usr/include -type f ! -name '*.h' -delete
  cp -rv usr/include "$LFS/usr"
}

build_glibc() {
  cd "$BUILD_DIR"
  tar -xf "$LFS/sources/glibc-2.42.tar.xz"
  cd glibc-2.42

  case $(uname -m) in
    x86_64)
      ln -sfv ../lib/ld-linux-x86-64.so.2 "$LFS/lib64"
      ln -sfv ../lib/ld-linux-x86-64.so.2 "$LFS/lib64/ld-lsb-x86-64.so.3"
    ;;
  esac

  patch -Np1 -i "$LFS/sources/glibc-2.42-fhs-1.patch"

  mkdir -v build && cd build
  echo "rootsbindir=/usr/sbin" > configparms
  ../configure \
        --prefix=/usr \
        --host="$LFS_TGT" \
        --build="$(../scripts/config.guess)" \
        --enable-kernel=5.4 \
        --with-headers="$LFS/usr/include" \
        --disable-nscd \
        libc_cv_slibdir=/usr/lib
  make
  make DESTDIR="$LFS" install
  sed '/RTLDLIST=/s@/usr@@g' -i "$LFS/usr/bin/ldd"

  # Sanity check da toolchain
  echo 'int main(){}' | "$LFS_TGT"-gcc -x c - -o a.out
  readelf -l a.out | grep ': /lib'
  rm -v a.out
}

build_libstdcxx() {
  cd "$BUILD_DIR"
  tar -xf "$LFS/sources/gcc-15.2.0.tar.xz"
  cd gcc-15.2.0
  mkdir -v build && cd build
  ../libstdc++-v3/configure \
      --host="$LFS_TGT" \
      --build="$(../config.guess)" \
      --prefix=/usr \
      --disable-multilib \
      --disable-nls \
      --disable-libstdcxx-pch \
      --with-gxx-include-dir="/tools/$LFS_TGT/include/c++/15.2.0"
  make
  make DESTDIR="$LFS" install
  rm -v "$LFS"/usr/lib/lib{stdc++{,exp,fs},supc++}.la
}

run_step ch5-01-binutils-p1 build_binutils_p1
run_step ch5-02-gcc-p1      build_gcc_p1
run_step ch5-03-linux-hdrs  build_linux_headers
run_step ch5-04-glibc       build_glibc
run_step ch5-05-libstdcxx   build_libstdcxx

echo "=== CAPITULO 5 (CROSS-TOOLCHAIN) CONCLUIDO ==="
