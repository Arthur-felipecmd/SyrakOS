#!/usr/bin/env bash
# SyrakOS 2.1 - Etapa 4: Funcionalidades Exclusivas (syrak-ghost, settarget, syrak-op), Instalador Grafico Calamares e Painel/Atalhos XFCE4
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
apt-get install -y --no-install-recommends calamares calamares-settings-debian cryptsetup lvm2 grub-efi-amd64-bin || true

# === 1. settarget / cleartarget (Alvo Global na Barra Superior + Conky HUD + $TARGET no Zsh) ===
cat > /usr/local/bin/settarget << "EOFTGT"
#!/usr/bin/env bash
if [ -z "${1:-}" ]; then
  echo "Uso: settarget <IP_OU_DOMINIO>  (para limpar: cleartarget)"
  exit 1
fi
echo "$1" > /tmp/syrakos-target
chmod 666 /tmp/syrakos-target 2>/dev/null || true
if [ -n "${DISPLAY:-}" ] && command -v xclip >/dev/null 2>&1; then
  printf "%s" "$1" | xclip -selection clipboard || true
fi
command -v notify-send >/dev/null 2>&1 && notify-send "SyrakOS // Alvo Definido" "TARGET = $1 (copiado p/ clipboard)" || true
echo "[+] TARGET definido para: $1"
EOFTGT
chmod +x /usr/local/bin/settarget

cat > /usr/local/bin/cleartarget << "EOFCLR"
#!/usr/bin/env bash
rm -f /tmp/syrakos-target
command -v notify-send >/dev/null 2>&1 && notify-send "SyrakOS // Alvo Limpo" "TARGET removido" || true
echo "[*] TARGET limpo."
EOFCLR
chmod +x /usr/local/bin/cleartarget

# === 2. syrak-ghost (Modo Stealth / Tor + Proxychains + Anti-IPv6 Leak + MAC Spoof opcional) ===
cat > /usr/local/bin/syrak-ghost << "EOFGHOST"
#!/usr/bin/env bash
set -euo pipefail

ACTION="${1:-status}"
if [ "$(id -u)" -ne 0 ] && [ "$ACTION" != "status" ]; then
  exec sudo "$0" "$@"
fi

case "$ACTION" in
  on)
    echo "[*] Ativando SyrakOS Ghost Mode (Stealth + Tor + Proxychains + IPv6 Block)..."
    sysctl -w net.ipv6.conf.all.disable_ipv6=1 >/dev/null 2>&1 || true
    sysctl -w net.ipv6.conf.default.disable_ipv6=1 >/dev/null 2>&1 || true

    if [ -f /etc/proxychains4.conf ]; then
      sed -i "s/^#dynamic_chain/dynamic_chain/; s/^strict_chain/#strict_chain/; s/socks4 \t127.0.0.1 9050/socks5 127.0.0.1 9050/" /etc/proxychains4.conf || true
    fi

    systemctl start tor || service tor start || true
    echo "ACTIVE" > /tmp/syrakos-ghost
    chmod 666 /tmp/syrakos-ghost
    echo "[+] Ghost Mode ATIVO! Use: proxychains4 <comando> (ex: proxychains4 nmap -sT -Pn ALVO)"
    ;;
  off)
    echo "[*] Desativando SyrakOS Ghost Mode..."
    systemctl stop tor 2>/dev/null || true
    sysctl -w net.ipv6.conf.all.disable_ipv6=0 >/dev/null 2>&1 || true
    sysctl -w net.ipv6.conf.default.disable_ipv6=0 >/dev/null 2>&1 || true
    rm -f /tmp/syrakos-ghost /run/syrakos-ghost
    echo "[+] Ghost Mode DESATIVADO."
    ;;
  toggle)
    if [ -f /tmp/syrakos-ghost ]; then
      "$0" off
    else
      "$0" on
    fi
    ;;
  status|*)
    if [ -f /tmp/syrakos-ghost ]; then
      echo "[GHOST: ON] Tor ativo na porta 9050 | IPv6 bloqueado | Proxychains4 pronto."
    else
      echo "[GHOST: OFF] Conexao direta padrao."
    fi
    ;;
