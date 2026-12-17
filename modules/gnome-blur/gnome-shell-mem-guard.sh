#!/usr/bin/env bash
#
# Guardrail script that reloads GNOME Shell (X11 only) when its total memory
# footprint (VmRSS + VmSwap) exceeds a threshold while the user is locked/idle.
#
# Environment variables:
#   THRESHOLD_MB   Total RSS+Swap threshold in MiB (default: 1536).
#   MIN_IDLE_SEC   Minimum user idle time in seconds if unlocked (default: 300).
#
# Usage:
#   gnome-shell-mem-guard.sh [--dry-run]

set -euo pipefail

readonly THRESHOLD_MB="${THRESHOLD_MB:-1536}"
readonly MIN_IDLE_SEC="${MIN_IDLE_SEC:-300}"
DRY_RUN=0

if [[ "${1:-}" == "--dry-run" ]]; then
  DRY_RUN=1
fi

log() {
  printf '[gnome-shell-mem-guard] %s\n' "$*"
}

is_x11_shell_active() {
  systemctl --user is-active --quiet org.gnome.Shell@x11.service
}

get_total_mem_mb() {
  local pid="$1"
  awk '
    /^VmRSS:/  { rss = $2 }
    /^VmSwap:/ { swap = $2 }
    END        { printf "%d\n", int((rss + swap) / 1024) }
  ' "/proc/${pid}/status"
}

is_screen_locked() {
  local out
  out="$(gdbus call --session \
    --dest org.gnome.ScreenSaver \
    --object-path /org/gnome/ScreenSaver \
    --method org.gnome.ScreenSaver.GetActive 2>/dev/null || true)"
  [[ "$out" == *"(true,"* ]]
}

get_idle_sec() {
  local out ms
  out="$(gdbus call --session \
    --dest org.gnome.Mutter.IdleMonitor \
    --object-path /org/gnome/Mutter/IdleMonitor/Core \
    --method org.gnome.Mutter.IdleMonitor.GetIdletime 2>/dev/null || true)"
  ms="$(printf '%s' "$out" | sed -En 's/.*uint64 ([0-9]+).*/\1/p')"
  if [[ -n "$ms" ]]; then
    printf '%d\n' $(( ms / 1000 ))
  else
    printf '0\n'
  fi
}

main() {
  if ! is_x11_shell_active; then
    log "Skip: org.gnome.Shell@x11.service is not active (non-X11 session)."
    exit 0
  fi

  local pid total_mb idle_sec locked=0
  pid="$(systemctl --user show -p MainPID --value org.gnome.Shell@x11.service 2>/dev/null || true)"
  if [[ -z "$pid" || "$pid" == "0" || ! -r "/proc/${pid}/status" ]]; then
    log "Skip: unable to locate active gnome-shell PID."
    exit 0
  fi

  total_mb="$(get_total_mem_mb "$pid")"
  if (( total_mb < THRESHOLD_MB )); then
    log "OK: gnome-shell (PID=${pid}) total=${total_mb}MiB < threshold=${THRESHOLD_MB}MiB."
    exit 0
  fi

  if is_screen_locked; then
    locked=1
  fi
  idle_sec="$(get_idle_sec)"

  if (( locked == 0 && idle_sec < MIN_IDLE_SEC )); then
    log "Defer: total=${total_mb}MiB >= ${THRESHOLD_MB}MiB, but user active (locked=0, idle=${idle_sec}s < ${MIN_IDLE_SEC}s)."
    exit 0
  fi

  if (( DRY_RUN == 1 )); then
    log "DRY-RUN: would send SIGTERM to gnome-shell PID=${pid} (total=${total_mb}MiB, locked=${locked}, idle=${idle_sec}s)."
    exit 0
  fi

  log "Reloading gnome-shell PID=${pid} (total=${total_mb}MiB >= ${THRESHOLD_MB}MiB, locked=${locked}, idle=${idle_sec}s)."
  kill -TERM "$pid"
}

main "$@"
