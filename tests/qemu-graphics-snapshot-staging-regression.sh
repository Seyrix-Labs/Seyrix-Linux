#!/usr/bin/env bash
set -Eeuo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
fixture="$(mktemp -d /var/tmp/seyrix-snapshot-staging-regression.XXXXXX)"
cleanup_fixture() {
	python3 - "$fixture" <<'PY'
import os
import shutil
import sys

root = sys.argv[1]
for directory, subdirs, files in os.walk(root):
    for name in files:
        path = os.path.join(directory, name)
        if not os.path.islink(path):
            os.chmod(path, 0o700)
    os.chmod(directory, 0o700)
shutil.rmtree(root)
PY
}
trap cleanup_fixture EXIT

source_fixture="$fixture/source"
artifact_root="$fixture/artifacts"
mkdir -p "$source_fixture/tests" "$source_fixture/build" "$artifact_root"
source "$repo_root/tests/qemu-graphics-preflight.sh"

copy_source_file() {
	local path="$1"
	mkdir -p "$source_fixture/$(dirname -- "$path")"
	cp -- "$repo_root/$path" "$source_fixture/$path"
}

copy_source_file tests/qemu-graphics-preflight.sh
copy_source_file build/retention.sh
{
	printf '%s\n' tests/qemu-graphics.sh tests/qemu-graphics-preflight.sh \
		tests/qemu-lock.sh tests/qemu-lock-open.py tests/qemu-graphics.exp
	while IFS= read -r path; do printf 'tests/%s\n' "$path"; done < <(
		qemu_graphics_required_support_files phase2d3b 1)
	while IFS= read -r path; do printf 'tests/%s\n' "$path"; done < <(
		qemu_graphics_required_executable_files phase2d3b 1)
} | LC_ALL=C sort -u | while IFS= read -r path; do copy_source_file "$path"; done

stage_script="$repo_root/tests/qemu-graphics-snapshot-stage.sh"
tag=seyrix-audit-graphics-test-20261125T120000Z
snapshot="$artifact_root/$tag/execution-snapshot"
wrapper="$artifact_root/$tag/launch-wrapper.sh"
"$stage_script" create "$source_fixture" "$artifact_root" "$tag" phase2d3b 1 >/dev/null
"$stage_script" verify "$source_fixture" "$artifact_root" "$tag" phase2d3b 1 >/dev/null
[[ -x "$snapshot/tests/qemu-graphics.sh" &&
	-x "$snapshot/tests/qemu-graphics.exp" &&
	-f "$snapshot/tests/qemu-guest-helper.sh" &&
	-f "$snapshot/build/retention.sh" &&
	-f "$snapshot/tests/settings-render-pixel-compare.py" ]] || {
	echo 'FAIL: workflow dependencies were not completely staged' >&2
	exit 1
}
if find "$snapshot" -perm /222 -print -quit | grep -q .; then
	echo 'FAIL: snapshot is writable after sealing' >&2
	exit 1
fi
"$repo_root/tests/qemu-graphics-snapshot-permissions-regression.sh" \
	"$snapshot" "$wrapper" >/dev/null
printf 'PASS: source-derived workflow dependencies, hashes, modes, and immutable snapshot\n'

expect_failure() {
	local label="$1"
	shift
	if "$@" >/dev/null 2>&1; then
		printf 'FAIL: accepted %s\n' "$label" >&2
		exit 1
	fi
}

chmod 755 "$wrapper"
printf '\n# injected behavior must not pass snapshot verification\n' >> "$wrapper"
expect_failure altered-launch-wrapper \
	"$stage_script" verify "$source_fixture" "$artifact_root" "$tag" phase2d3b 1
echo 'PASS: modified launch wrapper rejected'

printf 'stale helper\n' >> "$source_fixture/tests/qemu-guest-helper.sh"
expect_failure stale-helper \
	"$stage_script" verify "$source_fixture" "$artifact_root" "$tag" phase2d3b 1
copy_source_file tests/qemu-guest-helper.sh

chmod 755 "$snapshot/tests/qemu-lock-open.py"
printf 'altered hash\n' >> "$snapshot/tests/qemu-lock-open.py"
chmod 555 "$snapshot/tests/qemu-lock-open.py"
expect_failure altered-snapshot-hash \
	"$stage_script" verify "$source_fixture" "$artifact_root" "$tag" phase2d3b 1

wrong_root="$fixture/wrong-artifacts"
mkdir -p "$wrong_root"
expect_failure incorrect-artifact-root \
	"$stage_script" verify "$source_fixture" "$wrong_root" "$tag" phase2d3b 1
expect_failure artifact-root-inside-source \
	"$stage_script" create "$source_fixture" "$source_fixture/artifacts" \
		seyrix-audit-graphics-test-20261125T120001Z phase2d3b 1

missing_fixture="$fixture/missing-source"
cp -a "$source_fixture" "$missing_fixture"
python3 - "$missing_fixture/tests/qemu-lock-open.py" <<'PY'
import os
import sys
os.unlink(sys.argv[1])
PY
expect_failure missing-dependency \
	"$stage_script" create "$missing_fixture" "$artifact_root" \
		seyrix-audit-graphics-test-20261125T120002Z phase2d3b 1

symlink_fixture="$fixture/symlink-source"
cp -a "$source_fixture" "$symlink_fixture"
python3 - "$symlink_fixture/tests/qemu-lock-open.py" \
	"$repo_root/tests/qemu-lock-open.py" <<'PY'
import os
import sys
os.unlink(sys.argv[1])
os.symlink(sys.argv[2], sys.argv[1])
PY
expect_failure symlink-escape \
	"$stage_script" create "$symlink_fixture" "$artifact_root" \
		seyrix-audit-graphics-test-20261125T120003Z phase2d3b 1

printf 'PASS: stale helper, missing dependency, altered hash, symlink escape, and wrong-root negatives\n'
