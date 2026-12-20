# Seyrix-Linux Comprehensive Audit Report

**Audit status: INCOMPLETE — Pass 5 checkpoint.** The compositor corrections and regressions identified at the Pass 4 integration gate were adapted into a disposable runtime worktree based on `e2e9308`. At the latest source revision, the compositor suite passes GCC and Clang 12/12, including Settings-control listener initialization failure coverage. The other integrated GCC and Clang project suites pass (shell 5/5, Settings 3/3, supervisor 4/4, protocol probe 1/1). The earlier compositor ASan+UBSan suite passed 10/11; its direct EGL lifecycle test FAILS at exit with 1,254 bytes reported in libdbus through the NVIDIA EGL path. Shell TSan remains FAIL 3/5 (catalog and UI exit 66); attribution remains unresolved. Development ISO generation was attempted but is blocked because the environment denies the mount needed to set up Archiso's pacstrap chroot. No ISO was produced and no VM was launched.

## Executive summary

The audit began from clean commit `9e81c43cbe440d1149de5dcef8d2f6661dc81b8` (`phase2d1-hybrid-window-management`) and uses isolated branch `audit/comprehensive-stabilization` in `/var/tmp/seyrix-linux-audit-20261124`.

The first pass fixed two high-severity harness security defects (shell command injection through `eval`, and symlink-based arbitrary file truncation through the predictable QEMU lock path), corrected timeout overflow, and added a missing Wayland shared-memory pool failure check. Pass 2 also fixed four compositor lifecycle/IPC defects: late transient-parent workspace assignment, dangling scene references on allocation failure, stale-`errno` handling in both panel send endpoints, and a crash during partial-initialization cleanup. Regressions reproduced the late-parent issue and popup cleanup crash before their fixes. The existing qemu-lock and headless-wait regressions pass; snapshot coverage from the first pass was on a disposable fixture, not the protected candidate.

The development ISO retains a documented empty root password for local-console access. All four ISO builders on the audit branch, and all six in the detached integration tree, preserve this only for development and reject release generation without a private explicit policy. The policy fixtures pass; no ISO has been built. The newer Settings supervisor's head-of-line blocking was reproduced (three stalled peers delayed a `PING` by 2.903 seconds), then fixed and verified in the detached integration tree; no QEMU runtime was used.

**Offline stabilization readiness: INCOMPLETE. Runtime readiness: NOT VERIFIED. Release readiness: NOT READY. Protected acceptance: NOT RUN.** The Pass 5 development build reached Archiso but pacstrap could not set up its chroot because the environment denies mount operations inside the isolated user namespace. There is no ISO hash or runtime candidate artifact. The shell-app TSan 3/5 failure and direct NVIDIA EGL/libdbus LSan 1,254-byte failure remain unresolved. Later server-init stages and broad syscall fault injection are incomplete. The explicitly authorized protected acceptance launcher was still not invoked; existing candidate ISO and historical evidence were not changed.

## Pass 4 results

### New confirmed defect and correction

**Finding AUD-COR-006 — xdg scene creation failure did not close the client.** In `handle_new_toplevel()`, failure from `wlr_scene_xdg_surface_create()` destroyed the scene tree, removed the window from its workspace, and freed the window, but did not send `xdg_toplevel.close`. This left the client without the close signal sent on adjacent allocation-failure paths. The handler now sends close before returning.

`tests/compositor-toplevel-lifecycle-failure-test.c` executes the production `handle_new_toplevel()` failure branches for window allocation, workspace attachment, scene-tree creation, xdg scene creation, and window-state attachment. The state-attachment case now links production `window-state.c` and fails its second `calloc`, after the window itself has been allocated. It checks close signaling, workspace-list removal, listener integrity, scene references/destruction, descriptor baseline, and exactly-once freeing (or no allocation on the initial `calloc` failure). The test-only `SEYRIX_FAULT_TESTING` build omits post-success event callbacks; the production handler’s failure code remains the code under test. The existing `compositor-window-state-allocation-test` remains a focused lower-level allocation regression.

**Verification:** Audit compositor GCC 9/9 and Clang 9/9. Audit compositor ASan+UBSan+LSan 9/9 and TSan 9/9. The direct EGL LSan reproduction is a separate FAIL recorded below; Meson’s ordinary suite result does not override it. Logs are under `/var/tmp/seyrix-pass4-build-audit` and `/var/tmp/seyrix-pass4-sanitizers-audit`.

### Fault-injection coverage and remaining gaps

The new toplevel regression exercises lifecycle cleanup after allocation and scene-construction failures, including removal of the workspace parent listener, scene-reference clearing before destruction, descriptor-baseline equality, and free-once ownership. `tests/compositor-partial-server-init-test.c` injects display creation failure and backend-autocreate failure after display creation; production `seyrix_server_finish()` then clears state, calls all nine cleanup hooks, leaves children empty, and restores descriptor baseline. These two early points do not cover every later initialization ordinal. The existing protocol-probe regression injects `wl_shm_create_pool()` failure and checks fd/mmap cleanup. The supervisor control regression verifies descriptor count returns to baseline after ordinary requests and a full queue’s timeout recovery. The shell send-policy regression covers positive short sends with stale `errno`; supervisor tests cover malformed control messages, delayed requests, peer disconnect, and cross-session rejection.

Later `seyrix_server_init()` failure ordinals, comprehensive listener-registration/removal coverage across object types, fd exhaustion, other mmap/shared-memory failures, injected EINTR/EAGAIN, short reads, and failed fork/exec remain NOT RUN. These gaps keep Objective 1 incomplete.

### EGL leak attribution

