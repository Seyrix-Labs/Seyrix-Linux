#!/usr/bin/env bash
set -Eeuo pipefail
echo 0 > /tmp/seyrix-wl-enter-count
lines=$(wc -l < /tmp/seyrix-compositor.log)
tail -n +"$((lines + 1))" -F -s 0.01 /tmp/seyrix-compositor.log | awk '
  BEGIN {
    print "WAYLAND_ACK_READY=passed" > "/dev/ttyS0"
    fflush("/dev/ttyS0")
  }
  /wl_keyboard#[0-9]+\.enter\(/ {
    print ++enters > "/tmp/seyrix-wl-enter-count"
    close("/tmp/seyrix-wl-enter-count")
  }
  match($0, /wl_keyboard#[0-9]+\.key\([0-9]+, [0-9]+, [0-9]+, [01]\)/) {
    event = substr($0, RSTART, RLENGTH)
    sub(/^.*\.key\(/, "", event)
    gsub(/\)/, "", event)
    split(event, fields, ", ")
    print "WAYLAND_ACK code=" fields[3] " state=" fields[4] > "/dev/ttyS0"
    fflush("/dev/ttyS0")
  }'
