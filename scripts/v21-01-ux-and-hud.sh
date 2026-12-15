#!/usr/bin/env bash
# SyrakOS 2.1 - Etapa 1: UX Hacker (Zsh + Autosuggestions/Highlighting, Rofi Super+Space, Conky HUD, Plymouth Moth Splash, Top Bar Target/VPN/Ghost Widget)
set -euo pipefail

ROOTFS="/var/lib/syrakos-v2/rootfs"
REPO="/mnt/c/Users/arthur.almeida/Documents/MeuLinuxLFS"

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
apt-get install -y --no-install-recommends \
  zsh zsh-autosuggestions zsh-syntax-highlighting \
  rofi conky-all xfce4-genmon-plugin xclip libnotify-bin \
  plymouth plymouth-themes

# === 1. Tema Plymouth SyrakOS Cyber Moth ===
mkdir -pv /usr/share/plymouth/themes/syrakos
cp -fv /usr/share/pixmaps/syrakos-icon-64.png /usr/share/plymouth/themes/syrakos/logo.png
cp -fv /usr/share/backgrounds/syrakos/syrakos-logo.png /usr/share/plymouth/themes/syrakos/moth.png

cat > /usr/share/plymouth/themes/syrakos/syrakos.plymouth << "EOFPLY"
[Plymouth Theme]
Name=SyrakOS Cyber Moth
Description=SyrakOS Dark Cyber Moth Boot Splash
ModuleName=script

[script]
ImageDir=/usr/share/plymouth/themes/syrakos
ScriptFile=/usr/share/plymouth/themes/syrakos/syrakos.script
EOFPLY

cat > /usr/share/plymouth/themes/syrakos/syrakos.script << "EOFSCR"
Window.SetBackgroundTopColor(0.0, 0.0, 0.0);
Window.SetBackgroundBottomColor(0.02, 0.0, 0.05);

raw_img = Image("moth.png");
scaled_h = Math.Int(Window.GetHeight() * 0.34);
scaled_w = scaled_h;
logo_img = raw_img.Scale(scaled_w, scaled_h);
logo_sprite = Sprite(logo_img);
logo_sprite.SetX(Window.GetWidth() / 2 - scaled_w / 2);
logo_sprite.SetY(Window.GetHeight() / 2 - scaled_h / 2);

tick = 0;
fun refresh_callback () {
  tick++;
  opacity = 0.65 + 0.35 * Math.Sin(tick / 15.0);
  logo_sprite.SetOpacity(opacity);
}
Plymouth.SetRefreshFunction(refresh_callback);
EOFSCR

plymouth-set-default-theme syrakos || true

# === 2. Script do Widget da Barra Superior (TARGET | VPN | GHOST) ===
cat > /usr/local/bin/syrak-bar-status << "EOFBAR"
#!/usr/bin/env bash
TGT=$(cat /tmp/syrakos-target 2>/dev/null || true)
[ -z "$TGT" ] && TGT="none"

VPN=$(ip -4 -o addr show tun0 2>/dev/null | awk "{print \$4}" | cut -d/ -f1 | head -n1)
[ -z "$VPN" ] && VPN=$(ip -4 -o addr show wg0 2>/dev/null | awk "{print \$4}" | cut -d/ -f1 | head -n1)
[ -z "$VPN" ] && VPN="off"

if [ -f /run/syrakos-ghost ] || [ -f /tmp/syrakos-ghost ]; then
  GHOST="ON"
else
  GHOST="OFF"
fi

echo "<txt>  TARGET: $TGT   |   VPN: $VPN   |   GHOST: $GHOST  </txt>"
echo "<tool>SyrakOS Tactical Status (use: settarget IP | syrak-ghost on/off)</tool>"
EOFBAR
chmod +x /usr/local/bin/syrak-bar-status

