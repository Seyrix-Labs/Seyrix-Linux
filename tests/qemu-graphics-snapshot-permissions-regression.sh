#!/usr/bin/env bash
set -Eeuo pipefail

if (( $# != 2 )); then
	echo "Usage: $0 execution-snapshot launch-wrapper" >&2
	exit 2
fi

snapshot_root="$(realpath -e -- "$1")"
launch_wrapper="$(realpath -e -- "$2")"
source_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
metadata="$(dirname -- "$launch_wrapper")/SNAPSHOT.meta"
artifact_root="$(sed -n 's/^artifact_root=//p' "$metadata")"
tag="$(sed -n 's/^tag=//p' "$metadata")"
workflow="$(sed -n 's/^workflow=//p' "$metadata")"
settings_trace="$(sed -n 's/^settings_trace=//p' "$metadata")"
[[ -x "$launch_wrapper" ]] || {
	echo "FAIL: launch wrapper is not executable" >&2
	exit 1
}
[[ "$snapshot_root" == "$artifact_root/$tag/execution-snapshot" ]] || {
	echo "FAIL: launch wrapper and snapshot roots disagree" >&2
	exit 1
}
grep -Fq 'exec xvfb-run -a --server-args="-screen 0 2560x1440x24 -ac" bash "$snapshot_root/tests/qemu-graphics.sh" "$iso_path"' "$launch_wrapper" || {
	echo "FAIL: launch wrapper does not target the sealed snapshot" >&2
	exit 1
}
"$source_root/tests/qemu-graphics-snapshot-stage.sh" verify \
	"$source_root" "$artifact_root" "$tag" "$workflow" "$settings_trace"
