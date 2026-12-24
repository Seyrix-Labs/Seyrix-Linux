#!/usr/bin/env bash
set -Eeuo pipefail
for name in /sys/class/input/event*/device/name; do
  if [[ $(<"$name") == *"USB Keyboard"* ]]; then
    device="/dev/input/$(basename "$(dirname "$(dirname "$name")")")"
    break
  fi
done
[[ -n "${device:-}" && -r "$device" ]]
stdbuf -oL evtest "$device" | awk '
  /Testing \.\.\./ {
    print "INPUT_ACK_READY=passed" > "/dev/ttyS0"
    fflush("/dev/ttyS0")
  }
  match($0, /code [0-9]+ \(KEY_[A-Z0-9_]+\), value [01]/) {
    split(substr($0, RSTART, RLENGTH), fields, " ")
    gsub(/[(),]/, "", fields[3])
    print "INPUT_ACK key=" fields[3] " code=" fields[2] " state=" fields[5] > "/dev/ttyS0"
    fflush("/dev/ttyS0")
  }'
