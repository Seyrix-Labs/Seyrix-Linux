# Comprehensive Audit Ledger

**Status:** INCOMPLETE — Pass 5. Pass 4 compositor corrections and regressions were adapted into a separate runtime worktree based on `e2e9308`; at the latest source revision GCC/Clang compositor suites pass 12/12, with shell 5/5, Settings 3/3, supervisor 4/4, and protocol probe 1/1 also passing. ISO generation is blocked by denied `/proc` mount inside pacstrap's isolated chroot; no ISO or runtime evidence exists. Direct NVIDIA EGL/libdbus LSan remains FAIL (1,254 bytes), and shell TSan remains FAIL 3/5 with unresolved attribution. Release readiness is NOT READY; protected acceptance is NOT RUN.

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
| Integrated Settings source | NOT RUN | PASS; detached integration tree started at `5fd06c11d055dbdf3c2bb4cb1905cae729f57da3` and now ends at `e2e9308fbd378a736c876d784ebb6b641c3adab0`; GCC and Clang: compositor 8/8, protocol-probe 1/1, shell 5/5, Settings 3/3, supervisor 4/4 |
| Integrated sanitizers | NOT RUN | PASS with noted FAIL; supervisor ASan+UBSan+LSan 4/4 and TSan 4/4; app ASan+UBSan+LSan probe 1/1, shell 5/5, Settings 3/3; app TSan probe 1/1 and Settings 3/3 PASS, shell 3/5 FAIL in external library internals |
| Integrated compositor sanitizers | NOT RUN | Historical Pass 3 figures are retained above. Pass 4 audit compositor ASan+UBSan+LSan and TSan each PASS 9/9; direct EGL LSan exits 1 with 1,254 bytes allocated through NVIDIA EGL/libdbus. |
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
| AUD-COR-003 | P2 | Compositor scene/resource lifetime | If `seyrix_window_state_attach()` allocation failed, `handle_new_toplevel` destroyed the scene and freed its window while `xdg_toplevel->base->data` still referenced the freed surface tree and `scene_tree->node.data` still referenced the freed window. | Added `seyrix_window_clear_scene_refs()` and use it before scene destruction on this path and normal teardown. Focused ownership regression passed in Pass 3. Pass 4 additionally drives the production attach allocation failure through `handle_new_toplevel()`; see AUD-COR-006. Commits `058433b`, `2757e36`, and `b92ee22`. |
| AUD-COR-004 | P2 | Panel status/workspace-selection send handling | Both compositor `send_workspace()` and desktop-shell `send_workspace_selection()` checked `errno` after any non-full send, including a positive short send, so stale `EAGAIN` could incorrectly classify an incomplete send as retryable success. Clang static analysis reported the unchecked `errno` read. | Both endpoints now use `desktop/common/socket-send.h`; would-block classification requires a negative send result. The shared policy test covers short-send plus stale error values. Clang analysis of both client paths is clean. Commits `b351daf` (test), `3b399de` (compositor fix), `7056ec3` (shared policy and desktop-shell fix). |
| AUD-COR-005 | P2 | Compositor partial-initialization cleanup | `seyrix_server_finish()` unconditionally called `seyrix_popup_finish()`, but `server->popups` is initialized only by `seyrix_popup_init()`. A new cleanup regression reproduced a SIGSEGV when finish ran on a zero-initialized server after partial/failed initialization. | `seyrix_popup_finish()` now guards a null server and uninitialized list pointers. The regression is `tests/compositor-popup-cleanup-test.c`; it reproduced the crash before the fix. Commits `45c3b8a` (regression), `590efd8` (fix). Native GCC, Clang, ASan+UBSan+LSan, and TSan compositor suites each passed 6/6 after the fix; runtime integration remains NOT RUN. |
| AUD-COR-006 | P2 | Compositor xdg toplevel lifecycle | `handle_new_toplevel()` cleaned its scene/workspace objects and freed the window after `wlr_scene_xdg_surface_create()` returned null but omitted the client close request. | The handler now sends `xdg_toplevel.close`. The deterministic production-path test also injects window allocation, workspace attachment, scene-tree, xdg scene, and the actual second `calloc` inside `seyrix_window_state_attach()` failures, then verifies listener/workspace cleanup, scene references/destruction, fd baseline, close signal, and free-once ownership. GCC, Clang, ASan+UBSan+LSan, and TSan compositor suites each PASS 9/9. Commits `2d2b048` and `b92ee22`. |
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

