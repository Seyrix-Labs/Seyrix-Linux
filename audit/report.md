# Seyrix-Linux Comprehensive Audit Report

**Audit status: INCOMPLETE.** Pass 3 integrated and tested the newer Settings source in a detached disposable worktree, fixed supervisor control-client head-of-line blocking, hardened retention locking and source-derived acceptance snapshot staging, resolved all ShellCheck warning sites, and added fail-closed release policy across six builders in the integrated tree. GCC/Clang project suites, supervisor sanitizers, bounded fuzz targets, and offline regressions pass. Real compositor allocation/system-call fault injection, broader sanitizer/fuzz coverage, ISO/QEMU runtime verification, and protected acceptance remain incomplete. This report records verified results and remaining limits; it does not claim the codebase is bug-free.

## Executive summary

The audit began from clean commit `9e81c43cbe440d1149de5dcef8d2f6661dc81b8` (`phase2d1-hybrid-window-management`) and uses isolated branch `audit/comprehensive-stabilization` in `/var/tmp/seyrix-linux-audit-20261124`.

The first pass fixed two high-severity harness security defects (shell command injection through `eval`, and symlink-based arbitrary file truncation through the predictable QEMU lock path), corrected timeout overflow, and added a missing Wayland shared-memory pool failure check. Pass 2 also fixed four compositor lifecycle/IPC defects: late transient-parent workspace assignment, dangling scene references on allocation failure, stale-`errno` handling in both panel send endpoints, and a crash during partial-initialization cleanup. Regressions reproduced the late-parent issue and popup cleanup crash before their fixes. The existing qemu-lock and headless-wait regressions pass; snapshot coverage from the first pass was on a disposable fixture, not the protected candidate.

The development ISO retains a documented empty root password for local-console access. All four ISO builders on the audit branch, and all six in the detached integration tree, preserve this only for development and reject release generation without a private explicit policy. The policy fixtures pass; no ISO has been built. The newer Settings supervisor's head-of-line blocking was reproduced (three stalled peers delayed a `PING` by 2.903 seconds), then fixed and verified in the detached integration tree; no QEMU runtime was used.

**Release-readiness: NOT READY for production or acceptance completion.** Offline integration, snapshot-fixture, and test evidence now pass, but graphical/runtime evidence, protected acceptance, compositor fault injection, and an operator-supplied release policy remain outstanding. Phase 2D.3B.5 remains INCOMPLETE. The existing candidate ISO and historical evidence were not changed, and the protected acceptance launcher was not invoked.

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
| Compositor lifecycle, input, windows, outputs, workspace and layout state | Source review, plus focused review of Wayland object data, transient parenting, and injected state allocation failure | Audit GCC/Clang 7/7; integration GCC/Clang 8/8; ASan+UBSan 8/8 with LSan disabled; injected state allocation PASS with LSan enabled; TSan 8/8 | Four additional defects fixed. Full EGL LSan run FAILs on a 1,254-byte libdbus/Mesa dependency leak; wlroots runtime remains NOT RUN. |
| Shell and Wayland protocol probe | Source review plus injected pool-creation failure | GCC/Clang probe builds and 1/1 pool-failure regression; ASan+UBSan+LSan | Pool-allocation cleanup and stale-errno handling fixed; graphical runtime NOT RUN. |
| Settings supervisor and recovery harness | Integrated `c3b1eeb` in detached worktree; bounded availability review | GCC/Clang suites 4/4; ASan+UBSan+LSan and TSan 4/4; queued PING three repeats at 0.001 s | Head-of-line defect reproduced and fixed offline; guest recovery/QEMU runtime NOT RUN. |
| Build and packaging | Audit and integrated builder profiles; release policy | All six integrated builders reject release without valid policy; positive/negative fixtures PASS | GCC/Clang projects PASS; `mkarchiso`/ISO generation NOT RUN. |
| QEMU and shell test infrastructure | Shell, Python, Tcl/Expect, lock, wait, run ID, retention, snapshot paths | Offline regressions and source-derived snapshot fixture PASS; Python AST 10/10; ShellCheck/Bash clean | Prior Tcl completeness evidence PASS; no guest or protected acceptance run; fresh Tclsh invocation NOT RUN. |
| Security boundaries and image configuration | Focused reproductions plus policy and retention tests | Baseline injection/lock truncation evidence; release-policy and retention tests PASS | Dev console behavior preserved; integrated release builders fail closed. No ISO was built. |
| Historical acceptance candidate and evidence | Preserved; not used for execution | Protected launcher NOT RUN | Candidate/evidence unchanged; Phase 2D.3B.5 remains INCOMPLETE. |

