#!/usr/bin/env bash
# SyrakOS 2.1 - Etapa 2: Wordlists (rockyou.txt + SecLists), Web/CVE (Nuclei, Subfinder, Httpx, Mitmproxy) e Reversa/Anonimato
set -euo pipefail

ROOTFS="/var/lib/syrakos-v2/rootfs"

mountpoint -q "$ROOTFS/dev"     || mount --bind /dev "$ROOTFS/dev"
mountpoint -q "$ROOTFS/dev/pts" || mount -t devpts devpts -o gid=5,mode=0620 "$ROOTFS/dev/pts"
mountpoint -q "$ROOTFS/proc"    || mount -t proc proc "$ROOTFS/proc"
mountpoint -q "$ROOTFS/sys"     || mount -t sysfs sysfs "$ROOTFS/sys"
mountpoint -q "$ROOTFS/run"     || mount -t tmpfs tmpfs "$ROOTFS/run"
cp -L /etc/resolv.conf "$ROOTFS/etc/resolv.conf"

cat > "$ROOTFS/usr/sbin/policy-rc.d" << 'EOF'
#!/bin/sh
exit 101
EOF
chmod +x "$ROOTFS/usr/sbin/policy-rc.d"

chroot "$ROOTFS" /usr/bin/env -i \
  HOME=/root TERM=xterm PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin \
  DEBIAN_FRONTEND=noninteractive \
  /bin/bash -c '
set -euo pipefail

apt-get update -qq
CANDIDATES=(
  mitmproxy radare2 gdb binwalk libimage-exiftool-perl steghide foremost strace ltrace
  tor proxychains4 macchanger nftables jq
)
AVAIL=()
for pkg in "${CANDIDATES[@]}"; do
  if LC_ALL=C apt-cache policy "$pkg" 2>/dev/null | grep "Candidate:" | grep -qv "(none)"; then
    AVAIL+=("$pkg")
  else
    echo ">>> [INFO] Opcional via binario direto: $pkg"
  fi
done
apt-get install -y --no-install-recommends "${AVAIL[@]}"

# Instalar Mitmproxy oficial (mitmproxy + mitmweb + mitmdump)
if ! command -v mitmproxy >/dev/null 2>&1; then
  echo ">>> Baixando Mitmproxy oficial linux-x86_64..."
  curl -4 -fL "https://downloads.mitmproxy.org/11.1.3/mitmproxy-11.1.3-linux-x86_64.tar.gz" | tar -xz -C /usr/local/bin/ || true
fi

# Instalar Radare2 oficial amd64 .deb do GitHub Releases
if ! command -v r2 >/dev/null 2>&1; then
  echo ">>> Baixando Radare2 oficial amd64..."
  R2_URL=$(curl -4 -fsSL "https://api.github.com/repos/radareorg/radare2/releases/latest" \
    | jq -r ".assets[] | select(.name | test(\"radare2_[0-9.]+_amd64\\\\.deb$\")) | .browser_download_url" | head -n1)
  if [ -n "$R2_URL" ] && [ "$R2_URL" != "null" ]; then
    curl -4 -fL "$R2_URL" -o /tmp/r2.deb && dpkg -i /tmp/r2.deb || apt-get install -f -y
    rm -f /tmp/r2.deb
  fi
fi

# === 1. Wordlists Oficiais (/usr/share/wordlists/rockyou.txt + SecLists essenciais) ===
mkdir -pv /usr/share/wordlists/seclists/{Discovery/Web-Content,Discovery/DNS,Usernames,Passwords}

if [ ! -s /usr/share/wordlists/rockyou.txt ]; then
  echo ">>> Baixando rockyou.txt..."
  curl -4 -fL --retry 3 --connect-timeout 25 \
    "https://github.com/brannondorsey/naive-hashcat/releases/download/data/rockyou.txt" \
    -o /usr/share/wordlists/rockyou.txt
fi

