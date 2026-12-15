#!/usr/bin/env python3
"""
SyrakOS Top Panel & Kali-Style Applications Menu (Dark Indigo-Purple + Cicada Moth)
"""
import os
import subprocess
import time
import tkinter as tk

BG_BAR      = "#06060D"
BG_SURFACE  = "#0D0E1B"
BG_ELEVATED = "#15172B"
BG_HOVER    = "#22254A"
INDIGO      = "#5E4AE3"
VIOLET      = "#8A7CFF"
KALI_BLUE   = "#2D7FF9"
CYAN        = "#00D4FF"
CRIMSON     = "#FF2A6D"
TEXT        = "#E2E8F0"
MUTED       = "#8B95B0"

ICON_28 = "/usr/share/backgrounds/syrakos/syrakos-icon-28.png"

CATEGORIES = [
    ("01 · Info Gathering", [
        ("Nmap (Port & Service Scanner)", "nmap -h | head -n 25; echo ''; echo 'Exemplo: nmap -sC -sV 127.0.0.1'"),
        ("Masscan (Ultra-Fast Scanner)",  "masscan --help | head -n 25; echo ''; echo 'Exemplo: masscan 10.0.2.0/24 -p80,443 --rate=1000'"),
        ("Whois (Domain/IP Lookup)",      "echo 'Exemplo: whois github.com'; whois --version"),
        ("Dirsearch (Web Path Discovery)","dirsearch --help | head -n 25"),
        ("IP / Interfaces & Rotas",       "ip -c a; echo ''; ip -c route"),
    ]),
    ("02 · Web Pentest", [
        ("Nikto (Web Vulnerability Scan)","nikto -Help | head -n 25"),
        ("SQLMap (SQL Injection Auto)",   "sqlmap --version; echo 'Exemplo: sqlmap -u http://alvo/page?id=1 --dbs'"),
        ("Commix (Command Injection)",    "commix --version; echo 'Exemplo: commix --url=http://alvo/cmd?x=1'"),
        ("Curl (HTTP Recon & Headers)",   "curl --version | head -n 2; echo 'Exemplo: curl -I https://github.com'"),
    ]),
    ("03 · Password Attacks", [
        ("John the Ripper (Cracker)",     "john --help | head -n 25"),
        ("THC-Hydra (Login Brute Force)", "hydra -h | head -n 25"),
        ("OpenSSL (Crypto & Hashes)",     "openssl version; echo 'Exemplo: echo -n texto | openssl sha256'"),
    ]),
    ("04 · Sniffing & Net", [
        ("Tcpdump (Packet Sniffer)",      "tcpdump --version; echo 'Exemplo: tcpdump -i any -n port 80'"),
        ("Ncat (Netcat Avancado)",        "ncat --version; echo 'Exemplo: ncat -lvnp 4444'"),
        ("Socat (Multipurpose Relay)",    "socat -V | head -n 5"),
        ("Portas Abertas (ss -tulnp)",    "ss -tulnp"),
        ("OpenSSH Client",                "ssh -V"),
    ]),
    ("05 · System & Files", [
        ("SyrakOS Pentest Hub",           "__APP__:syrak-hub"),
        ("Gerenciador de Arquivos",       "__APP__:syrak-files"),
        ("Terminal SyrakOS",              "__TERM__"),
        ("Tmux (Terminal Multiplexer)",   "tmux"),
        ("Ranger (File Manager CLI)",     "ranger"),
        ("Monitor de Sistema (htop)",     "htop"),
        ("SyrakFetch (System Info)",      "syrakfetch"),
        ("Editor Vim",                    "vim"),
    ]),
]


def launch_cmd(title, cmd):
    if cmd == "__TERM__":
        subprocess.Popen(["xterm", "-title", "SyrakOS // Terminal"])
    elif cmd.startswith("__APP__:"):
        app = cmd.split(":", 1)[1]
        subprocess.Popen([app])
    else:
        full = f"{cmd}; echo ''; echo '--- [SyrakOS Shell Pronto] ---'; exec bash"
        subprocess.Popen(["xterm", "-title", f"SyrakOS // {title}", "-e", "bash", "-lc", full])