esac
EOFGHOST
chmod +x /usr/local/bin/syrak-ghost

# === 3. syrak-op (Criador de Operacoes / Workspace estruturado de Pentest) ===
cat > /usr/local/bin/syrak-op << "EOFOP"
#!/usr/bin/env bash
set -euo pipefail
CMD="${1:-status}"
BASE="$HOME/Operacoes"

case "$CMD" in
  novo|new)
    NAME="${2:-}"
    if [ -z "$NAME" ]; then
      echo "Uso: syrak-op novo <nome-da-operacao> [IP_ALVO]"
      exit 1
    fi
    OP_DIR="$BASE/$NAME"
    mkdir -p "$OP_DIR"/{01-recon,02-nmap,03-web,04-ad,05-creds,06-loot,07-relatorio}
    echo "$NAME" > /tmp/syrakos-op
    chmod 666 /tmp/syrakos-op 2>/dev/null || true
    if [ -n "${3:-}" ]; then
      settarget "$3"
    fi
    cat > "$OP_DIR/07-relatorio/relatorio.md" << EOFMD
# Relatorio de Operacao: $NAME
- **Data:** $(date "+%d/%m/%Y %H:%M")
- **Sistema:** SyrakOS 2.1 Cyber Edition
- **Alvo Inicial:** ${3:-N/A}

## 1. Reconhecimento & Superficie
## 2. Vulnerabilidades Identificadas
## 3. Evidencias & Credenciais
## 4. Recomendacoes de Mitigacao
EOFMD
    echo "[+] Operacao criada em: $OP_DIR"
    ls -1 "$OP_DIR"
    ;;
  listar|list)
    mkdir -p "$BASE"
    ls -la "$BASE"
    ;;
  *)
    echo "Operacao ativa: $(cat /tmp/syrakos-op 2>/dev/null || echo default)"
    echo "Comandos: syrak-op novo <nome> [IP]  |  syrak-op listar"
    ;;
esac
EOFOP
chmod +x /usr/local/bin/syrak-op

# === 4. Branding SyrakOS no Calamares + Lancador "Instalar SyrakOS" + Ghost Mode ===
if [ -d /etc/calamares/branding/debian ]; then
  sed -i "s/Debian GNU\/Linux/SyrakOS Cyber Edition/g; s/Debian/SyrakOS/g" /etc/calamares/branding/debian/branding.desc || true
  cp -fv /usr/share/pixmaps/syrakos-icon-64.png /etc/calamares/branding/debian/squid.png 2>/dev/null || true
fi

cat > /usr/share/applications/syrakos-ghost.desktop << "EOFGH"
[Desktop Entry]
Version=1.0
Type=Application
Name=00 · SyrakOS Ghost Mode (Tor/Stealth)
Comment=Alternar modo anonimo Tor + Proxychains + bloqueio IPv6
Icon=kali-undercover
Exec=/usr/local/bin/syrak-tool "Ghost Mode" "sudo syrak-ghost toggle; syrak-ghost status"
Terminal=false
Categories=Security;Network;
EOFGH

cat > /usr/share/applications/syrakos-installer.desktop << "EOFINS"
[Desktop Entry]
Version=1.0
Type=Application
Name=Instalar SyrakOS no PC
Comment=Instalador grafico Calamares com suporte a criptografia LUKS
Icon=system-software-install
Exec=sudo calamares
Terminal=false
Categories=System;
EOFINS

# === 5. Atualizar Identidade 2.1 + Painel XFCE (com Widget TARGET/VPN/GHOST) + Atalhos Rofi + Autostart Conky ===
sed -i "s/2.0/2.1/g" /etc/os-release

