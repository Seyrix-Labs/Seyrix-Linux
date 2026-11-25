# Comprehensive Audit Ledger

**Status:** INCOMPLETE — Pass 3 integrated the newer Settings source in a detached disposable tree, fixed supervisor IPC head-of-line blocking, hardened retention and snapshot staging, resolved the ShellCheck findings, and added fail-closed release image policy. Offline builds, unit suites, two production allocation-failure paths, and four sanitizer-enabled fuzz targets pass. Full compositor lifecycle/syscall fault injection, QEMU/ISO runtime verification, and protected acceptance remain NOT RUN.

## Baseline and isolation

- Baseline revision: `9e81c43cbe440d1149de5d5cef8d2f6661dc81b8` on `phase2d1-hybrid-window-management`.
- Baseline worktree: clean.
- Audit branch: `audit/comprehensive-stabilization`.
- Audit worktree: `/var/tmp/seyrix-linux-audit-20261124`.
- Historical worktree entries pointed to missing paths and were left untouched.
- The Phase 2D.3B.5 acceptance launcher was not invoked. Its candidate ISO and historical evidence were not read for execution, changed, or promoted. Phase 2D.3B.5 remains INCOMPLETE.

## Environment and baseline

Host: Linux x86_64, user `quake` (UID 1000), 2026-11-24. At the start of Pass 2, host packages still lacked Meson, wlroots 0.20, ShellCheck, Expect, Tcl, and QEMU. A reproducible user-local toolchain was staged under `/var/tmp/seyrix-linux-audit-20261124-deps/root`; Meson was installed in `/var/tmp/seyrix-linux-audit-20261124-env`. Arch package signatures were verified before extraction. No host packages, Builder VM, ISO, or acceptance evidence were modified. Versions: GCC 16.2.1, Clang 23.1.5, Ninja 1.13.2, Meson 1.12.1, wlroots 0.20.2, wlr-protocols 1.0, libliftoff 0.5.0, Wayland server 1.26.0, Wayland protocols 1.50, xkbcommon 1.13.2, ShellCheck 0.11.0, Tcl 8.6.16, Expect 5.45.4, QEMU 11.1.3. The host user remains non-root; `mkarchiso` was not staged because ISO generation is outside this pass.

