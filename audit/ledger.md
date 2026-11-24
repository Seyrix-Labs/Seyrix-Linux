# Comprehensive Audit Ledger

**Status:** INCOMPLETE — Pass 2 recovered the build and offline test toolchain in an isolated prefix, expanded source review, and fixed four additional confirmed defects. Full graphical/runtime verification, snapshot-preflight reconciliation, and release-policy work remain outstanding.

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
| Protocol-probe strict compile | NOT RUN | PASS with generated xdg-shell/xdg-decoration bindings |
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
| ShellCheck | NOT RUN (tool absent) | FAIL; exit 1 with 8 warning sites in existing scripts (SC2054 ×4, SC2155 ×1, SC2034 ×3) |
| Tcl completeness | NOT RUN (tool absent) | PASS; `.exp` and `.tcl` files were syntactically complete |
| Fuzzing, compositor runtime sanitizers, allocation fault injection | NOT RUN | NOT RUN; unit sanitizers do not cover compositor/runtime lifetimes |

An exploratory direct compile without `-D_POSIX_C_SOURCE=200809L` reported `mkdtemp` undeclared. This is non-actionable: it omitted a flag already supplied by the established Meson target in `desktop/compositor/meson.build`. No source change was retained for this observation.

## Findings and disposition

### Fixed on the audit branch

| ID | Severity | Subsystem | Root cause and evidence | Correction / verification |
| --- | --- | --- | --- | --- |
| AUD-SEC-001 | P1 | Headless integration harness | Baseline `wait_for()` passed shell text to `eval`; the text embedded `log`, derived from `SEYRIX_HEADLESS_ROOT`, inside quotes. A crafted quote/command path executed a proof command when the harness ran as root. | Replaced string evaluation with named predicate functions in `tests/headless-integration.sh`; added `tests/headless-wait-safety-regression.sh`. Regression PASS; worker reproduced the baseline execution. |
| AUD-SEC-002 | P1 | QEMU lock / artifact integrity | Baseline `tests/qemu-lock.sh` opened a predictable shared `/tmp` lock with `>`; shell redirection followed symlinks and truncated their target before locking. Reproduced from the baseline Git blob: a temporary target changed from `preserve-me` to empty. | Added `tests/qemu-lock-open.py` using `O_NOFOLLOW`, regular-file/single-link and effective-UID owner checks, trusted ancestor validation, safe directory creation, `flock` timeout, and controlled descriptor inheritance. Owner records use a temporary file and atomic replacement. `tests/qemu-lock-regression.sh` PASS; snapshot checks now compare helper and lock script SHA-256 to reviewed source. Disposable matching snapshot PASS; altered-helper negative control rejected. |
| AUD-INFRA-001 | P2 | QEMU lock timeout handling | Bash arithmetic overflow allowed extremely long digit strings in `SEYRIX_QEMU_LOCK_TIMEOUT_SEC` to wrap below zero and pass the nominal 0–3600 check, permitting an effectively unbounded wait. | Shell parsing now strips leading zeroes and bounds digit count before arithmetic; Python validates its timeout input and range independently. Regression rejects `3601` and a huge value at both entry points, accepts `0008`, and checks owner validation. Targeted lock regression PASS. |
| AUD-COR-001 | P2 | Wayland protocol probe | `wl_shm_create_pool()` result was not checked before passing it to `wl_shm_pool_create_buffer()`; allocation/proxy failure could lead to a null dereference and leave the mapped region/fd open. | Added null check and releases mapping/fd in `desktop/protocol-probe/src/probe.c`. Strict GCC C17 compile with generated protocol bindings PASS. Deterministic allocation-failure regression was not available. |
| AUD-COR-002 | P2 | Compositor transient workspace assignment | `handle_new_toplevel` assigns a new child to the active workspace before the client sends the separate `xdg_toplevel.set_parent` request. The compositor had no `set_parent` listener, so a child created before parenting remained detached from its parent's workspace. A new regression constructs the request order and failed before the fix. | Added a `set_parent` listener and workspace rehome logic in `desktop/compositor/src/workspace.c`; the test now passes. Red/green test evidence recorded. Commits `278221d` (test), `e3c0f6a` (fix). Parent movement after an already-established relationship remains an open contract question, not a counted defect. |
| AUD-COR-003 | P2 | Compositor scene/resource lifetime | If `seyrix_window_state_attach()` allocation failed, `handle_new_toplevel` destroyed the scene and freed its window while `xdg_toplevel->base->data` still referenced the freed surface tree and `scene_tree->node.data` still referenced the freed window. | Added `seyrix_window_clear_scene_refs()` and use it before scene destruction on this path and normal teardown. A focused regression checks clearing only references owned by the window. Commit `058433b`. Deterministic allocator failure injection remains NOT RUN. |
| AUD-COR-004 | P2 | Panel status/workspace-selection send handling | Both compositor `send_workspace()` and desktop-shell `send_workspace_selection()` checked `errno` after any non-full send, including a positive short send, so stale `EAGAIN` could incorrectly classify an incomplete send as retryable success. Clang static analysis reported the unchecked `errno` read. | Both endpoints now use `desktop/common/socket-send.h`; would-block classification requires a negative send result. The shared policy test covers short-send plus stale error values. Clang analysis of both client paths is clean. Commits `b351daf` (test), `3b399de` (compositor fix), `7056ec3` (shared policy and desktop-shell fix). |
| AUD-COR-005 | P2 | Compositor partial-initialization cleanup | `seyrix_server_finish()` unconditionally called `seyrix_popup_finish()`, but `server->popups` is initialized only by `seyrix_popup_init()`. A new cleanup regression reproduced a SIGSEGV when finish ran on a zero-initialized server after partial/failed initialization. | `seyrix_popup_finish()` now guards a null server and uninitialized list pointers. The regression is `tests/compositor-popup-cleanup-test.c`; it reproduced the crash before the fix. Commits `45c3b8a` (regression), `590efd8` (fix). Native GCC, Clang, ASan+UBSan+LSan, and TSan compositor suites each passed 6/6 after the fix; runtime integration remains NOT RUN. |

