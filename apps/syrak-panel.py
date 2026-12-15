#!/usr/bin/env python3
"""
SyrakOS Sleek Purple Desktop Shell (Arch/GNOME-inspired Slim Top Bar + Floating Bottom Dock + Kali App Grid)
"""
import os
import subprocess
import time
import tkinter as tk

# Sleek Purple + Obsidian palette matching user's reference (images.jpeg)
TOP_BG      = "#4C1D95"   # Rich royal/cyber purple slim top bar
TOP_HOVER   = "#6D28D9"
DOCK_BG     = "#230B4D"   # Deep translucent-feel purple floating dock
DOCK_BORDER = "#7C3AED"
PANEL_BG    = "#18181F"   # Clean dark charcoal (GNOME/Arch window style)
PANEL_CARD  = "#22222C"
ACCENT      = "#8B5CF6"
BLUE        = "#38BDF8"
CYAN        = "#22D3EE"
CRIMSON     = "#F43F5E"
TEXT        = "#F1F5F9"
MUTED       = "#94A3B8"

ICON_28 = "/usr/share/backgrounds/syrakos/syrakos-icon-28.png"

CATEGORIES = [
    ("01 · Info Gathering", [
        ("Nmap (Port & Service Scanner)", "nmap -h | head -n 25; echo ''; echo 'Exemplo: nmap -sC -sV 127.0.0.1'"),
        ("Masscan (Ultra-Fast Scanner)",  "masscan --help | head -n 25; echo ''; echo 'Exemplo: masscan 10.0.2.0/24 -p80,443 --rate=1000'"),
        ("Whois (Domain/IP Lookup)",      "echo 'Exemplo: whois github.com'; whois --version"),
        ("Dirsearch (Web Discovery)",     "dirsearch --help | head -n 25"),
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
        ("Tmux (Multiplexer)",            "tmux"),
        ("Ranger (File Manager CLI)",     "ranger"),
        ("Monitor de Sistema (htop)",     "htop"),
        ("SyrakFetch (System Info)",      "syrakfetch"),
        ("Editor Vim",                    "vim"),
    ]),
]

DOCK_APPS = [
    ("Terminal",     ">_",   "#1E1E2E", "#22D3EE", "__TERM__"),
    ("Pentest Hub",  "KALI", "#5B21B6", "#FFFFFF", "__APP__:syrak-hub"),
    ("Arquivos",     "DIR",  "#2563EB", "#FFFFFF", "__APP__:syrak-files"),
    ("Nmap",         "NMAP", "#0F766E", "#5EEAD4", "nmap -h | head -n 25; echo ''; echo 'Exemplo: nmap -sV 127.0.0.1'"),
    ("SQLMap",       "SQL",  "#9D174D", "#FBCFE8", "sqlmap --version; echo 'Exemplo: sqlmap -u http://alvo/page?id=1 --dbs'"),
    ("Nikto",        "WEB",  "#7E22CE", "#E9D5FF", "nikto -Help | head -n 25"),
    ("Hydra/John",   "KEY",  "#B45309", "#FEF3C7", "john --help | head -n 15; echo ''; hydra -h | head -n 12"),
    ("Tcpdump",      "NET",  "#1D4ED8", "#BAE6FD", "tcpdump --version; echo 'Exemplo: tcpdump -i any -n'"),
    ("Monitor",      "CPU",  "#3730A3", "#C7D2FE", "htop"),
    ("Aplicativos",  "APPS", "#6D28D9", "#FFFFFF", "__MENU__"),
]

MONTHS_PT = ["", "jan", "fev", "mar", "abr", "mai", "jun", "jul", "ago", "set", "out", "nov", "dez"]


def launch_cmd(title, cmd):
    if cmd == "__TERM__":
        subprocess.Popen(["xterm", "-title", "root@syrakos: ~"])
    elif cmd.startswith("__APP__:"):
        subprocess.Popen([cmd.split(":", 1)[1]])
    else:
        full = f"{cmd}; echo ''; echo '--- [SyrakOS Shell Pronto] ---'; exec bash"
        subprocess.Popen(["xterm", "-title", f"SyrakOS // {title}", "-e", "bash", "-lc", full])


