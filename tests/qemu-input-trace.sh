#!/usr/bin/env bash
set -Eeuo pipefail
trap 'echo "Input trace startup failed at line $LINENO" >&2; cat /tmp/seyrix-evtest.log /tmp/seyrix-libinput.log 2>/dev/null | head -30 >&2 || true' ERR

for name in /sys/class/input/event*/device/name; do
  if [[ $(<"$name") == *"USB Keyboard"* ]]; then
    device="/dev/input/$(basename "$(dirname "$(dirname "$name")")")"
    break
  fi
done
[[ -n "${device:-}" && -r "$device" ]]
command -v evtest >/dev/null
printf '%s\n' "$device" > /tmp/seyrix-input-device
stdbuf -oL evtest "$device" > /tmp/seyrix-evtest.log 2>&1 &
/tmp/seyrix-libinput-trace "$device" > /tmp/seyrix-libinput.log 2>&1 &
for attempt in {1..50}; do
  if grep -q 'Testing ...' /tmp/seyrix-evtest.log &&
     grep -q 'DEVICE_ADDED' /tmp/seyrix-libinput.log; then
    exit 0
  fi
  sleep 0.1
done
false