- Protected Settings branch was not modified. Integration worktree: `/var/tmp/seyrix-linux-settings-integration`, detached at `5fd06c11d055dbdf3c2bb4cb1905cae729f57da3`. Source base: `c3b1eeb886cb0caf79da6b51015b3fe986590943`; common base with the audit branch: `d1873c68a29b24e285e58568551b030985ef8b98`.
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

## Pass 4 results

### Findings and fault injection

**AUD-COR-006 (P2): `handle_new_toplevel()` omitted `xdg_toplevel.close` when `wlr_scene_xdg_surface_create()` failed.** The failure path cleaned its scene/workspace objects and freed the window, but did not notify the client. The handler now sends close. `tests/compositor-toplevel-lifecycle-failure-test.c` drives actual handler branches for window allocation, workspace attachment, scene-tree creation, xdg scene creation, and state attach failure. The state-attach branch links production `window-state.c` and fails its second `calloc`, after the window allocation. It checks close count, workspace/listener cleanup, scene references/destruction, descriptor baseline, and exactly-once free behavior. The focused `compositor-window-state-allocation-test` remains as a lower-level regression.

`tests/compositor-partial-server-init-test.c` additionally injects `wl_display_create()` failure and backend-autocreate failure after display creation, then calls production `seyrix_server_finish()`. It checks that partial state is cleared, children remain empty, all nine cleanup hooks run, and descriptors return to baseline. This covers only the early display/backend failure points; failures at later server initialization stages and listener-registration ordinal coverage remain outstanding.

**Supervisor queue recovery:** the detached integration test fills 32 pending slots, confirms overflow is rejected, waits for expiry and descriptor count recovery, then confirms a legitimate PING succeeds. This establishes recovery after one full-queue event; sustained-flood resistance was not established.

### Pass 4 offline regression matrix

| Area | Command/configuration | Result and evidence |
| --- | --- | --- |
| Audit compositor | GCC and Clang Meson setup/build/test in `/var/tmp/seyrix-pass4-build-audit` | PASS; 9/9 per compiler (including lifecycle and partial-init injection). Exact toolchain: GCC 16.2.1, Clang 23.1.5, Meson 1.12.1, wlroots 0.20.2. |
| Audit compositor sanitizers | GCC Meson `-Db_sanitize=address,undefined`, `ASAN_OPTIONS=detect_leaks=1`; separate `-Db_sanitize=thread` | PASS; 9/9 for ASan+UBSan+LSan and 9/9 TSan; logs in `/var/tmp/seyrix-pass4-sanitizers-audit`. |
| Integration projects | GCC and Clang Meson setup/build/test for compositor, protocol-probe, shell, settings, session-supervisor | PASS; compositor 8/8, probe 1/1, shell 5/5, Settings 3/3, supervisor 4/4 per compiler. Logs in `/var/tmp/seyrix-pass4-build-integration`. |
| Supervisor sanitizers | GCC Meson `-Db_sanitize=address,undefined` and `-Db_sanitize=thread`; LSan enabled | PASS; 4/4 each; full queue recovery regression runs in both suites. Logs in `/var/tmp/seyrix-pass4-sanitizers-supervisor`. |
| Static analysis | GCC `-fanalyzer` on `wm-config.c`, `settings-model.c`; Clang `--analyze` on compositor window/workspace/window-state/main, supervisor main, Settings model | PASS exit 0. Two known dead-store warnings in `geometry.h` lines 123 and 128; no new defect. Logs in `/var/tmp/seyrix-pass4-static-analysis`. |
| Policy, harness, retention, snapshot | ShellCheck `-S warning -x`; `bash -n`; six offline regression scripts; Python AST for 10 files; Tcl completeness for four files | PASS; snapshot tamper negative rejects altered executable wrapper; retention 17 checks. Logs in `/var/tmp/seyrix-pass4-regressions` and `/var/tmp/seyrix-pass4-regressions-audit`. |
| EGL lifecycle leak | Direct ASan+UBSan lifecycle binary with `ASAN_OPTIONS=detect_leaks=1:halt_on_error=1:fast_unwind_on_malloc=0`, `LIBGL_ALWAYS_SOFTWARE=1`, `WLR_RENDERER_ALLOW_SOFTWARE=1` | FAIL at process exit with 1,254 bytes in three libdbus allocations; renderer teardown itself completes. Stack: `/var/tmp/seyrix-egl-leak-investigation-20261125/seyrix-egl-lifecycle-lsan.log`. |
| Runtime/ISO/acceptance | QEMU, ISO generation, protected acceptance | NOT RUN. No ISO or protected evidence was modified. |

