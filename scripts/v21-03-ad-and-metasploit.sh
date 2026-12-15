#!/usr/bin/env bash
# SyrakOS 2.1 - Etapa 3: Active Directory (Impacket, NetExec/SMBMap, Evil-WinRM, Responder, Enum4linux-ng, Chisel) + Metasploit Framework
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
  smbclient smbmap impacket-scripts ldap-utils krb5-user
  ruby ruby-dev build-essential libssl-dev zlib1g-dev
  python3-ldap3 python3-yaml python3-impacket
)
AVAIL=()
for pkg in "${CANDIDATES[@]}"; do
  if LC_ALL=C apt-cache policy "$pkg" 2>/dev/null | grep "Candidate:" | grep -qv "(none)"; then
    AVAIL+=("$pkg")
  else
    echo ">>> [INFO] Opcional ausente: $pkg"
  fi
done
apt-get install -y --no-install-recommends "${AVAIL[@]}"

# === 1. Evil-WinRM (acesso remoto PowerShell/AD) ===
if ! command -v evil-winrm >/dev/null 2>&1; then
  echo ">>> Instalando Evil-WinRM via RubyGems..."
  gem install --no-document evil-winrm || true
fi

# === 2. Responder (LLMNR / NBT-NS / MDNS Poisoner para AD) ===
if [ ! -d /opt/responder ]; then
  git clone --depth 1 https://github.com/lgandx/Responder.git /opt/responder
  cat > /usr/local/bin/responder << "EOFRESP"
#!/usr/bin/env bash
exec python3 /opt/responder/Responder.py "$@"
EOFRESP
  chmod +x /usr/local/bin/responder
fi

# === 3. Enum4linux-ng (Enumeracao SMB / RPC / AD moderna) ===
if [ ! -d /opt/enum4linux-ng ]; then
  git clone --depth 1 https://github.com/cddmp/enum4linux-ng.git /opt/enum4linux-ng
  cat > /usr/local/bin/enum4linux-ng << "EOFE4L"
#!/usr/bin/env bash
exec python3 /opt/enum4linux-ng/enum4linux-ng.py "$@"
EOFE4L
  chmod +x /usr/local/bin/enum4linux-ng
fi

# === 4. Chisel (Pivoting / Tunneling TCP-over-HTTP rapido) ===
if [ ! -x /usr/local/bin/chisel ]; then
  echo ">>> Baixando Chisel oficial amd64..."
  CHISEL_URL=$(curl -4 -fsSL "https://api.github.com/repos/jpillora/chisel/releases/latest" \
    | jq -r ".assets[] | select(.name | test(\"linux_amd64\\\\.gz$\")) | .browser_download_url" | head -n1)
  if [ -n "$CHISEL_URL" ] && [ "$CHISEL_URL" != "null" ]; then
    curl -4 -fL "$CHISEL_URL" | gunzip > /usr/local/bin/chisel
    chmod +x /usr/local/bin/chisel
  fi
fi

# === 5. Metasploit Framework (instalador oficial Rapid7) ===
if ! command -v msfconsole >/dev/null 2>&1; then
  echo ">>> Instalando Metasploit Framework oficial..."
  curl -4 -fsSL https://raw.githubusercontent.com/rapid7/metasploit-omnibus/master/config/templates/metasploit-framework-wrappers/msfupdate.erb > /tmp/msfinstall
  chmod 755 /tmp/msfinstall
  /tmp/msfinstall || echo ">>> [AVISO] Falha opcional no mirror msfinstall, mantendo demais ferramentas"
  rm -f /tmp/msfinstall
fi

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

mk_app "metasploit" "04 · Metasploit Framework" "Plataforma completa de exploracao (msfconsole)" "kali-metasploit-framework" "Security" "msfconsole --version; echo Iniciando msfconsole...; msfconsole -q"
mk_app "responder"  "04 · Responder (AD/LLMNR)" "Capturador NTLMv1/v2 e poisoner LLMNR/NBT-NS"  "kali-responder"            "Security" "sudo responder -h | head -n 28"
mk_app "evilwinrm"  "04 · Evil-WinRM (AD)"      "Shell WinRM para pentest em Active Directory"  "kali-powersploit"          "Security" "evil-winrm -h | head -n 25"
mk_app "impacket"   "04 · Impacket & SMBMap"    "Suite Active Directory (secretsdump, psexec, smbmap)" "kali-exploitation-tools-trans" "Security" "ls /usr/bin/impacket-* 2>/dev/null | head -n 20; smbmap -h | head -n 12"
mk_app "chisel"     "05 · Chisel Pivoting"      "Tunel TCP/SOCKS rapido sobre HTTP/SSH"         "network-vpn"               "Network"  "chisel --help | head -n 25"

apt-get clean
'

rm -f "$ROOTFS/usr/sbin/policy-rc.d"
echo "=== ETAPA 2.1-03 (ACTIVE DIRECTORY + PIVOTING + METASPLOIT) CONCLUIDA ==="
