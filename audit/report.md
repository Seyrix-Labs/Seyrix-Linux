# Seyrix-Linux Comprehensive Audit Report

**Audit status: INCOMPLETE.** Four baseline defects were corrected on the isolated audit branch. Targeted verification passed. Full project build, integration testing, ISO build, and QEMU acceptance could not run on this host. This report records verified results and remaining limits; it does not claim the codebase is bug-free.

## Executive summary

The audit began from clean commit `9e81c43cbe440d1149de5dcef8d2f6661dc81b8` (`phase2d1-hybrid-window-management`) and uses isolated branch `audit/comprehensive-stabilization` in `/var/tmp/seyrix-linux-audit-20261124`.

The review found and fixed two high-severity test-harness security defects: shell command injection through `eval` in the root-run headless test, and symlink-based arbitrary file truncation through the predictable QEMU lock path in shared `/tmp`. It also corrected QEMU lock timeout overflow, added lock-file owner validation, and added a missing allocation-failure check and cleanup in the Wayland protocol probe. Regression checks for wait predicates, lock validation/behavior, and prepared snapshot helper/source hashes passed.

The development ISO retains a documented empty root password for local-console access. This is treated as an intentional development-image security posture, not as an unreviewed fix target; it is unsuitable for production without a deliberate policy change. A historical Settings recovery helper had a timing-related false-failure risk; a newer remote branch contains a polling correction, but neither this correction nor Phase 2D.3B.5 runtime behavior was validated here.

**Release-readiness: NOT READY for production or acceptance completion.** Full build and runtime evidence are missing, the Settings change is unverified, and Phase 2D.3B.5 remains INCOMPLETE. The existing candidate ISO and historical evidence were not changed, and the protected acceptance launcher was not invoked.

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

Available: GCC 16, Clang, Ninja, `pkg-config`, `wayland-scanner`, Python 3, and Wayland client/server development packages. Missing: Meson, wlroots 0.20, `mkarchiso`, ShellCheck, Expect, Tcl, and QEMU. The host user is non-root. Therefore the established Meson build, ISO build, and QEMU/Expect acceptance workflows were not run.

### Audit coverage

| Subsystem | Review | Verification | Result |
| --- | --- | --- | --- |
| Compositor lifecycle, input, windows, outputs, workspace and layout state | Source review of compositor implementation and pure layout/config modules | GCC `-fanalyzer`; ASan+UBSan window-management unit compiled with `-D_POSIX_C_SOURCE=200809L` | No additional confirmed actionable defect. Full wlroots runtime remains NOT RUN. |
| Shell and Wayland protocol probe | Source review | Strict C17 compile of probe with generated xdg-shell and xdg-decoration bindings | Pool-allocation failure handling corrected; runtime NOT RUN. |
| Settings supervisor and recovery harness | Read-only review of local and remote branch history plus retained investigation documentation | QEMU/Expect unavailable | Historical timing false-negative identified; remote polling correction not runtime-verified. |
| Build and packaging | Build scripts, Archiso profile and dependency declarations reviewed | Tool availability/preflight only | Full build and ISO generation BLOCKED / NOT RUN. |
| QEMU and shell test infrastructure | Shell, Python, lock, wait, evidence and snapshot test paths reviewed | Targeted regression scripts and disposable snapshot fixture | Targeted checks PASS, including timeout overflow/normalization and lock ownership; actual QEMU/Expect run NOT RUN. |
| Security boundaries and image configuration | Independent read-only security review plus focused source-to-sink validation | Reproduced baseline lock truncation; headless injection reproduced by assigned reviewer | Two harness vulnerabilities fixed; empty-password console risk retained and documented. |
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

### Non-actionable exploratory observation

A direct strict C17 compile without a feature-test macro reported an implicit `mkdtemp` declaration. This was not a defect in the project's established test target: `desktop/compositor/meson.build` passes `-D_POSIX_C_SOURCE=200809L`. The test was compiled and run under ASan+UBSan with that Meson flag supplied explicitly. No code change was retained.

## Security posture

### Empty-password root console

`config/archiso/airootfs/etc/shadow` has an empty root password field, and `config/archiso/airootfs/etc/motd` documents passwordless local-console root login. This permits a person with access to the machine or VM console to obtain root in the live environment. The image is explicitly a development image with a temporary overlay, and SSH is not included. The behavior is intentional and documented; this audit records it as a release-policy risk and did not change it. Any production-oriented image needs a separate root authentication policy.

### Other security review

An independent read-only security reviewer examined image credentials, user/session configuration, build profiles, and selected compositor/shell entry points. No other confirmed source credential, authorization, path traversal, or input-handling vulnerability was reported. This is scoped evidence, not a claim that every possible attack surface is free of defects.