The audit focused on production C modules, build/configuration surfaces, shell/Python test infrastructure, and the specifically identified Settings recovery history. It did not perform visual review of every historical screenshot or exhaustively inspect every binary evidence file.

## Pass 3 findings and changes

### Independent second-pass review

The second-pass review revisited all eight earlier fixes: the QEMU lock inode/owner model and timeout bounds; headless predicate evaluation; shared-memory pool cleanup; transient-parent listener lifecycle; scene-reference ownership; short datagram classification; partial popup cleanup; and the empty-root-password release boundary. No additional defect was confirmed in those fixes. The release policy preserves the development profile and rejects release builds without a private explicit policy. The compositor review confirmed that the new scene cleanup clears references only when they still point to objects owned by the window. A direct injected allocation regression now covers `seyrix_window_state_attach()` itself; full `handle_new_toplevel()` cleanup under that failure and other API/syscall failure points remain outstanding.

### P2 — QEMU guest run identity failure was masked

**Finding ID:** `AUD-INFRA-002`
**Affected subsystem:** `tests/qemu-guest-helper.sh`, `resize_start()`.

The helper assigned `app_id` in the same `local` declaration as a command substitution calling `test_run_id`. Because Bash reports the status of `local` rather than the failed substitution, an absent or ambiguous run marker could be hidden and the resize probe could proceed without its run-scoped identity.

The declaration and lookup are now separate; a failed lookup returns before cleanup or process launch. `tests/qemu-run-id-regression.sh` supplies missing and ambiguous identity fixtures, stubs `nohup`, and confirms both cases fail before the probe launch point.

**Verification:** Run-identity regression PASS; Bash syntax PASS. Commit `53c46d1`.

### P1 — Release image authentication policy was not enforced

**Finding ID:** `AUD-SEC-003`
**Affected subsystem:** the four ISO builders present on this audit branch and `config/archiso/airootfs/etc/shadow`.

The Archiso base intentionally permits passwordless local root login for development, but the builders had no explicit release profile gate. `build/build-profile.sh` now defaults the existing builders to the explicitly named development profile and verifies that its documented configuration remains intact. Release mode requires a caller-owned, private, non-symlink policy file with one crypt-format root hash and the declarations `development_credentials=none` and `authentication_bypasses=none`; it applies the root hash and replaces the development MOTD in the staged profile. No release policy is checked in, so the release path remains closed until an operator provides one.

**Verification:** `tests/build-profile-policy-regression.sh` PASS, covering preserved development behavior, valid release staging, absent/empty/malformed/duplicate/symlinked/non-private policy rejection, development-credential and bypass rejection, and early release refusal by all four builders before their artifact roots are created. This fixture does not exercise `mkarchiso`. Commit `95ce139`.

### ShellCheck cleanup

All eight reported sites were addressed. QEMU arguments containing commas are quoted as single array elements; the run-ID assignment is checked separately; unused surface columns and the redundant lock-regression parameter were removed. ShellCheck 0.11.0 with `-S warning -x` over `build/*.sh tests/*.sh` exits 0 with no warnings.

**Verification:** ShellCheck PASS, `bash -n build/*.sh tests/*.sh` PASS, targeted run-identity and policy regressions PASS, and `git diff --check` PASS. These are focused offline checks, not a guest run.

### P2 — Settings supervisor control-client head-of-line blocking

**Finding ID:** `AUD-AVAIL-001` (disposable integration tree only).

The supervisor blocked inside a one-second poll for each accepted peer. A client could connect and send nothing, delaying queued legitimate requests and causing the caller's own one-second deadline to expire. Baseline measurements were 2.903 seconds with three stalled peers and a 1.015-second PING timeout with eight peers.

Commit `0827db5` replaces serial waits with a bounded 32-slot pending-client queue, a per-client 1-second deadline, and nonblocking control service. Three post-fix trials with eight stalled peers each measured queued PING response latency of 0.001 seconds. Tests also cover malformed packets, delayed valid PING, STOP while probing Wayland, disconnection, and cross-session rejection.

**Verification:** Integrated supervisor Meson suite 4/4 under GCC and Clang, ASan+UBSan+LSan 4/4, and TSan 4/4. No guest image or QEMU runtime.

