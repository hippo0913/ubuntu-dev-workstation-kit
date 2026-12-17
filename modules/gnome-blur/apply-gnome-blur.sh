#!/usr/bin/env bash
set -euo pipefail

# Apply GNOME dark frosted-glass theme & Blur my Shell whitelist settings
# Tested on Ubuntu 22.04 LTS (Blur my Shell v47) and Ubuntu 24.04 LTS (Blur my Shell v78)

DRY_RUN=0
LOW_GPU=0
while [[ $# -gt 0 ]]; do
  case "$1" in
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    --low-gpu)
      LOW_GPU=1
      shift
      ;;
    *)
      echo "[ERROR] Unknown argument: $1 (supported: --dry-run, --low-gpu)" >&2
      exit 1
      ;;
  esac
done

run() {
  if [[ "$DRY_RUN" -eq 1 ]]; then
    printf '[dry-run] %s\n' "$*"
  else
    "$@"
  fi
}

UBUNTU_VER="22.04"
if [[ -r /etc/os-release ]]; then
  # shellcheck disable=SC1091
  . /etc/os-release
  UBUNTU_VER="${VERSION_ID:-22.04}"
fi

echo "[gnome-blur] Detected Ubuntu version: ${UBUNTU_VER}"

# 1. GNOME dark scheme & Fluent + Colloid + Bibata base
run gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
run gsettings set org.gnome.desktop.interface gtk-theme 'Fluent-round-Dark'
run gsettings set org.gnome.desktop.interface icon-theme 'Colloid-Dark'
run gsettings set org.gnome.desktop.interface cursor-theme 'Bibata-Modern-Ice'
run gsettings set org.gnome.desktop.interface cursor-size 32

if command -v gnome-extensions >/dev/null 2>&1; then
  run gnome-extensions enable user-theme@gnome-shell-extensions.gcampax.github.com || true
fi
run gsettings set org.gnome.shell.extensions.user-theme name 'Fluent-round-Dark' || true

# 2. Floating Dash to Dock translucent pill
DOCK="org.gnome.shell.extensions.dash-to-dock"
run gsettings set "$DOCK" dock-position 'BOTTOM' || true
run gsettings set "$DOCK" extend-height false || true
run gsettings set "$DOCK" dash-max-icon-size 36 || true
run gsettings set "$DOCK" running-indicator-style 'DOTS' || true
run gsettings set "$DOCK" transparency-mode 'FIXED' || true
run gsettings set "$DOCK" custom-background-color true || true
run gsettings set "$DOCK" background-color '#141720' || true
run gsettings set "$DOCK" background-opacity 0.25 || true

# 3. Blur my Shell whitelist (keep browsers & IDEs opaque)
WHITELIST="['org.gnome.Nautilus', 'Org.gnome.Nautilus', 'Nemo', 'nemo', 'X-terminal-emulator', 'gnome-terminal-server', 'Gnome-terminal', 'Terminator', 'terminator', 'org.gnome.Settings', 'org.gnome.TextEditor', 'org.gnome.Tweaks', 'org.gnome.Calculator', 'org.gnome.Software', 'ExtensionManager', 'com.mattjakeman.ExtensionManager']"
BMS="/org/gnome/shell/extensions/blur-my-shell"

run dconf write "$BMS/panel/blur" true
run dconf write "$BMS/dash-to-dock/blur" true
run dconf write "$BMS/overview/blur" true
run dconf write "$BMS/appfolder/blur" true
run dconf write "$BMS/lockscreen/blur" true
run dconf write "$BMS/applications/blur" true
run dconf write "$BMS/applications/enable-all" false
run dconf write "$BMS/applications/whitelist" "$WHITELIST"
run dconf write "$BMS/applications/sigma" 30

if [[ "$UBUNTU_VER" == 24.* ]]; then
  # Ubuntu 24.04 (Blur my Shell v78)
  run dconf write "$BMS/applications/opacity" 205
  run dconf write "$BMS/applications/dynamic-opacity" false
else
  # Ubuntu 22.04 (Blur my Shell v47)
  run dconf write "$BMS/applications/opacity" 190
  run dconf write "$BMS/applications/brightness" 1.0
  if [[ "$LOW_GPU" -eq 1 ]]; then
    # Trade-off: hacks-level=1 keeps app blur without DISABLE_CLIPPED_REDRAWS (~50% lower GPU usage)
    run dconf write "$BMS/hacks-level" 1
  else
    run dconf write "$BMS/hacks-level" 3
  fi
fi

echo "[gnome-blur] Done. Run 'nautilus -q' to reload file manager styling."