The 1,254-byte report was reproduced by directly running the integrated ASan+UBSan `compositor-egl-lifecycle-test` with `ASAN_OPTIONS=detect_leaks=1:halt_on_error=1:fast_unwind_on_malloc=0`, `LIBGL_ALWAYS_SOFTWARE=1`, and `WLR_RENDERER_ALLOW_SOFTWARE=1`. The process exits 1 with three leaks: 184 bytes direct, 982 bytes indirect, and 88 bytes indirect. The retained exact stack is `/var/tmp/seyrix-egl-leak-investigation-20261125/seyrix-egl-lifecycle-lsan.log`.

The allocation frames are in `libdbus` (`dbus_bus_register`, pending-call processing, and message-loader code). Their callers include unresolved proprietary-driver frames, `libEGL_nvidia.so.0`, then wlroots `wlr_egl_create_with_drm_fd()` / `wlr_gles2_renderer_create_with_drm_fd()`. The runtime EGL vendor in this reproduction is NVIDIA, not Mesa. Package versions are Mesa `1:26.3.1-3`, D-Bus `1.16.4-1`, NVIDIA utilities `620.73.04-1`, libglvnd `1.7.0-3`, and staged wlroots 0.20.2 (Build ID `2cd3a56136647a9da32b9a682606911aa2498393`); GCC 16.2.1 and ASan runtime Build ID `b8a4241051a1621937fdc46e867ba7ecb56d96ea`.

Seyrix destroys the renderer and calls `eglTerminate()` when `EGL_KHR_display_reference` is absent. The lifecycle test performs five renderer teardown cycles with that same conditional termination. A standalone forced-Mesa surfaceless EGL initialize/terminate/`eglReleaseThread()` control and a standalone D-Bus connection/close/unref/shutdown control produced no leak. A separate Mesa GBM control failed at `eglInitialize()` and reported an unrelated 112-byte unknown-module allocation; it is not evidence for the 1,254-byte result. The evidence strongly places the 1,254-byte allocations on the proprietary NVIDIA EGL-to-libdbus initialization path, while the exact driver-side owner remains unresolved because its frames are unsymbolized. No leak suppression or test exception was added. The observed direct LSan failure remains recorded as FAIL; the isolated controls are PASS.

### Fuzzing

The four existing Clang libFuzzer targets ran concurrently for 601 seconds each with ASan+UBSan, leak detection enabled, coverage instrumentation, and persistent per-target output corpora under `/var/tmp/seyrix-pass4-fuzz-20261125/corpus`. Each target started with one valid seed plus two malformed seeds (3 files total). No crash artifact was produced.

| Target | Runtime | Executions | Corpus files, start → end | New units | Production line / branch coverage |
| --- | ---: | ---: | ---: | ---: | --- |
| Shell IPC | 601 s | 841,755,508 | 3 → 26 | 38 | `shell-ipc.h`: 80.60% / 92.86% |
| Settings snapshot | 601 s | 334,073,593 | 3 → 139 | 667 | `settings-ipc.h`: 52.11% / 85.00%; `settings-model.c`: 95.19% / 94.78% |
| WM config | 601 s | 88,044,236 | 3 → 149 | 1,151 | `wm-config.c`: 43.91% / 43.73% |
| Supervisor path | 601 s | 231,416,802 | 3 → 61 | 784 | `path-policy.h`: 86.67% / 85.71% |

The binaries, per-target logs, corpus files, `.profraw` data, merged profile, and `llvm-cov` reports are preserved under that output directory. Coverage is target-scoped: the WM config fuzzer parses in-memory config text and does not exercise configuration path discovery, disk loading, parent-directory creation, or saving. The snapshot fuzzer covers frame decoding and snapshot parsing but not Settings process lifecycle/IPC service. The supervisor path fuzzer covers path joining/validation but does not exercise control-socket scheduling. These reachable production surfaces need separate targets or deterministic tests; execution counts do not imply broader path coverage.

### Integration inventory and preservation

The detached integration tree is based on Settings source `c3b1eeb886cb0caf79da6b51015b3fe986590943`, with common base `d1873c68a29b24e285e58568551b030985ef8b98`. At Pass 4 it is detached at `e2e9308fbd378a736c876d784ebb6b641c3adab0`; no merge or push occurred and the protected Settings branch was not modified.

| Category | Commits / changes |
| --- | --- |
| Applicable audit fixes replayed/adapted | `27aa12a` shared-memory pool cleanup; `8da6f75` headless wait injection; `93fc538` QEMU lock hardening; `79ca7ed`/`bf1312b` transient workspace fix; `3e87d17` scene-reference cleanup; `fac5258`/`7dacfb0` popup cleanup regression/fix; `98d5d19` guest run identity; `e588b49`/`d8f6b2a` release policy. |
| Superseded audit implementation | Audit `b351daf`, `3b399de`, and `7056ec3` shell-send policy implementation is superseded by packetized shell IPC and its existing short-send classification in the Settings tree. Duplicate regression cleanup is `522502d`. |
| Integration-only corrections | `0827db5` supervisor nonblocking client queue; `7be2334` retention lock/mount validation; `69d66cd` immutable source-derived snapshot; `77d9026` supervisor path validation/fuzz targets; `bcafe93` ShellCheck cleanup; `e098c87` exact launch-wrapper verification; `e2e9308` 32-slot supervisor recovery regression. |
| Integration build/test adaptations | `85d4eee`, `eba8991`, `98e7032`, `c13e033`, and `7757500` preserve executable modes, link regression dependencies, fix enum use, and adapt compositor test dependencies/callbacks. `5fd06c1` carries the shared-memory-pool regression. |

