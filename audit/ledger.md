# Comprehensive Audit Ledger

**Status:** INCOMPLETE — source review and targeted fixes are recorded; full build and runtime verification remain blocked by host dependencies.

## Baseline and isolation

- Baseline revision: `9e81c43cbe440d1149de5d5cef8d2f6661dc81b8` on `phase2d1-hybrid-window-management`.
- Baseline worktree: clean.
- Audit branch: `audit/comprehensive-stabilization`.
- Audit worktree: `/var/tmp/seyrix-linux-audit-20261124`.
- Historical worktree entries pointed to missing paths and were left untouched.
- The Phase 2D.3B.5 acceptance launcher was not invoked. Its candidate ISO and historical evidence were not read for execution, changed, or promoted. Phase 2D.3B.5 remains INCOMPLETE.

## Environment and baseline

Host: Linux x86_64, user `quake` (UID 1000), 2026-11-24. Available tools included GCC 16, Clang, Ninja, `pkg-config`, `wayland-scanner`, Python 3, and Wayland client/server development packages. Missing: Meson, wlroots 0.20, `mkarchiso`, ShellCheck, Expect, Tcl, and QEMU. The user is not root.

| Check | Baseline result | Final targeted result |
| --- | --- | --- |
| Bash syntax (`bash -n build/*.sh tests/*.sh`) | PASS | PASS |
| Python syntax (`py_compile`) | PASS | PASS |
| Strict C17 standalone compile without feature macro | Exploratory FAIL for undeclared `mkdtemp`; this invocation omits the established Meson target's feature macro and is not a project test failure | NOT APPLICABLE; no standalone portability change retained |
| Window-management C unit | PASS with `-D_POSIX_C_SOURCE=200809L`, ASan+UBSan, leak detection | PASS with `-D_POSIX_C_SOURCE=200809L` and ASan+UBSan |
| GCC `-fanalyzer` (`layout-engine.c`, `wm-config.c`) | NOT RUN | PASS, exit 0, no diagnostics |
| Protocol-probe strict compile | NOT RUN | PASS with generated xdg-shell/xdg-decoration bindings |
| Headless wait injection regression | NOT RUN | PASS |
| QEMU lock regression | NOT RUN | PASS; rejects `3601` and huge timeout values at shell/Python entry points, accepts normalized `0008`, and validates lock owner |
| Snapshot consistency fixture | NOT RUN | PASS for matching helper/lock source; altered-helper negative control rejected |
| Meson build and tests | BLOCKED / NOT RUN | BLOCKED / NOT RUN (Meson and wlroots 0.20 unavailable) |
| ISO build | BLOCKED / NOT RUN (`mkarchiso` absent; host is non-root) | BLOCKED / NOT RUN |
| QEMU / Expect acceptance | NOT RUN (tools absent) | NOT RUN; protected launcher prohibited |
| ShellCheck / Tcl validation | NOT RUN (tools absent) | NOT RUN |
| TSAN, fuzzing, full compositor ASan/UBSan | NOT RUN | NOT RUN |

An exploratory direct compile without `-D_POSIX_C_SOURCE=200809L` reported `mkdtemp` undeclared. This is non-actionable: it omitted a flag already supplied by the established Meson target in `desktop/compositor/meson.build`. No source change was retained for this observation.

## Findings and disposition

### Fixed on the audit branch

| ID | Severity | Subsystem | Root cause and evidence | Correction / verification |
| --- | --- | --- | --- | --- |
| AUD-SEC-001 | P1 | Headless integration harness | Baseline `wait_for()` passed shell text to `eval`; the text embedded `log`, derived from `SEYRIX_HEADLESS_ROOT`, inside quotes. A crafted quote/command path executed a proof command when the harness ran as root. | Replaced string evaluation with named predicate functions in `tests/headless-integration.sh`; added `tests/headless-wait-safety-regression.sh`. Regression PASS; worker reproduced the baseline execution. |
| AUD-SEC-002 | P1 | QEMU lock / artifact integrity | Baseline `tests/qemu-lock.sh` opened a predictable shared `/tmp` lock with `>`; shell redirection followed symlinks and truncated their target before locking. Reproduced from the baseline Git blob: a temporary target changed from `preserve-me` to empty. | Added `tests/qemu-lock-open.py` using `O_NOFOLLOW`, regular-file/single-link and effective-UID owner checks, trusted ancestor validation, safe directory creation, `flock` timeout, and controlled descriptor inheritance. Owner records use a temporary file and atomic replacement. `tests/qemu-lock-regression.sh` PASS; snapshot checks now compare helper and lock script SHA-256 to reviewed source. Disposable matching snapshot PASS; altered-helper negative control rejected. |
| AUD-INFRA-001 | P2 | QEMU lock timeout handling | Bash arithmetic overflow allowed extremely long digit strings in `SEYRIX_QEMU_LOCK_TIMEOUT_SEC` to wrap below zero and pass the nominal 0–3600 check, permitting an effectively unbounded wait. | Shell parsing now strips leading zeroes and bounds digit count before arithmetic; Python validates its timeout input and range independently. Regression rejects `3601` and a huge value at both entry points, accepts `0008`, and checks owner validation. Targeted lock regression PASS. |
| AUD-COR-001 | P2 | Wayland protocol probe | `wl_shm_create_pool()` result was not checked before passing it to `wl_shm_pool_create_buffer()`; allocation/proxy failure could lead to a null dereference and leave the mapped region/fd open. | Added null check and releases mapping/fd in `desktop/protocol-probe/src/probe.c`. Strict GCC C17 compile with generated protocol bindings PASS. Deterministic allocation-failure regression was not available. |

