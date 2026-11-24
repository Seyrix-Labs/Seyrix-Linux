#!/usr/bin/env bash
set -Eeuo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
integration_script="$script_dir/headless-integration.sh"

fail() {
	echo "FAIL: $*" >&2
	exit 1
}

grep -Fq 'if "$predicate"; then' "$integration_script" ||
	fail "wait_for does not invoke a named predicate function"
if grep -Eq '(^|[[:space:]])eval([[:space:]]|$)' "$integration_script"; then
	fail "headless integration reintroduced eval"
fi

for predicate in compositor_ready initial_terminal_mapped panel_mapped; do
	grep -Eq "^${predicate}\\(\\) \\{" "$integration_script" ||
		fail "missing wait predicate function: $predicate"
	grep -Fq "wait_for $predicate 30 $predicate" "$integration_script" ||
		fail "wait_for does not use the $predicate predicate"
done

printf 'PASS: headless wait predicates do not evaluate path-derived shell text\n'