The local preservation ref `audit/preservation/settings-integration-5fd06c1` now points to `e2e9308fbd378a736c876d784ebb6b641c3adab0`, preserving the complete integration tree by name. A future canonical stabilization branch should be created from the reviewed Settings integration head after review, while retaining the audit branch and protected `c3b1eeb` separately. The protected branch itself remains untouched.

### Runtime verification plan for a disposable development image

Runtime verification is planned but NOT RUN. Use a newly built disposable development image and a unique isolated artifact root; record the input source revision, build dependency versions, image SHA-256, and run ID. Do not reuse or overwrite an existing ISO or acceptance artifact.

| Stage | Procedure and evidence |
| --- | --- |
| Build environment | Install Archiso, GCC/Clang, Meson/Ninja/pkg-config, wlroots 0.20 and Wayland development packages, GTK4/GLib, xkbcommon, pixman, Cairo, libliftoff, QEMU x86_64, SeaBIOS, OVMF, Xvfb, Expect/Tcl, Python, and ShellCheck. Build to a new isolated artifact directory. |
| Firmware boot | Boot disposable image under both BIOS/SeaBIOS and UEFI/OVMF. Capture QEMU stderr, serial output, boot timing, and guest journal. |
| Graphical startup | Verify session startup, compositor-ready markers, output discovery, panel and Settings launch; collect compositor, supervisor, Settings, and kernel logs plus screenshots. |
| Settings recovery | Navigate each Settings page; terminate Settings once and confirm supervisor restart, bounded response, and clean IPC recovery. Exercise saturated supervisor slots and verify post-expiry PING/OPEN recovery. |
| Window lifecycle and workspaces | Launch, map, unmap, destroy, and relaunch test clients; exercise transient parenting, workspace switching/migration, tiled/floating layouts, and panel indicators. Capture logs and screenshots for failures. |
| Display and shutdown | Change supported resolutions/modes, verify panel/work-area and window behavior, then request graceful shutdown and confirm child reaping and no forced timeout. |
| Failure packet | Preserve exact ISO hash, QEMU command, run ID, firmware mode, versions, serial/QEMU stderr, guest journal, compositor/supervisor/Settings logs, screenshots, and failure timestamp in the isolated artifact root. |

ISO generation, QEMU runtime, protected acceptance, and release-image generation remain NOT RUN. The test image must remain disposable and must not use the protected acceptance launcher.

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
| Compositor lifecycle, input, windows, outputs, workspace and layout state | Source review, focused Wayland ownership review, and injected `handle_new_toplevel()` failure paths | Pass 4 audit GCC/Clang 9/9; audit ASan+UBSan+LSan 9/9; TSan 9/9; integrated GCC/Clang 8/8 | New close-on-xdg-scene-failure defect fixed. Full server-init failure ordinals and other syscall injection remain incomplete. Direct EGL LSan FAIL reproduces 1,254 bytes through NVIDIA EGL/libdbus; attribution evidence below. |
| Shell and Wayland protocol probe | Source review plus injected pool-creation failure | GCC/Clang probe builds and 1/1 pool-failure regression; ASan+UBSan+LSan | Pool-allocation cleanup and stale-errno handling fixed; graphical runtime NOT RUN. |
| Settings supervisor and recovery harness | Integrated `c3b1eeb` in detached worktree; queue saturation and recovery review | GCC/Clang suites 4/4; ASan+UBSan+LSan and TSan 4/4; all 32 slots full, expiry restores fd baseline and PING succeeds | Head-of-line defect and full queue recovery verified offline; guest recovery/QEMU runtime NOT RUN. |
| Build and packaging | Audit and integrated builder profiles; release policy | All six integrated builders reject release without valid policy; positive/negative fixtures PASS | GCC/Clang projects PASS; `mkarchiso`/ISO generation NOT RUN. |
| QEMU and shell test infrastructure | Shell, Python, Tcl, lock, wait, run ID, retention, exact snapshot wrapper | Offline regressions and source-derived snapshot fixture PASS; Python AST 10/10; Tcl completeness 4/4 files; ShellCheck/Bash clean | Tampered launch wrapper rejected; no guest or protected acceptance run. |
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

**Historical Pass 3 verification:** A focused test forced the production `seyrix_window_state_attach()` allocation to fail and verified that no state or request listeners were installed (commits `058433b` and `2757e36`). Pass 4 now also injects that allocation failure through the enclosing production `handle_new_toplevel()` cleanup path; see AUD-COR-006 above.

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

The integration worktree is `/var/tmp/seyrix-linux-settings-integration`, detached at `5fd06c11d055dbdf3c2bb4cb1905cae729f57da3`. Its source base is `c3b1eeb886cb0caf79da6b51015b3fe986590943` (`origin/codex/phase2d3b5-system-settings`), with common base `d1873c68a29b24e285e58568551b030985ef8b98`. The protected Settings branch was not modified. Applicable audit fixes were cherry-picked/adapted; obsolete old shell-send implementation/test changes were skipped or removed because this branch uses packetized shell IPC and already classifies short sends in the shared packet helper. The worktree remains detached; no merge or push occurred.

### Retention and acceptance snapshot

The incoming retention helper checked for symlinks and then opened its lock with truncation, leaving a time-of-check/time-of-use replacement race. It also accepted `/mnt/c` when the expected mount was absent. Commit `7be2334` uses a nontruncating open with post-open inode, owner, and link checks and requires the expected mountpoint; `tests/retention-validation.sh` passes all 17 checks.

Commit `69d66cd` stages acceptance inputs and transitive dependencies from the source-derived manifest, checks hashes and executable modes, validates artifact-root/path resolution and symlink containment, then seals the snapshot immutable. The positive fixture and five negative controls (stale helper, missing dependency, altered hash, symlink escape, incorrect artifact root) PASS. The protected acceptance candidate and launcher were not used.