| Check | Baseline result | Final targeted result |
| --- | --- | --- |
| Bash syntax (`bash -n build/*.sh tests/*.sh`) | PASS | PASS |
| Python syntax (AST parse of two test files; no bytecode writes) | PASS | PASS |
| Strict C17 standalone compile without feature macro | Exploratory FAIL for undeclared `mkdtemp`; this invocation omits the established Meson target's feature macro and is not a project test failure | NOT APPLICABLE; no standalone portability change retained |
| Window-management C unit | PASS with `-D_POSIX_C_SOURCE=200809L`, ASan+UBSan, leak detection | PASS with `-D_POSIX_C_SOURCE=200809L` and ASan+UBSan |
| GCC `-fanalyzer` (`layout-engine.c`, `wm-config.c`) | NOT RUN | PASS, exit 0, no diagnostics in Pass 1; Pass 2 whole compositor build completed with `-Werror` disabled and reported one reviewed false positive in workspace migration |
| Protocol-probe build and pool failure regression | NOT RUN | GCC/Clang build and test PASS; injected `wl_shm_create_pool()` failure checks descriptor and mapping cleanup; ASan+UBSan+LSan PASS |
| Headless wait injection regression | NOT RUN | PASS |
| QEMU lock regression | NOT RUN | PASS; rejects `3601` and huge timeout values at shell/Python entry points, accepts normalized `0008`, and validates lock owner |
| Snapshot consistency fixture | NOT RUN | PASS for matching helper/lock source; altered-helper negative control rejected |
| GCC Meson build and compositor tests | BLOCKED / NOT RUN | PASS; all compositor sources built, 6/6 unit tests passed |
| Clang Meson build and compositor tests | BLOCKED / NOT RUN | PASS; all compositor sources built, 6/6 unit tests passed |
| ASan+UBSan+LSan compositor unit suite | NOT RUN | PASS; 6/6 unit tests with leak detection; no compositor runtime |
| TSan compositor unit suite | NOT RUN | PASS; 6/6 unit tests; no multithreaded compositor runtime |
| Settings supervisor cross-branch Meson build/tests | NOT RUN | PASS; source exported from `origin/codex/phase2d3b5-system-settings` (`c3b1eeb`), 3/3 tests |
| ISO build | BLOCKED / NOT RUN (`mkarchiso` absent; host is non-root) | NOT RUN; ISO generation was not authorized in the protected acceptance scope |
| QEMU / Expect acceptance | NOT RUN (tools absent) | NOT RUN; QEMU version check only, protected launcher/runtime campaign not invoked |
| ShellCheck | NOT RUN (tool absent) | PASS; ShellCheck 0.11.0 warning-level scan is clean after correcting all eight sites (SC2054 ×4, SC2155 ×1, SC2034 ×3) |
| QEMU guest run identity | NOT RUN | PASS; missing and ambiguous marker fixtures both fail before probe launch |
| Build profile policy | NOT RUN | PASS; development fixture preserved; valid release fixture applied hashed root credentials; absent/invalid policy rejected by all four audit-branch builders before build-root creation |
| Integrated Settings source | NOT RUN | PASS; detached integration tree at `5fd06c1d65394a5954d2630b6c248df45204d112`; GCC and Clang: compositor 8/8, protocol-probe 1/1, shell 5/5, Settings 3/3, supervisor 4/4 |
| Integrated sanitizers | NOT RUN | PASS; supervisor ASan+UBSan+LSan 4/4 and TSan 4/4; broader app sanitizer matrix remains incomplete |
| Integrated compositor sanitizers | NOT RUN | GCC ASan+UBSan: 6 non-EGL tests PASS with leak detection; full 8/8 PASS with leak detection disabled. New window-state allocation test PASS with leak detection enabled. GCC TSan: 8/8 PASS. Full EGL LSan-enabled run FAILs on a 1,254-byte libdbus/Mesa initialization leak; stack is entirely dependency code. |
| Settings stalled-peer availability | NOT RUN | PASS after correction; baseline: 3 peers caused 2.903 s PING, 8 peers hit 1.015 s client timeout; integrated correction: 0.001 s queued PING in each of 3 measurements; malformed/delayed valid/STOP-during-probe/session-auth cases PASS |
| Acceptance snapshot staging | NOT RUN | PASS on disposable fixture; stale helper, missing dependency, altered hash, symlink escape, and wrong artifact root negatives rejected |
| Retention lock and artifact path | NOT RUN | PASS; nontruncating open, inode/owner/link checks, and rejection of non-mounted `/mnt/c` path covered by retention regression (17 checks) |
| Fuzz targets | NOT RUN | PASS; Clang libFuzzer + ASan/UBSan, leak detection enabled; 4 targets, counts/corpora recorded below; no crashes |
| Python test syntax | NOT RUN | PASS; AST parsing completed for 10 `tests/*.py` files |
| Tcl completeness | NOT RUN (tool absent) | PASS; `.exp` and `.tcl` files were syntactically complete |
| Fuzzing and compositor fault injection | NOT RUN | Four bounded parser/path fuzz targets PASS with no crash; production shared-memory-pool and window-state allocation failures are injected and PASS; full lifecycle/syscall fault injection remains incomplete |

An exploratory direct compile without `-D_POSIX_C_SOURCE=200809L` reported `mkdtemp` undeclared. This is non-actionable: it omitted a flag already supplied by the established Meson target in `desktop/compositor/meson.build`. No source change was retained for this observation.

## Findings and disposition

### Fixed on the audit branch

