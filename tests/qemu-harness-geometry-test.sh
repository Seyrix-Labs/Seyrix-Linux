#!/usr/bin/env bash
set -Eeuo pipefail
source "$(dirname "$0")/qemu-guest-helper.sh"

fixture=$(mktemp)
trap 'rm -f -- "$fixture"' EXIT
geometry_log=$fixture
cat > "$fixture" <<'EOF'
debug GEOMETRY_EVIDENCE event=grab-start pid=4754 surface=10 x=4[wayland debug]
debug RESIZE_FRAME_START pid=4754 surface=10 edges=10 scene=420,201 geometry=0,0,440x320 titlebar=26
debug GEOMETRY_EVIDENCE event=commit pid=4754 surface=10 x=420 y=201 width=500 height=380
debug GEOMETRY_EVIDENCE event=commit pid=4755 surface=10 x=420 y=201 width=500 height=3[debug]
EOF
[[ $(field "$(resize_grab_start 4754 10)" x) == 420 ]]
[[ $(field "$(resize_grab_start 4754 10)" y) == 201 ]]
[[ $(field "$(geometry_event commit 4754 10)" width) == 500 ]]
resize_anchor_matches 420 201 420 201
if resize_anchor_matches 420 201 421 201; then exit 1; fi
if resize_grab_start 4755 10; then exit 1; fi
if [[ -n $(geometry_event commit 4755 10) ]]; then exit 1; fi
echo QEMU_HARNESS_GEOMETRY=passed