### Integrated build and test matrix

After the integration tree was built, one GCC/Clang rerun without the staged `LD_LIBRARY_PATH` produced five compositor test loader failures for missing `libliftoff.so.0`. Repeating with the staged library path resolved the environment issue. The final supported-project rerun passes GCC and Clang: compositor 8/8 each, protocol-probe 1/1, shell 5/5 each, Settings 3/3 each, supervisor 4/4 each. Supervisor ASan+UBSan+LSan 4/4 and TSan 4/4 also PASS. GCC `-fanalyzer` on `settings-model.c` and `wm-config.c`, and Clang `--analyze` on supervisor `main.c`, are clean.

The integrated ShellCheck warning scan and `bash -n` pass. Python AST validation passes for 10 `tests/*.py` files. Pass 4 reran Tcl completeness validation for four `.exp`/`.tcl` files; all were syntactically complete (logs under `/var/tmp/seyrix-pass4-regressions-audit`).

### Pass 3 fuzz campaign (historical)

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
- The production protocol-probe pool-creation and window-state attach allocation failures have deterministic regressions. `handle_new_toplevel()` allocation, workspace, scene-tree, xdg-scene, and state-attach failure cleanup is now exercised, including descriptor-baseline and exactly-once-free assertions. Early `seyrix_server_init()` display-creation and backend-autocreate failures are injected; later failure-ordinal coverage and broad syscall injection (fd exhaustion, mmap/shared-memory failures, EINTR/EAGAIN, short reads, and fork/exec) remain NOT RUN.
- The intentionally empty root password remains a development workflow. Release builds now require an explicit private policy; no operator policy or actual release ISO exists.
- Settings control-client head-of-line blocking is confirmed as described above. The correction is committed locally as `0827db5` in the detached integration tree and passes offline tests; it has not been ported to the audit or protected Settings branch. Guest runtime remains NOT RUN.

## Verification results

### PASS

- `bash -n build/*.sh tests/*.sh`; AST parse of the repository's two Python tests; Tcl completeness check for `.exp` and `.tcl` files.
- `tests/headless-wait-safety-regression.sh` and `tests/qemu-lock-regression.sh`.
- Audit-branch GCC and Clang compositor suites: 9/9 PASS each; integrated GCC and Clang reruns: 8/8 PASS each, including deterministic window-state allocation failure.
- Pass 4 audit-branch ASan+UBSan+LSan and TSan suites: 9/9 PASS each; these were test suites, not a running compositor. Historical Pass 3 6/6 results remain above.
- Temporary `c3b1eeb` Settings supervisor source export: full build and 3/3 Meson tests PASS.
- Final integrated GCC/Clang matrix: compositor 8/8 each, protocol-probe 1/1 each, shell 5/5 each, Settings 3/3 each, supervisor 4/4 each.
- Integrated supervisor ASan+UBSan+LSan 4/4 and TSan 4/4 PASS. Integrated compositor GCC ASan+UBSan: six non-EGL tests PASS with `detect_leaks=1`; new allocation test PASS with `detect_leaks=1`; full 8/8 PASS with leak detection disabled; TSan 8/8 PASS.
- Historical Pass 3 integrated compositor LSan-enabled run reported 1,254 bytes. Pass 4 directly reproduced the amount with a more precise stack: libdbus allocations reached via proprietary NVIDIA EGL initialization and wlroots. The Mesa surfaceless EGL control and standalone D-Bus control were clean; the exact driver-side owner remains unresolved. See the Pass 4 EGL attribution section.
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

### Pass 4 verification additions

- Audit compositor GCC and Clang builds and Meson suites exit 0, 9/9 each. Logs: `/var/tmp/seyrix-pass4-build-audit`.
- Audit compositor ASan+UBSan with LSan enabled and TSan Meson suites exit 0, 9/9 each. Logs: `/var/tmp/seyrix-pass4-sanitizers-audit`.
- Detached integration GCC and Clang project matrix exits 0: compositor 8/8, protocol probe 1/1, desktop shell 5/5, Settings 3/3, supervisor 4/4 for each compiler. Logs: `/var/tmp/seyrix-pass4-build-integration`.
- Integration supervisor ASan+UBSan+LSan and TSan each exit 0, 4/4. The control test occupies all 32 pending-client slots, confirms an overflow PING is rejected while saturated, waits for expiry and descriptor baseline recovery, then confirms PING succeeds.
- App sanitizer matrix: GCC ASan+UBSan+LSan passes protocol probe 1/1, shell 5/5, and Settings 3/3; TSan passes protocol probe 1/1 and Settings 3/3. Shell TSan is FAIL 3/5: UI rendering and application catalog tests exit 66 with race reports in uninstrumented GLib/GObject/Fontconfig/Pango worker/cache internals. Versions: Fontconfig 2:2.18.4-1, glib2 2.90.1-1, GTK4 1:4.24.1-1. No suppression was added and no application-source race was independently confirmed. Log: `/var/tmp/seyrix-pass4-sanitizers-apps/thread-shell/meson-logs/testlog.txt`; other shell sanitizer logs are alongside.
- GCC `-fanalyzer` on `wm-config.c` and `settings-model.c` exits 0 without diagnostics. Clang `--analyze` exits 0 on compositor window/workspace/window-state/main, supervisor main, and Settings model. It reports two existing dead stores in `geometry.h` lines 123 and 128; no new defect was established. Logs: `/var/tmp/seyrix-pass4-static-analysis`.
- ShellCheck, `bash -n`, Python AST for 10 files, Tcl completeness for four files, build-profile, QEMU lock/run-ID/headless, retention, and source-derived snapshot regressions PASS. The snapshot suite rejects a modified executable launch wrapper. Logs: `/var/tmp/seyrix-pass4-regressions` and `/var/tmp/seyrix-pass4-regressions-audit`.
- Four 601-second fuzz runs use Clang 23.1.5, ASan+UBSan, LSan, valid/malformed seeds, persistent corpora and coverage instrumentation. No crash artifacts were produced. Counts, corpus growth, line/branch coverage and logs are under `/var/tmp/seyrix-pass4-fuzz-20261125`.
- Direct EGL LSan invocation exits 1 with a 1,254-byte dependency-path report (184 + 982 + 88 bytes). Stack: `/var/tmp/seyrix-egl-leak-investigation-20261125/seyrix-egl-lifecycle-lsan.log`. Renderer teardown completes before process-exit leak reporting. This result is FAIL, not a clean test pass.