### EGL attribution

The 1,254-byte leak is reproduced by the EGL lifecycle test, which performs five wlroots GLES2 renderer teardown cycles and explicitly calls `eglTerminate()` when `EGL_KHR_display_reference` is absent. LSan reports 184 bytes direct, 982 bytes indirect, and 88 bytes indirect. Allocation stacks are libdbus message/pending-call code, reached through unsymbolized proprietary EGL frames, `libEGL_nvidia.so.0`, and wlroots EGL creation. Runtime EGL vendor is NVIDIA; the driver-side owner function remains uncertain due to missing driver symbols. Versions: Mesa 1:26.3.1-3, D-Bus 1.16.4-1, nvidia-utils 620.73.04-1, libglvnd 1.7.0-3, wlroots 0.20.2, GCC 16.2.1. A forced-Mesa surfaceless init/terminate/thread-release control and standalone D-Bus connection/close/unref/shutdown control are clean. A Mesa GBM control failed EGL initialization with a separate 112-byte unknown-module leak and is excluded from attribution. No suppression or exception was introduced. The evidence points to dependency initialization, but the exact proprietary driver owner is not resolved.

### Fuzz results

Clang libFuzzer 23.1.5, ASan+UBSan, `ASAN_OPTIONS=detect_leaks=1`, coverage instrumentation; valid seed plus two malformed seeds per target; separate persistent corpus/output per target; `-max_total_time=600 -timeout=2 -rss_limit_mb=4096 -print_final_stats=1`.

| Target | Runtime | Executions | Corpus files | New units | Line / branch coverage |
| --- | ---: | ---: | ---: | ---: | --- |
| shell-ipc | 601 s | 841,755,508 | 3 → 26 | 38 | shell IPC header 80.60% / 92.86% |
| settings-snapshot | 601 s | 334,073,593 | 3 → 139 | 667 | settings IPC 52.11% / 85.00%; model 95.19% / 94.78% |
| wm-config | 601 s | 88,044,236 | 3 → 149 | 1,151 | wm-config 43.91% / 43.73% |
| supervisor-path | 601 s | 231,416,802 | 3 → 61 | 784 | path policy 86.67% / 85.71% |

No unique crash artifact was produced. Coverage/profile/log/corpus data is preserved in `/var/tmp/seyrix-pass4-fuzz-20261125`. These harnesses do not exercise file-backed WM config discovery/load/save, supervisor control scheduling, or broader process/system calls; line and branch percentages show substantial uncovered production regions.

### Integration inventory and strategy

Integration base: protected Settings `c3b1eeb886cb0caf79da6b51015b3fe986590943`; common base `d1873c68a29b24e285e58568551b030985ef8b98`; starting Pass 3 detached head `5fd06c11d055dbdf3c2bb4cb1905cae729f57da3`; current committed Pass 4 head `e2e9308fbd378a736c876d784ebb6b641c3adab0`. No protected branch modification, merge, or push.

- Applicable audit fixes replayed/adapted: `27aa12a` shared-memory pool failure; `8da6f75` headless wait; `93fc538` QEMU lock; `79ca7ed`/`bf1312b` transient parenting; `3e87d17` scene refs; `fac5258`/`7dacfb0` popup cleanup; `98d5d19` run identity; `e588b49`/`d8f6b2a` release policy.
- Superseded: audit `b351daf`/`3b399de`/`7056ec3` send policy implementation because the newer branch already uses packetized IPC and classifies short sends; duplicate regression removal `522502d`.
- Integration-only fixes: `0827db5` nonblocking supervisor queue; `7be2334` retention lock/mount validation; `69d66cd` immutable source-derived snapshot; `77d9026` path validation/fuzz targets; `bcafe93` ShellCheck cleanup; `e098c87` exact launch-wrapper verification; `e2e9308` queue saturation recovery.
- Integration test/build adaptation: `85d4eee`, `eba8991`, `98e7032`, `c13e033`, `7757500`, and `5fd06c1` preserve modes, test linkage, enum semantics, compositor callback setup, and shared-memory failure coverage.

