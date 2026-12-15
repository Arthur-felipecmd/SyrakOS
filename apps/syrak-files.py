#!/usr/bin/env python3
"""
SyrakOS File Manager - Gerenciador de Arquivos Grafico Dark Indigo-Purple
"""
import os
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


class SyrakFiles:
    def __init__(self):
        self.root = tk.Tk()
        self.root.title("SyrakOS // Arquivos")
        self.root.geometry("720x460+160+100")
        self.root.configure(bg=BG)
        self.cwd = "/root"

        top = tk.Frame(self.root, bg=SURFACE, pady=8, padx=10)
        top.pack(fill="x")
        tk.Button(top, text=" ↑ Subir ", command=self.go_up, bg=CARD, fg=CYAN, relief="flat", font=("DejaVu Sans Mono", 9, "bold")).pack(side="left", padx=(0, 6))
        self.path_var = tk.StringVar(value=self.cwd)
        entry = tk.Entry(top, textvariable=self.path_var, bg=CARD, fg=TEXT, insertbackground=CYAN, relief="flat", font=("DejaVu Sans Mono", 9))
        entry.pack(side="left", fill="x", expand=True, ipady=3)
        entry.bind("<Return>", lambda e: self.load_dir(self.path_var.get()))
        tk.Button(top, text=" >_ Terminal Aqui ", command=self.open_term, bg=INDIGO, fg="#FFFFFF", relief="flat", font=("DejaVu Sans Mono", 9, "bold")).pack(side="right", padx=(6, 0))

        tk.Frame(self.root, bg=INDIGO, height=2).pack(fill="x")

        body = tk.Frame(self.root, bg=BG)
        body.pack(fill="both", expand=True)

        places = tk.Frame(body, bg=SURFACE, width=140)
        places.pack(side="left", fill="y")
        places.pack_propagate(False)
        for label, path in [("🏠 /root", "/root"), ("⚙ /etc", "/etc"), ("📦 /opt", "/opt"), ("📂 /tmp", "/tmp"), ("💾 /", "/")]:
            tk.Button(
                places, text=f" {label}", anchor="w", command=lambda p=path: self.load_dir(p),
                bg=SURFACE, fg=BLUE, activebackground=CARD, activeforeground=CYAN,
                relief="flat", bd=0, pady=9, padx=8, font=("DejaVu Sans Mono", 9, "bold"), cursor="hand2"
            ).pack(fill="x", pady=1)

        self.listbox = tk.Listbox(
            body, bg=BG, fg=TEXT, selectbackground=INDIGO, selectforeground="#FFFFFF",
            highlightthickness=0, bd=0, font=("DejaVu Sans Mono", 10)
        )
        self.listbox.pack(side="right", fill="both", expand=True, padx=8, pady=8)
        self.listbox.bind("<Double-Button-1>", self.on_open)

        self.entries = []
        self.load_dir(self.cwd)

    def load_dir(self, path):
        if not os.path.isdir(path):
            return
        self.cwd = os.path.abspath(path)
        self.path_var.set(self.cwd)
        self.listbox.delete(0, tk.END)
        self.entries = []
        try:
            items = sorted(os.listdir(self.cwd), key=lambda x: (not os.path.isdir(os.path.join(self.cwd, x)), x.lower()))
            for name in items:
                full = os.path.join(self.cwd, name)
                icon = "📁" if os.path.isdir(full) else "📄"
                self.entries.append(full)
                self.listbox.insert(tk.END, f" {icon}  {name}")
        except PermissionError:
            self.listbox.insert(tk.END, " [Sem permissao]")

    def go_up(self):
        self.load_dir(os.path.dirname(self.cwd))

    def on_open(self, _):
        sel = self.listbox.curselection()
        if not sel:
            return
        target = self.entries[sel[0]]
        if os.path.isdir(target):
            self.load_dir(target)
        else:
            subprocess.Popen(["xterm", "-title", f"Vim // {os.path.basename(target)}", "-e", "vim", target])

    def open_term(self):
        subprocess.Popen(["xterm", "-title", f"SyrakOS // {self.cwd}", "-e", "bash", "-lc", f"cd '{self.cwd}' && exec bash"])

    def run(self):
        self.root.mainloop()


if __name__ == "__main__":
    SyrakFiles().run()