| ID | Severity | Subsystem | Root cause and evidence | Correction / verification |
| --- | --- | --- | --- | --- |
| AUD-SEC-001 | P1 | Headless integration harness | Baseline `wait_for()` passed shell text to `eval`; the text embedded `log`, derived from `SEYRIX_HEADLESS_ROOT`, inside quotes. A crafted quote/command path executed a proof command when the harness ran as root. | Replaced string evaluation with named predicate functions in `tests/headless-integration.sh`; added `tests/headless-wait-safety-regression.sh`. Regression PASS; worker reproduced the baseline execution. |
| AUD-SEC-002 | P1 | QEMU lock / artifact integrity | Baseline `tests/qemu-lock.sh` opened a predictable shared `/tmp` lock with `>`; shell redirection followed symlinks and truncated their target before locking. Reproduced from the baseline Git blob: a temporary target changed from `preserve-me` to empty. | Added `tests/qemu-lock-open.py` using `O_NOFOLLOW`, regular-file/single-link and effective-UID owner checks, trusted ancestor validation, safe directory creation, `flock` timeout, and controlled descriptor inheritance. Owner records use a temporary file and atomic replacement. `tests/qemu-lock-regression.sh` PASS; snapshot checks now compare helper and lock script SHA-256 to reviewed source. Disposable matching snapshot PASS; altered-helper negative control rejected. |
| AUD-INFRA-001 | P2 | QEMU lock timeout handling | Bash arithmetic overflow allowed extremely long digit strings in `SEYRIX_QEMU_LOCK_TIMEOUT_SEC` to wrap below zero and pass the nominal 0–3600 check, permitting an effectively unbounded wait. | Shell parsing now strips leading zeroes and bounds digit count before arithmetic; Python validates its timeout input and range independently. Regression rejects `3601` and a huge value at both entry points, accepts `0008`, and checks owner validation. Targeted lock regression PASS. |
| AUD-COR-001 | P2 | Wayland protocol probe | `wl_shm_create_pool()` result was not checked before passing it to `wl_shm_pool_create_buffer()`; allocation/proxy failure could lead to a null dereference and leave the mapped region/fd open. | Added null check and releases mapping/fd in `desktop/protocol-probe/src/probe.c`. Deterministic injection now exercises the production `attach_buffer()` failure path and verifies fd/mmap cleanup; GCC/Clang and ASan+UBSan+LSan tests PASS. Commit `7041c91`. |
| AUD-COR-002 | P2 | Compositor transient workspace assignment | `handle_new_toplevel` assigns a new child to the active workspace before the client sends the separate `xdg_toplevel.set_parent` request. The compositor had no `set_parent` listener, so a child created before parenting remained detached from its parent's workspace. A new regression constructs the request order and failed before the fix. | Added a `set_parent` listener and workspace rehome logic in `desktop/compositor/src/workspace.c`; the test now passes. Red/green test evidence recorded. Commits `278221d` (test), `e3c0f6a` (fix). Parent movement after an already-established relationship remains an open contract question, not a counted defect. |
| AUD-COR-003 | P2 | Compositor scene/resource lifetime | If `seyrix_window_state_attach()` allocation failed, `handle_new_toplevel` destroyed the scene and freed its window while `xdg_toplevel->base->data` still referenced the freed surface tree and `scene_tree->node.data` still referenced the freed window. | Added `seyrix_window_clear_scene_refs()` and use it before scene destruction on this path and normal teardown. Focused ownership regression plus a deterministic failure of the production attach allocation now pass; the enclosing `handle_new_toplevel()` cleanup is not yet driven under injected failure. Commits `058433b` and `2757e36`. |
| AUD-COR-004 | P2 | Panel status/workspace-selection send handling | Both compositor `send_workspace()` and desktop-shell `send_workspace_selection()` checked `errno` after any non-full send, including a positive short send, so stale `EAGAIN` could incorrectly classify an incomplete send as retryable success. Clang static analysis reported the unchecked `errno` read. | Both endpoints now use `desktop/common/socket-send.h`; would-block classification requires a negative send result. The shared policy test covers short-send plus stale error values. Clang analysis of both client paths is clean. Commits `b351daf` (test), `3b399de` (compositor fix), `7056ec3` (shared policy and desktop-shell fix). |
| AUD-COR-005 | P2 | Compositor partial-initialization cleanup | `seyrix_server_finish()` unconditionally called `seyrix_popup_finish()`, but `server->popups` is initialized only by `seyrix_popup_init()`. A new cleanup regression reproduced a SIGSEGV when finish ran on a zero-initialized server after partial/failed initialization. | `seyrix_popup_finish()` now guards a null server and uninitialized list pointers. The regression is `tests/compositor-popup-cleanup-test.c`; it reproduced the crash before the fix. Commits `45c3b8a` (regression), `590efd8` (fix). Native GCC, Clang, ASan+UBSan+LSan, and TSan compositor suites each passed 6/6 after the fix; runtime integration remains NOT RUN. |
| AUD-INFRA-002 | P2 | QEMU guest acceptance identity | `resize_start()` declared `app_id` with `local app_id="...$(test_run_id)..."`. Bash `local` returned success even when `test_run_id` failed in the command substitution, so an absent or ambiguous marker could be masked and the probe launched without the run-scoped identity. | Split declaration from assignment and explicitly return on identity lookup failure. Added `tests/qemu-run-id-regression.sh`; missing and ambiguous marker fixtures both PASS and verify the `nohup` probe stub was never invoked. Commit `53c46d1`. |
| AUD-SEC-003 | P1 | ISO build authentication profile | Existing builders copied the same development Archiso root configuration, including an empty root password, with no profile gate. A release invocation could therefore create an image with passwordless local root access. | Added `build/build-profile.sh` and called it from all four ISO builders in this branch. Development mode verifies and preserves the documented root-console behavior. Release mode requires a private caller-owned policy with a crypt-format root hash and explicit `development_credentials=none` / `authentication_bypasses=none`, applies the hash to the staged shadow file, and replaces the development MOTD. `tests/build-profile-policy-regression.sh` PASSes positive development/release fixtures and rejects absent, malformed, duplicate, symlinked, or non-private policies and all four builders before build-root creation. Commit `95ce139`. |

