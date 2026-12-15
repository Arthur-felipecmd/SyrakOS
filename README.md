# SyrakOS 1.0 (Linux From Scratch 12.4)

Distribuição Linux construída **100% do zero** a partir do código-fonte (base **LFS 12.4 systemd** + **Kernel Linux 6.16.1**), com identidade visual inspirada na mistura de **Kali Linux + Arch Linux** em **roxo cyber** e emblema de **mariposa geométrica estilo Cicada 3301**.

![SyrakOS Wallpaper](branding/syrakos-wallpaper.png)

## Identidade Visual
- **Emblema:** Mariposa geométrica estilo Cicada 3301 (`branding/syrakos-logo.png`)
- **Paleta:** Obsidiana (`#0A0812`), Superfície (`#120E1F`), Roxo Cyber (`#9D4EDD`), Violeta Neon (`#C77DFF`), Ciano Tático (`#00F5D4`), Alerta (`#FF2A6D`)
- **CLI / Terminal:** Banner ASCII da mariposa no `/etc/issue`, prompt 2 linhas estilo Kali/Arch em roxo cyber e utilitário próprio `syrakfetch`
- **Bootloader:** GRUB com fundo gráfico `syrakos-wallpaper.png` e destaque roxo neon

## Estrutura do Repositório
- `scripts/01-setup-and-download.sh` e `01b-verify-sources.sh` — preparação do host Debian WSL2 e download/validação MD5 dos 90 fontes oficiais do LFS 12.4
- `scripts/02-toolchain-ch5.sh` — Cross-Toolchain (Binutils 2.45, GCC 15.2.0, Linux 6.16.1 Headers, Glibc 2.42, Libstdc++)
- `scripts/03-temp-tools-ch6.sh` — 17 ferramentas temporárias + Binutils/GCC Pass 2
- `scripts/04-chroot-setup-and-ch7.sh` e `04b-inside-ch7.sh` — montagem de filesystems virtuais, `chroot`, FHS e pacotes temporários do Cap. 7
- `scripts/05a-ch8-core.sh`, `05b-ch8-system.sh` e `05-run-ch8.sh` — 79 pacotes definitivos do sistema base (Glibc, GCC, OpenSSL, Python, Systemd, GRUB, etc.)
- `scripts/06-config-and-kernel.sh` — configuração do SyrakOS, `syrakfetch`, aliases hacker e compilação do Kernel Linux 6.16.1
- `scripts/07-build-disk-image.sh` — geração de imagem de disco MBR/ext4 bootável com GRUB gráfico para conversão em `.vdi` (VirtualBox)
- `scripts/08-blfs-desktop-theme.sh` — tema gráfico BLFS (XFCE + LightDM + terminal translúcido cyber-roxo)
- `theme/` — utilitário `syrakfetch`, paleta de cores e CSS GTK3
- `branding/` — logo oficial (`syrakos-logo.png`) e wallpaper (`syrakos-wallpaper.png`)

## Segurança
A senha de `root` **não** é versionada neste repositório público. Defina `SYRAKOS_ROOT_PASS` em `.env.local` (ignorado pelo `.gitignore`) antes de executar o estágio `06-config-and-kernel.sh`.
