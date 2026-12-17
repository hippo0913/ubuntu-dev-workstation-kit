#!/usr/bin/env bash
set -euo pipefail

REPO_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
BACKUP_ROOT="$HOME/.local/share/ubuntu-dev-workstation-kit/backups"
LATEST_LINK="$BACKUP_ROOT/latest"

ALL_MODULES=("gnome-blur" "fonts-ime" "vim9-frosted" "dev-tools-theme")
SELECTED_MODULES=()
DRY_RUN=0
MODE="apply"
RESTORE_DIR=""
APPLY_DCONF=0
ENABLE_MEM_GUARD=0
LOW_GPU=0
GTK_MODE="auto"

usage() {
  cat <<'EOF'
Usage:
  ./apply.sh --list
  ./apply.sh [--dry-run] [--only mod1,mod2] [--gtk3|--gtk4] [--apply-dconf] [--low-gpu] [--enable-mem-guard]
  ./apply.sh --restore [backup_dir]

Modules:
  gnome-blur       GNOME Nautilus/Nemo opaque CSS fix + native XML dynamic wallpaper (+ optional X11 memory guard)
  fonts-ime        Strong-binding fontconfig (Inter + HarmonyOS Sans SC + Sarasa Term SC Nerd) + Fcitx5
  vim9-frosted     Non-invasive Vim 9 + vimplus Catppuccin Mocha frosted-glass & >2MB largefile guard
  dev-tools-theme  Zero-plugin tmux pill bar, bat, fastfetch, qt5ct, Chrome theme script & editor snippets

Options:
  --list              List available modules and target paths
  --dry-run           Preview all file operations without modifying $HOME
  --only <list>       Comma-separated modules to apply (default: all 4 modules)
  --gtk3 / --gtk4     Override Ubuntu 22.04 (GTK3) / 24.04 (GTK4) detection for gnome-blur
  --apply-dconf       Also run modules/gnome-blur/apply-gnome-blur.sh to write gsettings/dconf
  --low-gpu           With --apply-dconf (Ubuntu 22.04), use Blur my Shell hacks-level=1 instead of 3 to halve GPU load
  --enable-mem-guard  Install & enable the hourly X11-only GNOME Shell memory-leak guard timer under gnome-blur
  --restore [dir]     Roll back from latest backup (or a specific backup directory)
  -h, --help          Show this help message
EOF
}

list_modules() {
  cat <<'EOF'
Available modules:
  1. gnome-blur
     - Ubuntu 22.04: ~/.config/gtk-3.0/gtk.css (marked block)
     - Ubuntu 24.04: ~/.config/gtk-4.0/gtk.css (unlinks symlink safely, expands $HOME)
     - ~/.local/share/ubuntu-dev-workstation-kit/sunset-dynamic.xml (expanded template)
     - Optional (--apply-dconf [--low-gpu]): modules/gnome-blur/apply-gnome-blur.sh
     - Optional (--enable-mem-guard): ~/.local/bin/gnome-shell-mem-guard.sh + systemd user service/timer (X11 only)
  2. fonts-ime
     - ~/.config/fontconfig/fonts.conf
     - ~/.config/fcitx5/config
     - ~/.config/fcitx5/profile
     - ~/.config/fcitx5/conf/classicui.conf
  3. vim9-frosted
     - ~/.vimrc.custom.plugins (idempotent marked block)
     - ~/.vimrc.custom.config (idempotent marked block)
     - ~/.vim/coc-settings.json
  4. dev-tools-theme
     - ~/.tmux.conf
     - ~/.config/bat/config
     - ~/.config/fastfetch/config.jsonc
     - ~/.config/qt5ct/qt5ct.conf (+ colors/ & qss/)
     - ~/.config/environment.d/qt5ct.conf
     - ~/.local/bin/apply-chrome-theme.sh
     - Manual-merge snippets printed for VS Code/Cursor JSONC, ~/.gitconfig, ~/.zshrc & Typora
EOF
}