### FAIL (baseline, corrected)

- Baseline QEMU lock symlink reproduction demonstrated target truncation. This is a confirmed P1 security defect and is fixed in the audit worktree.

### FAIL (tool output; reviewed)

- Pass 4 shell TSan run: 3/5 PASS, 2/5 FAIL. UI rendering and application catalog tests exited 66 with reports in uninstrumented GLib/GObject/Fontconfig/Pango worker/cache code. Versions: Fontconfig 2:2.18.4-1, glib2 2.90.1-1, GTK4 1:4.24.1-1. This remains an observed failure; no Seyrix application-source race was independently confirmed and no suppression was added. See `/var/tmp/seyrix-pass4-sanitizers-apps/thread-shell/meson-logs/testlog.txt`.

- Before Pass 3, ShellCheck 0.11.0 exited 1 with eight warning sites (SC2054 ×4, SC2155 ×1, SC2034 ×3). They are now corrected and the full warning-level scan passes. The SC2155 site also concealed the confirmed missing-run-identity defect described above.

### Non-actionable exploratory observation

- Direct strict C17 compile of the window-management test without `-D_POSIX_C_SOURCE=200809L` failed because `mkdtemp` was undeclared. The Meson target already supplies this flag; the failure does not indicate a supported project build/test failure. The ASan+UBSan unit run used the flag explicitly.

### BLOCKED / NOT RUN

- Archiso ISO generation: NOT RUN; `mkarchiso` was not staged and the protected acceptance scope forbids consuming candidate authorization.
- Headless/graphical compositor integration and QEMU suites: NOT RUN. QEMU was staged and versioned, but no guest campaign was launched.
- Phase 2D.3B.5 protected launcher and acceptance campaign: NOT RUN by explicit restriction.
- Pass 4 ran four 601-second parser/path fuzz campaigns with valid/malformed seeds, Clang libFuzzer, ASan+UBSan, leak detection, persistent corpora and coverage instrumentation. No crashes occurred. Additional production parser/IPC surfaces and broader syscall injection remain incomplete/NOT RUN.
- Physical hardware and multi-monitor validation: NOT RUN.
- The audit branch lacks `tests/qemu-graphics-preflight.sh` and `build/retention.sh`; the detached integration tree's source-derived stage/verifier fixture and all five negative controls PASS. The protected acceptance snapshot/launcher remain NOT RUN, and retained November 16 mismatch evidence was not changed.
- Full audit coverage remains INCOMPLETE. The release-policy fixture passes, but no actual ISO was built and release remains unavailable without an operator policy.
- Fresh Pass 4 Tcl completeness validation covered four `.exp`/`.tcl` files and PASSed. Settings integration and post-fix latency passed offline; guest image/recovery runtime remains NOT RUN.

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
- `tests/compositor-toplevel-lifecycle-failure-test.c`
- `tests/compositor-partial-server-init-test.c`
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
- `2d2b0487c67efada0ab00655e48bc4d7c5f8de88` — send xdg close on scene failure and test full toplevel cleanup across five failure points.
- `d004bdeeaf888286da7489b8be6996cf353b58cc` — test display creation and backend-autocreate partial-init failures.
- `b92ee2201e685627217fe6583594acc37cf6ddcc` — inject the production state allocation failure through `handle_new_toplevel()` and verify complete cleanup.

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

1. Continue review from integration head `e2e9308`; the preservation ref `audit/preservation/settings-integration-5fd06c1` points to it. Keep the worktree detached and the protected Settings branch untouched.
2. Extend deterministic compositor injection to later server-init ordinals, all listener types, descriptor exhaustion, additional mmap/shared-memory paths, EINTR/EAGAIN, short reads, and fork/exec. Actual toplevel cleanup and two early partial-init failures are covered.
3. Investigate the observed shell-app TSan failures using the retained external-library reports. Four parser/path fuzz targets completed the requested 601-second runs; file-backed config and process/control paths remain outside those harnesses.
4. Keep source-derived snapshot fixture evidence in the disposable tree; do not invoke the protected launcher or use the candidate for test fixtures.
5. Pass 5 disposable runtime work was explicitly authorized, but ISO generation is blocked by denied pacstrap chroot mounts. Resume in an isolated build environment that supports those operations; keep QEMU guest networking disabled and protected acceptance NOT RUN.
6. No release ISO may be produced until a valid private policy is provided.

## Pass 5 runtime checkpoint — 2026-11-25

### Candidate and integration gate