The local ref `audit/preservation/settings-integration-5fd06c1` now points to `e2e9308fbd378a736c876d784ebb6b641c3adab0`, preserving the complete integration tree by name. Proposed strategy: create a separate future stabilization branch from reviewed integration head; keep `audit/comprehensive-stabilization` and protected `c3b1eeb` distinct.

### Runtime plan and readiness

The reproducible future disposable-image plan is in `audit/report.md` under “Runtime verification plan for a disposable development image.” It calls for BIOS/SeaBIOS and UEFI/OVMF boot, graphical/session startup, Settings navigation and crash recovery, window lifecycle/workspace moves, full supervisor slot recovery, resolution changes, graceful shutdown, and preservation of ISO hash, run ID, serial/QEMU stderr, journal, compositor/supervisor/Settings logs, and screenshots in a unique artifact root. Required packages and the test matrix are listed there.

**Offline stabilization:** partial/incomplete (offline project matrix and focused tests pass; broader fault matrix not finished). **Runtime readiness:** NOT ESTABLISHED (no ISO/QEMU boot or graphical guest run). **Release readiness:** NOT READY (no operator release policy or protected acceptance). Candidate ISO, launcher, historical evidence, and physical storage were untouched.

## Coverage matrix

| Subsystem | Review status | Verification status | Notes |
| --- | --- | --- | --- |
| Compositor startup/shutdown, windows, input, outputs, workspaces, layout/config | Reviewed; four additional lifecycle/workspace/send findings fixed | Partially verified | Audit branch GCC/Clang 9/9; integration GCC/Clang 8/8; actual toplevel failure cleanup and early server-init failure injection PASS; ASan+UBSan+LSan 9/9 and TSan 9/9. Later init ordinals and broad syscall injection remain NOT RUN. Direct EGL LSan detects 1,254-byte libdbus allocation reached through NVIDIA EGL; see Pass 4 attribution. |
| Desktop shell and protocol probe | Reviewed; shared-memory pool failure injected | Partially verified | GCC/Clang probe builds and 1/1 injected failure regression PASS; ASan+UBSan+LSan 1/1 and TSan 1/1 PASS; panel send policy regression PASS; separate shell app TSan tests 3/5 FAIL with reports in uninstrumented GLib/GObject/Fontconfig/Pango internals; graphical runtime NOT RUN. |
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
- `2d2b0487c67efada0ab00655e48bc4d7c5f8de88` — send xdg close on scene failure and test full toplevel cleanup across five failure points.
- `d004bdeeaf888286da7489b8be6996cf353b58cc` — test display creation and backend-autocreate partial-init failures.
- `b92ee2201e685627217fe6583594acc37cf6ddcc` — inject the production state allocation failure through `handle_new_toplevel()` and verify complete cleanup.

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

1. Continue independent review of integration head `e2e9308`; preservation ref `audit/preservation/settings-integration-5fd06c1` now points there and ensure the worktree remains detached from the protected Settings branch.
2. Extend compositor injection to later `seyrix_server_init()` failure ordinals, Settings listener lifecycle, fd exhaustion, EINTR/EAGAIN, short reads/writes, and fork/exec. Toplevel cleanup, two early partial-init points, and protocol-probe `mkstemp`/`ftruncate`/`mmap`/pool failures now have regressions.
3. Investigate the observed shell-app TSan 3/5 FAIL using the retained external-library stack reports; do not suppress it without evidence. Fuzzing met the 10-minute target for four parser/path surfaces, but file-backed and process/control paths remain uncovered.
4. Maintain source-derived snapshot checks in the disposable integration tree; do not invoke the protected launcher or alter the protected candidate.
5. Keep release generation blocked without a valid private policy. Pass 5 runtime work was explicitly authorized, but ISO generation is currently blocked by denied chroot mounts; resume in an isolated build environment that supports Archiso's pacstrap mount operations. Run only disposable, network-disabled QEMU tests and leave protected acceptance NOT RUN.

## Pass 5 runtime checkpoint — 2026-11-25

### Candidate and integration gate

