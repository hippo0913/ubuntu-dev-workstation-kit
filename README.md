# ubuntu-dev-workstation-kit

[![Tests](https://github.com/hippo0913/ubuntu-dev-workstation-kit/actions/workflows/test.yml/badge.svg)](https://github.com/hippo0913/ubuntu-dev-workstation-kit/actions/workflows/test.yml)
[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](LICENSE)

**Modular, zero-bloat dark frosted-glass workstation toolkit for Ubuntu 22.04 / 24.04 LTS + GNOME + Classic Vim 9 (`vimplus`) + Catppuccin Mocha dev tools.**

Every module can be previewed (`--dry-run`), applied selectively (`--only vim9-frosted`), and rolled back cleanly (`--restore`) with automatic timestamped backups—no symlinks into a monolithic dotfiles repo required.

[English](README.md) · [简体中文](README.zh-CN.md) · [Full 8-Part Engineering Series](https://hippo0913.com/en/2026/12/03/linux-tools/ubuntu-gnome/ubuntu-gnome-series-index/?utm_source=github&utm_medium=readme&utm_campaign=ubuntu-dev-workstation-kit)

![Ubuntu 22.04 / 24.04 dark frosted-glass GNOME workstation overview](docs/assets/00-desktop-hero.webp)

---

## Why This Exists

Polishing an Ubuntu Linux workstation usually breaks in four predictable places:

1. **Double-transparency & Nautilus vs. Nemo mismatch**: Turning on *Blur my Shell* makes Nautilus either too washed out or noticeably different in opacity from Nemo (`Depth: 32` vs `Depth: 24`), and blurring all windows ruins Chrome/IDEs.
2. **Broken `fontconfig` overrides on Ubuntu**: Standard `<alias><prefer>` rules in `~/.config/fontconfig/fonts.conf` get silently overridden by Ubuntu's `/etc/fonts/conf.d/64-language-selector-prefer.conf`.
3. **Forced Neovim migration for modern Vim visuals**: Classic **Vim 9 + `vimplus` + `coc.nvim`** users shouldn't have to rewrite their entire config in Lua just to get Catppuccin Mocha frosted-glass transparency, opaque rounded LSP floats, native indent guides, and true buffer-local `>2MB` large-file protection.
4. **Cross-framework theme drift**: GTK, Qt5, Chrome, VS Code / Cursor, `tmux`, `git-delta`, `bat`, and `fzf` all default to different color palettes and font stacks.

---

## 4 Modular Components (Pick Only What You Need)

| Module | What It Ships | Key Engineering Fix | Full Deep-Dive |
| :--- | :--- | :--- | :--- |
| **`gnome-blur`** | `modules/gnome-blur/` | Whitelist-only Blur my Shell (`22.04 v47` / `24.04 v78`), opaque GTK3/GTK4 Nautilus CSS fix (unlinks symlinks safely), zero-CPU 24h XML dynamic wallpaper, plus optional `--low-gpu` (`hacks-level=1`) & `--enable-mem-guard` (hourly X11 idle/locked SIGTERM leak guard) | [Blur Fix →](https://hippo0913.com/en/2026/12/03/linux-tools/ubuntu-gnome/01-dark-frosted-glass-and-file-manager-blur/?utm_source=github&utm_medium=readme&utm_campaign=ubuntu-dev-workstation-kit) · [Lag & Leak Guard →](https://hippo0913.com/en/2026/04/02/linux-tools/gnome-setup/?utm_source=github&utm_medium=readme&utm_campaign=ubuntu-dev-workstation-kit) |
| **`fonts-ime`** | `modules/fonts-ime/` | `binding="strong"` fontconfig rules (`Inter` + `HarmonyOS Sans SC` + `Sarasa Term SC Nerd`) with `Noto Color Emoji` bitmap protection + Fcitx5 dark UI config | [Read guide →](https://hippo0913.com/en/2026/12/03/linux-tools/ubuntu-gnome/02-fonts-fontconfig-fcitx5-and-shortcuts/?utm_source=github&utm_medium=readme&utm_campaign=ubuntu-dev-workstation-kit) |
| **`vim9-frosted`** | `modules/vim9-frosted/` | Non-invasive 3-file Vim 9 + `vimplus` upgrade: Catppuccin Mocha translucent canvas + opaque `#1e1e2e` rounded `coc.nvim` floats + native `leadmultispace` + buffer-local `>2MB` guard (`~131ms` cold start) | [Read guide →](https://hippo0913.com/en/2026/12/04/linux-tools/ubuntu-gnome/05-vim9-vimplus-frosted-glass-and-performance/?utm_source=github&utm_medium=readme&utm_campaign=ubuntu-dev-workstation-kit) |
| **`dev-tools-theme`** | `modules/dev-tools-theme/` | Zero-plugin Catppuccin Mocha `tmux` pill bar (RGB + undercurl + xclip/OSC 52), `qt5ct` Fluent QSS, safe Chrome Preferences updater (`pgrep` guard + atomic `os.replace` + `--restore`), `bat`/`fastfetch`/VS Code/Cursor/`git-delta`/`fzf` snippets | [Qt5 & Chrome →](https://hippo0913.com/en/2026/12/03/linux-tools/ubuntu-gnome/03-terminal-qt5-editors-and-chrome-unification/?utm_source=github&utm_medium=readme&utm_campaign=ubuntu-dev-workstation-kit) · [tmux & CLI →](https://hippo0913.com/en/2026/12/04/linux-tools/ubuntu-gnome/06-dev-tools-unification-vscode-tmux-delta-fzf-typora/?utm_source=github&utm_medium=readme&utm_campaign=ubuntu-dev-workstation-kit) |

### Visual Previews

| Classic Vim 9 + `vimplus` (Catppuccin Mocha Frosted Glass) | `coc.nvim` Rounded Opaque Hover Float |
| :---: | :---: |
| ![Vim 9 + vimplus dark frosted-glass](docs/assets/05-vim9-overview.webp) | ![coc.nvim rounded opaque hover popup](docs/assets/05-vim9-coc-hover.webp) |

| Nautilus vs. Nemo Opacity Fix | Zero-Plugin `tmux` Pill Bar + `git-delta` + `bat` |
| :---: | :---: |
| ![Nautilus vs Nemo before and after opacity fix](docs/assets/01-nautilus-vs-nemo-before-after.webp) | ![Zero-plugin tmux Catppuccin Mocha pill statusline and git-delta](docs/assets/06-devtools-tmux-delta.webp) |

---

## Scope & Prerequisites

- **Zero `sudo`, config-only**: `./apply.sh` only writes user-level files under `$HOME` (with automatic backups and `--restore`). It never runs `sudo` or installs system packages behind your back.
- **Per-module prerequisites** (only install what you use): `gnome-blur` expects GNOME + *Blur my Shell* + `Fluent-round-Dark`; `fonts-ime` expects `Inter` / `HarmonyOS Sans SC` / `Sarasa Term SC Nerd` and `fcitx5`; `vim9-frosted` expects Vim 9 + `vimplus` + `coc.nvim`; `dev-tools-theme` targets `tmux`, `bat`, `fastfetch`, `qt5ct`, and Chrome.

## Quick Start

```bash
git clone https://github.com/hippo0913/ubuntu-dev-workstation-kit.git
cd ubuntu-dev-workstation-kit

# 1. Inspect available modules
./apply.sh --list

# 2. Dry-run first (zero writes to $HOME)
./apply.sh --dry-run

# 3. Apply a single module (for example, only Classic Vim 9 frosted-glass)
./apply.sh --only vim9-frosted

# Or apply all 4 modules (add --apply-dconf to also write GNOME/Blur my Shell settings)
./apply.sh --apply-dconf

# Visuals vs. performance trade-offs under gnome-blur (Ubuntu 22.04 / X11 + NVIDIA):
# - Keep full hacks-level=3 frosted glass + add hourly idle/locked memory guard (X11 only):
./apply.sh --only gnome-blur --apply-dconf --enable-mem-guard
# - Or halve GPU usage by switching Blur my Shell to hacks-level=1 while keeping app blur:
./apply.sh --only gnome-blur --apply-dconf --low-gpu
```

### Roll Back Anytime

Every run creates a timestamped snapshot and manifest under `~/.local/share/ubuntu-dev-workstation-kit/backups/`:

```bash
./apply.sh --restore
```

### Run the Automated Test Suite

Zero external dependencies — verifies XML/JSON validity, `--dry-run` safety, idempotent marked-block updates, GTK4 symlink protection, Chrome Preferences atomic write/restore, and full `--restore` round-trips inside isolated temporary `$HOME` directories:

```bash
python3 -m unittest discover -s tests -v
```

---

## Further Reading

Full before/after benchmarks, GNOME 22.04 vs. 24.04 compatibility tables, GRUB/Plymouth/GDM boot-loop polish, and 8-language editions are maintained on **[Hippo's Tech Blog](https://hippo0913.com/en/?utm_source=github&utm_medium=readme&utm_campaign=ubuntu-dev-workstation-kit)**:

- [Ubuntu Workstation Setup Series Index](https://hippo0913.com/en/2026/12/03/linux-tools/ubuntu-gnome/ubuntu-gnome-series-index/?utm_source=github&utm_medium=readme&utm_campaign=ubuntu-dev-workstation-kit)
- [No Neovim Required: Non-Invasively Turn Classic Vim 9 + vimplus into a Modern Dark Frosted-Glass Editor](https://hippo0913.com/en/2026/12/04/linux-tools/ubuntu-gnome/05-vim9-vimplus-frosted-glass-and-performance/?utm_source=github&utm_medium=readme&utm_campaign=ubuntu-dev-workstation-kit)
- [Vim 9 + vimplus Troubleshooting Cheatsheet (Truecolor, CoC & Blur)](https://hippo0913.com/en/2026/12/09/linux-tools/ubuntu-gnome/07-vim9-vimplus-troubleshooting-cheatsheet/?utm_source=github&utm_medium=readme&utm_campaign=ubuntu-dev-workstation-kit)
- [Also check out `agy-multi-session-kit`](https://github.com/hippo0913/agy-multi-session-kit) — Zero-dependency multi-session guardrail toolkit for Google Antigravity (`agy` CLI)
- [Also check out `agent-harness-starter`](https://github.com/hippo0913/agent-harness-starter) — Zero-dependency 4-layer engineering guardrail harness for AI coding agents

## License

[MIT](LICENSE)