### P2 — Retention lock race and missing mount validation

**Finding ID:** `AUD-SEC-004` (disposable integration tree only).

The incoming Settings branch checked that the retention lock path was not a symlink, then opened it using truncating redirection. A concurrent replacement could redirect truncation. Its artifact path checks also accepted `/mnt/c` while the expected filesystem mount was absent.

Commit `7be2334` uses nontruncating lock opening with post-open inode, owner, and link checks and requires the expected mountpoint. `tests/retention-validation.sh` passes 17 checks.

### P2 — Acceptance snapshot did not bind staged inputs to tested source

**Finding ID:** `AUD-INFRA-003` (disposable integration tree only).

The execution snapshot could omit dependencies or contain stale/altered helpers while offline tests covered different inputs. Commit `69d66cd` stages from a source-derived manifest, checks hashes and executable modes, verifies artifact-root and path resolution, rejects symlink escapes, and makes the snapshot immutable.

**Verification:** Disposable positive fixture PASS; stale-helper, missing-dependency, altered-hash, symlink-escape, and wrong-artifact-root negatives all rejected. The protected snapshot and launcher were not accessed for execution.

## Confirmed defects fixed

### P1 — Headless integration shell injection

**Finding ID:** `AUD-SEC-001`
**Affected subsystem:** `tests/headless-integration.sh`
**Baseline location:** `wait_for()` around lines 103–107, with path-derived arguments at the readiness calls around lines 216–221.

The baseline helper evaluated a command string with `eval`. That string embedded paths derived from `SEYRIX_HEADLESS_ROOT` inside shell quotes. A value containing a quote and command separator escaped the intended path and executed attacker-supplied shell code when the test was run as root. The assigned reviewer reproduced this with a proof-file command.

The correction passes fixed predicate function names to `wait_for()` and invokes the selected function directly. `tests/headless-wait-safety-regression.sh` checks that the helper uses named predicates and contains no `eval`.

**Verification:** Regression PASS; Bash syntax PASS. The full headless compositor integration remains NOT RUN; later Pass 2/3 staging supplied Meson and wlroots for offline builds, but no compositor guest/runtime campaign was launched.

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

**Verification:** `tests/protocol-probe-shm-pool-failure-test.c` forces the production `attach_buffer()` pool-creation call to fail, then checks error propagation, no buffer/state publication, descriptor count, and removal of its mmap from `/proc/self/maps`. GCC and Clang builds/tests PASS; ASan+UBSan+LSan PASS. The test injects the creation failure without starting a Wayland server; graphical runtime remains NOT RUN. Commit `7041c91`.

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

**Verification:** Focused ownership regression and compositor Meson suites PASS. A new deterministic test forces the production `seyrix_window_state_attach()` allocation to fail and verifies that no state or request listeners are installed; it passes with GCC, Clang, ASan+UBSan+LSan, and TSan. The enclosing `handle_new_toplevel()` cleanup path is not yet driven end to end under that injected failure. Commits `058433b` and `2757e36`.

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

Pass 3 added `build/build-profile.sh` and invoked it from the four ISO builders present on this audit branch. The development profile verifies and preserves the documented configuration. Release mode now fails closed without a caller-owned, private, non-symlink policy containing a crypt-format root hash and explicit declarations that development credentials and authentication bypasses are absent. A valid policy is applied to the staged shadow file, and the staged MOTD no longer advertises development login. No policy file is checked in, and no ISO was generated; production-image readiness therefore remains NOT READY. `tests/build-profile-policy-regression.sh` covers positive development and release staging plus negative policy cases and early rejection by each builder.

### Other security review

An independent read-only security reviewer examined image credentials, user/session configuration, build profiles, and selected compositor/shell entry points. No other confirmed source credential, authorization, path traversal, or input-handling vulnerability was reported. This is scoped evidence, not a claim that every possible attack surface is free of defects.

The Codex Security Standard scan completed on the baseline revision with four findings: two high and two medium. The scan includes the two fixed harness vulnerabilities, the bounded-timeout defect, and the documented development-image root-console posture. The account access advisory returned `not_granted`; the scan completed, but protected results may not be displayable in some account views.

## Settings recovery review