while [[ $# -gt 0 ]]; do
  case "$1" in
    --list)
      list_modules
      exit 0
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    --only)
      [[ $# -ge 2 ]] || { echo "[ERROR] --only requires a comma-separated module list." >&2; exit 1; }
      IFS=',' read -r -a SELECTED_MODULES <<< "$2"
      shift 2
      ;;
    --gtk3)
      GTK_MODE="gtk3"
      shift
      ;;
    --gtk4)
      GTK_MODE="gtk4"
      shift
      ;;
    --apply-dconf)
      APPLY_DCONF=1
      shift
      ;;
    --low-gpu)
      LOW_GPU=1
      shift
      ;;
    --enable-mem-guard)
      ENABLE_MEM_GUARD=1
      shift
      ;;
    --restore)
      MODE="restore"
      if [[ $# -ge 2 && "$2" != --* ]]; then
        RESTORE_DIR="$2"
        shift 2
      else
        shift
      fi
      ;;
    -h|--help)
      usage
      exit 0
      ;;
    *)
      echo "[ERROR] Unknown argument: $1" >&2
      usage >&2
      exit 1
      ;;
  esac
done

if [[ "$MODE" == "restore" ]]; then
  SRC_DIR="${RESTORE_DIR:-$LATEST_LINK}"
  if [[ ! -d "$SRC_DIR" || ! -f "$SRC_DIR/manifest.tsv" ]]; then
    echo "[ERROR] Backup manifest not found in: $SRC_DIR" >&2
    exit 1
  fi
  RESOLVED_DIR="$(readlink -f "$SRC_DIR")"
  echo "[restore] Restoring from $RESOLVED_DIR"
  python3 - "$RESOLVED_DIR" <<'PY'
import os
import shutil
import sys
from pathlib import Path

bdir = Path(sys.argv[1])
manifest = bdir / "manifest.tsv"
rows = [line.rstrip("\n").split("\t") for line in manifest.read_text(encoding="utf-8").splitlines() if line.strip()]
seen = set()
for status, dest_str, rel in rows:
    if dest_str in seen:
        continue
    seen.add(dest_str)
    dest = Path(dest_str)
    if status == "CREATED":
        if dest.is_symlink() or dest.exists():
            dest.unlink()
            print(f"[restore] Removed created file: {dest}")
    elif status == "EXISTED":
        src = bdir / "files" / rel
        dest.parent.mkdir(parents=True, exist_ok=True)
        if dest.is_symlink() or dest.exists():
            dest.unlink()
        if src.is_symlink():
            os.symlink(os.readlink(src), dest)
        else:
            shutil.copy2(src, dest)
        print(f"[restore] Restored original file: {dest}")
PY
  if grep -q $'^CREATED\t.*/gnome-shell-mem-guard\.timer\t' "$RESOLVED_DIR/manifest.tsv" 2>/dev/null; then
    if [[ "${WORKSTATION_KIT_SKIP_SYSTEMCTL:-0}" != "1" ]] && command -v systemctl >/dev/null 2>&1; then
      systemctl --user disable --now gnome-shell-mem-guard.timer >/dev/null 2>&1 || true
      systemctl --user daemon-reload >/dev/null 2>&1 || true
      echo "[restore] Disabled gnome-shell-mem-guard.timer."
    fi
  fi
  echo "[restore] Complete."
  exit 0
fi

if [[ "${#SELECTED_MODULES[@]}" -eq 0 ]]; then
  SELECTED_MODULES=("${ALL_MODULES[@]}")
fi

for mod in "${SELECTED_MODULES[@]}"; do
  valid=0
  for known in "${ALL_MODULES[@]}"; do
    if [[ "$mod" == "$known" ]]; then
      valid=1
      break
    fi
  done
  if [[ "$valid" -ne 1 ]]; then
    echo "[ERROR] Unknown module: $mod (valid: ${ALL_MODULES[*]})" >&2
    exit 1
  fi
done

detect_gtk_mode() {
  if [[ "$GTK_MODE" != "auto" ]]; then
    echo "$GTK_MODE"
    return
  fi
  local ver="22.04"
  if [[ -r /etc/os-release ]]; then
    # shellcheck disable=SC1091
    . /etc/os-release
    ver="${VERSION_ID:-22.04}"
  fi
  if [[ "$ver" == 24.* ]]; then
    echo "gtk4"
  else
    echo "gtk3"
  fi
}