### Known security posture / not changed

The root entry in `config/archiso/airootfs/etc/shadow` has an empty password, and the MOTD documents local-console root login. This is an intentional, documented development live-image behavior with a temporary overlay and no SSH package. It remains a security and release-policy risk for any image used outside an isolated development context; it was not changed because doing so would alter an intentional development workflow. Revisit before any production release.

### Cross-branch Settings finding and status

The Settings supervisor is not in the selected baseline commit. Read-only review of the local `codex/phase2d3b5-system-settings` branch found a P2 test timing defect: the recovery helper sampled the supervisor's launch marker, process identity, and application startup marker once, so a valid child could be checked before its exec/start marker appeared. The retained PID 8248 run does not prove this was the only failed predicate. The newer `origin/codex/phase2d3b5-system-settings` head (`c3b1eeb`) polls for startup and validates the exact PID, but that change was not executed here, was not integrated into this audit branch, and remains runtime-unverified. Do not treat Phase 2D.3B.5 as complete.

## Coverage matrix

| Subsystem | Review status | Verification status | Notes |
| --- | --- | --- | --- |
| Compositor startup/shutdown, windows, input, outputs, workspaces, layout/config | Reviewed | Partially verified | Pure layout/config analyzer and window-management unit ran. No full wlroots build/runtime. No additional actionable defect confirmed. |
| Desktop shell and protocol probe | Reviewed | Partially verified | Protocol probe strict compilation PASS; no graphical runtime. |
| Settings supervisor | Partial, later branch | NOT RUN | Historical helper race reviewed; newer remote fix not run. No production changes on Settings branch. |
| Build and packaging | Reviewed | BLOCKED | Script/config review only; Meson, wlroots, mkarchiso unavailable. No ISO produced. |
| QEMU/Expect harnesses | Reviewed | Partially verified | Lock/wait/snapshot regression coverage PASS. QEMU, Expect, Tcl, and protected acceptance not run. |
| Security trust boundaries | Reviewed | Partially verified | Independent read-only security reviewer plus targeted reproductions. No other confirmed findings reported. Empty-password console posture documented above. |
| Historical acceptance evidence | Preserved / limited review | NOT RUN | No candidate/evidence modifications; full evidence provenance cannot be revalidated in this host session. |

## Remaining questions and limitations

- Suspected, unverified: moving a parent window between workspaces may leave transient xdg-toplevel children in the original workspace. No fix was made without a runtime reproducer and regression seam.
- Full build, Meson tests, ISO generation, graphical/headless compositor integration, QEMU acceptance, Expect/Tcl syntax, ShellCheck, ThreadSanitizer, fuzzing, and release-candidate verification remain NOT RUN or BLOCKED by missing tools/environment.
- The protocol pool allocation failure path has no deterministic fault-injection regression.
- The Settings recovery correction on the newer remote branch has no runtime verification in this audit.
- The build guide now lists the Arch `python` package because `qemu-lock.sh` requires `python3`.

## Changed files and Git status

Production and test files changed: `desktop/protocol-probe/src/probe.c`, `tests/headless-integration.sh`, `tests/headless-wait-safety-regression.sh`, `tests/qemu-lock.sh`, `tests/qemu-lock-open.py`, `tests/qemu-lock-regression.sh`, and `tests/qemu-graphics-snapshot-permissions-regression.sh`. Documentation changed: `docs/build-guide.md`, this ledger, and `audit/report.md`.

Atomic audit commits:

- `711fd21` — protocol-probe pool allocation failure handling.
- `0f7266e` — headless readiness injection fix and regression.
- `caa442e` — QEMU lock path, timeout, owner, and snapshot hardening.
- `1ba124d` — audit documentation and Python dependency note.
- `7075b57` — record the final isolated commit history.

The audit branch remains isolated and unmerged/unpushed. Full-build and runtime verification are still incomplete.

Codex Security Standard scan completed for baseline `9e81c43` with four findings (two high, two medium). The account advisory returned `not_granted`; the source review and report are retained locally.

## Resume checklist

1. On resume, review the existing commit diffs and confirm the worktree is clean.
2. Record the final Codex Security scan state and reconcile it with this report.
3. When an Arch build host with Meson, wlroots 0.20, mkarchiso, QEMU, Expect, and Tcl is available, run full build/tests and request a separately scoped controlled acceptance proposal if needed. Do not consume Phase 2D.3B.5 authorization.
