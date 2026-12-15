#!/usr/bin/env bash
# Baixa os fontes do Security Toolkit (estilo Kali) para /mnt/lfs/sources/seckit
set -euo pipefail

DEST="/mnt/lfs/sources/seckit"
mkdir -pv "$DEST"
cd "$DEST"

dl() {
  local file="$1"
  local url="$2"
  if [ ! -s "$file" ]; then
    echo ">>> Baixando $file..."
    curl -4 -fL --retry 3 --connect-timeout 20 "$url" -o "$file"
  else
    echo ">>> [OK] $file ja existe"
  fi
}

dl libpcap-1.10.5.tar.gz "https://www.tcpdump.org/release/libpcap-1.10.5.tar.gz"
dl tcpdump-4.99.5.tar.gz "https://www.tcpdump.org/release/tcpdump-4.99.5.tar.gz"
dl nmap-7.95.tar.bz2     "https://nmap.org/dist/nmap-7.95.tar.bz2"
dl curl-8.12.1.tar.xz    "https://curl.se/download/curl-8.12.1.tar.xz"
dl openssh-9.9p2.tar.gz  "https://cdn.openbsd.org/pub/OpenBSD/OpenSSH/portable/openssh-9.9p2.tar.gz"
dl sqlmap.tar.gz         "https://github.com/sqlmapproject/sqlmap/archive/refs/heads/master.tar.gz"
dl nikto.tar.gz          "https://github.com/sullo/nikto/archive/refs/heads/master.tar.gz"

echo "=== FONTES DO SYRAKOS SECURITY TOOLKIT PRONTOS ==="