BACKUP_DIR=""
MANIFEST_FILE=""
BACKUP_SEQ=0
declare -A BACKED_UP=()

init_backup() {
  if [[ "$DRY_RUN" -eq 1 || -n "$BACKUP_DIR" ]]; then
    return
  fi
  local stamp
  stamp="$(date +%Y%m%d-%H%M%S)-$$"
  BACKUP_DIR="$BACKUP_ROOT/$stamp"
  MANIFEST_FILE="$BACKUP_DIR/manifest.tsv"
  mkdir -p "$BACKUP_DIR/files"
  : > "$MANIFEST_FILE"
  ln -sfn "$BACKUP_DIR" "$LATEST_LINK"
}

record_backup() {
  local dest="$1"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    return
  fi
  if [[ -n "${BACKED_UP[$dest]:-}" ]]; then
    return
  fi
  init_backup
  BACKED_UP["$dest"]=1
  BACKUP_SEQ=$((BACKUP_SEQ + 1))
  local rel="item_${BACKUP_SEQ}_$(basename "$dest")"
  if [[ -L "$dest" || -e "$dest" ]]; then
    cp -a "$dest" "$BACKUP_DIR/files/$rel"
    printf 'EXISTED\t%s\t%s\n' "$dest" "$rel" >> "$MANIFEST_FILE"
  else
    printf 'CREATED\t%s\t-\n' "$dest" >> "$MANIFEST_FILE"
  fi
}

install_file() {
  local src="$1"
  local dest="$2"
  local mode="${3:-0644}"
  local expand_home="${4:-0}"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] install $src -> $dest (mode=$mode)"
    return
  fi
  record_backup "$dest"
  mkdir -p "$(dirname "$dest")"
  if [[ -L "$dest" ]]; then
    rm "$dest"
  fi
  if [[ "$expand_home" -eq 1 ]]; then
    python3 - "$src" "$dest" "$HOME" <<'PY'
import sys
from pathlib import Path
text = Path(sys.argv[1]).read_text(encoding="utf-8").replace("__HOME__", sys.argv[3])
Path(sys.argv[2]).write_text(text, encoding="utf-8")
PY
  else
    cp "$src" "$dest"
  fi
  chmod "$mode" "$dest"
  echo "[ok] installed -> $dest"
}

upsert_marked_block() {
  local src="$1"
  local dest="$2"
  local begin_marker="$3"
  local end_marker="$4"
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] upsert marked block from $src -> $dest"
    return
  fi
  record_backup "$dest"
  mkdir -p "$(dirname "$dest")"
  if [[ -L "$dest" ]]; then
    cp -L "$dest" "${dest}.tmpcopy" && rm "$dest" && mv "${dest}.tmpcopy" "$dest"
  fi
  python3 - "$src" "$dest" "$begin_marker" "$end_marker" <<'PY'
import sys
from pathlib import Path

src_text = Path(sys.argv[1]).read_text(encoding="utf-8").rstrip("\n")
dest_path = Path(sys.argv[2])
begin_m, end_m = sys.argv[3], sys.argv[4]
block = f"{begin_m}\n{src_text}\n{end_m}\n"

existing = dest_path.read_text(encoding="utf-8") if dest_path.exists() else ""
if begin_m in existing and end_m in existing:
    pre = existing.split(begin_m, 1)[0]
    post = existing.split(end_m, 1)[1].lstrip("\n")
    out = pre + block + post
else:
    sep = "\n" if existing and not existing.endswith("\n") else ""
    extra = "\n" if existing else ""
    out = existing + sep + extra + block
dest_path.write_text(out, encoding="utf-8")
PY
  echo "[ok] updated marked block -> $dest"
}