### Fixed only in the disposable integration tree

| ID | Severity | Subsystem | Root cause and evidence | Correction / verification |
| --- | --- | --- | --- | --- |
| AUD-AVAIL-001 | P2 | Settings supervisor control IPC | `accept_control_requests()` synchronously waited up to 1 second per accepted peer before servicing the next. Three stalled same-session peers delayed queued `PING` 2.903 seconds; eight exceeded the client's 1-second deadline (observed failure at 1.015 seconds). | `0827db5` uses a bounded 32-slot pending-client queue, per-client 1-second deadline, and nonblocking servicing in the event loop. Three repetitions with eight stalled peers each returned a legitimate queued PING in 0.001 seconds. Malformed, delayed valid, disconnect, cross-session, and STOP-during-probe tests pass. Offline integration tree only; not ported to the audit branch. |
| AUD-SEC-004 | P2 | Retention lock and artifact root | Incoming Settings retention helper checked symlink/hardlink state and then opened the predictable lock path with truncation, leaving a replacement race; path validation could also accept `/mnt/c` without the expected mount. | `7be2334` uses a nontruncating lock open with post-open inode/owner/link validation and requires the expected mountpoint. `tests/retention-validation.sh`: 17 checks PASS. Disposable integration tree only. |
| AUD-INFRA-003 | P2 | Acceptance snapshot staging | The diagnostic snapshot could diverge from the helpers/dependencies that had been tested offline; the prior checker did not enforce complete source-derived staging, all hashes/modes, path roots, and immutability together. | `69d66cd` stages from source-derived required inputs/manifest, validates hashes, executable modes, path/root resolution and symlink containment, then seals the snapshot. Positive fixture and stale helper, missing dependency, altered hash, symlink escape, and incorrect artifact-root negatives PASS. Disposable fixture only; protected acceptance launcher not invoked. |

### Current security posture