SL_RAW="https://raw.githubusercontent.com/danielmiessler/SecLists/master"
curl -4 -fsSL "$SL_RAW/Discovery/Web-Content/common.txt" -o /usr/share/wordlists/seclists/Discovery/Web-Content/common.txt || true
curl -4 -fsSL "$SL_RAW/Discovery/Web-Content/raft-medium-directories.txt" -o /usr/share/wordlists/seclists/Discovery/Web-Content/raft-medium-directories.txt || true
curl -4 -fsSL "$SL_RAW/Discovery/DNS/subdomains-top1million-5000.txt" -o /usr/share/wordlists/seclists/Discovery/DNS/subdomains-top1million-5000.txt || true
curl -4 -fsSL "$SL_RAW/Usernames/top-usernames-shortlist.txt" -o /usr/share/wordlists/seclists/Usernames/top-usernames-shortlist.txt || true
curl -4 -fsSL "$SL_RAW/Passwords/Common-Credentials/10k-most-common.txt" -o /usr/share/wordlists/seclists/Passwords/10k-most-common.txt || true

# === 2. ProjectDiscovery Suite (Nuclei, Subfinder, Httpx - binarios oficiais amd64) ===
install_pd_tool() {
  local repo="$1" bin="$2"
  if [ ! -x "/usr/local/bin/$bin" ]; then
    echo ">>> Baixando $bin oficial ($repo)..."
    local url
    url=$(curl -4 -fsSL "https://api.github.com/repos/projectdiscovery/$repo/releases/latest" \
      | jq -r ".assets[] | select(.name | test(\"linux_amd64\\\\.zip$\")) | .browser_download_url" | head -n1)
    if [ -n "$url" ] && [ "$url" != "null" ]; then
      rm -rf /tmp/pd && mkdir -p /tmp/pd
      curl -4 -fL "$url" -o /tmp/pd/pkg.zip
      unzip -qo /tmp/pd/pkg.zip -d /tmp/pd
      install -m 755 "/tmp/pd/$bin" "/usr/local/bin/$bin"
      rm -rf /tmp/pd
    fi
  fi
}

install_pd_tool "nuclei"    "nuclei"
install_pd_tool "subfinder" "subfinder"
install_pd_tool "httpx"     "httpx"
[ -x /usr/local/bin/httpx ] && ln -sf /usr/local/bin/httpx /usr/local/bin/httpx-pd

# Atalhos .desktop para o Whisker Menu
mk_app() {
  local id="$1" name="$2" comment="$3" icon="$4" cat="$5" cmd="$6"
  cat > "/usr/share/applications/syrakos-$id.desktop" << EOFAPP
[Desktop Entry]
Version=1.0
Type=Application
Name=$name
Comment=$comment
Icon=$icon
Exec=/usr/local/bin/syrak-tool "$name" "$cmd"
Terminal=false
Categories=$cat;Security;Network;
EOFAPP
}

mk_app "nuclei"    "02 · Nuclei CVE Scanner" "Scanner moderno de vulnerabilidades por templates" "kali-vuln-assessment-trans" "Security" "nuclei -version; echo Exemplo: nuclei -u http://\$TARGET"
mk_app "subfinder" "01 · Subfinder"          "Enumeracao rapida passiva de subdominios"          "kali-info-gathering-trans"  "Network"  "subfinder -version; echo Exemplo: subfinder -d dominio.com"
mk_app "mitmproxy" "02 · Mitmproxy HTTPS"    "Proxy interceptador interativo HTTP/HTTPS"         "kali-burpsuite"             "Security" "mitmproxy --version; echo Execute: mitmproxy -p 8080"
mk_app "radare2"   "06 · Radare2 / Reversa"  "Engenharia reversa, disassembly e binwalk"         "kali-reverse-engineering-trans" "Development" "r2 -v 2>/dev/null || gdb --version | head -n2; binwalk --help | head -n 15"
mk_app "wordlists" "03 · Wordlists & RockYou" "Dicionarios rockyou.txt e SecLists prontos"       "folder-documents"           "Security" "ls -lh /usr/share/wordlists /usr/share/wordlists/seclists/*"

apt-get clean
'

rm -f "$ROOTFS/usr/sbin/policy-rc.d"
echo "=== ETAPA 2.1-02 (WORDLISTS + NUCLEI/SUBFINDER/MITMPROXY + REVERSA) CONCLUIDA ==="