### Known security posture / not changed

The root entry in `config/archiso/airootfs/etc/shadow` has an empty password, and the MOTD documents local-console root login. This is an intentional, documented development live-image behavior with a temporary overlay and no SSH package. Review found that build scripts stage the same Archiso base and no release-specific profile or build-time assertion reliably prevents this setting from reaching a release image. This is a confirmed release-policy guard gap; the dev console behavior was preserved, and the gap remains unremediated pending an explicit release policy.

### Cross-branch Settings finding and status

The Settings supervisor is not in the selected baseline commit. The retained PID 8248 attempt did not identify which strict predicate failed. The newer `origin/codex/phase2d3b5-system-settings` head (`c3b1eeb`) changes the guest helper to poll up to 150 seconds for the exact launched PID's startup marker and then mapped/IPC evidence; the source appears to address a one-shot timing race. The helper SHA-256 reviewed in Pass 2 is `6acbf7be712dafa05239f187bc3dd60a36eba8c3c22fc68ea8b39e9af4e18995`. Bash syntax passed. The supervisor/policy/control/Wayland probe suite from that branch built and passed 3/3 in a temporary export, but this does not runtime-verify the recovery helper against the image. No production supervisor recovery fix was found in `c3b1eeb`; Phase 2D.3B.5 remains INCOMPLETE.

## Coverage matrix