The retained PID 8248 attempt did not identify which strict recovery predicate failed. The newer `origin/codex/phase2d3b5-system-settings` revision (`c3b1eeb`) changes the guest helper to poll up to 150 seconds for the exact launched PID's startup marker and then mapped/IPC evidence. Its reviewed SHA-256 is `6acbf7be712dafa05239f187bc3dd60a36eba8c3c22fc68ea8b39e9af4e18995`; Bash syntax PASSed. The supervisor, restart-policy, control-protocol, and bounded-Wayland-probe suite in the source export originally passed 3/3. The integrated tree adds the supervisor path target and passes 4/4 under GCC and Clang, ASan+UBSan+LSan, and TSan. This does not runtime-verify the guest helper against an image. No Phase 2D.3B.5 launcher was invoked.

The serial control loop was a confirmed availability defect. Before the fix, three same-session stalled peers delayed queued `PING` by 2.903 seconds; eight caused the 1-second client to time out at 1.015 seconds. Integration commit `0827db5` uses a bounded 32-slot pending-client queue and per-client 1-second deadline, keeping control service nonblocking. Three repeated tests with eight stalled peers each returned the queued legitimate `PING` in 0.001 seconds. The suite also exercises malformed messages, delayed valid requests, `STOP` during Wayland probing, peer disconnection, and cross-session rejection.

## Pass 3 disposable integration and verification

### Branch integration decisions

The integration worktree is `/var/tmp/seyrix-linux-settings-integration`, detached at `5fd06c1d65394a5954d2630b6c248df45204d112`. Its source base is `c3b1eeb886cb0caf79da6b51015b3fe986590943` (`origin/codex/phase2d3b5-system-settings`), with common base `d1873c68a29b24e285e58568551b030985ef8b98`. The protected Settings branch was not modified. Applicable audit fixes were cherry-picked/adapted; obsolete old shell-send implementation/test changes were skipped or removed because this branch uses packetized shell IPC and already classifies short sends in the shared packet helper. The worktree remains detached; no merge or push occurred.

### Retention and acceptance snapshot

The incoming retention helper checked for symlinks and then opened its lock with truncation, leaving a time-of-check/time-of-use replacement race. It also accepted `/mnt/c` when the expected mount was absent. Commit `7be2334` uses a nontruncating open with post-open inode, owner, and link checks and requires the expected mountpoint; `tests/retention-validation.sh` passes all 17 checks.

Commit `69d66cd` stages acceptance inputs and transitive dependencies from the source-derived manifest, checks hashes and executable modes, validates artifact-root/path resolution and symlink containment, then seals the snapshot immutable. The positive fixture and five negative controls (stale helper, missing dependency, altered hash, symlink escape, incorrect artifact root) PASS. The protected acceptance candidate and launcher were not used.

### Integrated build and test matrix

After the integration tree was built, one GCC/Clang rerun without the staged `LD_LIBRARY_PATH` produced five compositor test loader failures for missing `libliftoff.so.0`. Repeating with the staged library path resolved the environment issue. The final supported-project rerun passes GCC and Clang: compositor 8/8 each, protocol-probe 1/1, shell 5/5 each, Settings 3/3 each, supervisor 4/4 each. Supervisor ASan+UBSan+LSan 4/4 and TSan 4/4 also PASS. GCC `-fanalyzer` on `settings-model.c` and `wm-config.c`, and Clang `--analyze` on supervisor `main.c`, are clean.

The integrated ShellCheck warning scan and `bash -n` pass. Python AST validation passes for 10 `tests/*.py` files. A fresh `tclsh` validation was NOT RUN because `tclsh` was unavailable on this invocation; prior audit Tcl completeness evidence remains unchanged.

### Fuzz campaign

Four Clang libFuzzer targets ran with ASan/UBSan and `ASAN_OPTIONS=detect_leaks=1`, using the runner's default 10-second target budget. No crashes occurred. Outputs and corpora are under `/var/tmp/seyrix-fuzz-results.m2ANpY`.

| Target | Duration | Executions | Corpus: start → end |
| --- | ---: | ---: | ---: |
| Shell IPC parser | 12 s | 16,466,734 | 1 → 4 |
| Settings snapshot parser | 11 s | 5,693,743 | 1 → 124 |
| WM config parser | 11 s | 1,602,167 | 1 → 86 |
| Supervisor path parser | 11 s | 3,766,267 | 1 → 49 |

Coverage percentages were not recorded. These bounded runs provide no exhaustive assurance.

## Unresolved and suspected issues