class SyrakDesktopShell:
    def __init__(self):
        self.root = tk.Tk()
        self.root.title("SyrakOS Top Bar")
        self.root.overrideredirect(True)
        self.root.configure(bg=TOP_BG)
        self.root.attributes("-topmost", True)

        self.sw = self.root.winfo_screenwidth()
        self.sh = self.root.winfo_screenheight()
        self.bar_h = 26
        self.root.geometry(f"{self.sw}x{self.bar_h}+0+0")

        self.menu_win = None
        self.power_win = None
        self.tooltip_win = None

        self._build_top_bar()
        self._build_bottom_dock()
        self.update_stats()

    def _build_top_bar(self):
        bar = tk.Frame(self.root, bg=TOP_BG)
        bar.pack(fill="both", expand=True)

        # Left: minimal workspace pill / moth trigger
        left = tk.Frame(bar, bg=TOP_BG)
        left.pack(side="left", fill="y", padx=8)
        tk.Button(
            left, text="●  ○  ○", command=self.toggle_menu,
            bg=TOP_BG, fg="#E9D5FF", activebackground=TOP_HOVER, activeforeground="#FFFFFF",
            relief="flat", bd=0, font=("DejaVu Sans Mono", 9, "bold"), cursor="hand2"
        ).pack(side="left", fill="y")

        # Center: GNOME/Arch-style centered date & clock
        self.clock_lbl = tk.Label(
            bar, text="", bg=TOP_BG, fg="#FFFFFF",
            font=("DejaVu Sans Mono", 9, "bold")
        )
        self.clock_lbl.place(relx=0.5, rely=0.5, anchor="center")

        # Right: minimal status icons (pt | IP | RAM | Power)
        right = tk.Frame(bar, bg=TOP_BG)
        right.pack(side="right", fill="y", padx=8)

        tk.Button(
            right, text="PWR", command=self.toggle_power,
            bg=TOP_BG, fg="#FFFFFF", activebackground=CRIMSON, activeforeground="#FFFFFF",
            relief="flat", bd=0, padx=6, font=("DejaVu Sans Mono", 8, "bold"), cursor="hand2"
        ).pack(side="right", fill="y")

        self.stat_lbl = tk.Label(
            right, text="", bg=TOP_BG, fg="#EDE9FE",
            font=("DejaVu Sans Mono", 8, "bold"), padx=6
        )
        self.stat_lbl.pack(side="right", fill="y")

        tk.Label(
            right, text="pt", bg=TOP_BG, fg="#DDD6FE",
            font=("DejaVu Sans Mono", 8, "bold"), padx=6
        ).pack(side="right", fill="y")

    def _build_bottom_dock(self):
        self.dock = tk.Toplevel(self.root)
        self.dock.title("SyrakOS Dock")
        self.dock.overrideredirect(True)
        self.dock.configure(bg=DOCK_BORDER)
        self.dock.attributes("-topmost", True)

        inner = tk.Frame(self.dock, bg=DOCK_BG)
        inner.pack(fill="both", expand=True, padx=1, pady=1)

        row = tk.Frame(inner, bg=DOCK_BG)
        row.pack(expand=True, padx=8, pady=5)

        for name, badge, bg_col, fg_col, cmd in DOCK_APPS:
            btn = tk.Button(
                row,
                text=badge,
                width=4,
                height=2,
                command=lambda n=name, c=cmd: self.toggle_menu() if c == "__MENU__" else launch_cmd(n, c),
                bg=bg_col,
                fg=fg_col,
                activebackground=ACCENT,
                activeforeground="#FFFFFF",
                relief="flat",
                bd=0,
                highlightthickness=1,
                highlightbackground="#4C1D95",
                font=("DejaVu Sans Mono", 8, "bold"),
                cursor="hand2",
            )
            btn.pack(side="left", padx=4)
            btn.bind("<Enter>", lambda e, n=name, b=btn: self.show_tooltip(b, n))
            btn.bind("<Leave>", lambda e: self.hide_tooltip())

        self.dock.update_idletasks()
        dock_w = self.dock.winfo_reqwidth()
        dock_h = self.dock.winfo_reqheight()
        x = (self.sw - dock_w) // 2
        y = self.sh - dock_h - 8
        self.dock.geometry(f"{dock_w}x{dock_h}+{x}+{y}")

    def show_tooltip(self, widget, text):
        self.hide_tooltip()
        wx = widget.winfo_rootx() + widget.winfo_width() // 2
        wy = self.dock.winfo_rooty() - 26
        tw = tk.Toplevel(self.root)
        tw.overrideredirect(True)
        tw.configure(bg=DOCK_BORDER)
        tw.attributes("-topmost", True)
        lbl = tk.Label(tw, text=f" {text} ", bg=PANEL_BG, fg=TEXT, font=("DejaVu Sans Mono", 8, "bold"), padx=4, pady=2)
        lbl.pack(padx=1, pady=1)
        tw.update_idletasks()
        tw.geometry(f"+{wx - tw.winfo_width() // 2}+{wy}")
        self.tooltip_win = tw

    def hide_tooltip(self):
        if self.tooltip_win and self.tooltip_win.winfo_exists():
            self.tooltip_win.destroy()
        self.tooltip_win = None

    def read_mem(self):
        try:
            info = {}
            with open("/proc/meminfo") as f:
                for line in f:
                    k, v = line.split(":", 1)
                    info[k] = int(v.strip().split()[0])
            pct = int(100 * (info["MemTotal"] - info.get("MemAvailable", info["MemFree"])) / max(info["MemTotal"], 1))
            return f"RAM {pct}%"
        except Exception:
            return "RAM --"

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
        tm = time.localtime()
        m = MONTHS_PT[tm.tm_mon] if 1 <= tm.tm_mon <= 12 else str(tm.tm_mon)
        self.clock_lbl.config(text=f"{tm.tm_mday:02d} de {m}  {tm.tm_hour:02d}:{tm.tm_min:02d}")
        self.stat_lbl.config(text=f"{self.read_ip()}  ·  {self.read_mem()}")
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

        mw, mh = 600, 420
        mx = (self.sw - mw) // 2
        my = self.sh - mh - 74

        w = tk.Toplevel(self.root)
        w.overrideredirect(True)
        w.configure(bg=DOCK_BORDER)
        w.attributes("-topmost", True)
        w.geometry(f"{mw}x{mh}+{mx}+{my}")
        self.menu_win = w

        inner = tk.Frame(w, bg=PANEL_BG)
        inner.pack(fill="both", expand=True, padx=1, pady=1)

        hdr = tk.Frame(inner, bg=PANEL_CARD, pady=10, padx=12)
        hdr.pack(fill="x")
        tk.Label(hdr, text="SYRAKOS // APLICATIVOS & PENTEST", bg=PANEL_CARD, fg=ACCENT, font=("DejaVu Sans Mono", 10, "bold")).pack(side="left")

        search_var = tk.StringVar()
        ent = tk.Entry(hdr, textvariable=search_var, bg=PANEL_BG, fg=TEXT, insertbackground=CYAN, relief="flat", width=22, font=("DejaVu Sans Mono", 9))
        ent.pack(side="right", ipady=3)
        ent.focus_set()

        body = tk.Frame(inner, bg=PANEL_BG)
        body.pack(fill="both", expand=True)

        left = tk.Frame(body, bg=PANEL_CARD, width=195)
        left.pack(side="left", fill="y")
        left.pack_propagate(False)

        right = tk.Frame(body, bg=PANEL_BG)
        right.pack(side="right", fill="both", expand=True, padx=8, pady=8)

        def render_items(items):
            for c in right.winfo_children():
                c.destroy()
            for name, cmd in items:
                tk.Button(
                    right, text=f"  ▸  {name}", anchor="w",
                    command=lambda n=name, c=cmd: (self.close_popups(), launch_cmd(n, c)),
                    bg=PANEL_BG, fg=TEXT, activebackground=TOP_BG, activeforeground="#FFFFFF",
                    relief="flat", bd=0, pady=7, padx=6, font=("DejaVu Sans Mono", 9), cursor="hand2"
                ).pack(fill="x", pady=1)

        def on_search(*_):
            q = search_var.get().strip().lower()
            if not q:
                render_items(CATEGORIES[0][1])
                return
            res = [(n, c) for _, apps in CATEGORIES for n, c in apps if q in n.lower() or q in c.lower()]
            render_items(res)

        search_var.trace_add("write", on_search)

        for cat_name, apps in CATEGORIES:
            tk.Button(
                left, text=f" {cat_name}", anchor="w",
                command=lambda a=apps: render_items(a),
                bg=PANEL_CARD, fg=BLUE, activebackground=TOP_BG, activeforeground="#FFFFFF",
                relief="flat", bd=0, pady=10, padx=8, font=("DejaVu Sans Mono", 9, "bold"), cursor="hand2"
            ).pack(fill="x", pady=1)

        render_items(CATEGORIES[0][1])
        w.bind("<Escape>", lambda e: self.close_popups())

    def toggle_power(self):
        if self.power_win and self.power_win.winfo_exists():
            self.close_popups()
            return
        self.close_popups()

        w = tk.Toplevel(self.root)
        w.overrideredirect(True)
        w.configure(bg=DOCK_BORDER)
        w.attributes("-topmost", True)
        w.geometry(f"180x118+{self.sw - 186}+{self.bar_h + 4}")
        self.power_win = w

        inner = tk.Frame(w, bg=PANEL_BG)
        inner.pack(fill="both", expand=True, padx=1, pady=1)

        for label, cmd, color in [
            (" ↻  Reiniciar", ["systemctl", "reboot"], CYAN),
            (" ⏻  Desligar", ["systemctl", "poweroff"], CRIMSON),
            (" ⏏  Sair p/ TTY", ["pkill", "fluxbox"], MUTED),
        ]:
            tk.Button(
                inner, text=label, anchor="w",
                command=lambda c=cmd: (self.close_popups(), subprocess.Popen(c)),
                bg=PANEL_BG, fg=color, activebackground=TOP_BG, activeforeground="#FFFFFF",
                relief="flat", bd=0, pady=8, padx=10, font=("DejaVu Sans Mono", 9, "bold"), cursor="hand2"
            ).pack(fill="x", pady=1)
        w.bind("<Escape>", lambda e: self.close_popups())

    def run(self):
        self.root.mainloop()


if __name__ == "__main__":
    SyrakDesktopShell().run()
