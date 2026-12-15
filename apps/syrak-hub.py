#!/usr/bin/env python3
"""
SyrakOS Pentest Hub - Central Visual de Ferramentas de Pentest (Estilo Kali + Arch)
"""
import subprocess
import tkinter as tk

BG      = "#06060D"
SURFACE = "#0D0E1B"
CARD    = "#15172B"
INDIGO  = "#5E4AE3"
VIOLET  = "#8A7CFF"
BLUE    = "#2D7FF9"
CYAN    = "#00D4FF"
TEXT    = "#E2E8F0"
MUTED   = "#8B95B0"

TOOLS = [
    ("01 · Info Gathering", [
        ("Nmap Quick Scan",     "Scanner de portas e servicos",          "nmap -sV {target}"),
        ("Nmap Full Recon",     "Scripts padrao + versoes + OS",         "nmap -sC -sV -T4 {target}"),
        ("Masscan Fast Scan",   "Varredura ultra-rapida de portas",      "masscan {target} -p1-1000 --rate=500"),
        ("Whois Lookup",        "Consulta registro de dominio/IP",       "whois {target}"),
        ("Dirsearch",           "Descoberta de diretorios web",          "dirsearch -u http://{target}"),
    ]),
    ("02 · Web Pentest", [
        ("Nikto Scanner",       "Auditoria de vulnerabilidades HTTP",    "nikto -h http://{target}"),
        ("SQLMap Auto",         "Teste automatizado de SQL Injection",   "sqlmap -u 'http://{target}' --batch --banner"),
        ("Commix",              "Teste de Command Injection",            "commix --url='http://{target}'"),
        ("Curl Headers",        "Inspecao de cabecalhos HTTP/TLS",       "curl -iL http://{target}"),
    ]),
    ("03 · Passwords", [
        ("John the Ripper",     "Quebra offline de hashes",              "john --help | head -n 30"),
        ("THC-Hydra",           "Forca bruta de servicos (SSH/HTTP)",    "hydra -h | head -n 30"),
        ("OpenSSL Hash",        "Geracao/validacao de hashes e certs",   "openssl version; openssl list -digest-algorithms | head -n 25"),
    ]),
    ("04 · Sniffing & Net", [
        ("Tcpdump Capture",     "Captura de pacotes em tempo real",      "tcpdump -i any -n -c 50"),
        ("Ncat Listener",       "Listener TCP na porta 4444",            "ncat -lvnp 4444"),
        ("Socat Info",          "Relay bidirecional de sockets",         "socat -V | head -n 10"),
        ("Portas & Conexoes",   "Listar sockets abertos no sistema",     "ss -tulnp"),
    ]),
]


def run_tool(name, template, target):
    t = target.strip() or "127.0.0.1"
    cmd = template.replace("{target}", t)
    full = f"echo '>>> [SyrakOS Hub] {cmd}'; echo ''; {cmd}; echo ''; echo '--- [Concluido] ---'; exec bash"
    subprocess.Popen(["xterm", "-title", f"SyrakOS // {name}", "-e", "bash", "-lc", full])


def main():
    root = tk.Tk()
    root.title("SyrakOS // Pentest Hub")
    root.geometry("760x500+120+80")
    root.configure(bg=BG)

    top = tk.Frame(root, bg=SURFACE, pady=10, padx=14)
    top.pack(fill="x")
    tk.Label(top, text="SYRAKOS // PENTEST HUB", bg=SURFACE, fg=VIOLET, font=("DejaVu Sans Mono", 12, "bold")).pack(side="left")

    tgt_frame = tk.Frame(top, bg=SURFACE)
    tgt_frame.pack(side="right")
    tk.Label(tgt_frame, text="Alvo (IP/Host): ", bg=SURFACE, fg=CYAN, font=("DejaVu Sans Mono", 9, "bold")).pack(side="left")
    target_var = tk.StringVar(value="127.0.0.1")
    tk.Entry(tgt_frame, textvariable=target_var, bg=CARD, fg=TEXT, insertbackground=CYAN, relief="flat", width=22, font=("DejaVu Sans Mono", 9)).pack(side="left", ipady=3)

    tk.Frame(root, bg=INDIGO, height=2).pack(fill="x")

    body = tk.Frame(root, bg=BG)
    body.pack(fill="both", expand=True)

    sidebar = tk.Frame(body, bg=SURFACE, width=190)
    sidebar.pack(side="left", fill="y")
    sidebar.pack_propagate(False)

    content = tk.Frame(body, bg=BG, padx=12, pady=10)
    content.pack(side="right", fill="both", expand=True)

    def show_cat(items):
        for c in content.winfo_children():
            c.destroy()
        for name, desc, tmpl in items:
            card = tk.Frame(content, bg=CARD, pady=8, padx=10, highlightbackground=INDIGO, highlightthickness=1)
            card.pack(fill="x", pady=5)
            left = tk.Frame(card, bg=CARD)
            left.pack(side="left", fill="x", expand=True)
            tk.Label(left, text=name, bg=CARD, fg=CYAN, font=("DejaVu Sans Mono", 10, "bold"), anchor="w").pack(fill="x")
            tk.Label(left, text=f"{desc}  |  {tmpl}", bg=CARD, fg=MUTED, font=("DejaVu Sans Mono", 8), anchor="w").pack(fill="x")
            tk.Button(
                card, text=" ▶ Executar ",
                command=lambda n=name, t=tmpl: run_tool(n, t, target_var.get()),
                bg=INDIGO, fg="#FFFFFF", activebackground=BLUE, activeforeground="#FFFFFF",
                relief="flat", bd=0, padx=10, pady=5, font=("DejaVu Sans Mono", 9, "bold"), cursor="hand2"
            ).pack(side="right")

    for cat_name, items in TOOLS:
        tk.Button(
            sidebar, text=f" {cat_name}", anchor="w",
            command=lambda i=items: show_cat(i),
            bg=SURFACE, fg=BLUE, activebackground=CARD, activeforeground=CYAN,
            relief="flat", bd=0, pady=11, padx=10, font=("DejaVu Sans Mono", 9, "bold"), cursor="hand2"
        ).pack(fill="x", pady=1)

    show_cat(TOOLS[0][1])
    root.mainloop()


if __name__ == "__main__":
    main()
