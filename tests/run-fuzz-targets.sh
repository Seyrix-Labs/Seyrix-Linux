#!/usr/bin/env bash
set -Eeuo pipefail

repo_root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
seconds="${SEYRIX_FUZZ_SECONDS:-10}"
[[ "$seconds" =~ ^[0-9]+$ ]] && (( seconds >= 1 && seconds <= 300 )) || {
	echo 'SEYRIX_FUZZ_SECONDS must be an integer from 1 to 300.' >&2
	exit 2
}
if [[ -n "${SEYRIX_FUZZ_OUT:-}" ]]; then
	out_root="$(realpath -m -- "$SEYRIX_FUZZ_OUT")"
	[[ "$out_root" != "$repo_root" && "$out_root" != "$repo_root/"* ]] || {
		echo 'Fuzz output must be outside the source tree.' >&2
		exit 2
	}
	mkdir -p -- "$out_root"
else
	out_root="$(mktemp -d /var/tmp/seyrix-fuzz-results.XXXXXX)"
fi
compiler="${CC:-clang}"
command -v "$compiler" >/dev/null 2>&1 || {
	echo "Fuzz compiler is unavailable: $compiler" >&2
	exit 2
}
mkdir -p "$out_root/bin" "$out_root/corpus" "$out_root/artifacts"
printf 'Fuzz campaign UTC: %s\nCompiler: %s\nDuration per target: %s seconds\n' \
	"$(date -u --iso-8601=seconds)" "$compiler" "$seconds" \
	> "$out_root/manifest.txt"

build_target() {
	local target="$1" source="$2" extra_flags="$3" extra_libs="$4" extra_sources="$5"
	# Flags are fixed by this script; user data is never evaluated.
	# shellcheck disable=SC2086
	"$compiler" -std=c17 -O1 -g -fno-omit-frame-pointer \
		-fsanitize=fuzzer,address,undefined -I"$repo_root" \
		$extra_flags "$repo_root/fuzz/$source" $extra_sources $extra_libs \
		-o "$out_root/bin/$target"
}

build_target shell-ipc fuzz-shell-ipc.c '' '' ''
build_target settings-snapshot fuzz-settings-snapshot.c \
	"$(pkg-config --cflags glib-2.0)" "$(pkg-config --libs glib-2.0)" \
	"$repo_root/desktop/settings/src/settings-model.c"
build_target wm-config fuzz-wm-config.c '' '' \
	"$repo_root/desktop/compositor/src/wm-config.c"
build_target supervisor-path fuzz-supervisor-path.c '' '' ''

run_target() {
	local target="$1" start end corpus_count executed log
	local corpus_source="$repo_root/fuzz/corpus/$target"
	local corpus_run="$out_root/corpus/$target"
	mkdir -p "$corpus_run"
	cp -a "$corpus_source/." "$corpus_run/"
	corpus_count="$(find "$corpus_run" -type f | wc -l)"
	log="$out_root/$target.log"
	start="$(date +%s)"
	ASAN_OPTIONS="${ASAN_OPTIONS:-detect_leaks=1:strict_string_checks=1}" \
		"$out_root/bin/$target" "$corpus_run" \
		-max_total_time="$seconds" -timeout=2 -rss_limit_mb=4096 \
		-print_final_stats=1 -artifact_prefix="$out_root/artifacts/$target-" \
		> "$log" 2>&1
	end="$(date +%s)"
	executed="$(sed -n 's/^stat::number_of_executed_units: //p' "$log" | tail -n 1)"
	[[ "$executed" =~ ^[0-9]+$ ]] || executed=unknown
	printf 'target=%s duration_seconds=%s initial_corpus_files=%s final_corpus_files=%s executions=%s result=PASS\n' \
		"$target" "$((end - start))" "$corpus_count" \
		"$(find "$corpus_run" -type f | wc -l)" "$executed" \
		| tee -a "$out_root/manifest.txt"
}

for target in shell-ipc settings-snapshot wm-config supervisor-path; do
	run_target "$target"
done
printf 'FUZZ_OUTPUT=%s\n' "$out_root"