The root entry in `config/archiso/airootfs/etc/shadow` remains intentionally passwordless for development images. On the audit branch, all four existing ISO builders now identify their profile, verify the development configuration, and reject release builds unless a private explicit release policy is supplied and applied to the staged root configuration. No release policy file is checked in, so release image generation remains fail-closed until an operator provides one. Policy fixture tests do not constitute ISO-build verification.

### Cross-branch Settings finding and status

The Settings supervisor is not in the selected audit baseline. The retained PID 8248 attempt did not identify which strict recovery predicate failed. The newer `origin/codex/phase2d3b5-system-settings` head (`c3b1eeb`) changes the guest helper to poll up to 150 seconds for the exact launched PID's startup marker and then mapped/IPC evidence; the source appears to address a one-shot timing race. The helper SHA-256 reviewed in Pass 2 is `6acbf7be712dafa05239f187bc3dd60a36eba8c3c22fc68ea8b39e9af4e18995`. The original branch's supervisor/policy/control/Wayland suite passed 3/3 in a temporary export, but this does not runtime-verify the guest helper against the image. Pass 3 confirmed and fixed serial stalled-peer blocking in the disposable integration tree as detailed below. The nonblocking fix's bounded offline regressions and sanitizer builds pass; recovery behavior against a guest image remains NOT RUN. Phase 2D.3B.5 remains INCOMPLETE.

### Pass 3 disposable integration result

- Protected Settings branch was not modified. Integration worktree: `/var/tmp/seyrix-linux-settings-integration`, detached at `5fd06c1d65394a5954d2630b6c248df45204d112`. Source base: `c3b1eeb886cb0caf79da6b51015b3fe986590943`; common base with the audit branch: `d1873c68a29b24e285e58568551b030985ef8b98`.
- Applicable audit patches were cherry-picked or adapted. Obsolete shell-send implementation/test changes were skipped or removed because the newer branch already uses packetized IPC and classifies short sends in its shared IPC helper. The integration keeps both the Settings shell IPC implementation and applicable compositor ownership/popup/workspace fixes. All integration edits remain isolated from the protected Settings branch and are not included in the audit branch source.
- Settings supervisor fix (`0827db5`) replaces per-client blocking polls with a bounded 32-slot pending-client queue and a 1-second per-client deadline. Three repeated measurements served a queued legitimate `PING` behind eight stalled peers in 0.001 seconds. Regression coverage also passes malformed messages, delayed valid request, `STOP` during Wayland probing, disconnection, and cross-session peer rejection. The pre-fix measurements were 2.903 seconds with three stalled peers and caller timeout at 1.015 seconds with eight.
- The incoming retention lock used a truncating shell open after a symlink check, leaving a TOCTOU race; its artifact path handling also accepted `/mnt/c` when it was not mounted. Integration fix `7be2334` uses nontruncating open with post-open inode, owner, and link validation and requires the expected mountpoint. Retention regression: 17 checks PASS.
- Snapshot staging is generated from the actual source tree and its complete helper/dependency manifest, with hashes, executable modes, artifact root and resolved path checks; the prepared snapshot is immutable. Positive fixture and five negative controls (stale helper, missing dependency, altered hash, symlink escape, incorrect artifact root) PASS.
- Integrated GCC and Clang builds/tests: compositor 8/8 each, protocol-probe 1/1, desktop shell 5/5 each, Settings 3/3 each, supervisor 4/4 each. Supervisor ASan+UBSan+LSan and TSan suites each pass 4/4. GCC `-fanalyzer` on `settings-model.c` and `wm-config.c`, and Clang `--analyze` on supervisor `main.c`, produced no diagnostics.
- Integration ShellCheck (`-S warning -x build/*.sh tests/*.sh`) and `bash -n` are clean. Build-profile, QEMU run-ID, QEMU lock, retention, snapshot, and headless wait regressions PASS.
- These offline results do not include ISO generation or QEMU. The worktree is detached and no merge or push occurred.

### Fuzz campaign

