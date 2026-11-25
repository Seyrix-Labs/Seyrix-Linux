#!/usr/bin/env bash
set -Eeuo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
fixture="$(mktemp -d)"
trap 'rm -rf -- "$fixture"' EXIT
mkdir -p "$fixture/identity" "$fixture/tmp" "$fixture/bin"
printf 'WAYLAND_DISPLAY=wayland-test\n' > "$fixture/compositor.log"
cat > "$fixture/bin/nohup" <<'STUB'
#!/usr/bin/env bash
: > "$SEYRIX_QEMU_GUEST_NOHUP_MARKER"
STUB
chmod 700 "$fixture/bin/nohup"

expect_identity_rejected() {
	local label="$1" output="$fixture/$1.log"
	rm -f -- "$fixture/launch.marker"
	if timeout 2 env \
		SEYRIX_QEMU_TEST_RUN_ID_DIR="$fixture/identity" \
		SEYRIX_QEMU_COMPOSITOR_LOG="$fixture/compositor.log" \
		SEYRIX_QEMU_GUEST_TMPDIR="$fixture/tmp" \
		SEYRIX_QEMU_GUEST_NOHUP_MARKER="$fixture/launch.marker" \
		PATH="$fixture/bin:$PATH" \
		bash "$script_dir/qemu-guest-helper.sh" resize-start top >"$output" 2>&1; then
		printf 'FAIL: %s identity was accepted\n' "$label" >&2
		exit 1
	fi
	[[ ! -e "$fixture/launch.marker" ]] || {
		printf 'FAIL: %s identity launched a probe\n' "$label" >&2
		cat "$output" >&2
		exit 1
	}
	grep -q 'test-run-identity-file-ambiguous' "$output" || {
		printf 'FAIL: %s identity returned the wrong error\n' "$label" >&2
		cat "$output" >&2
		exit 1
	}
}

expect_identity_rejected missing
touch "$fixture/identity/seyrix-qemu-test-run-id-seyrix-one-graphics-test-20261125T120000Z"
touch "$fixture/identity/seyrix-qemu-test-run-id-seyrix-two-graphics-test-20261125T120001Z"
expect_identity_rejected ambiguous
printf 'PASS: missing and ambiguous run identities stop before probe launch\n'