# === 3. Tema Rofi Cyber Purple (Super+Space / Alt+Space) ===
mkdir -pv /usr/share/rofi/themes
cat > /usr/share/rofi/themes/syrakos-purple.rasi << "EOFROFI"
* {
    bg: #0D0E1B;
    bg-alt: #181828;
    fg: #F1F5F9;
    purple: #7C3AED;
    purple-dark: #4C1D95;
    cyan: #22D3EE;
    background-color: @bg;
    text-color: @fg;
    font: "JetBrains Mono 10";
}
window {
    width: 560px;
    border: 2px;
    border-color: @purple;
    border-radius: 10px;
    padding: 14px;
}
mainbox { children: [ inputbar, listview ]; spacing: 10px; }
inputbar {
    children: [ prompt, entry ];
    background-color: @bg-alt;
    border-radius: 6px;
    padding: 8px 10px;
}
prompt { text-color: @cyan; background-color: inherit; padding: 0 8px 0 0; }
entry { placeholder: "Buscar ferramenta ou aplicativo..."; background-color: inherit; }
listview { lines: 9; columns: 1; fixed-height: false; spacing: 4px; }
element { padding: 7px 10px; border-radius: 6px; }
element selected { background-color: @purple-dark; text-color: #FFFFFF; }
element-icon { size: 22px; padding: 0 10px 0 0; background-color: inherit; }
element-text { background-color: inherit; text-color: inherit; }
EOFROFI

cat > /usr/local/bin/syrak-launcher << "EOFLCH"
#!/usr/bin/env bash
exec rofi -show drun -show-icons -icon-theme "Papirus-Dark" -display-drun "SYRAKOS ▸" -theme /usr/share/rofi/themes/syrakos-purple.rasi
EOFLCH
chmod +x /usr/local/bin/syrak-launcher

# === 4. Conky Tactical HUD (canto superior direito, discreto, transparente, 0% CPU) ===
mkdir -pv /etc/syrakos
cat > /etc/syrakos/conky.conf << "EOFCONKY"
conky.config = {
    alignment = "top_right",
    background = true,
    border_width = 1,
    cpu_avg_samples = 2,
    default_color = "E2E8F0",
    color1 = "A855F7",
    color2 = "22D3EE",
    color3 = "94A3B8",
    double_buffer = true,
    draw_borders = false,
    draw_graph_borders = true,
    draw_outline = false,
    draw_shades = false,
    use_xft = true,
    font = "JetBrains Mono:size=8.5",
    gap_x = 18,
    gap_y = 44,
    minimum_height = 5,
    minimum_width = 240,
    net_avg_samples = 2,
    no_buffers = true,
    out_to_console = false,
    own_window = true,
    own_window_class = "Conky",
    own_window_type = "desktop",
    own_window_transparent = false,
    own_window_argb_visual = false,
    own_window_colour = "080810",
    own_window_hints = "undecorated,below,sticky,skip_taskbar,skip_pager",
    update_interval = 3.0,
    uppercase = false,
};

conky.text = [[
${color1}SYRAKOS 2.1 // TACTICAL HUD${color}
${color3}${hr 1}${color}
${color1}TARGET  ${color3}:${color2} ${execi 3 cat /tmp/syrakos-target 2>/dev/null || echo "none"}
${color1}GHOST   ${color3}:${color2} ${execi 3 [ -f /tmp/syrakos-ghost ] && echo "ACTIVE (TOR)" || echo "STANDBY"}
${color1}OP      ${color3}:${color} ${execi 5 cat /tmp/syrakos-op 2>/dev/null || echo "default"}
${color3}${hr 1}${color}
${color1}LAN IP  ${color3}:${color2} ${execi 5 ip -4 -o addr show scope global | grep -v tun0 | awk "{print \$4}" | head -n1}
${color1}VPN IP  ${color3}:${color2} ${execi 5 ip -4 -o addr show tun0 2>/dev/null | awk "{print \$4}" | head -n1 || echo "disconnected"}
${color1}TCP EST ${color3}:${color} ${tcp_portmon 1 65535 count} conns
${color3}${hr 1}${color}
${color1}CPU     ${color3}:${color} ${cpu cpu0}% ${alignr}${color1}${cpubar cpu0 6,110}${color}
${color1}RAM     ${color3}:${color} $mem / $memmax ($memperc%)
${color1}DISK /  ${color3}:${color} ${fs_used /} / ${fs_size /} (${fs_used_perc /}%)
${color1}UPTIME  ${color3}:${color} $uptime_short
]];
EOFCONKY

# === 5. Zsh Config Inteligente (Kali-style autosuggestions + syntax highlighting + $TARGET/$OP prompt) ===
cat > /etc/syrakos/zshrc << "EOFZSH"
export PATH=/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin
HISTFILE=~/.zsh_history
HISTSIZE=10000
SAVEHIST=10000
setopt HIST_IGNORE_DUPS SHARE_HISTORY AUTO_CD INTERACTIVE_COMMENTS

bindkey -e
bindkey "^[[3~" delete-char
bindkey "^[[H" beginning-of-line
bindkey "^[[F" end-of-line

autoload -Uz compinit && compinit -q

[ -f /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh ] && source /usr/share/zsh-autosuggestions/zsh-autosuggestions.zsh
[ -f /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh ] && source /usr/share/zsh-syntax-highlighting/zsh-syntax-highlighting.zsh
ZSH_AUTOSUGGEST_HIGHLIGHT_STYLE="fg=242"

alias ll="ls -la --color=auto"
alias ls="ls --color=auto"
alias grep="grep --color=auto"
alias ports="ss -tulnp"
alias myip="ip -4 -brief addr"
alias ghost="sudo syrak-ghost"
alias op="syrak-op"

precmd() {
  export TARGET=$(cat /tmp/syrakos-target 2>/dev/null || true)
  local tgt_badge=""
  [ -n "$TARGET" ] && tgt_badge="%F{45}[🎯 $TARGET]%f-"
  local ghost_badge=""
  [ -f /tmp/syrakos-ghost ] && ghost_badge="%F{135}[👻 GHOST]%f-"

  if [ "$(id -u)" -eq 0 ]; then
    PROMPT="%F{99}┌──(%F{197}%n%F{99}@%F{135}%m%F{99})-${ghost_badge}${tgt_badge}[%F{255}%~%F{99}]"$'\n'"└─%F{197}#%f "
  else
    PROMPT="%F{99}┌──(%F{45}%n%F{99}@%F{135}%m%F{99})-${ghost_badge}${tgt_badge}[%F{255}%~%F{99}]"$'\n'"└─%F{135}\$%f "
  fi
}

if [[ -o interactive ]] && [ -x /usr/local/bin/syrakfetch ] && [ -z "${SYRAKFETCH_SHOWN:-}" ]; then
  export SYRAKFETCH_SHOWN=1
  syrakfetch
fi
EOFZSH

cp -fv /etc/syrakos/zshrc /etc/skel/.zshrc
cp -fv /etc/syrakos/zshrc /root/.zshrc
cp -fv /etc/syrakos/zshrc /home/arthur/.zshrc
chown arthur:arthur /home/arthur/.zshrc
chsh -s /usr/bin/zsh root || true
chsh -s /usr/bin/zsh arthur || true

apt-get clean
'

rm -f "$ROOTFS/usr/sbin/policy-rc.d"
echo "=== ETAPA 2.1-01 (ZSH + ROFI + CONKY HUD + PLYMOUTH + BAR WIDGET) CONCLUIDA ==="
