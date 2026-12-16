#!/usr/bin/env bash
set -Eeuo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
helper="$script_dir/qemu-guest-helper.sh"
temporary_dir="$(mktemp -d)"
trap 'rm -rf -- "$temporary_dir"' EXIT

fail() {
  echo "FAIL: $*" >&2
  exit 1
}

assert_true() {
  local description=$1
  shift
  "$@" || fail "$description"
}

# Load the same pure report/gate function used by the guest recovery helper.
source <(sed -n '/^settings_recovery_client_trace_report() {/,/^}/p' "$helper")

cat >"$temporary_dir/incremental-buffer.txt" <<'EOF'
SEYRIX_SETTINGS_TRACE monotonic_ns=114619200281 source=client-stderr pid=2744 SETTINGS_IPC_CLIENT mono_ns=114618742065 pid=2744 attempt=0 fd=-1 event=start
SEYRIX_SETTINGS_TRACE monotonic_ns=115236220202 source=client-stderr pid=2744 SETTINGS_IPC_CLIENT mono_ns=115232627482 pid=2744 attempt=1 fd=-1 event=connect-attempt
SEYRIX_SETTINGS_TRACE monotonic_ns=115236236572 source=client-stderr pid=2744 SETTINGS_IPC_CLIENT mono_ns=115232948929 pid=2744 attempt=1 fd=9 event=hello-begin versions=1.1.0.0
SEYRIX_SETTINGS_TRACE monotonic_ns=115236248272 source=client-stderr pid=2744 SETTINGS_IPC_CLIENT mono_ns=115233257527 pid=2744 attempt=1 fd=9 event=serialized opcode=1 request=1 revision=0 payload=4 bytes=28
SEYRIX_SETTINGS_TRACE monotonic_ns=115236255532 source=client-stderr pid=2744 SETTINGS_IPC_CLIENT mono_ns=115233333356 pid=2744 attempt=1 fd=9 event=write-result opcode=1 request=1 sent=28 expected=28 errno=0
EOF
cat >"$temporary_dir/retained-compositor-log.txt" <<'EOF'
Settings endpoint frame peer_pid=2744 opcode=1 request=1 negotiated=0
Settings endpoint sent peer_pid=2744 opcode=32768 request=1 response_to=1 response_status=0
Settings endpoint frame peer_pid=2744 opcode=2 request=2 negotiated=1
Settings endpoint sent peer_pid=2744 opcode=32768 request=2 response_to=2 response_status=0
Settings endpoint frame peer_pid=2744 opcode=3 request=3 negotiated=1
Settings endpoint sent peer_pid=2744 opcode=32768 request=3 response_to=3 response_status=0
SEYRIX_SETTINGS_TRACE monotonic_ns=114619200281 source=client-stderr pid=2744 SETTINGS_IPC_CLIENT mono_ns=114618742065 pid=2744 attempt=0 fd=-1 event=start
SEYRIX_SETTINGS_TRACE monotonic_ns=115236220202 source=client-stderr pid=2744 SETTINGS_IPC_CLIENT mono_ns=115232627482 pid=2744 attempt=1 fd=-1 event=connect-attempt
SEYRIX_SETTINGS_TRACE monotonic_ns=115236236572 source=client-stderr pid=2744 SETTINGS_IPC_CLIENT mono_ns=115232948929 pid=2744 attempt=1 fd=9 event=hello-begin versions=1.1.0.0
SEYRIX_SETTINGS_TRACE monotonic_ns=115236248272 source=client-stderr pid=2744 SETTINGS_IPC_CLIENT mono_ns=115233257527 pid=2744 attempt=1 fd=9 event=serialized opcode=1 request=1 revision=0 payload=4 bytes=28
SEYRIX_SETTINGS_TRACE monotonic_ns=115236255532 source=client-stderr pid=2744 SETTINGS_IPC_CLIENT mono_ns=115233333356 pid=2744 attempt=1 fd=9 event=write-result opcode=1 request=1 sent=28 expected=28 errno=0
SEYRIX_SETTINGS_TRACE monotonic_ns=115371342623 source=client-stderr pid=2744 SETTINGS_IPC_CLIENT mono_ns=115367544955 pid=2744 attempt=1 fd=9 event=hello-response request=1 error=0 negotiated=1
SEYRIX_SETTINGS_TRACE monotonic_ns=115566980352 source=client-stderr pid=2744 SETTINGS_IPC_CLIENT mono_ns=115566393427 pid=2744 attempt=1 fd=9 event=state-response request=2 response_to=2 error=0 revision=9 snapshot=1 subscribed=0
SEYRIX_SETTINGS_TRACE monotonic_ns=115595679561 source=client-stderr pid=2744 SETTINGS_IPC_CLIENT mono_ns=115593562317 pid=2744 attempt=1 fd=9 event=state-response request=3 response_to=3 error=0 revision=9 snapshot=1 subscribed=1
SEYRIX_SETTINGS_TRACE monotonic_ns=115595679562 source=client-stderr pid=9999 SETTINGS_IPC_CLIENT mono_ns=115593562318 pid=9999 attempt=1 fd=9 event=hello-response request=1 error=0 negotiated=1
EOF
verify_body="$(sed -n '/^settings_recovery_verify() {/,/^settings_recovery_exhaust_budget() {/p' "$helper")"
if ! grep -Fq 'settings_recovery_client_trace_report \' <<<"$verify_body" ||
    ! grep -Fq '"$compositor_log" "$pid" "$hello_request"' <<<"$verify_body"; then
  fail "the live recovery report does not read client responses from the complete compositor log"