Clang libFuzzer with ASan/UBSan and `ASAN_OPTIONS=detect_leaks=1` ran the four parser/path targets from corpus seed count 1 each with the runner's 10-second target budget. No crashes occurred. Output/corpus directory: `/var/tmp/seyrix-fuzz-results.m2ANpY`.

| Target | Duration | Executions | Corpus: start → end |
| --- | ---: | ---: | ---: |
| Shell IPC parser | 12 s | 16,466,734 | 1 → 4 |
| Settings snapshot parser | 11 s | 5,693,743 | 1 → 124 |
| WM config parser | 11 s | 1,602,167 | 1 → 86 |
| Supervisor path parser | 11 s | 3,766,267 | 1 → 49 |

Coverage percentages were not captured. No reproducible crashing input was produced; these bounded runs are not exhaustive fuzz assurance.

## Coverage matrix

| Subsystem | Review status | Verification status | Notes |
| --- | --- | --- | --- |
| Compositor startup/shutdown, windows, input, outputs, workspaces, layout/config | Reviewed; four additional lifecycle/workspace/send findings fixed | Partially verified | Audit branch GCC/Clang 7/7; integration GCC/Clang 8/8; production `seyrix_window_state_attach()` allocation failure injected and PASSes; ASan+UBSan 8/8 with LSan disabled; TSan 8/8. Full EGL LSan detects 1,254-byte libdbus/Mesa dependency leak. Full toplevel lifecycle and other allocation/syscall injection NOT RUN. |
| Desktop shell and protocol probe | Reviewed; shared-memory pool failure injected | Partially verified | GCC/Clang probe builds and 1/1 injected failure regression PASS; ASan+UBSan+LSan PASS; panel send policy regression PASS; graphical runtime NOT RUN. |
| Settings supervisor | Cross-branch integration of `c3b1eeb` in detached disposable tree | Offline verified | GCC/Clang 4/4; ASan+UBSan+LSan 4/4; TSan 4/4; stalled peer PING repeated 0.001 s; runtime recovery against guest image NOT RUN. |
| Build and packaging | Reviewed; audit and integrated builder surfaces gated | Partially verified | GCC/Clang project builds PASS; release-policy fixtures PASS; `mkarchiso` and ISO generation NOT RUN. |
| QEMU/Expect and snapshot infrastructure | Reviewed and tested with disposable snapshot fixture | Offline verified | Lock, wait, run-ID, retention (17), and source-derived snapshot regressions PASS; ShellCheck/Bash and Python AST PASS; prior Tcl completeness PASS, fresh Tclsh NOT RUN. No QEMU guest campaign. |
| Security trust boundaries | Reviewed; release image profile gate added | Partially verified | Development passwordless console remains; all six integrated builders require a private explicit authentication policy for release. No ISO was built. |
| Historical acceptance evidence | Preserved / limited review | NOT RUN | Protected candidate/evidence unchanged; no launcher or runtime campaign invoked. |

## Remaining questions and limitations

- Contract gap, not counted as a defect: whether already-parented transient children should follow a later parent workspace move is unspecified in current docs/tests. The new regression covers late `set_parent` assignment only.
- Full compositor runtime, graphical/headless integration, QEMU acceptance, actual allocation fault injection, ISO generation, and release-candidate verification remain NOT RUN. Four bounded parser/path fuzz targets ran without crashes; broader fuzz duration/coverage remains incomplete.
- Pass 3 resolved the eight ShellCheck sites and the QEMU run-identity error path; verification covers shell syntax, targeted regressions, and lint, not a guest acceptance run.
- GCC analyzer's workspace null-dereference warning was reviewed as a false positive under the internal invariant that focused window and active workspace belong to the same server. Clang reported unrelated dead-store warnings in `decoration.c` and `geometry.h`; no correctness defect was established.
- The Settings recovery helper still has no guest-image/QEMU verification.
- The audit branch itself still lacks the newer preflight and retention support files. Their source-derived snapshot staging and negative regression suite PASS in the disposable integration tree; the protected acceptance snapshot and launcher remain NOT RUN.
- The build guide now lists the Arch `python` package because `qemu-lock.sh` requires `python3`.