The Codex Security Standard scan completed on the baseline revision with four findings: two high and two medium. The scan includes the two fixed harness vulnerabilities, the bounded-timeout defect, and the documented development-image root-console posture. The account access advisory returned `not_granted`; the scan completed, but protected results may not be displayable in some account views.

## Settings recovery review

The local `codex/phase2d3b5-system-settings` branch had a P2 recovery-test timing issue: the helper sampled the launch event, process identity, and Settings startup event once. A child can be launched before it has completed exec and emitted its startup marker, so the harness can reject a valid child prematurely. The retained PID 8248 evidence does not establish whether this was the sole failed predicate.

The newer `origin/codex/phase2d3b5-system-settings` revision (`c3b1eeb`) adds polling and exact-PID startup validation. The change was read-only reviewed, not applied to this audit branch, and not executed because QEMU/Expect are unavailable. Accordingly, it is a known historical harness defect with a newer apparent correction, but runtime verification remains INCOMPLETE. No Phase 2D.3B.5 acceptance launcher was invoked.

## Unresolved and suspected issues

- **Suspected, not confirmed:** moving a parent window between workspaces may leave its transient xdg-toplevel children in the original workspace. The compositor reviewer found no existing regression seam and did not make a speculative fix.
- Settings recovery timing correction on the newer remote branch requires runtime verification.
- The protocol-probe null-allocation path lacks deterministic fault injection.
- The intentionally empty root password must be revisited before production use.
- No additional actionable, reproducible defect was confirmed in the reviewed compositor, shell, configuration, packaging, or harness surfaces beyond those recorded above.

## Verification results

### PASS

- Baseline and final Bash syntax checks: `bash -n build/*.sh tests/*.sh`.
- Baseline and final Python syntax checks: `python3 -m py_compile` for repository test Python files.
- `git diff --check` after the targeted changes.
- Window-management C test compiled with strict warnings and ASan+UBSan, then ran successfully with leak detection enabled.
- GCC `-fanalyzer` on `desktop/compositor/src/layout-engine.c` and `desktop/compositor/src/wm-config.c`: exit status 0, no diagnostics.
- Protocol probe strict C17 compile with generated xdg-shell and xdg-decoration protocol bindings.
- `tests/headless-wait-safety-regression.sh`.
- `tests/qemu-lock-regression.sh`.
- Disposable sealed snapshot helper/lock hash check, including altered-helper negative control.

### FAIL (baseline, corrected)

- Baseline QEMU lock symlink reproduction demonstrated target truncation. This is a confirmed P1 security defect and is fixed in the audit worktree.

### Non-actionable exploratory observation

- Direct strict C17 compile of the window-management test without `-D_POSIX_C_SOURCE=200809L` failed because `mkdtemp` was undeclared. The Meson target already supplies this flag; the failure does not indicate a supported project build/test failure. The ASan+UBSan unit run used the flag explicitly.

### BLOCKED / NOT RUN

- Full Meson configure/build/tests: BLOCKED by missing Meson and wlroots 0.20.
- Archiso ISO generation: BLOCKED by missing `mkarchiso` and root-only build environment.
- Headless/graphical integration and QEMU suites: NOT RUN; QEMU unavailable.
- Phase 2D.3B.5 protected launcher and acceptance campaign: NOT RUN by explicit restriction.
- Expect/Tcl validation: NOT RUN; both tools unavailable.
- ShellCheck: NOT RUN; unavailable.
- AddressSanitizer/UBSan covered the standalone pure window-management test only. Full compositor sanitizers, ThreadSanitizer, fuzzing, and broader leak checks: NOT RUN.
- Physical hardware and multi-monitor validation: NOT RUN.

No test result above implies full release acceptance. The current host cannot verify system integration or an ISO artifact.

## Changed files

- `desktop/protocol-probe/src/probe.c`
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

The audit branch has not been merged or pushed. No release or ISO promotion occurred.

## Remaining technical debt and next steps

1. Review the final implementation and test diff centrally, then make atomic audit-branch commits.
2. Use an Arch build host with Meson and wlroots 0.20 to run the standard Meson build/tests and headless integration under the supported sanitizer configuration.
3. Run ShellCheck and Tcl/Expect syntax checks when those tools are available.
4. Add deterministic allocation failure injection for the Wayland pool path if a maintainable seam is available.
5. Validate the Settings recovery polling fix on a non-protected test fixture or in a separately authorized runtime campaign; preserve the existing Phase 2D.3B.5 candidate/evidence.
6. Resolve or document transient-child workspace migration behavior with a focused test before changing ownership semantics.
7. Before any production image, define a root console authentication policy and verify all user/service permissions.
8. Any new ISO or controlled QEMU acceptance campaign needs a separate scope and authorization; do not consume the outstanding Phase 2D.3B.5 acceptance authorization.