The disposable runtime worktree is `/var/tmp/seyrix-pass5-runtime-worktree`, branch `audit/runtime-pass5`, based on the preserved integration revision `e2e9308fbd378a736c876d784ebb6b641c3adab0`. The audit branch, protected Settings branch, and historical acceptance evidence were not changed. The current branch HEAD is `af5a35b3cd2e4393e77b197ed1255186cc05051c`, retained by `audit/runtime-pass5-candidate`. Pass 5 local commits include `0b067087705775cc8bfb4ff895d9f6e06e78f045` (xdg close/lifecycle, partial-init and file-backed WM config regressions), `1befb754ed46b22031ed1a73c0ac589f2c398eb2` (isolated build tool provenance), `700bf9093870327fb5a145abc27be567de39e543` (expanded shared-memory fault injection), and `af5a35b3cd2e4393e77b197ed1255186cc05051c` (Settings-control listener initialization regression). Shared-memory failure coverage includes `mkstemp`, `ftruncate`, `mmap`, and pool creation; GCC, Clang, and GCC ASan+UBSan+LSan each pass 1/1 for that regression.

The Pass 4 gate items were adapted rather than blindly cherry-picked. The scene-creation failure now sends xdg close. Production state allocation failure is exercised through the full toplevel lifecycle. Partial server initialization checks display/backend failures, cleanup hooks, descriptor baseline, and process-group anchor cleanup. WM configuration tests cover XDG/HOME path discovery, file loading/saving, and directory creation. The listener initialization regression injects socket/EMFILE, bind/EADDRINUSE, fchmodat/EACCES, listen/EOPNOTSUPP, and `wl_event_loop_add_fd` failures; it verifies endpoint cleanup, descriptor baseline, then successful recovery and shutdown.

### Build environment and ISO outcome

Dependency provenance is recorded in `/var/tmp/seyrix-pass5-artifacts/dependency-provenance.txt`; the checksum manifest for 269 signature-verified package archives is `/var/tmp/seyrix-pass5-deps/packages.sha256`. The staged versions include Archiso 92-1, QEMU 11.1.3-1, SeaBIOS 1.17.0-2, OVMF 202608-1, Xvfb 21.1.26-1, Expect 5.45.4-5, Tcl 8.6.16-1, wlroots 0.20.2-1, and libliftoff 0.5.0-1. GCC 16.2.1, Clang 23.1.5, Meson 1.12.1, and other build dependencies were verified from the isolated staged environment or host package database as described in that file. The host had 24 CPUs and 62 GiB RAM (50 GiB available at the later check); `/var/tmp` had 931 GiB total and 701 GiB available. Dedicated `/var/tmp/seyrix-pass5-{build,artifacts,runtime,tmp}` directories were private (mode 0700) and owned by UID 1000. The final process check found no QEMU or mkarchiso process. The build configuration was development profile with QEMU acceptance hooks disabled; release policy remains fail-closed.

**ISO build: FAIL / incomplete.** Two disposable attempts reached different environmental blockers. The initial single-UID user namespace could not represent the profile's guest UID 1000. A corrected UID/GID-mapped namespace then reached pacstrap but the environment denied mounting `/proc` in the chroot (`failed to setup chroot`); no ISO was produced. The retained final attempt is `/var/tmp/seyrix-pass5-artifacts/build-final-mapped-1befb75`, with failure log `/var/tmp/seyrix-pass5-artifacts/build-final-mapped-1befb75/build.log`; the first final-revision attempt is `build-final-1befb75`. Earlier failed attempts are retained under the same artifact root. There is no ISO SHA-256, runtime candidate artifact, or QEMU command/evidence. No VM was launched.

The development release-policy probe remained fail-closed without a private `SEYRIX_RELEASE_POLICY_FILE`; evidence is `/var/tmp/seyrix-pass5-artifacts/release-policy-probe.log`. The project build-profile, lock, run-identity, and 17-case retention regressions passed on the runtime branch. Bash syntax and `git diff --check` passed for the build metadata change. ShellCheck was NOT RUN in this checkpoint because the expected executable was not available in the discovered staged environment.

### Offline integrated verification

| Suite | GCC | Clang | Evidence |
| --- | --- | --- | --- |
| Compositor | PASS 12/12 | PASS 12/12 | `/var/tmp/seyrix-pass5-artifacts/compositor-listener-gcc/meson-logs/testlog.txt`, `compositor-listener-clang/meson-logs/testlog.txt` |
| Shell | PASS 5/5 | PASS 5/5 | `gcc-shell`, `clang-shell` |
| Settings | PASS 3/3 | PASS 3/3 | `gcc-settings`, `clang-settings` |
| Session supervisor | PASS 4/4 | PASS 4/4 | `gcc-session-supervisor`, `clang-session-supervisor` |
| Protocol probe | PASS 1/1 | PASS 1/1 | `gcc-protocol-probe/meson-logs/testlog.txt`, `clang-protocol-probe/meson-logs/testlog.txt`; fresh fault test: `/var/tmp/seyrix-pass5-artifacts/protocol-gcc`, `protocol-clang` |

GCC ASan+UBSan/LSan suites passed for protocol probe (1/1), shell (5/5), Settings (3/3), and session supervisor (4/4). The earlier compositor sanitizer suite was 10/11: its direct EGL lifecycle test FAILS at process exit with 1,254 bytes (184 direct, 982 and 88 indirect) in libdbus allocations reached through an NVIDIA EGL module. This remains a distinct unresolved failure; the log is `/var/tmp/seyrix-pass5-build/gcc-asan-compositor/meson-logs/testlog.txt`. The new listener target passes GCC ASan+UBSan+LSan 1/1 and GCC TSan 1/1; logs are `/var/tmp/seyrix-pass5-artifacts/compositor-listener-asan/meson-logs/testlog.txt` and `compositor-listener-tsan/meson-logs/testlog.txt`. The earlier GCC TSan compositor suite passed 11/11. Protocol probe TSan passed 1/1, Settings 3/3, and supervisor 4/4. Shell TSan remains FAIL 3/5: catalog and UI tests exit 66 with reports involving GLib/GIO and Pango/Fontconfig. The evidence does not yet establish whether application-side behavior contributes; no broad suppression was added. See `/var/tmp/seyrix-pass5-build/gcc-tsan-shell/meson-logs/testlog.txt`.