fi
if grep -Fq 'settings_recovery_client_trace_report "$fresh"' <<<"$verify_body"; then
  fail "the live recovery report still trusts the partial incremental buffer"
fi

if old_report="$(settings_recovery_client_trace_report \
    "$temporary_dir/incremental-buffer.txt" 2744 1 2 3)"; then
  fail "the incomplete incremental buffer passed the client evidence gate"
fi
assert_true "the incomplete incremental buffer fails closed with all client replies missing" \
  grep -Fq 'SETTINGS_IPC_CLIENT_RECOVERY pid=2744 hello=missing snapshot=missing subscription=missing' \
  <<<"$old_report"

if ! corrected_report="$(settings_recovery_client_trace_report \
    "$temporary_dir/retained-compositor-log.txt" 2744 1 2 3)"; then
  fail "matching client HELLO, snapshot, and subscription replies were not accepted"
fi
assert_true "the corrected recovery report marks all three client responses passed" \
  grep -Fq 'SETTINGS_IPC_CLIENT_RECOVERY pid=2744 hello=passed snapshot=passed subscription=passed' \
  <<<"$corrected_report"
assert_true "the corrected host report retains the recovered PID's client response records" \
  grep -Fq 'SETTINGS_IPC_CLIENT_LOG_BEGIN pid=2744' <<<"$corrected_report" && \
  grep -Fq 'event=hello-response request=1 error=0 negotiated=1' <<<"$corrected_report" && \
  grep -Fq 'event=state-response request=2 response_to=2 error=0' <<<"$corrected_report" && \
  grep -Fq 'event=state-response request=3 response_to=3 error=0' <<<"$corrected_report" && \
  grep -Fq 'SETTINGS_IPC_CLIENT_LOG_END' <<<"$corrected_report"
if grep -Fq 'source=client-stderr pid=9999 ' <<<"$corrected_report"; then
  fail "client trace evidence from a different process PID was retained"
fi

if incomplete_report="$(settings_recovery_client_trace_report \
    "$temporary_dir/retained-compositor-log.txt" 2744 1 2 4)"; then
  fail "a subscription response for a different request ID passed the client evidence gate"
fi
assert_true "a mismatched subscription request ID fails closed" \
  grep -Fq 'hello=passed snapshot=passed subscription=missing' <<<"$incomplete_report"

echo 'SETTINGS_RECOVERY_CLIENT_TRACE_REGRESSION=PASS prior_capture=FAIL corrected_capture=PASS pid_and_request_correlation=PASS observed_pid=2744'
