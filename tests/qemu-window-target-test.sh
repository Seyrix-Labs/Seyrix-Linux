#!/usr/bin/env bash
set -euo pipefail

source "$(dirname -- "${BASH_SOURCE[0]}")/qemu-guest-helper.sh"

# Two disjoint tiles and the right tile after movement and partial clipping.
[[ "$(window_pointer_points 12 12 289 395 640 480)" == '7986 14267 10034 16656' ]]
[[ "$(window_pointer_points 313 12 315 395 640 480)" == '24063 14267 26111 16656' ]]
[[ "$(window_pointer_points 556 47 315 395 640 480)" == '30616 16656 32664 19045' ]]
if window_pointer_points 650 12 315 395 640 480; then
  echo "Off-screen terminal unexpectedly had a pointer target." >&2
  exit 1
fi
echo 'QEMU_WINDOW_TARGET=passed'