The final `scan-build --status-bugs` run over the full compositor build, including the listener regression, reported no bugs. Output path was `/var/tmp/seyrix-pass5-artifacts/clang-scan-final-results/2026-11-25-221031-705075-1`; scan-build removed the empty report directory. Independent TSan controls are retained under `/var/tmp/seyrix-pass5-runtime/tsan-controls`: a minimal GTask program reproduced a GLib queue warning, and a standalone Pango/Cairo program reproduced GLib plus `libpangoft2`/Fontconfig reports. These controls support a dependency-side explanation for the report paths but do not prove a library defect or exclude application-side contributions. Shell TSan remains FAIL 3/5 and unresolved.

### Runtime verification matrix and status

| Area | Pass 5 status |
| --- | --- |
| BIOS/UEFI boot, shutdown, repeated cold boot, interrupted start | NOT RUN; no ISO was produced |
| Desktop startup, compositor/shell/Settings services, graphical behavior | NOT RUN |
| Display sizes 640×480, 800×600, 1280×720, 1920×1080; software/virtual GPU presentation | NOT RUN |
| Settings recovery/supervisor runtime, queue saturation/expiry, IPC readiness and descriptor cleanup | NOT RUN in a guest; offline supervisor suite passes 4/4 |
| 60-minute endurance and resource sampling | NOT RUN |
| Further fault injection after the covered compositor lifecycle/init, Settings-control listener init, and shared-memory paths | INCOMPLETE; later compositor init stages, descriptor exhaustion, accept/read/write EINTR/EAGAIN and short I/O, and fork/exec failures remain open |
| Protected acceptance | NOT RUN; launcher and historical evidence untouched |

**Offline stabilization: INCOMPLETE. Runtime readiness: NOT VERIFIED. Release readiness: NOT READY. Protected acceptance: NOT RUN.** The immediate runtime blocker is the environment's denied mount operation for pacstrap. The shell TSan and direct NVIDIA EGL/libdbus LSan failures remain separate unresolved issues. The ISO build failure log remains from source `1befb75`; later commits were test-only and did not change runtime binaries. Resume by arranging a project-compatible isolated build environment that can perform the mount/chroot operations required by Archiso; then rebuild from the recorded current source revision and run the planned offline-network QEMU campaign. Do not attribute any future runtime evidence to this source unless its revision matches the build metadata.

## Pass 5 stabilization exit criteria

These are finite acceptance gates for a reliable development foundation, not proof that the whole operating system contains no defects. The gates are conjunctive: an unrun or failed mandatory gate keeps stabilization INCOMPLETE. Every result must be tied to the same canonical source revision.

| Gate | Mandatory pass condition | Current status |
| --- | --- | --- |
| Reproducible development ISO | Build twice from separate clean build directories using the same source commit, development profile, package/dependency provenance, and configuration. Both builds complete and produce valid ISOs with matching SHA-256 hashes. Retain build logs, manifests, and hashes. This is not a release ISO. | **NOT RUN / BLOCKED**; no ISO exists. Archiso is absent from the current host; the retained mapped-namespace attempt failed mounting `/proc` for pacstrap. |
| BIOS and UEFI boot | Boot the candidate ISO successfully in disposable QEMU for at least three cold starts per firmware (SeaBIOS and OVMF), with guest networking disabled. Record firmware, command, boot completion, and shutdown evidence. | **NOT RUN** |
| Graphical desktop startup | In each firmware path, reach the normal graphical session on three consecutive starts; compositor, shell, and Settings supervisor report ready within 120 seconds, without startup crash or fatal error. Retain logs and display evidence. | **NOT RUN** |
| Core window management | Record successful client map/launch, focus transfer, move, resize, maximize, fullscreen, close, workspace switch, and transient/dialog placement on each firmware path. No lost client, compositor crash, or stuck state. | **NOT RUN** |
| Settings supervisor recovery | In the guest, force-stop the Settings service and verify supervisor restart and control readiness; exercise queue saturation/expiry and client disconnect cleanup. Complete three stop/recover cycles and one saturation/recovery cycle with no stale descriptors, blocked control plane, or manual reboot. | **NOT RUN**; offline supervisor tests are PASS 4/4 but are not guest runtime evidence. |
| Endurance | Keep the graphical session active for 60 continuous minutes while repeating core window operations and Settings control activity. After a 5-minute warm-up, sample compositor, shell, and supervisor RSS and descriptor counts once per minute. Require no crash/hang, final descriptor count no more than two above warm-up, and RSS growth no greater than the larger of 10% or 32 MiB per process. Preserve samples and event logs. | **NOT RUN** |
| Confirmed application defects | No open confirmed Critical or High severity defect attributable to Seyrix application code. Close only with reproducer-backed fix and regression evidence, or documented counterevidence and review; record severity and ownership rationale. | **INCOMPLETE**; sanitizer attribution remains open as recorded below. |
| Sanitizer findings | Inventory each distinct signature with exact target/toolchain, reproduction status, stack, ownership evidence, and disposition. For each unresolved signature, allow at most two focused reproduction/control rounds and one independent review before a recorded decision: fix confirmed application defects; document/report substantiated dependency findings or mitigation; or retain an unresolved residual with named owner, impact, rationale, and review date. A residual is not “harmless”; blanket suppressions cannot convert FAIL to PASS. No confirmed Critical/High application finding may be accepted as residual. | **INCOMPLETE**; direct NVIDIA EGL/libdbus LSan (1,254 bytes) and shell TSan (3/5) remain FAIL/unresolved. Isolated controls support but do not prove dependency attribution. |
| Risk-ranked fault injection | Maintain a scenario matrix with severity/likelihood, coverage, result, and rationale. Deterministic tests cover every Critical/High scenario in startup/teardown, resource ownership, IPC, and recovery, plus the ten highest-ranked Medium scenarios. Defer lower-ranked scenarios only with explicit reason, owner, and revisit trigger. No open Critical/High scenario may lack a regression or documented verified control. | **INCOMPLETE**; lifecycle, shared-memory, and Settings listener failures are covered; later init stages, descriptor exhaustion, EINTR/EAGAIN, short I/O, and fork/exec remain open and unranked. |
| Canonical revision and controlled acceptance | Select one final source commit after fixes; require a clean tree and retain its full SHA, candidate tag, build/dependency manifest, ISO hash, test logs, and runtime evidence as one acceptance record. A reviewer verifies evidence-to-revision links. Keep protected acceptance separate; invoke its launcher only under explicit operator authorization. Do not merge, push, promote, or overwrite historical evidence as part of stabilization. | **NOT RUN**; `af5a35b3cd2e4393e77b197ed1255186cc05051c` is the retained Pass 5 candidate, not the final accepted revision. |

