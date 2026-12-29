#!/usr/bin/env bash
set -e
REPO_DIR="$(cd "$(dirname "$0")" && pwd)"
[ "$(id -u)" -eq 0 ] || { echo "Run as root: sudo bash $0"; exit 1; }

NEED=""
for cmd_pkg in python3:python3 pip3:python3-pip Xvfb:xvfb x11vnc:x11vnc fluxbox:fluxbox pactl:pulseaudio-utils pulseaudio:pulseaudio jq:jq curl:curl git:git ffmpeg:ffmpeg node:nodejs npm:npm; do
  c="${cmd_pkg%%:*}"; p="${cmd_pkg##*:}"
  command -v "$c" >/dev/null 2>&1 || NEED="$NEED $p"
done
if [ -n "$NEED" ] && command -v apt-get >/dev/null 2>&1; then
  DEBIAN_FRONTEND=noninteractive apt-get update -y
  DEBIAN_FRONTEND=noninteractive apt-get install -y $NEED
fi

[ -f "$REPO_DIR/setup_zram.sh" ] && bash "$REPO_DIR/setup_zram.sh" || true
[ -f "$REPO_DIR/setup_vps_memory.sh" ] && bash "$REPO_DIR/setup_vps_memory.sh" || true
[ -f "$REPO_DIR/ram_guard.py" ] && install -m 755 "$REPO_DIR/ram_guard.py" /usr/local/bin/ram_guard.py

if [ -f "$REPO_DIR/package.json" ] && [ ! -d "$REPO_DIR/node_modules" ] && command -v npm >/dev/null 2>&1; then
  (cd "$REPO_DIR" && npm install --omit=dev) || echo "[WARN] npm install failed"
fi

for f in "$REPO_DIR"/deploy/systemd/*; do
  base="$(basename "$f")"
  sed "s|/root/Siyam7|$REPO_DIR|g" "$f" > "/etc/systemd/system/$base"
done
chmod +x "$REPO_DIR/deploy/init_media.sh" "$REPO_DIR/deploy/siyam_vnc.sh" "$REPO_DIR/deploy/siyam_roll.sh"
[ -f "$REPO_DIR/deploy/siyam_roll.sh" ] && ln -sf "$REPO_DIR/deploy/siyam_roll.sh" /usr/local/bin/siyam_roll.sh
ln -sf "$REPO_DIR/deploy/siyam_vnc.sh" /usr/local/bin/svnc-server
systemctl daemon-reload
systemctl enable --now siyam-media.service siyam-auto-heal.timer ram-guard.timer

echo "=== SIYAM7_SETUP_DONE ==="
systemctl list-timers --no-pager --no-legend siyam-auto-heal.timer ram-guard.timer
echo "Next: add config.json + login cookies, then pin boxes with !ds save <tid>"