- **Contract question, not counted as a defect:** whether transient children already assigned to a parent should follow a later parent workspace move is unspecified by current documentation and tests. Pass 2 fixed late `set_parent` assignment only.
- Settings recovery polling on the newer remote branch requires runtime verification.
- The production protocol-probe pool-creation and window-state attach allocation failures now have deterministic regressions. The enclosing `handle_new_toplevel()` cleanup, scene creation, partial compositor initialization, and other syscall failures remain untested under injected failure.
- The intentionally empty root password remains a development workflow. Release builds now require an explicit private policy; no operator policy or actual release ISO exists.
- Settings control-client head-of-line blocking is confirmed as described above. The correction is committed locally as `0827db5` in the detached integration tree and passes offline tests; it has not been ported to the audit or protected Settings branch. Guest runtime remains NOT RUN.

## Verification results

### PASS

- `bash -n build/*.sh tests/*.sh`; AST parse of the repository's two Python tests; Tcl completeness check for `.exp` and `.tcl` files.
- `tests/headless-wait-safety-regression.sh` and `tests/qemu-lock-regression.sh`.
- Audit-branch GCC and Clang compositor suites: 7/7 PASS each; integrated GCC and Clang reruns: 8/8 PASS each, including deterministic window-state allocation failure.
- Audit-branch ASan+UBSan+LSan and TSan suites: 6/6 PASS each; these were unit suites, not a running compositor.
- Temporary `c3b1eeb` Settings supervisor source export: full build and 3/3 Meson tests PASS.
- Final integrated GCC/Clang matrix: compositor 8/8 each, protocol-probe 1/1 each, shell 5/5 each, Settings 3/3 each, supervisor 4/4 each.
- Integrated supervisor ASan+UBSan+LSan 4/4 and TSan 4/4 PASS. Integrated compositor GCC ASan+UBSan: six non-EGL tests PASS with `detect_leaks=1`; new allocation test PASS with `detect_leaks=1`; full 8/8 PASS with leak detection disabled; TSan 8/8 PASS.
- Full integrated compositor LSan-enabled 7-test run FAIL: LeakSanitizer reports 1,254 bytes from libdbus during the EGL lifecycle setup, with the stack entirely in libdbus/Mesa dependency initialization. This dependency leak remains an observed failure; it is not counted as a Seyrix source leak.
- One initial integrated GCC/Clang rerun without staged `LD_LIBRARY_PATH` failed five compositor tests at loader startup because `libliftoff.so.0` was unavailable; rerunning with the staged library path passed the full matrix.
- Focused transient-parent regression observed FAIL before the workspace listener fix, PASS afterward.
- Scene-reference cleanup and shell-send policy regressions PASS.
- Popup-cleanup regression reproduced SIGSEGV before the fix; post-fix native GCC, Clang, ASan+UBSan+LSan, and TSan suites pass 6/6.
- `git diff --check` after the targeted changes.
- QEMU 11.1.3 version command PASS; no guest runtime started.
- Snapshot helper/lock hash fixture from the first pass: matching fixture PASS, altered-helper negative control rejected; protected acceptance snapshot was not used.
- `tests/qemu-run-id-regression.sh`: PASS for missing and ambiguous markers; probe stub was not called.
- `tests/build-profile-policy-regression.sh`: PASS for the documented development profile, valid release staging, invalid policy rejection, and all four audit-branch ISO builders refusing release before build-root creation.
- ShellCheck 0.11.0 `-S warning -x build/*.sh tests/*.sh`: PASS with no warning output after fixing all eight reported sites.
- `bash -n build/*.sh tests/*.sh`: PASS after the Pass 3 shell changes.
- Python AST parse of 10 `tests/*.py` files: PASS.

### FAIL (baseline, corrected)

- Baseline QEMU lock symlink reproduction demonstrated target truncation. This is a confirmed P1 security defect and is fixed in the audit worktree.

### FAIL (tool output; reviewed)

- Before Pass 3, ShellCheck 0.11.0 exited 1 with eight warning sites (SC2054 ×4, SC2155 ×1, SC2034 ×3). They are now corrected and the full warning-level scan passes. The SC2155 site also concealed the confirmed missing-run-identity defect described above.

### Non-actionable exploratory observation

- Direct strict C17 compile of the window-management test without `-D_POSIX_C_SOURCE=200809L` failed because `mkdtemp` was undeclared. The Meson target already supplies this flag; the failure does not indicate a supported project build/test failure. The ASan+UBSan unit run used the flag explicitly.