| Subsystem | Review status | Verification status | Notes |
| --- | --- | --- | --- |
| Compositor startup/shutdown, windows, input, outputs, workspaces, layout/config | Reviewed; four additional lifecycle/workspace/send findings fixed | Partially verified | GCC/Clang full compositor builds; native, ASan+UBSan+LSan, and TSan unit suites 6/6. No compositor runtime, fuzzing, or allocation-failure injection. |
| Desktop shell and protocol probe | Reviewed | Partially verified | Full native Meson builds PASS; panel send policy regression PASS; graphical runtime NOT RUN. |
| Settings supervisor | Cross-branch review and offline tests | Partial | Supervisor suite PASS 3/3; newer guest recovery helper syntax PASS, recovery behavior runtime-unverified. |
| Build and packaging | Reviewed; staged build dependencies locally | Partially verified | Meson GCC/Clang builds PASS; `mkarchiso` and ISO generation NOT RUN. |
| QEMU/Expect harnesses | Reviewed | Partially verified | Lock and wait regressions PASS, Tcl completeness PASS, ShellCheck FAIL with warnings. QEMU version recorded; guest campaigns NOT RUN. |
| Security trust boundaries | Reviewed | Partially verified | Root-console release guard gap confirmed; development behavior preserved. No production release guard was added. |
| Historical acceptance evidence | Preserved / limited review | NOT RUN | Protected candidate/evidence unchanged; no launcher or runtime campaign invoked. |

## Remaining questions and limitations

- Contract gap, not counted as a defect: whether already-parented transient children should follow a later parent workspace move is unspecified in current docs/tests. The new regression covers late `set_parent` assignment only.
- Full compositor runtime, graphical/headless integration, QEMU acceptance, fuzzing, actual allocation fault injection, ISO generation, and release-candidate verification remain NOT RUN.
- ShellCheck ran and exited 1 on eight warning sites; these were reviewed but not changed as part of this pass.
- GCC analyzer's workspace null-dereference warning was reviewed as a false positive under the internal invariant that focused window and active workspace belong to the same server. Clang reported unrelated dead-store warnings in `decoration.c` and `geometry.h`; no correctness defect was established.
- The Settings recovery correction on the newer remote branch has no QEMU/runtime verification.
- The recurring acceptance-preflight exact-input mismatch remains unresolved: current checkout lacks `tests/qemu-graphics-preflight.sh` and `build/retention.sh`; retained November 16 evidence reports that the helper tested did not match the diagnostic snapshot and a required snapshot regression was missing. No protected snapshot was changed or run.
- The build guide now lists the Arch `python` package because `qemu-lock.sh` requires `python3`.

## Changed files and Git status

Production and test files changed across the audit campaign: `desktop/protocol-probe/src/probe.c`, `desktop/common/socket-send.h`, `desktop/compositor/src/seyrix.h`, `desktop/compositor/src/window.c`, `desktop/compositor/src/workspace.c`, `desktop/compositor/src/shell.c`, `desktop/compositor/src/shell.h`, `desktop/compositor/src/popup.c`, `desktop/compositor/meson.build`, `desktop/shell/src/main.c`, `desktop/shell/meson.build`, `tests/compositor-transient-workspace-test.c`, `tests/compositor-window-scene-refs-test.c`, `tests/compositor-shell-send-policy-test.c`, `tests/compositor-popup-cleanup-test.c`, `tests/headless-integration.sh`, `tests/headless-wait-safety-regression.sh`, `tests/qemu-lock.sh`, `tests/qemu-lock-open.py`, `tests/qemu-lock-regression.sh`, and `tests/qemu-graphics-snapshot-permissions-regression.sh`. Documentation also includes `docs/build-guide.md`, this ledger, and `audit/report.md`.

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

The audit branch remains isolated and unmerged/unpushed. Full-build and runtime verification are still incomplete.

Codex Security Standard scan completed for baseline `9e81c43` with four findings (two high, two medium). The account advisory returned `not_granted`; the source review and report are retained locally.

## Resume checklist

1. On resume, review the eight Pass 2 commits and confirm the worktree state; documentation updates may remain uncommitted.
2. Add a reproducible test for parent workspace moves if project contract is clarified; review Settings concurrency and child-process shutdown concerns before considering fixes.
3. Reconcile the preflight snapshot's exact staged helper hashes and missing support scripts in a disposable audit snapshot; do not invoke the protected launcher.
4. Continue compositor lifecycle, IPC/resource, and release-profile review; record any new confirmed defect before fixing it.
5. Any new ISO or QEMU runtime campaign remains outside this pass. Preserve Phase 2D.3B.5 and keep audit status INCOMPLETE until planned coverage and required verification are complete.