apply_gnome_blur() {
  echo "=== Module: gnome-blur ==="
  local gtk_target
  gtk_target="$(detect_gtk_mode)"
  if [[ "$gtk_target" == "gtk4" ]]; then
    install_file "$REPO_DIR/modules/gnome-blur/gtk-4.0-nautilus.css.tmpl" "$HOME/.config/gtk-4.0/gtk.css" 0644 1
  else
    upsert_marked_block \
      "$REPO_DIR/modules/gnome-blur/gtk-3.0-nautilus.css" \
      "$HOME/.config/gtk-3.0/gtk.css" \
      "/* >>> ubuntu-dev-workstation-kit:gnome-blur >>> */" \
      "/* <<< ubuntu-dev-workstation-kit:gnome-blur <<< */"
  fi
  install_file \
    "$REPO_DIR/modules/gnome-blur/sunset-dynamic.xml.tmpl" \
    "$HOME/.local/share/ubuntu-dev-workstation-kit/sunset-dynamic.xml" \
    0644 1
  if [[ "$APPLY_DCONF" -eq 1 ]]; then
    local blur_args=()
    [[ "$DRY_RUN" -eq 1 ]] && blur_args+=("--dry-run")
    [[ "$LOW_GPU" -eq 1 ]] && blur_args+=("--low-gpu")
    bash "$REPO_DIR/modules/gnome-blur/apply-gnome-blur.sh" "${blur_args[@]}"
  else
    echo "[info] Skipped gsettings/dconf writes (pass --apply-dconf to apply Blur my Shell & Fluent settings)."
  fi
  if [[ "$ENABLE_MEM_GUARD" -eq 1 ]]; then
    install_file \
      "$REPO_DIR/modules/gnome-blur/gnome-shell-mem-guard.sh" \
      "$HOME/.local/bin/gnome-shell-mem-guard.sh" \
      0755 0
    install_file \
      "$REPO_DIR/modules/gnome-blur/gnome-shell-mem-guard.service" \
      "$HOME/.config/systemd/user/gnome-shell-mem-guard.service" \
      0644 0
    install_file \
      "$REPO_DIR/modules/gnome-blur/gnome-shell-mem-guard.timer" \
      "$HOME/.config/systemd/user/gnome-shell-mem-guard.timer" \
      0644 0
    if [[ "$DRY_RUN" -eq 1 ]]; then
      echo "[dry-run] systemctl --user daemon-reload && systemctl --user enable --now gnome-shell-mem-guard.timer"
    elif [[ "${WORKSTATION_KIT_SKIP_SYSTEMCTL:-0}" != "1" ]] && command -v systemctl >/dev/null 2>&1; then
      if systemctl --user daemon-reload >/dev/null 2>&1 && systemctl --user enable --now gnome-shell-mem-guard.timer >/dev/null 2>&1; then
        echo "[ok] enabled systemd user timer: gnome-shell-mem-guard.timer (X11 only)"
      else
        echo "[info] systemd --user not reachable here; run 'systemctl --user daemon-reload && systemctl --user enable --now gnome-shell-mem-guard.timer' in your desktop session."
      fi
    fi
  else
    echo "[info] Skipped X11 GNOME Shell memory guard (pass --enable-mem-guard if keeping hacks-level=3 long-term on X11 + NVIDIA)."
  fi
}

apply_fonts_ime() {
  echo "=== Module: fonts-ime ==="
  install_file "$REPO_DIR/modules/fonts-ime/fonts.conf" "$HOME/.config/fontconfig/fonts.conf" 0644 0
  install_file "$REPO_DIR/modules/fonts-ime/fcitx5-config" "$HOME/.config/fcitx5/config" 0644 0
  install_file "$REPO_DIR/modules/fonts-ime/fcitx5-profile" "$HOME/.config/fcitx5/profile" 0644 0
  install_file "$REPO_DIR/modules/fonts-ime/fcitx5-classicui.conf" "$HOME/.config/fcitx5/conf/classicui.conf" 0644 0
  echo "[info] Run 'fc-cache -fv' and 'fcitx5-remote -r' after installing Inter, HarmonyOS Sans SC, and Sarasa Term SC Nerd."
}

