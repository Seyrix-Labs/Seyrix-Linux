# Seyrix-Linux Comprehensive Audit Report

**Audit status: INCOMPLETE.** Pass 2 resolved the build-tool blockers in an isolated prefix, expanded compositor and Settings supervisor coverage, and fixed four additional confirmed defects. GCC/Clang builds and the available offline unit suites passed, including unit-only sanitizer runs. Graphical/runtime, ISO, and acceptance verification remain incomplete. This report records verified results and remaining limits; it does not claim the codebase is bug-free.

## Executive summary

The audit began from clean commit `9e81c43cbe440d1149de5dcef8d2f6661dc81b8` (`phase2d1-hybrid-window-management`) and uses isolated branch `audit/comprehensive-stabilization` in `/var/tmp/seyrix-linux-audit-20261124`.

The first pass fixed two high-severity harness security defects (shell command injection through `eval`, and symlink-based arbitrary file truncation through the predictable QEMU lock path), corrected timeout overflow, and added a missing Wayland shared-memory pool failure check. Pass 2 also fixed four compositor lifecycle/IPC defects: late transient-parent workspace assignment, dangling scene references on allocation failure, stale-`errno` handling in both panel send endpoints, and a crash during partial-initialization cleanup. Regressions reproduced the late-parent issue and popup cleanup crash before their fixes. The existing qemu-lock and headless-wait regressions pass; snapshot coverage from the first pass was on a disposable fixture, not the protected candidate.

The development ISO retains a documented empty root password for local-console access. This is intentional development-image behavior, but review found no release-specific profile or build-time guard that reliably prevents the same base configuration from reaching a release image. The root-console guard gap remains unresolved. A newer Settings helper contains a polling correction; its syntax and the supervisor's offline unit suite pass, but the recovery behavior itself remains runtime-unverified.

**Release-readiness: NOT READY for production or acceptance completion.** Native build and unit evidence now pass, but graphical/runtime evidence, acceptance-preflight reconciliation, and release-profile protection remain outstanding. Phase 2D.3B.5 remains INCOMPLETE. The existing candidate ISO and historical evidence were not changed, and the protected acceptance launcher was not invoked.

## Scope and baseline

### Repository state

- Starting branch: `phase2d1-hybrid-window-management`.
- Starting revision: `9e81c43cbe440d1149de5d5cef8d2f6661dc81b8`.
- Starting worktree: clean.
- Audit worktree: `/var/tmp/seyrix-linux-audit-20261124`.
- Audit branch: `audit/comprehensive-stabilization`.
- Existing historical worktree entries with missing paths were preserved; no pruning or relocation was performed.