### Builder intervention checkpoint

The current host is Linux Arch kernel `7.3.5-arch1-1`, running as UID 1000 with `CapEff=0`. `unshare --user --map-root-user --mount` succeeds, but `mkarchiso` and `pacstrap` are not installed on this host. The retained mapped-namespace log shows `mount .../proc: permission denied` followed by pacstrap chroot setup failure. An operator must provision a project-compatible isolated Archiso builder that has the required tools and can perform Archiso chroot mount operations (for example, a dedicated privileged Linux builder or VM). Preserve dependency verification and isolated build/artifact roots, use the development profile, and retain existing `/var/tmp/seyrix-pass5-*` evidence. Do not repeat the same denied mount path here or claim the environment is fixed until a build succeeds. After provisioning, resume from the verified candidate and rerun both clean builds before QEMU.

The accepted Phase 2D.4 proposal remains preliminary and available for later implementation: C17/wlroots, GTK4 for ordinary application interfaces, Cairo/Pango for purpose-built shell rendering, centralized versioned Seyrix Aero tokens, build-time styling adapters, frame-synchronized compositor animations, no Chroma theme, and no unnecessary custom GUI toolkit or wholesale language migration. **Phase 2D.4 implementation remains deferred until all stabilization gates and controlled acceptance are complete.**

## Pass 5 native Arch host checkpoint — 2026-11-26

The retained source worktree `/var/tmp/seyrix-pass5-runtime-worktree` was verified clean at `af5a35b3cd2e4393e77b197ed1255186cc05051c`. The current machine is a native Arch Linux host, and `archiso 92-1` plus `arch-install-scripts 32-1` are installed; `/usr/bin/mkarchiso` is present. The earlier denied `/proc` mount result above remains the result of that earlier restricted user-namespace attempt and is not overwritten by this host check.

The candidate build and runtime toolchain is still incomplete on the host: Meson, `wlroots0.20`, `wlr-protocols`, QEMU system x86, OVMF, and Expect are absent from the installed package database. Their package records are available from the configured `extra` repository. `/var/tmp` is on Btrfs with 745,937,227,776 bytes available at inspection. Existing `/var/tmp/seyrix-pass5-*` artifacts and audit evidence were left in place. No packages were installed during this inspection.

The builder requires effective root privileges and Archiso mount/chroot operations. **Isolated mount/chroot preflight: NOT RUN; pending operator execution in a regular terminal. ISO build: NOT RUN; pending dependency provisioning and the preflight.** No ISO, checksum, or QEMU runtime evidence exists from this checkpoint. Keep the source pinned to the retained candidate, use new isolated artifact directories, and preserve the prior build logs. Protected acceptance remains NOT RUN.

## Pass 5 POSIX feature-test fix — 2026-11-26

The native release build exposed a test-target build failure in `compositor-window-scene-refs-test`: production `desktop/compositor/src/window.c` includes `<time.h>` and calls `clock_gettime(CLOCK_MONOTONIC)`, while the C17/Werror test target omitted the project's existing `-D_POSIX_C_SOURCE=200809L`. A clean GCC 16.2.1 / Meson 1.12.1 release build reproduced the implicit declaration and undefined `CLOCK_MONOTONIC`. The production executable and `compositor-toplevel-lifecycle-failure-test`, the other targets compiling this source, already define that macro.

The fix adds `-D_POSIX_C_SOURCE=200809L` only to `window_scene_refs_test` `c_args` in `desktop/compositor/meson.build`. The full fresh release compositor build and Meson test suite then **PASSed 12/12**, with `qemu_acceptance_hooks=false`. Reproduction evidence: `/var/tmp/seyrix-pass5-window-scene-repro-20261126T211000Z`; verification evidence: `/var/tmp/seyrix-pass5-window-scene-verify-20261126T211500Z`.

The resulting clean source revision is `28ec0b11faf4e278607968c5f622fecbc142a063`, retained by the new annotated tag `audit/runtime-pass5-candidate-af5a35b3-posixfix`. The original `audit/runtime-pass5-candidate` tag remains unchanged at `af5a35b3cd2e4393e77b197ed1255186cc05051c`. This source/build fix does not establish image or runtime success: ISO build and QEMU remain **NOT RUN**, and the earlier failed ISO build logs and evidence remain preserved. The next build must record the new full revision and tag.
