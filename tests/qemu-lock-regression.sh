#!/usr/bin/env bash
set -Eeuo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
fixture_root="$(mktemp -d)"
trap 'python3 -c '\''import shutil, sys; shutil.rmtree(sys.argv[1], ignore_errors=True)'\'' "$fixture_root"' EXIT

fail() {
	echo "FAIL: $*" >&2
	exit 1
}

expect_timeout_rejected() {
	local label="$1" timeout_value="$2" status
	shift 2
	set +e
	"$@"
	status=$?
	set -e
	[[ "$status" == 2 ]] || fail "$label returned $status instead of invalid-input status 2"
}

target="$fixture_root/target"
printf 'original-content\n' > "$target"
ln -s -- "$target" "$fixture_root/symlink-lock"
if python3 "$script_dir/qemu-lock-open.py" "$fixture_root/symlink-lock" 0 -- true; then
	fail "followed a symlink lock file"
fi
[[ "$(<"$target")" == original-content ]] || fail "symlink target content changed"

ln -- "$target" "$fixture_root/hardlink-lock"
if python3 "$script_dir/qemu-lock-open.py" "$fixture_root/hardlink-lock" 0 -- true; then
	fail "accepted a multiply-linked lock file"
fi

ln -s -- "$fixture_root" "$fixture_root/symlink-directory"
if python3 "$script_dir/qemu-lock-open.py" "$fixture_root/symlink-directory/lock" 0 -- true; then
	fail "accepted a lock path that traverses a directory symlink"
fi

python3 - "$script_dir/qemu-lock-open.py" "$fixture_root" <<'PY'
import importlib.util
import stat
import sys
import os

spec = importlib.util.spec_from_file_location("qemu_lock_open", sys.argv[1])
module = importlib.util.module_from_spec(spec)
spec.loader.exec_module(module)
directory = stat.S_IFDIR
assert not module.safe_lock_directory(1000, directory | 0o700, 0)
assert not module.safe_lock_directory(1000, directory | 0o777, 0)
assert module.safe_lock_directory(1000, directory | 0o700, 1000)
assert not module.safe_lock_directory(1000, directory | 0o777, 1000)
assert module.safe_lock_directory(1000, directory | stat.S_ISVTX | 0o1777, 1000)
assert module.safe_lock_directory(0, directory | stat.S_ISVTX | 0o1777, 1000)
assert not module.safe_lock_directory(1001, directory | 0o700, 0)
assert module.safe_lock_directory_chain(sys.argv[2], os.geteuid())
assert not module.safe_lock_directory_chain(sys.argv[2], 0)
assert module.safe_lock_directory_chain("/tmp", os.geteuid())
current_uid = os.geteuid()
assert module.safe_lock_file_owner(current_uid, current_uid)
foreign_uid = current_uid + 1 if current_uid != 0 else 1000
assert not module.safe_lock_file_owner(foreign_uid, current_uid)
PY

SEYRIX_QEMU_LOCK_FILE="$fixture_root/regular-lock" \
	SEYRIX_QEMU_LOCK_TIMEOUT_SEC=0 \
	bash "$script_dir/qemu-lock.sh" -- bash -c \
	'[[ "$SEYRIX_QEMU_LOCK_HELD" == 1 && ! -e "/proc/$$/fd/$SEYRIX_QEMU_LOCK_FD" ]]' ||
	fail "regular lock was not held by the wrapper and closed in the child"

python3 "$script_dir/qemu-lock-open.py" "$fixture_root/created/lock" 0 -- true ||
	fail "did not safely create a missing caller-owned lock directory"
[[ "$(stat -c '%a' "$fixture_root/created")" == 700 ]] ||
	fail "new lock directory does not have mode 0700"

for invalid_timeout in 3601 9999999999999999999999999999999999999999; do
	expect_timeout_rejected "shell rejected timeout $invalid_timeout" "$invalid_timeout" \
		env SEYRIX_QEMU_LOCK_TIMEOUT_SEC="$invalid_timeout" \
			SEYRIX_QEMU_LOCK_FILE="$fixture_root/invalid-lock" \
			bash "$script_dir/qemu-lock.sh" -- true
	expect_timeout_rejected "Python helper rejected timeout $invalid_timeout" "$invalid_timeout" \
		python3 "$script_dir/qemu-lock-open.py" "$fixture_root/invalid-lock" \
			"$invalid_timeout" -- true
done

env SEYRIX_QEMU_LOCK_TIMEOUT_SEC=0008 \
	SEYRIX_QEMU_LOCK_FILE="$fixture_root/leading-zero-lock" \
	bash "$script_dir/qemu-lock.sh" -- true ||
	fail "accepted timeout with leading zeroes was not normalized"

ready_file="$fixture_root/holder-ready"
python3 "$script_dir/qemu-lock-open.py" "$fixture_root/regular-lock" 2 -- \
	bash -c 'printf ready > "$1"; sleep 2' _ "$ready_file" &
holder_pid=$!
for _ in {1..100}; do
	[[ -f "$ready_file" ]] && break
	sleep 0.01
done
[[ -f "$ready_file" ]] || fail "lock holder did not reach the protected command"
set +e
python3 "$script_dir/qemu-lock-open.py" "$fixture_root/regular-lock" 0 -- true
timeout_status=$?
set -e
wait "$holder_pid"
[[ "$timeout_status" == 75 ]] || fail "contending lock returned $timeout_status instead of timeout status 75"

printf 'PASS: QEMU lock opening rejects symlinks and hard links and preserves wrapper ownership\n'
