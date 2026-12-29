#!/usr/bin/env bash
set -u

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
PIDS=()
cleanup() {
  for p in "${PIDS[@]:-}"; do
    kill "$p" >/dev/null 2>&1 || true
  done
  exit 0
}
trap cleanup EXIT INT TERM HUP

command -v Xvfb >/dev/null 2>&1 || { echo "Missing Xvfb (run setup_vps.sh)"; exit 1; }
command -v x11vnc >/dev/null 2>&1 || { echo "Missing x11vnc (apt install -y x11vnc fluxbox)"; exit 1; }

WM=""
if command -v fluxbox >/dev/null 2>&1; then WM="fluxbox"
elif command -v openbox >/dev/null 2>&1; then WM="openbox"; fi

echo "=== SVNC STARTING (5 DISPLAYS) ==="
for ENTRY in 1::109:5911 2::100:5912 3::106:5913 4::107:5914 5::108:5915; do
  ID="${ENTRY%%:*}"
  REST="${ENTRY#*:}"
  DISP="${REST%%:*}"
  PORT="${REST#*:}"
  DN="${DISP#:}"
  if ! pgrep -f "Xvfb :${DN}( |$)" >/dev/null 2>&1; then
    nohup Xvfb "$DISP" -screen 0 1280x720x24 -ac >/tmp/siyam7_xvfb_${DN}.log 2>&1 &
    sleep 0.4
  fi
  if [ -n "$WM" ] && ! pgrep -f "${WM}.*-display ${DISP}( |$)" >/dev/null 2>&1; then
    if [ "$WM" = "fluxbox" ]; then
      DISPLAY="$DISP" nohup fluxbox -display "$DISP" >/tmp/siyam7_wm_${DN}.log 2>&1 &
    else
      DISPLAY="$DISP" nohup "$WM" >/tmp/siyam7_wm_${DN}.log 2>&1 &
    fi
    sleep 0.2
  fi
  x11vnc -display "$DISP" -localhost -rfbport "$PORT" -forever -shared -nopw -noxdamage -bg -o "/tmp/siyam7_vnc_${ID}.log" >/dev/null 2>&1 || true
  sleep 0.2
  VPID="$(pgrep -fn "x11vnc -display ${DISP} -localhost -rfbport ${PORT}" || true)"
  [ -n "$VPID" ] && PIDS+=("$VPID")
  echo "  ID ${ID} -> 127.0.0.1:${PORT} (${DISP})"
done
echo "SVNC READY (Ctrl+C or close Termux to shut down all 5 VNC views)"
while true; do sleep 2; done