class SyrakPanel:
    def __init__(self):
        self.root = tk.Tk()
        self.root.title("SyrakOS Panel")
        self.root.overrideredirect(True)
        self.root.configure(bg=BG_BAR)
        self.root.attributes("-topmost", True)

        self.sw = self.root.winfo_screenwidth()
        self.bar_h = 34
        self.root.geometry(f"{self.sw}x{self.bar_h}+0+0")

        self.menu_win = None
        self.power_win = None
        self.prev_cpu = None

        # Bottom neon border
        border = tk.Frame(self.root, bg=INDIGO, height=2)
        border.pack(side="bottom", fill="x")

        bar = tk.Frame(self.root, bg=BG_BAR)
        bar.pack(side="top", fill="both", expand=True)

        # Left: Start button with Cicada Moth icon
        self.moth_img = None
        if os.path.exists(ICON_28):
            try:
                self.moth_img = tk.PhotoImage(file=ICON_28)
            except Exception:
                self.moth_img = None

        start_btn = tk.Button(
            bar,
            text=" SYRAKOS " if self.moth_img else " ◈ SYRAKOS ",
            image=self.moth_img,
            compound="left",
            command=self.toggle_menu,
            bg=BG_ELEVATED,
            fg=VIOLET,
            activebackground=INDIGO,
            activeforeground="#FFFFFF",
            relief="flat",
            bd=0,
            padx=8,
            font=("DejaVu Sans Mono", 10, "bold"),
            cursor="hand2",
        )
        start_btn.pack(side="left", fill="y", padx=(4, 6), pady=2)

        # Quick launch buttons (Kali style)
        quick = [
            (" >_ Terminal ", "__TERM__", CYAN),
            (" ⊞ Pentest Hub ", "__APP__:syrak-hub", KALI_BLUE),
            (" ▤ Arquivos ", "__APP__:syrak-files", TEXT),
            (" ◈ Monitor ", "htop", VIOLET),
        ]
        for label, cmd, color in quick:
            b = tk.Button(
                bar,
                text=label,
                command=lambda l=label, c=cmd: launch_cmd(l.strip(), c),
                bg=BG_BAR,
                fg=color,
                activebackground=BG_HOVER,
                activeforeground="#FFFFFF",
                relief="flat",
                bd=0,
                padx=6,
                font=("DejaVu Sans Mono", 9, "bold"),
                cursor="hand2",
            )
            b.pack(side="left", fill="y", padx=2, pady=2)

        # Right: Power + Clock + Telemetry
        pwr_btn = tk.Button(
            bar,
            text=" ⏻ ",
            command=self.toggle_power,
            bg=BG_BAR,
            fg=CRIMSON,
            activebackground=CRIMSON,
            activeforeground="#FFFFFF",
            relief="flat",
            bd=0,
            padx=8,
            font=("DejaVu Sans Mono", 11, "bold"),
            cursor="hand2",
        )
        pwr_btn.pack(side="right", fill="y", padx=(2, 4), pady=2)

        self.clock_lbl = tk.Label(
            bar, text="", bg=BG_SURFACE, fg=CYAN,
            font=("DejaVu Sans Mono", 9, "bold"), padx=10
        )
        self.clock_lbl.pack(side="right", fill="y", padx=3, pady=2)

        self.stat_lbl = tk.Label(
            bar, text="", bg=BG_BAR, fg=MUTED,
            font=("DejaVu Sans Mono", 9), padx=8
        )
        self.stat_lbl.pack(side="right", fill="y", padx=2)

        self.update_stats()

    def read_cpu_pct(self):
        try:
            with open("/proc/stat") as f:
                parts = [int(x) for x in f.readline().split()[1:8]]
            idle = parts[3] + parts[4]
            total = sum(parts)
            if self.prev_cpu is None:
                self.prev_cpu = (idle, total)
                return 0
            d_idle = idle - self.prev_cpu[0]
            d_total = total - self.prev_cpu[1]
            self.prev_cpu = (idle, total)
            return int(100 * (1 - d_idle / max(d_total, 1)))
        except Exception:
            return 0

    def read_mem(self):
        try:
            info = {}
            with open("/proc/meminfo") as f:
                for line in f:
                    k, v = line.split(":", 1)
                    info[k] = int(v.strip().split()[0])
            used = (info["MemTotal"] - info.get("MemAvailable", info["MemFree"])) / 1024
            tot = info["MemTotal"] / 1024
            return f"{used:.0f}M/{tot:.0f}M"
        except Exception:
            return "n/a"

    def read_ip(self):
        try:
            out = subprocess.check_output(
                ["ip", "-4", "-o", "addr", "show", "scope", "global"],
                stderr=subprocess.DEVNULL, text=True
            )
            for line in out.splitlines():
                parts = line.split()
                if len(parts) >= 4:
                    return parts[3].split("/")[0]
        except Exception:
            pass
        return "offline"

    def update_stats(self):
        cpu = self.read_cpu_pct()
        mem = self.read_mem()
        ip = self.read_ip()
        self.stat_lbl.config(text=f"CPU {cpu:2d}%  |  RAM {mem}  |  IP {ip}")
        self.clock_lbl.config(text=time.strftime("%H:%M:%S  |  %d/%m/%Y"))
        self.root.after(2000, self.update_stats)

    def close_popups(self):
        if self.menu_win and self.menu_win.winfo_exists():
            self.menu_win.destroy()
        self.menu_win = None
        if self.power_win and self.power_win.winfo_exists():
            self.power_win.destroy()
        self.power_win = None

    def toggle_menu(self):
        if self.menu_win and self.menu_win.winfo_exists():
            self.close_popups()
            return
        self.close_popups()

        w = tk.Toplevel(self.root)
        w.overrideredirect(True)
        w.configure(bg=INDIGO)
        w.attributes("-topmost", True)
        w.geometry(f"560x420+4+{self.bar_h + 2}")
        self.menu_win = w

        inner = tk.Frame(w, bg=BG_BAR)
        inner.pack(fill="both", expand=True, padx=1, pady=1)

        # Header + Search bar (Kali Whisker style)
        hdr = tk.Frame(inner, bg=BG_SURFACE, pady=8, padx=10)
        hdr.pack(fill="x")
        tk.Label(
            hdr, text="SYRAKOS // APPLICATIONS", bg=BG_SURFACE, fg=VIOLET,
            font=("DejaVu Sans Mono", 10, "bold")
        ).pack(side="left")

        search_var = tk.StringVar()
        search_entry = tk.Entry(
            hdr, textvariable=search_var, bg=BG_ELEVATED, fg=TEXT,
            insertbackground=CYAN, relief="flat", width=22,
            font=("DejaVu Sans Mono", 9)
        )
        search_entry.pack(side="right", ipady=3)
        search_entry.focus_set()

        body = tk.Frame(inner, bg=BG_BAR)
        body.pack(fill="both", expand=True)

        left = tk.Frame(body, bg=BG_SURFACE, width=190)
        left.pack(side="left", fill="y")
        left.pack_propagate(False)

        right = tk.Frame(body, bg=BG_BAR)
        right.pack(side="right", fill="both", expand=True, padx=6, pady=6)

        def render_items(items):
            for child in right.winfo_children():
                child.destroy()
            for name, cmd in items:
                btn = tk.Button(
                    right, text=f"  ▸  {name}", anchor="w",
                    command=lambda n=name, c=cmd: (self.close_popups(), launch_cmd(n, c)),
                    bg=BG_BAR, fg=TEXT, activebackground=INDIGO, activeforeground="#FFFFFF",
                    relief="flat", bd=0, pady=6, padx=6,
                    font=("DejaVu Sans Mono", 9), cursor="hand2"
                )
                btn.pack(fill="x", pady=1)

        def on_search(*_):
            q = search_var.get().strip().lower()
            if not q:
                render_items(CATEGORIES[0][1])
                return
            matched = []
            for _, apps in CATEGORIES:
                for name, cmd in apps:
                    if q in name.lower() or q in cmd.lower():
                        matched.append((name, cmd))
            render_items(matched)

        search_var.trace_add("write", on_search)

        for cat_name, apps in CATEGORIES:
            b = tk.Button(
                left, text=f" {cat_name}", anchor="w",
                command=lambda a=apps: render_items(a),
                bg=BG_SURFACE, fg=KALI_BLUE, activebackground=BG_ELEVATED, activeforeground=CYAN,
                relief="flat", bd=0, pady=9, padx=8,
                font=("DejaVu Sans Mono", 9, "bold"), cursor="hand2"
            )
            b.pack(fill="x", pady=1)

        render_items(CATEGORIES[0][1])
        w.bind("<Escape>", lambda e: self.close_popups())

    def toggle_power(self):
        if self.power_win and self.power_win.winfo_exists():
            self.close_popups()
            return
        self.close_popups()

        w = tk.Toplevel(self.root)
        w.overrideredirect(True)
        w.configure(bg=INDIGO)
        w.attributes("-topmost", True)
        w.geometry(f"190x120+{self.sw - 194}+{self.bar_h + 2}")
        self.power_win = w

        inner = tk.Frame(w, bg=BG_BAR)
        inner.pack(fill="both", expand=True, padx=1, pady=1)

        actions = [
            (" ↻  Reiniciar", ["systemctl", "reboot"], CYAN),
            (" ⏻  Desligar", ["systemctl", "poweroff"], CRIMSON),
            (" ⏏  Sair p/ TTY", ["pkill", "fluxbox"], MUTED),
        ]
        for label, cmd, color in actions:
            tk.Button(
                inner, text=label, anchor="w",
                command=lambda c=cmd: (self.close_popups(), subprocess.Popen(c)),
                bg=BG_BAR, fg=color, activebackground=BG_ELEVATED, activeforeground="#FFFFFF",
                relief="flat", bd=0, pady=8, padx=10,
                font=("DejaVu Sans Mono", 9, "bold"), cursor="hand2"
            ).pack(fill="x", pady=1)
        w.bind("<Escape>", lambda e: self.close_popups())

    def run(self):
        self.root.mainloop()


if __name__ == "__main__":
    SyrakPanel().run()