- Runtime worktree: `/var/tmp/seyrix-pass5-runtime-worktree`, branch `audit/runtime-pass5`, based on preserved integration revision `e2e9308fbd378a736c876d784ebb6b641c3adab0`.
- Current HEAD `af5a35b3cd2e4393e77b197ed1255186cc05051c` is retained by `audit/runtime-pass5-candidate`.
- Local commits: `0b067087705775cc8bfb4ff895d9f6e06e78f045` adapts xdg close signaling and adds full toplevel lifecycle, partial server-init, and file-backed WM configuration regressions; `1befb754ed46b22031ed1a73c0ac589f2c398eb2` records isolated build tool provenance; `700bf9093870327fb5a145abc27be567de39e543` expands shared-memory fault injection across `mkstemp`, `ftruncate`, `mmap`, and pool creation; `af5a35b3cd2e4393e77b197ed1255186cc05051c` adds a Settings-control listener initialization regression.
- GCC 1/1, Clang 1/1, and GCC ASan+UBSan+LSan 1/1 pass for the shared-memory fault regression. The listener regression injects socket/EMFILE, bind/EADDRINUSE, fchmodat/EACCES, listen/EOPNOTSUPP, and `wl_event_loop_add_fd` failures; it checks endpoint cleanup and descriptor baseline, then successful recovery and shutdown. Its GCC and Clang compositor suites pass 12/12; the changed target passes GCC ASan+UBSan+LSan 1/1 and GCC TSan 1/1. Other gate coverage includes xdg close on scene failure, full toplevel state-allocation failure cleanup, partial-init cleanup including process-group anchor, and WM config path discovery/file load-save/directory creation. No protected branch or historical acceptance artifact was changed.

### Build outcome and offline matrix

Dependency provenance is `/var/tmp/seyrix-pass5-artifacts/dependency-provenance.txt`; checksums for 269 signature-verified package archives are `/var/tmp/seyrix-pass5-deps/packages.sha256`. The disposable image configuration was development profile with QEMU acceptance hooks disabled. Release policy fail-closed evidence is `/var/tmp/seyrix-pass5-artifacts/release-policy-probe.log`. The host had 24 CPUs and 62 GiB RAM (50 GiB available at the later check); `/var/tmp` had 931 GiB total and 701 GiB available. Dedicated `/var/tmp/seyrix-pass5-{build,artifacts,runtime,tmp}` directories were mode 0700 and owned by UID 1000. The final process check found no QEMU or mkarchiso process; QEMU was never launched.

The supported build was attempted with separate artifact/build roots. Initial single-UID namespace failed to represent guest UID 1000. With explicit UID/GID mappings, Archiso reached pacstrap but the environment denied mounting `/proc` in the chroot. Final attempt log: `/var/tmp/seyrix-pass5-artifacts/build-final-mapped-1befb75/build.log`; earlier final-revision attempt: `/var/tmp/seyrix-pass5-artifacts/build-final-1befb75`. **No ISO was produced; no ISO SHA-256 or runtime candidate artifact exists. QEMU was not launched.**

| Integrated suite | GCC | Clang | Log directory |
| --- | --- | --- | --- |
| Compositor | PASS 12/12 | PASS 12/12 | `/var/tmp/seyrix-pass5-artifacts/compositor-listener-gcc/meson-logs/testlog.txt`, `/var/tmp/seyrix-pass5-artifacts/compositor-listener-clang/meson-logs/testlog.txt` |
| Shell | PASS 5/5 | PASS 5/5 | `gcc-shell`, `clang-shell` |
| Settings | PASS 3/3 | PASS 3/3 | `gcc-settings`, `clang-settings` |
| Session supervisor | PASS 4/4 | PASS 4/4 | `gcc-session-supervisor`, `clang-session-supervisor` |
| Protocol probe | PASS 1/1 | PASS 1/1 | `/var/tmp/seyrix-pass5-build/gcc-protocol-probe/meson-logs/testlog.txt`, `/var/tmp/seyrix-pass5-build/clang-protocol-probe/meson-logs/testlog.txt`; fresh fault regression at `/var/tmp/seyrix-pass5-artifacts/protocol-gcc` and `protocol-clang` |

GCC ASan+UBSan/LSan: protocol probe 1/1, shell 5/5, Settings 3/3, supervisor 4/4 PASS; compositor 10/11 because the direct EGL lifecycle test reports 1,254 bytes in libdbus allocations reached through NVIDIA EGL. This separate FAIL is logged at `/var/tmp/seyrix-pass5-build/gcc-asan-compositor/meson-logs/testlog.txt`. GCC TSan: compositor 11/11, protocol probe 1/1, Settings 3/3, supervisor 4/4 PASS; shell 3/5 FAIL, with catalog and UI exiting 66 and GLib/GIO/Pango/Fontconfig reports. Attribution remains unresolved; no broad suppressions were added. Log: `/var/tmp/seyrix-pass5-build/gcc-tsan-shell/meson-logs/testlog.txt`.

