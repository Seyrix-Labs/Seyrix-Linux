#!/usr/bin/env bash
set -Eeuo pipefail

fail() {
	printf 'QEMU snapshot: %s\n' "$*" >&2
	return 2
}

usage() {
	cat >&2 <<'USAGE'
Usage:
  qemu-graphics-snapshot-stage.sh create source-root artifact-root tag workflow [settings-trace]
  qemu-graphics-snapshot-stage.sh verify source-root artifact-root tag workflow [settings-trace]
USAGE
}

if (( $# < 5 || $# > 6 )); then
	usage
	exit 2
fi
mode="$1"
source_root="$(realpath -e -- "$2")"
artifact_root="$(realpath -m -- "$3")"
tag="$4"
workflow="$5"
settings_trace="${6:-0}"
script_dir="$source_root/tests"

[[ "$mode" == create || "$mode" == verify ]] || { usage; exit 2; }
[[ "$tag" =~ ^seyrix-[a-z0-9-]+-graphics-test-[0-9TZ]+$ ]] || {
	fail "invalid run tag: $tag"; exit 2;
}
[[ "$workflow" == phase2a || "$workflow" == phase2b || "$workflow" == phase2c ||
	"$workflow" == phase2d2 || "$workflow" == phase2d3b ]] || {
	fail "unsupported workflow: $workflow"; exit 2;
}
[[ "$settings_trace" == 0 || "$settings_trace" == 1 ]] || {
	fail "settings-trace flag must be 0 or 1"; exit 2;
}
[[ "$artifact_root" != *$'\n'* && "$artifact_root" != *'='* ]] || {
	fail 'artifact root contains a character unsupported by the snapshot manifest'; exit 2;
}
[[ "$settings_trace" != 1 || "$workflow" == phase2d3b ]] || {
	fail "settings tracing requires phase2d3b"; exit 2;
}
[[ "$artifact_root" != / && "$artifact_root" != "$source_root" &&
	"$artifact_root" != "$source_root/"* ]] || {
	fail "artifact root must be outside the source tree"; exit 2;
}

source "$source_root/tests/qemu-graphics-preflight.sh"
run_root="$artifact_root/$tag"
snapshot_root="$run_root/execution-snapshot"
wrapper="$run_root/launch-wrapper.sh"
manifest="$snapshot_root/SNAPSHOT.manifest"
metadata="$run_root/SNAPSHOT.meta"
stage_list="$(mktemp)"
expected_manifest="$(mktemp)"
expected_metadata="$(mktemp)"
actual_files="$(mktemp)"
trap 'rm -f -- "$stage_list" "$expected_manifest" "$expected_metadata" "$actual_files"' EXIT

{
	printf '%s\n' \
		tests/qemu-graphics.sh \
		tests/qemu-graphics-preflight.sh \
		tests/qemu-lock.sh \
		tests/qemu-lock-open.py \
		tests/qemu-graphics.exp \
		build/retention.sh
	while IFS= read -r path; do printf 'tests/%s\n' "$path"; done < <(
		qemu_graphics_required_support_files "$workflow" "$settings_trace")
	while IFS= read -r path; do printf 'tests/%s\n' "$path"; done < <(
		qemu_graphics_required_executable_files "$workflow" "$settings_trace")
} | LC_ALL=C sort -u > "$stage_list"

validate_relative_path() {
	local path="$1"
	[[ -n "$path" && "$path" != /* && "$path" != *$'\n'* &&
		"/$path/" != *"/../"* && "$path" != ../* && "$path" != */.. ]] || return 1
}

expected_snapshot_mode() {
	local path="$1"
	if grep -Fxq "${path#tests/}" < <(
		qemu_graphics_required_executable_files "$workflow" "$settings_trace"); then
		printf '555'
	else
		printf '444'
	fi
}

while IFS= read -r path; do
	validate_relative_path "$path" || { fail "unsafe dependency path: $path"; exit 2; }
	source_path="$source_root/$path"
	[[ -f "$source_path" && ! -L "$source_path" &&
		"$(realpath -e -- "$source_path")" == "$source_path" ]] || {
		fail "missing, non-regular, or escaping source dependency: $path"; exit 2;
	}
done < "$stage_list"

case "$mode" in
	create)
		[[ ! -e "$run_root" && ! -L "$run_root" ]] || {
			fail "run artifact root already exists: $run_root"; exit 2;
		}
		mkdir -p -- "$snapshot_root/tests" "$snapshot_root/build"
		while IFS= read -r path; do
			source_path="$source_root/$path"
			destination="$snapshot_root/$path"
			mkdir -p -- "$(dirname -- "$destination")"
			install -m "$(expected_snapshot_mode "$path")" -- "$source_path" "$destination"
		done < "$stage_list"
		qemu_graphics_validate_support_files "$snapshot_root/tests" "$workflow" "$settings_trace"
		while IFS= read -r path; do
			printf '%s %s %s\n' "$(sha256sum -- "$source_root/$path" | awk '{print $1}')" \
				"$(expected_snapshot_mode "$path")" "$path"
		done < "$stage_list" > "$manifest"
		chmod 444 "$manifest"
		printf 'artifact_root=%s\ntag=%s\nworkflow=%s\nsettings_trace=%s\nsnapshot_root=%s\n' \
			"$artifact_root" "$tag" "$workflow" "$settings_trace" "$snapshot_root" \
			> "$metadata"
		chmod 444 "$metadata"
		while IFS= read -r -d '' directory; do chmod 555 "$directory"; done \
			< <(find "$snapshot_root" -depth -type d -print0)
		{
			printf '#!/usr/bin/env bash\nset -Eeuo pipefail\n'
			printf 'artifact_root=%q\n' "$artifact_root"
			printf 'tag=%q\n' "$tag"
			printf 'snapshot_root=%q\n' "$snapshot_root"
			printf 'iso_path="$(realpath -e -- "${1:?Usage: launch-wrapper.sh ISO}")"\n'
			printf 'export SEYRIX_ARTIFACT_ROOT="$artifact_root"\n'
			printf 'export SEYRIX_QEMU_WORKFLOW=%q\n' "$workflow"
			printf 'export SEYRIX_SETTINGS_RENDER_DIAGNOSTIC=%q\n' "$settings_trace"
			printf 'exec xvfb-run -a --server-args="-screen 0 2560x1440x24 -ac" bash "$snapshot_root/tests/qemu-graphics.sh" "$iso_path"\n'
		} > "$wrapper"
		chmod 555 "$wrapper"
		printf 'QEMU_SNAPSHOT_CREATED=%s\n' "$snapshot_root"
		;;
	verify)
		[[ -d "$snapshot_root" && ! -L "$snapshot_root" && -f "$manifest" &&
			! -L "$manifest" && -f "$metadata" && ! -L "$metadata" &&
			-f "$wrapper" && ! -L "$wrapper" && -x "$wrapper" ]] || {
			fail "snapshot or launch wrapper is missing or linked"; exit 2;
		}
		while IFS= read -r path; do
			local_path="$snapshot_root/$path"
			[[ -f "$local_path" && ! -L "$local_path" &&
				"$(realpath -e -- "$local_path")" == "$local_path" ]] || {
				fail "snapshot dependency is missing or escapes its root: $path"; exit 2;
			}
			actual_hash="$(sha256sum -- "$local_path" | awk '{print $1}')"
			[[ "$actual_hash" == "$(sha256sum -- "$source_root/$path" | awk '{print $1}')" ]] || {
				fail "snapshot helper differs from source: $path"; exit 2;
			}
			actual_mode="$(stat -c '%a' -- "$local_path")"
			[[ "$actual_mode" == "$(expected_snapshot_mode "$path")" ]] || {
				fail "snapshot mode mismatch for $path: $actual_mode"; exit 2;
			}
			printf '%s %s %s\n' "$actual_hash" "$actual_mode" "$path"
		done < "$stage_list" > "$expected_manifest"
		cmp -s -- "$expected_manifest" "$manifest" || {
			fail 'snapshot manifest does not match verified source files'; exit 2;
		}
		find "$snapshot_root" -type f ! -path "$manifest" -printf '%P\n' |
			LC_ALL=C sort > "$actual_files"
		cmp -s -- "$stage_list" "$actual_files" || {
			fail 'snapshot contains missing or unlisted dependencies'; exit 2;
		}
		if find "$snapshot_root" -perm /222 -print -quit | grep -q .; then
			fail 'snapshot contains a writable file or directory'; exit 2
		fi
		if find "$snapshot_root" -type l -print -quit | grep -q .; then
			fail 'snapshot contains a symlink'; exit 2
		fi
		qemu_graphics_validate_support_files "$snapshot_root/tests" "$workflow" "$settings_trace"
		printf 'artifact_root=%s\ntag=%s\nworkflow=%s\nsettings_trace=%s\nsnapshot_root=%s\n' \
			"$artifact_root" "$tag" "$workflow" "$settings_trace" "$snapshot_root" \
			> "$expected_metadata"
		cmp -s -- "$expected_metadata" "$metadata" || {
			fail 'snapshot metadata does not match the supplied roots and workflow'; exit 2;
		}
		grep -Fqx "artifact_root=$(printf '%q' "$artifact_root")" "$wrapper" || {
			fail 'launch wrapper artifact root does not match the expected root'; exit 2;
		}
		grep -Fqx "tag=$(printf '%q' "$tag")" "$wrapper" || {
			fail 'launch wrapper tag does not match the expected run'; exit 2;
		}
		grep -Fqx "snapshot_root=$(printf '%q' "$snapshot_root")" "$wrapper" || {
			fail 'launch wrapper snapshot root does not match the expected artifact path'; exit 2;
		}
		printf 'QEMU_SNAPSHOT_VERIFIED=%s\n' "$snapshot_root"
		;;
esac