The repository also has later Settings branches. The selected audit baseline does not contain the Settings supervisor implementation. The local and remote Settings history was reviewed separately and is described under [Settings recovery](#settings-recovery-review).

### Environment

The first-pass host lacked Meson, wlroots 0.20, ShellCheck, Expect, Tcl, and QEMU. Pass 2 staged project-compatible dependencies under `/var/tmp/seyrix-linux-audit-20261124-deps/root` and Meson 1.12.1 in `/var/tmp/seyrix-linux-audit-20261124-env`. Arch package signatures were verified before extraction; no host packages or Builder VM state were changed.

Recorded versions: GCC 16.2.1, Clang 23.1.5, Ninja 1.13.2, Meson 1.12.1, wlroots 0.20.2, wlr-protocols 1.0, libliftoff 0.5.0, Wayland server 1.26.0, Wayland protocols 1.50, xkbcommon 1.13.2, ShellCheck 0.11.0, Tcl 8.6.16, Expect 5.45.4, and QEMU 11.1.3. QEMU was only queried for its version; no VM or guest runtime was launched. `mkarchiso` was not staged. ISO generation and acceptance campaigns remain NOT RUN.

### Audit coverage

| Subsystem | Review | Verification | Result |
| --- | --- | --- | --- |
| Compositor lifecycle, input, windows, outputs, workspace and layout state | Source review, plus focused review of Wayland object data and transient parenting | GCC/Clang Meson builds; native, ASan+UBSan+LSan, and TSan unit suites (6/6 each); focused regressions | Four additional defects fixed. Unit-only runs; wlroots compositor runtime remains NOT RUN. |
| Shell and Wayland protocol probe | Source review | Full GCC/Clang builds; policy regression for short sends; strict probe compile | Pool-allocation cleanup and stale-errno handling fixed; graphical runtime NOT RUN. |
| Settings supervisor and recovery harness | Local/remote branch review plus retained reports | Temporary source export built; supervisor suite 3/3 PASS; guest helper Bash syntax PASS | Recovery helper polling reviewed but runtime behavior is NOT RUN. |
| Build and packaging | Build scripts, Archiso profile, dependency declarations, and isolated dependency staging | Full component builds PASS under GCC and Clang | Meson blockers resolved locally; `mkarchiso`/ISO generation NOT RUN. |
| QEMU and shell test infrastructure | Shell, Python, Tcl/Expect, lock, wait, snapshot, and preflight paths | Lock/wait regressions and syntax/completeness PASS; ShellCheck exits 1 with eight warnings | QEMU version recorded; no guest or protected acceptance run. Snapshot staging mismatch remains unresolved. |
| Security boundaries and image configuration | Read-only review plus focused reproductions | Baseline injection and lock truncation evidence retained | Dev console behavior preserved; absence of a release-specific guard confirmed. |
| Historical acceptance candidate and evidence | Preserved; not used for execution | Protected launcher NOT RUN | Candidate/evidence unchanged; Phase 2D.3B.5 remains INCOMPLETE. |

The audit focused on production C modules, build/configuration surfaces, shell/Python test infrastructure, and the specifically identified Settings recovery history. It did not perform visual review of every historical screenshot or exhaustively inspect every binary evidence file.

## Confirmed defects fixed

### P1 — Headless integration shell injection

**Finding ID:** `AUD-SEC-001`
**Affected subsystem:** `tests/headless-integration.sh`
**Baseline location:** `wait_for()` around lines 103–107, with path-derived arguments at the readiness calls around lines 216–221.

The baseline helper evaluated a command string with `eval`. That string embedded paths derived from `SEYRIX_HEADLESS_ROOT` inside shell quotes. A value containing a quote and command separator escaped the intended path and executed attacker-supplied shell code when the test was run as root. The assigned reviewer reproduced this with a proof-file command.

The correction passes fixed predicate function names to `wait_for()` and invokes the selected function directly. `tests/headless-wait-safety-regression.sh` checks that the helper uses named predicates and contains no `eval`.

**Verification:** Regression PASS; Bash syntax PASS. The full headless compositor integration did not run because the host lacks Meson/wlroots and the required runtime environment.

### P1 — QEMU lock symlink truncation

**Finding ID:** `AUD-SEC-002`
**Affected subsystem:** `tests/qemu-lock.sh`
**Baseline location:** predictable lock path and `exec {lock_fd}>"$lock_file"` around lines 11–25.

The baseline opened a predictable lock path under shared `/tmp` with truncating shell redirection before acquiring the lock. An unprivileged local user could place a symlink at that path; a later root-run test would follow it and truncate the symlink target. This was reproduced against a temporary copy of the baseline script extracted from Git: the isolated target changed from `preserve-me` to an empty file.

The corrected wrapper delegates lock handling to `tests/qemu-lock-open.py`. It opens the lock with `O_NOFOLLOW`, requires a regular single-link file owned by the effective UID, validates the complete directory ancestry against symlink and ownership risks, handles trusted sticky `/tmp`, safely creates missing directories, uses a bounded `flock`, and passes the lock descriptor to the wrapper while closing it in the harness child. The owner check prevents accepting a regular file pre-created by another user in sticky `/tmp`, which could otherwise be unlinked and replaced while the wrapper holds the old inode. Owner diagnostics are written through a temporary file and atomically published. The prior `${TMPDIR:-/tmp}` location behavior is preserved.

`tests/qemu-lock-regression.sh` covers symlink and hard-link rejection, target preservation, symlinked/foreign-owned parent rejection, allowed directory policy, mode-0700 directory creation, timeout status 75, lock descriptor ownership/closure, lock-file ownership, and timeout parsing. It rejects `3601` and an extremely long digit string at both the shell and Python entry points, while accepting leading-zero input `0008`.

The snapshot regression also verifies that `qemu-lock-open.py` is present and readable in the execution snapshot, that the snapshot lock script invokes its sibling helper, and that SHA-256 values for both helper and lock script match the reviewed source. A disposable matching fixture passed; an altered-helper negative control was rejected. This does not validate the protected acceptance snapshot, which remains unchanged and was not invoked.

**Verification:** Lock regression PASS; snapshot fixture positive case PASS and altered-helper negative control rejected; Bash syntax, Python compilation, and `git diff --check` PASS.

### P2 — QEMU lock timeout arithmetic overflow

**Finding ID:** `AUD-INFRA-001`
**Affected subsystem:** `tests/qemu-lock.sh` timeout validation (baseline around lines 11–15; the predicate used Bash arithmetic directly on the unchecked-length digit string).

An extremely long numeric `SEYRIX_QEMU_LOCK_TIMEOUT_SEC` could overflow Bash's signed arithmetic during the `> 3600` check, wrap to a negative value, and pass validation. That could cause the lock helper to wait effectively forever rather than enforcing the documented bound.

The shell now strips leading zeroes, bounds the normalized digit count before arithmetic, and then checks the numeric limit. The Python lock helper independently validates decimal syntax, bounded length, and the 0–3600 range.

**Verification:** `tests/qemu-lock-regression.sh` rejects `3601` and an extremely long digit string at both entry points and accepts `0008`; targeted lock regression PASS.

### P2 — Wayland shared-memory pool allocation failure

**Finding ID:** `AUD-COR-001`
**Affected subsystem:** `desktop/protocol-probe/src/probe.c`, `attach_buffer()` around lines 265–270.

The baseline did not check the result of `wl_shm_create_pool()` before passing it to `wl_shm_pool_create_buffer()`. If proxy allocation failed, the code could dereference a null pool and leave the mmap and file descriptor open on that error path.

The correction checks for a null pool, unmaps the buffer, closes the descriptor, and returns failure.

**Verification:** Strict C17 GCC compilation with generated protocol bindings PASS. A deterministic Wayland allocation-failure regression seam was not available, so runtime fault injection is NOT RUN.

### P2 — Late transient-parent workspace assignment

**Finding ID:** `AUD-COR-002`
**Affected subsystem:** `desktop/compositor/src/workspace.c`, toplevel workspace attachment.

`handle_new_toplevel` attaches the new window before the client sends the separate `xdg_toplevel.set_parent` request. The compositor had no listener for that later parent assignment, so the child stayed on the active workspace even when its parent belonged to a different workspace. Documentation says transient toplevels attach to their parent's workspace; the request ordering is permitted by xdg-shell.

`tests/compositor-transient-workspace-test.c` creates the child first, sends the parent relationship afterward, and checks workspace ownership. It failed against the original code and passed after the `set_parent` listener rehomes the child and updates layout membership.

**Verification:** Regression FAIL before fix, PASS after fix; full compositor Meson suite PASS. Commit `278221d` adds the reproducer; `e3c0f6a` implements the correction. Existing children following a later parent workspace move remains an unspecified contract question and was not counted as a separate defect.

### P2 — Dangling scene references on window-state allocation failure

**Finding ID:** `AUD-COR-003`
**Affected subsystem:** `desktop/compositor/src/window.c`, `handle_new_toplevel()`.

After scene creation, `xdg_toplevel->base->data` refers to the scene surface and `scene_tree->node.data` refers to its `seyrix_window`. If `seyrix_window_state_attach()` failed to allocate its state, the error path destroyed the scene and freed the window without clearing those references. A later lookup could follow stale scene/window data.

The new `seyrix_window_clear_scene_refs()` helper removes references only when they point at the current window's owned objects. It is used on this error path and during normal destruction. `tests/compositor-window-scene-refs-test.c` checks both owned-reference clearing and preservation of unrelated data.

**Verification:** Focused ownership regression and full compositor Meson suite PASS. Deterministic failure of the allocator in the real toplevel lifecycle was not injected; that remains NOT RUN. Commit `058433b`.

### P2 — Stale errno after a short panel send

**Finding ID:** `AUD-COR-004`
**Affected subsystem:** compositor panel status channel in `desktop/compositor/src/shell.c`.

The send path inspected `errno` after every non-full send, even when `send()` returned a positive short count. In that case `errno` can still hold a stale `EAGAIN`, making the incomplete datagram look like a successful deferred send. Clang static analysis flagged the read.

The compositor now checks would-block status only when `send()` returned a negative result. `tests/compositor-shell-send-policy-test.c` covers negative would-block, successful full count, short count with stale `EAGAIN`, and other errors. Pass 2 also found the same pattern in the desktop-shell endpoint's `send_workspace_selection`; both endpoints now share `desktop/common/socket-send.h` and the policy is tested at the shared helper.

**Verification:** Clang analysis of both send paths clean; GCC and Clang builds PASS; the final compositor suites PASS (6/6) including ASan+UBSan+LSan and TSan unit runs. The panel/client runtime transport was not exercised. Test commits: `b351daf` and follow-up for the shared helper; implementation commits: `3b399de` and `7056ec3`.

### P2 — Popup cleanup after partial initialization

**Finding ID:** `AUD-COR-005`
**Affected subsystem:** compositor server/popup teardown in `seyrix_server_finish()` and `seyrix_popup_finish()`.

`seyrix_server_finish()` unconditionally called `seyrix_popup_finish()`, while `server->popups` is initialized only by `seyrix_popup_init()`. On partial or failed initialization, calling finish with a zero-initialized server therefore passed an uninitialized list to cleanup and crashed. The new `tests/compositor-popup-cleanup-test.c` reproduced a SIGSEGV before the fix.

Popup cleanup now guards a null server and uninitialized list pointers, allowing teardown to run safely after partial initialization.

**Verification:** Regression reproduced the crash before the fix. Afterward, native GCC, Clang, ASan+UBSan+LSan, and TSan compositor suites each passed 6/6; full GCC and Clang builds passed. These are offline unit/build checks; compositor runtime integration remains NOT RUN. Commits `45c3b8a` (regression) and `590efd8` (fix).

### Non-actionable exploratory observation

A direct strict C17 compile without a feature-test macro reported an implicit `mkdtemp` declaration. This was not a defect in the project's established test target: `desktop/compositor/meson.build` passes `-D_POSIX_C_SOURCE=200809L`. The test was compiled and run under ASan+UBSan with that Meson flag supplied explicitly. No code change was retained.

## Security posture

### Empty-password root console

`config/archiso/airootfs/etc/shadow` has an empty root password field, and `config/archiso/airootfs/etc/motd` documents passwordless local-console root login. This permits a person with access to the machine or VM console to obtain root in the live environment. The image is explicitly a development image with a temporary overlay, and SSH is not included. The behavior is intentional and documented; this audit records it as a release-policy risk and did not change it. Any production-oriented image needs a separate root authentication policy.

### Other security review

An independent read-only security reviewer examined image credentials, user/session configuration, build profiles, and selected compositor/shell entry points. No other confirmed source credential, authorization, path traversal, or input-handling vulnerability was reported. This is scoped evidence, not a claim that every possible attack surface is free of defects.

The Codex Security Standard scan completed on the baseline revision with four findings: two high and two medium. The scan includes the two fixed harness vulnerabilities, the bounded-timeout defect, and the documented development-image root-console posture. The account access advisory returned `not_granted`; the scan completed, but protected results may not be displayable in some account views.

## Settings recovery review

The retained PID 8248 attempt did not identify which strict recovery predicate failed. The newer `origin/codex/phase2d3b5-system-settings` revision (`c3b1eeb`) changes the guest helper to poll up to 150 seconds for the exact launched PID's startup marker and then mapped/IPC evidence. Its reviewed SHA-256 is `6acbf7be712dafa05239f187bc3dd60a36eba8c3c22fc68ea8b39e9af4e18995`; Bash syntax PASSed. The supervisor, restart-policy, control-protocol, and bounded-Wayland-probe suite was exported to a temporary directory, built, and passed 3/3 tests. That does not runtime-verify the guest helper against the image. No production supervisor recovery fix was found in `c3b1eeb`; no Phase 2D.3B.5 acceptance launcher was invoked.

## Unresolved and suspected issues

- **Contract question, not counted as a defect:** whether transient children already assigned to a parent should follow a later parent workspace move is unspecified by current documentation and tests. Pass 2 fixed late `set_parent` assignment only.
- Settings recovery polling on the newer remote branch requires runtime verification.
- The protocol-probe null-allocation path and the toplevel state-allocation failure path lack deterministic allocator fault injection; the latter now has a focused ownership test.
- The intentionally empty root password remains a development workflow; the lack of a release-specific build/profile guard needs a deliberate release-policy fix.
- Session supervisor control clients are processed serially: a stalled same-session peer can delay queued requests by up to one second per accepted peer; up to 16 peers may be drained in a pass, with listen backlog 8. This is a bounded availability test gap, not a confirmed defect; no concurrency regression was reproduced.

## Verification results

### PASS

- `bash -n build/*.sh tests/*.sh`; AST parse of the repository's two Python tests; Tcl completeness check for `.exp` and `.tcl` files.
- `tests/headless-wait-safety-regression.sh` and `tests/qemu-lock-regression.sh`.
- GCC Meson build of all compositor sources and native Meson suite: 6/6 PASS.
- Clang Meson build of all compositor sources and Meson suite: 6/6 PASS.
- ASan+UBSan build with LeakSanitizer enabled (`ASAN_OPTIONS=detect_leaks=1`): 6/6 unit tests PASS; this was not a running compositor.
- TSan build and suite: 6/6 unit tests PASS; this suite did not exercise concurrent compositor runtime.
- Temporary `c3b1eeb` Settings supervisor source export: full build and 3/3 Meson tests PASS.
- Focused transient-parent regression observed FAIL before the workspace listener fix, PASS afterward.
- Scene-reference cleanup and shell-send policy regressions PASS.
- Popup-cleanup regression reproduced SIGSEGV before the fix; post-fix native GCC, Clang, ASan+UBSan+LSan, and TSan suites pass 6/6.
- `git diff --check` after the targeted changes.
- QEMU 11.1.3 version command PASS; no guest runtime started.
- Snapshot helper/lock hash fixture from the first pass: matching fixture PASS, altered-helper negative control rejected; protected acceptance snapshot was not used.

### FAIL (baseline, corrected)

- Baseline QEMU lock symlink reproduction demonstrated target truncation. This is a confirmed P1 security defect and is fixed in the audit worktree.

### FAIL (tool output; reviewed)

- ShellCheck 0.11.0 exited 1 with eight warning sites: SC2054 ×4 on comma-bearing QEMU arguments, SC2155 ×1 on the `test_run_id` assignment, and SC2034 ×3 for two parsed-but-unused surface identifiers and one unused timeout variable. These were not changed; no additional confirmed defect was established from them.

### Non-actionable exploratory observation

- Direct strict C17 compile of the window-management test without `-D_POSIX_C_SOURCE=200809L` failed because `mkdtemp` was undeclared. The Meson target already supplies this flag; the failure does not indicate a supported project build/test failure. The ASan+UBSan unit run used the flag explicitly.

### BLOCKED / NOT RUN

- Archiso ISO generation: NOT RUN; `mkarchiso` was not staged and the protected acceptance scope forbids consuming candidate authorization.
- Headless/graphical compositor integration and QEMU suites: NOT RUN. QEMU was staged and versioned, but no guest campaign was launched.
- Phase 2D.3B.5 protected launcher and acceptance campaign: NOT RUN by explicit restriction.
- Fuzzing, actual allocator failure injection, and full compositor runtime under ASan/UBSan/LSan/TSan: NOT RUN.
- Physical hardware and multi-monitor validation: NOT RUN.
- Recurring acceptance-preflight reproduction remains INCOMPLETE: current checkout lacks `tests/qemu-graphics-preflight.sh` and `build/retention.sh`; retained November 16 evidence records a mismatch between the helper tested and the diagnostic snapshot plus a missing required regression. Protected candidate/snapshot was not altered or invoked.
- Full audit coverage and release-specific root-console guard are still INCOMPLETE.

No test result above implies full release acceptance. The current host cannot verify system integration or an ISO artifact.

## Changed files

- `desktop/protocol-probe/src/probe.c`
- `desktop/common/socket-send.h`
- `desktop/compositor/src/seyrix.h`
- `desktop/compositor/src/window.c`
- `desktop/compositor/src/workspace.c`
- `desktop/compositor/src/shell.c`
- `desktop/compositor/src/popup.c`
- `desktop/compositor/meson.build`
- `desktop/shell/src/main.c`
- `desktop/shell/meson.build`
- `tests/compositor-transient-workspace-test.c`
- `tests/compositor-window-scene-refs-test.c`
- `tests/compositor-shell-send-policy-test.c`
- `tests/compositor-popup-cleanup-test.c`
- `tests/headless-integration.sh`
- `tests/headless-wait-safety-regression.sh`
- `tests/qemu-lock.sh`
- `tests/qemu-lock-open.py` (secure owner and timeout validation)
- `tests/qemu-lock-regression.sh`
- `tests/qemu-graphics-snapshot-permissions-regression.sh`
- `docs/build-guide.md` (adds the Python 3/Arch `python` dependency required by the safe lock wrapper)
- `audit/ledger.md`
- `audit/report.md`

Atomic audit commits:

- `711fd21` — handle shared-memory pool allocation failure.
- `0f7266e` — remove shell evaluation from headless readiness checks.
- `caa442e` — harden QEMU lock files, timeout bounds, and snapshot consistency.
- `1ba124d` — record this report, ledger, and Python dependency.
- `7075b57` — record the final isolated commit history.
- `278221d` — add a failing regression for late transient-parent assignment.
- `e3c0f6a` — move a late-parented transient to its parent's workspace.
- `058433b` — clear owned scene references on window-state allocation failure.
- `b351daf` — add panel-send short-write policy coverage.
- `3b399de` — check would-block only after failed panel send.
- `7056ec3` — share the send policy and fix the desktop-shell workspace sender too.
- `45c3b8a` — add a regression for partial-initialization popup cleanup.
- `590efd8` — guard popup cleanup when server/list initialization is incomplete.

The audit branch has not been merged or pushed. No release or ISO promotion occurred.

## Remaining technical debt and next steps

1. Reconcile the exact staged offline regression inputs against a disposable audit snapshot. The current checkout lacks the two support files the snapshot checker requires; never use the protected candidate for this check.
2. Add deterministic allocation-failure injection for both the probe pool path and compositor toplevel state path if a maintainable seam is available.
3. Clarify whether existing transient descendants follow parent workspace moves, then add a reproducer before changing behavior.
4. Add bounded concurrent/stalled-peer tests for the Settings supervisor and investigate child-process shutdown/reaping behavior.
5. Decide and implement a release profile/build guard for the documented passwordless development console before producing a production image.
6. Validate the Settings recovery polling helper only in a non-protected runtime fixture; keep Phase 2D.3B.5 candidate and evidence protected.
7. Continue remaining compositor IPC/resource review, fuzzing, fault injection, and runtime sanitizer coverage.
8. Any new ISO or QEMU runtime campaign needs separate scope and authorization. Do not consume the outstanding Phase 2D.3B.5 authorization.