Build-profile, QEMU lock, run-identity, and 17-case retention regressions PASS. Bash syntax and whitespace validation passed for the builder metadata change. ShellCheck was NOT RUN in this checkpoint because its executable was not found in the attempted isolated path.

The final `scan-build --status-bugs` run over the full compositor build, including the listener regression, reported no bugs. Output path was `/var/tmp/seyrix-pass5-artifacts/clang-scan-final-results/2026-11-25-221031-705075-1`; scan-build removed the empty report directory. The fresh shared-memory regression at commit `700bf90` passes GCC 1/1, Clang 1/1, and GCC ASan+UBSan+LSan 1/1.

Independent TSan controls are under `/var/tmp/seyrix-pass5-runtime/tsan-controls`. A minimal GTask reproduces a GLib queue warning. A standalone Pango/Cairo control reproduces GLib and `libpangoft2`/Fontconfig reports. These results support dependency-side report paths but do not prove a library defect or rule out application-side contribution. The shell TSan 3/5 FAIL remains unresolved. The new listener target passes GCC ASan+UBSan+LSan 1/1 and GCC TSan 1/1 at commit `af5a35b`.

### Runtime scope and statuses

BIOS/UEFI boot, normal shutdown, repeated cold boot, interrupted startup, desktop service startup, graphical interaction, supported display sizes (640×480, 800×600, 1280×720, 1920×1080), software/virtual GPU presentation, guest Settings recovery, control queue saturation/expiry, guest descriptor cleanup, and the 60-minute endurance campaign are all **NOT RUN** because no ISO exists. Runtime logs, screenshots, and measurements do not exist. Further failure injection remains **INCOMPLETE**: later compositor initialization stages, descriptor exhaustion, accept/read/write EINTR/EAGAIN and short I/O, and fork/exec failures remain open. Settings-control listener initialization failures and shared-memory `mkstemp`/`ftruncate`/`mmap`/pool failures are now covered.

- Offline stabilization: **INCOMPLETE**.
- Runtime readiness: **NOT VERIFIED**.
- Release readiness: **NOT READY**.
- Protected acceptance: **NOT RUN** (launcher and historical evidence untouched).

Resume with an isolated environment that supports the chroot mount operations required by Archiso, rebuild the exact recorded source revision, and run disposable QEMU with networking disabled. Continue TSan and NVIDIA EGL/libdbus investigations separately. Do not label offline suite results as runtime results or reuse historical acceptance evidence.

## Pass 5 finite stabilization exit gates

These gates define a bounded development-foundation acceptance target, not exhaustive proof of an OS-wide absence of defects. All are mandatory and must reference one canonical source revision; any missing evidence means INCOMPLETE.

1. **Reproducible development ISO — NOT RUN / BLOCKED:** two independent clean builds from the same full source revision, development profile, dependency provenance, and configuration; valid outputs with identical SHA-256. Preserve manifests, logs, and hashes. No release policy or release ISO is implied.
2. **BIOS and UEFI boot — NOT RUN:** three successful cold starts each under SeaBIOS and OVMF, disposable QEMU, networking disabled; record boot and shutdown evidence.
3. **Graphical session — NOT RUN:** three consecutive starts per firmware reach compositor, shell, and Settings supervisor readiness within 120 seconds without crashes or fatal errors.
4. **Core window management — NOT RUN:** successful launch/map, focus, move, resize, maximize, fullscreen, close, workspace switch, and transient/dialog placement on each firmware path.
5. **Settings recovery — NOT RUN:** three forced service-stop/recovery cycles plus one queue saturation/expiry and disconnect-cleanup cycle, with responsive control plane and no stale descriptors.
6. **Endurance — NOT RUN:** 60 continuous minutes of graphical use and repeated operations, one-minute samples after 5-minute warm-up; no crash/hang, final FD count at most two above warm-up, and per-process RSS growth no more than max(10%, 32 MiB).
7. **Confirmed application defects — INCOMPLETE:** no open confirmed Critical or High Seyrix application defect. Close with reproducer-backed fix/regression or documented counterevidence and review.
8. **Sanitizer disposition — INCOMPLETE:** inventory every signature and evidence. Allow at most two focused reproduction/control rounds plus one independent review, then record fix, substantiated dependency finding/mitigation, or named-owner residual with impact/rationale/review date. Never label unsupported findings harmless or suppress to force PASS. NVIDIA EGL/libdbus LSan 1,254 bytes and shell TSan 3/5 remain FAIL/unresolved; controls do not yet prove dependency ownership.
9. **Risk-ranked fault injection — INCOMPLETE:** deterministic coverage for every Critical/High scenario plus the ten highest-ranked Medium scenarios; retain a ranked matrix. Lower-risk deferrals require reason, owner, and revisit trigger. Open Critical/High scenarios require a regression or documented verified control.
10. **Canonical source and controlled acceptance — NOT RUN:** final clean full SHA with candidate tag, build/dependency manifest, ISO hash, and all logs/evidence bound together and independently reviewed. Protected acceptance stays separate and requires explicit operator authorization; no merge, push, promotion, or overwrite of historical evidence.