## Changed files and Git status

Production and test files changed across the audit campaign include the previously listed compositor and QEMU hardening files, plus `build/build-profile.sh`, the four existing ISO builders, `tests/build-profile-policy-regression.sh`, `tests/qemu-run-id-regression.sh`, and ShellCheck corrections in `tests/qemu-graphics.sh`, `tests/qemu-guest-helper.sh`, `tests/qemu-lock-regression.sh`, and `tests/qemu-uefi.sh`. Documentation also includes `docs/build-guide.md`, this ledger, and `audit/report.md`.

Atomic audit commits:

- `711fd21` — protocol-probe pool allocation failure handling.
- `0f7266e` — headless readiness injection fix and regression.
- `caa442e` — QEMU lock path, timeout, owner, and snapshot hardening.
- `1ba124d` — audit documentation and Python dependency note.
- `7075b57` — record the final isolated commit history.
- `278221d` — add a failing regression for late transient-parent assignment.
- `e3c0f6a` — move late-parented transient windows to the parent's workspace.
- `058433b` — clear owned scene references on window-state allocation failure.
- `b351daf` — add shell-send short-write policy coverage.
- `3b399de` — avoid stale-errno retry classification after positive short send.
- `7056ec3` — share the send policy and fix the desktop-shell workspace sender too.
- `45c3b8a` — add a regression for partial-initialization popup cleanup.
- `590efd8` — guard popup cleanup when server/list initialization is incomplete.
- `53c46d1` — fail closed when QEMU guest run identity is missing or ambiguous; resolve ShellCheck sites.
- `95ce139` — require an explicit authentication policy before release image generation.
- `2757e36` — inject failure in the production window-state allocation path.
- `7041c91` — inject failure in the production shared-memory pool path.

Disposable integration worktree commits (based on Settings `c3b1eeb`; not merged or pushed):

- `0827db5` — service Settings supervisor control clients without per-peer blocking.
- `98d5d19` — apply the QEMU guest run-identity failure correction.
- `e588b49` — add the release profile helper.
- `d8f6b2a` — gate all six ISO builder entry points on release authentication policy.
- `7be2334` — harden retention lock opening and mounted artifact path validation.
- `bcafe93` — resolve integrated ShellCheck warnings.
- `69d66cd` — stage and seal source-derived acceptance snapshot inputs.
- `85d4eee` — preserve executable modes for staged scripts.
- `eba8991` — fix integrated scene-reference test dependencies.
- `522502d` — remove obsolete duplicate shell-send regression.
- `98e7032` — fix integrated enum warning.
- `77d9026` — add Settings supervisor path validation, path regression, and fuzz targets.
- `c13e033` — add deterministic window-state allocation failure coverage in the integration tree.
- `7757500` — stub the newer compositor shell callback required by that test.
- `5fd06c1` — carry the shared-memory pool failure regression into the integration tree.

The audit branch remains isolated and unmerged/unpushed. Full-build and runtime verification are still incomplete.

Codex Security Standard scan completed for baseline `9e81c43` with four findings (two high, two medium). The account advisory returned `not_granted`; the source review and report are retained locally.

## Resume checklist

1. Continue independent review of integration head `5fd06c1` and ensure the worktree remains detached from the protected Settings branch.
2. Extend deterministic compositor fault injection from the production window-state attach function to its full toplevel cleanup path, plus pool creation, scene failure, partial init, fork/exec, invalid fd, short read/write, EINTR, and disconnection.
3. Expand sanitizer coverage to the full app test matrix; the completed fuzz targets cover only the recorded parser/path surfaces and short time budgets.
4. Maintain source-derived snapshot checks in the disposable integration tree; do not invoke the protected launcher or alter the protected candidate.
5. Keep release generation blocked without a valid private policy; no ISO/QEMU runtime campaign or protected acceptance action has been authorized.