apply_vim9_frosted() {
  echo "=== Module: vim9-frosted ==="
  upsert_marked_block \
    "$REPO_DIR/modules/vim9-frosted/vimrc.custom.plugins" \
    "$HOME/.vimrc.custom.plugins" \
    '" >>> ubuntu-dev-workstation-kit:vim9-frosted >>>' \
    '" <<< ubuntu-dev-workstation-kit:vim9-frosted <<<'
  upsert_marked_block \
    "$REPO_DIR/modules/vim9-frosted/vimrc.custom.config" \
    "$HOME/.vimrc.custom.config" \
    '" >>> ubuntu-dev-workstation-kit:vim9-frosted >>>' \
    '" <<< ubuntu-dev-workstation-kit:vim9-frosted <<<'
  install_file "$REPO_DIR/modules/vim9-frosted/coc-settings.json" "$HOME/.vim/coc-settings.json" 0644 0
  echo "[info] Next in Vim: run :PlugInstall (or git clone --depth=1 https://github.com/catppuccin/vim.git ~/.vim/plugged/catppuccin)."
}

apply_dev_tools_theme() {
  echo "=== Module: dev-tools-theme ==="
  install_file "$REPO_DIR/modules/dev-tools-theme/tmux.conf" "$HOME/.tmux.conf" 0644 0
  install_file "$REPO_DIR/modules/dev-tools-theme/bat-config" "$HOME/.config/bat/config" 0644 0
  install_file "$REPO_DIR/modules/dev-tools-theme/fastfetch-config.jsonc" "$HOME/.config/fastfetch/config.jsonc" 0644 0
  install_file "$REPO_DIR/modules/dev-tools-theme/qt5ct/qt5ct.conf.tmpl" "$HOME/.config/qt5ct/qt5ct.conf" 0644 1
  install_file "$REPO_DIR/modules/dev-tools-theme/qt5ct/fluent-round-dark.conf" "$HOME/.config/qt5ct/colors/fluent-round-dark.conf" 0644 0
  install_file "$REPO_DIR/modules/dev-tools-theme/qt5ct/fluent-round-dark.qss" "$HOME/.config/qt5ct/qss/fluent-round-dark.qss" 0644 0
  install_file "$REPO_DIR/modules/dev-tools-theme/apply-chrome-theme.sh" "$HOME/.local/bin/apply-chrome-theme.sh" 0755 0
  if [[ "$DRY_RUN" -eq 1 ]]; then
    echo "[dry-run] write QT_QPA_PLATFORMTHEME=qt5ct -> $HOME/.config/environment.d/qt5ct.conf"
  else
    record_backup "$HOME/.config/environment.d/qt5ct.conf"
    mkdir -p "$HOME/.config/environment.d"
    printf 'QT_QPA_PLATFORMTHEME=qt5ct\n' > "$HOME/.config/environment.d/qt5ct.conf"
    echo "[ok] installed -> $HOME/.config/environment.d/qt5ct.conf"
  fi
  echo "[info] Manual-merge snippets (never blindly overwritten):"
  echo "       - VS Code / Cursor JSONC : $REPO_DIR/modules/dev-tools-theme/vscode-settings.snippet.jsonc"
  echo "       - Git delta snippet      : $REPO_DIR/modules/dev-tools-theme/gitconfig.delta.snippet"
  echo "       - Zsh CLI snippet        : $REPO_DIR/modules/dev-tools-theme/zsh-cli.snippet"
  echo "       - Typora CSS theme       : $REPO_DIR/modules/dev-tools-theme/typora-catppuccin-mocha.css"
}

for mod in "${SELECTED_MODULES[@]}"; do
  case "$mod" in
    gnome-blur) apply_gnome_blur ;;
    fonts-ime) apply_fonts_ime ;;
    vim9-frosted) apply_vim9_frosted ;;
    dev-tools-theme) apply_dev_tools_theme ;;
  esac
done

if [[ "$DRY_RUN" -eq 1 ]]; then
  echo "[dry-run] Completed preview; no files were modified."
elif [[ -n "$BACKUP_DIR" ]]; then
  echo "[done] Applied modules (${SELECTED_MODULES[*]}). Backup saved to: $BACKUP_DIR"
  echo "       To roll back anytime: ./apply.sh --restore"
fi