The immediate builder action needs operator provisioning: the current Arch host runs UID 1000 with `CapEff=0`; `unshare --user --map-root-user --mount` works, but host `mkarchiso` and `pacstrap` are absent. The mapped build attempt reached pacstrap and failed mounting `/proc` (`permission denied`). Provide a project-compatible privileged Linux builder or VM with Archiso/pacstrap and working chroot mounts, then resume using isolated roots and the development profile. Existing evidence under `/var/tmp/seyrix-pass5-*` must be retained. Do not repeat the denied host attempt or report this blocker as resolved without a successful build.

The preliminary Phase 2D.4 proposal is preserved for later implementation after stabilization: C17/wlroots; GTK4 ordinary app interfaces; Cairo/Pango shell rendering; versioned centralized Seyrix Aero tokens; build-time styling adapters; frame-synchronized compositor animations; no Chroma theme, custom GUI toolkit, or wholesale language migration. Phase 2D.4 remains deferred.

## Pass 5 native Arch host checkpoint — 2026-11-26

- Verified the retained source worktree `/var/tmp/seyrix-pass5-runtime-worktree` is clean at `af5a35b3cd2e4393e77b197ed1255186cc05051c`.
- The current machine is native Arch Linux. `archiso 92-1`, `arch-install-scripts 32-1`, and `/usr/bin/mkarchiso` are present. Meson, `wlroots0.20`, `wlr-protocols`, QEMU system x86, OVMF, and Expect are not installed; their package records are available from configured `extra`.
- `/var/tmp` is Btrfs with 745,937,227,776 bytes available at inspection. Existing `/var/tmp/seyrix-pass5-*` artifacts were preserved. No package installation occurred.
- The earlier restricted user-namespace `/proc` mount failure remains historical evidence; it was not rerun or recategorized.
- Isolated mount/chroot preflight: **NOT RUN**, pending operator execution in a regular terminal. ISO build: **NOT RUN**, pending dependency provisioning and successful preflight. No ISO or runtime evidence exists from this checkpoint. Protected acceptance: **NOT RUN**.

## Pass 5 POSIX feature-test fix — 2026-11-26

- Clean GCC 16.2.1 / Meson 1.12.1 release build reproduced a compile failure in `compositor-window-scene-refs-test`: production `desktop/compositor/src/window.c` uses `clock_gettime(CLOCK_MONOTONIC)` after including `<time.h>`, but that C17/Werror test target lacked the project's `-D_POSIX_C_SOURCE=200809L`. The production executable and `compositor-toplevel-lifecycle-failure-test`, the other targets compiling `src/window.c`, already had the macro.
- Fix was limited to adding `-D_POSIX_C_SOURCE=200809L` to `window_scene_refs_test` `c_args` in `desktop/compositor/meson.build`.
- Fresh release compositor build and Meson suite: **PASS 12/12**, `qemu_acceptance_hooks=false`. Reproduction: `/var/tmp/seyrix-pass5-window-scene-repro-20261126T211000Z`; verification: `/var/tmp/seyrix-pass5-window-scene-verify-20261126T211500Z`.
- New clean source commit: `28ec0b11faf4e278607968c5f622fecbc142a063`, annotated candidate tag `audit/runtime-pass5-candidate-af5a35b3-posixfix`. The original `audit/runtime-pass5-candidate` remains unchanged at `af5a35b3cd2e4393e77b197ed1255186cc05051c`.
- No ISO build or QEMU runtime has occurred for the fix. Preserve earlier failed-build logs and evidence. The next build must be tied to the new commit/tag; protected acceptance remains **NOT RUN**.
