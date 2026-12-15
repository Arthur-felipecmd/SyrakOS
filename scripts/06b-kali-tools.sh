#!/usr/bin/env bash
# SyrakOS Security Toolkit (ferramentas classicas estilo Kali compiladas/instaladas nativamente no LFS)
# Inclui: libpcap, tcpdump, nmap (+ ncat/nping), curl, openssh, sqlmap, nikto
set -euo pipefail

export MAKEFLAGS="-j$(nproc)"
SRC_DIR="/sources/seckit"
BUILD_DIR="/sources/build-seckit"
STAMP_DIR="/sources/.stamps"
mkdir -p "$SRC_DIR" "$BUILD_DIR" "$STAMP_DIR"

run_step() {
  local name="$1"
  shift
  if [ -f "$STAMP_DIR/$name.done" ]; then
    echo ">>> [SKIP] $name ja instalado"
    return 0
  fi
  echo ">>> [BUILD] Instalando $name ($(date '+%H:%M:%S'))..."
  rm -rf "$BUILD_DIR"/*
  "$@"
  rm -rf "$BUILD_DIR"/*
  touch "$STAMP_DIR/$name.done"
  echo ">>> [OK] $name instalado ($(date '+%H:%M:%S'))"
}

b_libpcap() {
  cd "$BUILD_DIR" && tar -xf "$SRC_DIR/libpcap-1.10.5.tar.gz" && cd libpcap-1.10.5
  ./configure --prefix=/usr --disable-static
  make && make install
}

b_tcpdump() {
  cd "$BUILD_DIR" && tar -xf "$SRC_DIR/tcpdump-4.99.5.tar.gz" && cd tcpdump-4.99.5
  ./configure --prefix=/usr
  make && make install
}

b_nmap() {
  cd "$BUILD_DIR" && tar -xf "$SRC_DIR/nmap-7.95.tar.bz2" && cd nmap-7.95
  # Evitar re-execucao de aclocal-1.16 no libpcre embutido
  find libpcre -name "aclocal.m4" -o -name "configure" -o -name "Makefile.in" | xargs touch || true
  ./configure --prefix=/usr --with-libpcap=/usr --without-zenmap --without-ndiff --with-openssl=/usr
  make -j1 && make -j1 install
}

b_curl() {
  cd "$BUILD_DIR" && tar -xf "$SRC_DIR/curl-8.12.1.tar.xz" && cd curl-8.12.1
  ./configure --prefix=/usr --disable-static --with-openssl --enable-threaded-resolver --without-libpsl
  make && make install
}

b_openssh() {
  cd "$BUILD_DIR" && tar -xf "$SRC_DIR/openssh-9.9p2.tar.gz" && cd openssh-9.9p2
  install -v -g sys -m700 -d /var/lib/sshd
  groupadd -g 50 sshd 2>/dev/null || true
  useradd -c 'sshd PrivSep' -d /var/lib/sshd -g sshd -s /bin/false -u 50 sshd 2>/dev/null || true
  ./configure --prefix=/usr --sysconfdir=/etc/ssh --with-privsep-path=/var/lib/sshd --with-default-path=/usr/bin --with-superuser-path=/usr/sbin:/usr/bin --with-pid-dir=/run
  make && make install
}

b_sqlmap() {
  rm -rf /opt/sqlmap
  mkdir -p /opt/sqlmap
  tar -xf "$SRC_DIR/sqlmap.tar.gz" --strip-components=1 -C /opt/sqlmap
  cat > /usr/bin/sqlmap << 'EOF'
#!/usr/bin/env bash
exec python3 /opt/sqlmap/sqlmap.py "$@"
EOF
  chmod +x /usr/bin/sqlmap
}

b_nikto() {
  rm -rf /opt/nikto
  mkdir -p /opt/nikto
  tar -xf "$SRC_DIR/nikto.tar.gz" --strip-components=1 -C /opt/nikto
  cat > /usr/bin/nikto << 'EOF'
#!/usr/bin/env bash
exec perl /opt/nikto/program/nikto.pl "$@"
EOF
  chmod +x /usr/bin/nikto
}

run_step sec-01-libpcap b_libpcap
run_step sec-02-tcpdump b_tcpdump
run_step sec-03-nmap    b_nmap
run_step sec-04-curl    b_curl
run_step sec-05-openssh b_openssh
run_step sec-06-sqlmap  b_sqlmap
run_step sec-07-nikto   b_nikto

echo "=== SYRAKOS SECURITY TOOLKIT (KALI KIT) INSTALADO ==="
