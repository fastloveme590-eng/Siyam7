#!/usr/bin/env bash
set -u

REPO_DIR="$(cd "$(dirname "$0")/.." && pwd)"
if command -v pulseaudio >/dev/null 2>&1; then
  pulseaudio --check >/dev/null 2>&1 || pulseaudio --start --exit-idle-time=-1 >/dev/null 2>&1 || true
  sleep 1
fi

if [ -f "$REPO_DIR/setup_virtual_mic.sh" ]; then
  bash "$REPO_DIR/setup_virtual_mic.sh" >/dev/null 2>&1 || true
fi

if command -v pactl >/dev/null 2>&1; then
  EXISTING="$(pactl list short sinks 2>/dev/null | awk '{print $2}')"
  for SINK in SiyamBotOut3 SiyamBotOut4 SiyamBotOut5 SiyamBotSink3 SiyamBotSink4 SiyamBotSink5 SiyamBrowserOut SiyamBrowserOut2 SiyamSink SiyamSink2; do
    if ! printf '%s\n' "$EXISTING" | grep -Fxq "$SINK"; then
      pactl load-module module-null-sink "sink_name=$SINK" "sink_properties=device.description=$SINK" >/dev/null 2>&1 || true
    fi
    pactl set-sink-mute "$SINK" 0 >/dev/null 2>&1 || true
    pactl set-sink-volume "$SINK" 100% >/dev/null 2>&1 || true
  done
fi

if command -v Xvfb >/dev/null 2>&1; then
  for D in 109 100 106 107 108; do
    if ! pgrep -f "Xvfb :${D}( |$)" >/dev/null 2>&1; then
      nohup Xvfb ":${D}" -screen 0 1280x720x24 -ac >/tmp/siyam7_xvfb_${D}.log 2>&1 &
    fi
  done
fi