update_user_ui() {
  local H="$1"
  mkdir -p "$H/.config/xfce4/panel" "$H/.config/xfce4/xfconf/xfce-perchannel-xml" "$H/.config/autostart"

  # Config do plugin genmon-8 (TARGET | VPN | GHOST na barra superior roxa!)
  cat > "$H/.config/xfce4/panel/genmon-8.rc" << "EOFGM"
Command=/usr/local/bin/syrak-bar-status
UseLabel=0
Text=SyrakOS
UpdatePeriod=2500
Font=JetBrains Mono Bold 8.5
EOFGM

  # Injetar plugin-8 (genmon) na barra superior roxa (panel-1) antes do systray
  cat > "$H/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-panel.xml" << "EOFPNL"
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-panel" version="1.0">
  <property name="configver" type="int" value="2"/>
  <property name="panels" type="array">
    <value type="int" value="1"/>
    <value type="int" value="2"/>
    <property name="dark-mode" type="bool" value="true"/>
    <property name="panel-1" type="empty">
      <property name="position" type="string" value="p=6;x=0;y=0"/>
      <property name="length" type="uint" value="100"/>
      <property name="position-locked" type="bool" value="true"/>
      <property name="icon-size" type="uint" value="18"/>
      <property name="size" type="uint" value="28"/>
      <property name="plugin-ids" type="array">
        <value type="int" value="1"/>
        <value type="int" value="2"/>
        <value type="int" value="3"/>
        <value type="int" value="4"/>
        <value type="int" value="5"/>
        <value type="int" value="8"/>
        <value type="int" value="6"/>
        <value type="int" value="7"/>
      </property>
    </property>
    <property name="panel-2" type="empty">
      <property name="position" type="string" value="p=10;x=0;y=0"/>
      <property name="size" type="uint" value="48"/>
      <property name="icon-size" type="uint" value="36"/>
      <property name="length" type="uint" value="1"/>
      <property name="length-adjust" type="bool" value="true"/>
      <property name="position-locked" type="bool" value="true"/>
      <property name="plugin-ids" type="array">
        <value type="int" value="10"/>
        <value type="int" value="11"/>
        <value type="int" value="12"/>
        <value type="int" value="13"/>
        <value type="int" value="14"/>
        <value type="int" value="15"/>
        <value type="int" value="16"/>
        <value type="int" value="17"/>
        <value type="int" value="18"/>
        <value type="int" value="19"/>
      </property>
    </property>
  </property>
  <property name="plugins" type="empty">
    <property name="plugin-1" type="string" value="whiskermenu"/>
    <property name="plugin-2" type="string" value="pager"/>
    <property name="plugin-3" type="string" value="separator">
      <property name="expand" type="bool" value="true"/>
      <property name="style" type="uint" value="0"/>
    </property>
    <property name="plugin-4" type="string" value="clock">
      <property name="digital-layout" type="uint" value="3"/>
      <property name="digital-time-format" type="string" value="%d de %b  %H:%M"/>
    </property>
    <property name="plugin-5" type="string" value="separator">
      <property name="expand" type="bool" value="true"/>
      <property name="style" type="uint" value="0"/>
    </property>
    <property name="plugin-8" type="string" value="genmon"/>
    <property name="plugin-6" type="string" value="systray">
      <property name="square-icons" type="bool" value="true"/>
    </property>
    <property name="plugin-7" type="string" value="actions"/>
    <property name="plugin-10" type="string" value="launcher"><property name="items" type="array"><value type="string" value="10.desktop"/></property></property>
    <property name="plugin-11" type="string" value="launcher"><property name="items" type="array"><value type="string" value="11.desktop"/></property></property>
    <property name="plugin-12" type="string" value="launcher"><property name="items" type="array"><value type="string" value="12.desktop"/></property></property>
    <property name="plugin-13" type="string" value="launcher"><property name="items" type="array"><value type="string" value="13.desktop"/></property></property>
    <property name="plugin-14" type="string" value="launcher"><property name="items" type="array"><value type="string" value="14.desktop"/></property></property>
    <property name="plugin-15" type="string" value="launcher"><property name="items" type="array"><value type="string" value="15.desktop"/></property></property>
    <property name="plugin-16" type="string" value="launcher"><property name="items" type="array"><value type="string" value="16.desktop"/></property></property>
    <property name="plugin-17" type="string" value="launcher"><property name="items" type="array"><value type="string" value="17.desktop"/></property></property>
    <property name="plugin-18" type="string" value="launcher"><property name="items" type="array"><value type="string" value="18.desktop"/></property></property>
    <property name="plugin-19" type="string" value="launcher"><property name="items" type="array"><value type="string" value="19.desktop"/></property></property>
  </property>
</channel>
EOFPNL

  # Atalhos de teclado: Super+space e Alt+space abrem Rofi; Ctrl+Alt+T abre Terminal
  cat > "$H/.config/xfce4/xfconf/xfce-perchannel-xml/xfce4-keyboard-shortcuts.xml" << "EOFKEYS"
<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfce4-keyboard-shortcuts" version="1.0">
  <property name="commands" type="empty">
    <property name="custom" type="empty">
      <property name="override" type="bool" value="true"/>
      <property name="&lt;Super&gt;space" type="string" value="/usr/local/bin/syrak-launcher"/>
      <property name="&lt;Alt&gt;space" type="string" value="/usr/local/bin/syrak-launcher"/>
      <property name="&lt;Primary&gt;&lt;Alt&gt;t" type="string" value="xfce4-terminal"/>
      <property name="&lt;Super&gt;Return" type="string" value="xfce4-terminal"/>
      <property name="&lt;Super&gt;e" type="string" value="thunar"/>
    </property>
  </property>
</channel>
EOFKEYS

  # Autostart: Wallpaper + Conky HUD + Terminal Zsh com syrakfetch
  cat > "$H/.config/autostart/syrakos-welcome.desktop" << "EOFAUTO"
[Desktop Entry]
Type=Application
Name=SyrakOS HUD & Welcome
Exec=sh -c "feh --bg-fill /usr/share/backgrounds/syrakos/syrakos-wallpaper.png 2>/dev/null; conky -c /etc/syrakos/conky.conf -d 2>/dev/null; xfce4-terminal --geometry=82x22+48+76"
Terminal=false
X-GNOME-Autostart-enabled=true
EOFAUTO

  # Atualizar favoritos do Whisker Menu incluindo Ghost Mode, Metasploit, Nuclei, Responder e Instalador
  cat > "$H/.config/xfce4/panel/whiskermenu-1.rc" << "EOFWM"
button-title= SyrakOS
button-icon=/usr/share/pixmaps/syrakos-icon-28.png
show-button-title=true
show-button-icon=true
launcher-show-name=true
launcher-show-description=true
category-show-name=true
menu-width=640
menu-height=480
menu-opacity=100
position-search-alternate=true
position-categories-alternate=true
favorites=syrakos-ghost.desktop,firefox-esr.desktop,brave-browser.desktop,xfce4-terminal.desktop,thunar.desktop,org.wireshark.Wireshark.desktop,syrakos-metasploit.desktop,syrakos-nuclei.desktop,syrakos-responder.desktop,syrakos-evilwinrm.desktop,syrakos-nmap.desktop,syrakos-sqlmap.desktop,syrakos-hydra.desktop,syrakos-installer.desktop
EOFWM
}

update_user_ui /etc/skel
update_user_ui /root
update_user_ui /home/arthur
chown -R arthur:arthur /home/arthur/.config

systemctl disable tor 2>/dev/null || true
update-initramfs -u -k all
apt-get clean
'

rm -f "$ROOTFS/usr/sbin/policy-rc.d"
echo "=== ETAPA 2.1-04 (FEATURES EXCLUSIVAS + CALAMARES + HUD/ROFI) CONCLUIDA ==="