### BLOCKED / NOT RUN

- Archiso ISO generation: NOT RUN; `mkarchiso` was not staged and the protected acceptance scope forbids consuming candidate authorization.
- Headless/graphical compositor integration and QEMU suites: NOT RUN. QEMU was staged and versioned, but no guest campaign was launched.
- Phase 2D.3B.5 protected launcher and acceptance campaign: NOT RUN by explicit restriction.
- Four bounded parser/path fuzz campaigns PASSed with no crashes using Clang libFuzzer + ASan/UBSan and leak detection; see execution counts above. Broader/longer fuzzing and actual compositor allocator/syscall fault injection remain incomplete/NOT RUN.
- Physical hardware and multi-monitor validation: NOT RUN.
- The audit branch lacks `tests/qemu-graphics-preflight.sh` and `build/retention.sh`; the detached integration tree's source-derived stage/verifier fixture and all five negative controls PASS. The protected acceptance snapshot/launcher remain NOT RUN, and retained November 16 mismatch evidence was not changed.
- Full audit coverage remains INCOMPLETE. The release-policy fixture passes, but no actual ISO was built and release remains unavailable without an operator policy.
- Fresh integrated Tcl syntax validation is NOT RUN because `tclsh` was unavailable in that invocation; prior audit Tcl completeness evidence remains recorded. Settings integration tests and post-fix latency passed offline; guest image/recovery runtime remains NOT RUN.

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
- `build/build-profile.sh`
- `build/build-iso.sh`, `build/build-phase2a-iso.sh`, `build/build-phase2b-iso.sh`, `build/build-phase2c-iso.sh`
- `tests/build-profile-policy-regression.sh`, `tests/qemu-run-id-regression.sh`
- ShellCheck fixes in `tests/qemu-graphics.sh`, `tests/qemu-guest-helper.sh`, `tests/qemu-lock-regression.sh`, and `tests/qemu-uefi.sh`
- Disposable integration tree only: supervisor pending-client handling, retention validation, snapshot staging/verifier, fuzz targets, and integrated fault regression in commits `0827db5` through `5fd06c1`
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
- `53c46d1` — fail closed when the QEMU guest run identity is missing or ambiguous; fix ShellCheck warnings.
- `95ce139` — gate release image generation on an explicit authentication policy.
- `2757e36` — inject failure in the production window-state allocation path.
- `7041c91` — inject failure in the production shared-memory pool path.

Disposable integration worktree commits (not merged into the audit or protected Settings branch):

- `0827db5` — service supervisor control clients without per-peer blocking.
- `98d5d19` — apply the QEMU guest run-identity fix.
- `e588b49` — add build profile helper.
- `d8f6b2a` — gate all six builder entry points.
- `7be2334` — harden retention lock and mount validation.
- `bcafe93` — resolve integrated ShellCheck warnings.
- `69d66cd` — stage and verify sealed acceptance snapshot inputs.
- `85d4eee` — preserve executable modes in staged inputs.
- `eba8991` — repair scene test dependencies.
- `522502d` — remove obsolete duplicate shell-send regression.
- `98e7032` — correct integrated enum warning.
- `77d9026` — add supervisor path validation, regression, and fuzz harnesses.
- `c13e033` — add the window-state allocation regression to the integration compositor suite.
- `7757500` — stub the added shell notification callback needed by that test.
- `5fd06c1` — add the injected protocol-probe failure test to the integrated tree.

The audit branch has not been merged or pushed. No release or ISO promotion occurred.

## Remaining technical debt and next steps

1. Continue independent review of integration head `5fd06c1`; keep the worktree detached and the protected Settings branch untouched.
2. Add deterministic compositor allocation/system-call fault injection for shared-memory pool creation, window state attachment, scene creation, partial initialization, fork/exec, descriptors, short reads/writes, EINTR, and disconnection.
3. Expand sanitizer and fuzz durations/coverage beyond the completed supervisor sanitizer suite and four short parser/path campaigns.
4. Keep source-derived snapshot fixture evidence in the disposable tree; do not invoke the protected launcher or use the candidate for test fixtures.
5. Validate Settings recovery only in a separately allowed non-protected runtime fixture; QEMU/ISO and Phase 2D.3B.5 protected authorization remain unavailable.
6. No release ISO may be produced until a valid private policy is provided.
