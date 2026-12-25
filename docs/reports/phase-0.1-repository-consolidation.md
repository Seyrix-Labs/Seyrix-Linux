# Phase 0.1 repository consolidation

**Date:** 2026-12-16
**Scope:** Seyrix-Linux only
**Verdict:** **PARTIALLY COMPLETE**. The source candidate, development branches, and recovery work were preserved. A fresh ISO and matching graphical acceptance remain incomplete.

## 1. Executive summary

The Phase 0.1 development candidate starts at Phase 2D.2 final integration, `e05c66f0913c37a9009f5dafbd45e1326fef4cd1`. That revision preserves the Arch Linux foundation, the native Wayland compositor and shell, and their regression tests. Compositor, shell, and Wayland protocol probe builds and staged installs passed. The compositor passed 3/3 registered tests and the shell passed 5/5. Experimental System Settings, session supervisor, and stabilization changes are preserved in their own branches. The independent kernel project was outside the assignment.

## 2. Original repository and worktree state

The primary checkout started at `phase2d1-hybrid-window-management`, with no staged or tracked working-tree changes. Its only visible untracked project file was the [Phase 0.0 assessment](phase-0.0-linux-foundation-assessment.md). The original repository advertised 12 registered worktrees, four accessible and eight unavailable. The available detached Settings integration checkout was clean. The other detached registrations remained reachable from the respective named refs listed below.

| Registration | Original HEAD | Original worktree state |
| --- | --- | --- |
| Primary, `phase2d1-hybrid-window-management` | `9e81c43cbe440d1149de5d5cef8d2f6661dc81b8` | Untracked Phase 0.0 assessment |
| Windows Phase 2D.2 checkout, `phase2d3-system-settings` | `8368d5c9a1c641e15fae14a7d3264a6a7be58b7d` | Unavailable |
| Windows `codex/phase2d3b-rendering-diagnostics` | `68f2dc6aa3968889239fddcb030a258e6add1c7d` | Unavailable |
| Windows `codex/phase2d3b5-system-settings` | `dd0c9231fe576e34d61cfda6f6d73ed83e1a3103` | Unavailable |
| Windows Phase 2D.3B.5 agent checkout, detached | `f492c8cf44ac4ee44cad485f265d3fbc9c9dc615` | Unavailable, tip retained by SMP investigation ref |
| Windows `codex/phase2d3b5-smp-investigation` | `f492c8cf44ac4ee44cad485f265d3fbc9c9dc615` | Unavailable |
| WSL `phase2c-probe` | `07c901ffa6e376d35611bd7ad8df31fb070c6bd9` | Unavailable |
| WSL `phase2c-workspaces` | `8a51166dfda8f06f818ea0dff5c886bc0e88c8aa` | Unavailable |
| `/var/tmp/seyrix-linux-audit-20261124` | `13ff66099b43d9114b724150e17d689c4076da32` | Two modified tracked audit documents |
| `/var/tmp/seyrix-linux-settings-integration`, detached | `e2e9308fbd378a736c876d784ebb6b641c3adab0` | Clean, tip retained by existing audit preservation ref |
| `/var/tmp/seyrix-pass5-runtime-worktree` | `28ec0b11faf4e278607968c5f622fecbc142a063` | Eight modified tracked files |
| `/var/tmp/seyrix-phase2d3b5-retest-c3b1eeb`, detached | `c3b1eeb886cb0caf79da6b51015b3fe986590943` | Unavailable, tip retained by remote Settings ref |

The initial stash list was empty. No staged changes were found in the surviving linked-worktree indexes. One unavailable Windows registration had a recoverable directory copy in `/home/quake/Projects/Seyrix-Linux-Phase2D2`. Disk-only changes in the other seven registrations could not be inspected. Exact starting refs, registrations, reflogs, and statuses are kept locally in `.git/phase-0.1/`.

## 3. Discovered unsaved and unpushed work

- The primary checkout held the untracked Phase 0.0 report.
- Comprehensive stabilization had unstaged changes in `audit/ledger.md` and `audit/report.md`.
- Runtime Pass 5 had unstaged changes in the compositor layer-shell and shell handling, shell client, and five QEMU and Settings harness files.
- After refreshing the advertised refs, comprehensive stabilization had 28 commits absent from remote branch reachability, the detached Settings integration preservation branch had 26, and Runtime Pass 5 had 31. Counts are per-tip and overlap across the branches.
- The standalone Phase 2C probe and workspace branches each contain one unpublished commit. The accepted Phase 2D.2 tip was five commits ahead of its namesake remote branch and was reachable through later published Settings and diagnostic branches. Its position in those histories does not grant those later changes acceptance.
- Git's unreachable commit inventory included a pre-amend workspace implementation and a superseded Settings digest line. Both were assigned explicit recovery refs. Unreachable blobs and trees were retained locally.

- The separate Settings clone at `/home/quake/Projects/Seyrix-Linux-phase2d3b5` was on the published `c3b1eeb886cb0caf79da6b51015b3fe986590943` with an empty index and stash. It held five substantive tracked edits and two untracked files. The bulk of the 1,889 status rows came from checkout presentation. Seven Interix symlink stubs decoded to the exact tracked link targets. The Settings client trace regression was retained in Git, and the Bazzite machine setup report was retained locally.
- The Phase 2D.2 sibling copy pointed at the obsolete Windows Git directory. Comparing its tracked contents to that registration resolved line-ending and mode noise without finding substantive tracked edits. It held untracked Phase 2D.3 recovery evidence, including build manifests and QEMU records.
- An interrupted Settings source snapshot in `/var/tmp/seyrix-linux-audit-20261124-settings-source` differed from the detached integration tree in four files. Its empty harness placeholder was retained locally with the original tree.

## 4. Preservation and recovery

| Ref | Commit | Contents |
| --- | --- | --- |
| `codex/recovery/phase-0.1-audit-notes` | `e77dc2798397efec5ccce533b8175a1295e53d3d` | Both unstaged audit documents |
| `codex/recovery/phase-0.1-runtime-pass5-wip` | `cc27579d5b58302c4bb52874df86fd771947ab95` | Eight unstaged Runtime Pass 5 source and harness edits |
| `codex/recovery/phase-0.1-settings-digest-pre-rewrite` | `772282a69f427ede4d709c6c6a5061cd1c571d71` | Earlier documentation-only Settings digest history |
| `codex/recovery/phase-0.1-workspaces-pre-amend` | `cc5eb7a566b5a25a874c5feedaa46f395ccc3704` | Pre-amend workspace implementation |
| `codex/recovery/phase-0.1-settings-source-snapshot` | `c0a3f825480b77c5adfaf4d18f8c292c7e39b6de` | Four-file interrupted Settings source snapshot |
| `codex/recovery/phase-0.1-settings-clone` | `10496cdef26d11baf9b760cf0c82e168eaa467ba` | Five tracked Settings, harness and documentation edits plus the new trace regression |
| `codex/recovery/phase-0.1-orphaned-phase2d2-evidence` | `a29c9e30890a7e7afeae66b4199595cc40a542b0` | Selected historical checksums, inspection notes and QEMU result records |
| `audit/preservation/settings-integration-5fd06c1` | `e2e9308fbd378a736c876d784ebb6b641c3adab0` | Existing ref for the detached integration checkout |

The recovery commits were made through separate indexes and compared against their original worktree contents. The original modified worktrees and unavailable registrations were retained. `.git/phase-0.1/preservation-final.bundle` passed `git bundle verify`. The same directory holds the original Settings clone patch, both sibling archives, and their SHA-256 manifest. Raw QEMU evidence, firmware variables, and the machine-specific setup notes remain local. The settings clone and the orphaned Phase 2D.2 directory were left intact. Its companion files include binary-capable staged and unstaged patches and the Phase 0.0 report copy. Local build outputs and logs from the audit remain in their `/var/tmp/seyrix-*` trees. The retained Pass 5 ISO is under `/var/tmp/seyrix-pass5-priv-artifacts/`. Ignored historical evidence remains in its original checkout. Generated or machine-local material belongs in local artifacts.

## 5. Branch reconciliation

| Branch or lineage | Decision |
| --- | --- |
| `phase2d1-hybrid-window-management` | Preserve both the original local checkpoint and the published merge at `7c57a935367acd8c7865e76db977949986c3be0a`. The merge brought in Phase 2D.2 through `d73e7385d1d2a17b1ca4e5129a644f8e389ec6bf`, preceding final build fixes and acceptance on the local Phase 2D.2 tip. The Phase 2D.1 line also carries separate EGL diagnostics and historical records. |
| `phase2d2-desktop-shell` | Select `e05c66f0913c37a9009f5dafbd45e1326fef4cd1` as the baseline. It contains the accepted shell, build integration fixes, graphical acceptance harness, and Stage 1 and 2 evidence. |
| `phase2d3-system-settings` and `codex/phase2d3b5-system-settings` | Defer Settings, supervised recovery, and IPC tracing. The published Phase 2D.3B.5 tip at `c3b1eeb886cb0caf79da6b51015b3fe986590943` descends from the checked-out local Settings branch at `dd0c9231fe576e34d61cfda6f6d73ed83e1a3103`. |
| Rendering diagnostics and SMP investigation | Preserve as investigation lineages. The SMP checkpoint is already reachable from a published branch and also backs an unavailable detached registration. |
| `audit/comprehensive-stabilization` | Retain isolated hardening, fault-injection, and audit findings. Separate integration carries patch equivalents, including allocation-failure and partial-send work. Evaluate candidates individually on the accepted base. |
| `audit/runtime-pass5` | Retain the offline runtime hardening and later unstaged changes as separate checkpoints. Its Settings and sanitizer evidence leaves runtime acceptance open. |
| Detached Settings integration | Preserve the build, harness, and supervisor work on the named audit preservation ref. Pending regression evidence precludes accepting the aggregate. |
| Early foundation, probe, and workspace branches | Foundation commits remain reachable through later history. Keep the standalone probe and workspace commits and the pre-amend recovery ref as independent historical records. |

## 6. Integrated components

The candidate includes Archiso configuration and upstream Linux, native C17 compositor and shell, wlroots 0.20 and Wayland, Floating, Automatic Tiling, and Hybrid window management, four workspaces, application launcher, application switcher, dock or taskbar, protocol probe, and existing regression suites. [Architecture](../architecture.md) · [Historical integration](../phase2d2-final-integration-report.md)

## 7. Deferred and conflicting components

Settings, the session supervisor, rendering diagnostics, and stabilization ports stay on their respective lineages. Their changes overlap compositor, shell IPC, tests, and build machinery. A future integration should compare the specific patch and its test evidence against Phase 2D.2 and repeat affected runtime checks. The Phase 2D.1 remote merge also contains EGL diagnostics absent from the selected accepted tree. The original published refs and local baseline history preserve both sets of changes.

## 8. Repository organization

The existing `config/`, `build/`, `desktop/`, `tests/`, and `docs/` layout is retained to protect build paths and package staging. `docs/reports/` holds the consolidation and assessment reports. Existing milestone reports and their evidence retain their original paths. Settings and experimental service files remain on their development and recovery branches. The ignore file covers additional local build state and key files. Sixteen Linux entry points regained executable mode after the UEFI wrapper could not re-execute its locked child. Script contents and acceptance assertions are unchanged.

## 9. Documentation changes

The README describes the canonical desktop, native build and testing flow, repository layout, and limitations. Architecture and roadmap now describe a single unified Wayland desktop and the proposed Seyrix Windows Subsystem research. Earlier milestone evidence and historical acceptance records retain their original results. [README](../../README.md) · [Architecture and SWS research](../architecture.md) · [Roadmap](../roadmap.md)

## 10. Build and test results

| Check | Phase 0.1 result |
| --- | --- |
| Git integrity | **PASS** for `git fsck --full --no-reflogs`; unreachable objects were reported without corruption and reviewed separately. |
| Compositor build and staged install | **PASS**, Meson and Ninja on the Phase 2D.2 source |
| Shell build and staged install | **PASS**, Meson and Ninja on the Phase 2D.2 source |
| Protocol probe build and staged install | **PASS**, no standalone Meson tests are defined |
| Compositor and shell Meson suites | **PASS**, compositor 3/3 and shell 5/5 |
| Build scripts and dependencies | **PASS** for Bash syntax across 17 shell scripts, Tcl command completeness across two Expect scripts, Python compilation of the QEMU pixel checker, protocol data and native library checks, and seven staged Archiso symlinks. |
| Session-lock regression | **PASS**, including descriptor closure. |
| Headless integration | **PASS** for 13 executed checks using the existing harness in Bubblewrap with a private `/usr/bin` overlay. Pointer startup and cleanup were **NOT RUN** because no pointer capability was exposed. The sanitizer scan was **NOT RUN** in this build. |
| Settings trace fixture on the recovered clone | **PASS** for matching and mismatched client evidence using the captured helper. Live Settings recovery and full Phase 2D.3B.5 acceptance remain **INCOMPLETE**. |
| Phase 0.1 ISO generation | **INCOMPLETE**. Both attempts built and staged all three native components. The first stopped at missing GRUB; the installed user-local tool cache resolved that check. The second stopped during Archiso root preparation. The builder requests UID/GID 1000 for the desktop user's home; the namespace mapped only root, and a direct ownership check returned `Invalid argument`. |
| Candidate ISO QEMU acceptance | **NOT RUN** because no Phase 0.1 ISO was produced. |
| Retained Runtime Pass 5 ISO UEFI smoke | **PASS** for the existing serial harness, system checks and shutdown in disposable QEMU TCG after verifying the ISO digest. This is evidence for the retained image only. |
| Documentation links | **PASS** for local links and heading fragments in the current README, architecture, roadmap and handoff. Historical out-of-tree references in the Phase 0.0 snapshot are recorded separately. |
| Physical GPU | **NOT RUN** |

The unchanged Phase 0.0 assessment has three historical links that no longer resolve from the candidate. The original roadmap and the two Settings acceptance fragments resolve on the historical Phase 2D.1 lineage. [Original roadmap](https://github.com/Seyrix-Labs/Seyrix-Linux/blob/9e81c43cbe440d1149de5d5cef8d2f6661dc81b8/docs/roadmap.md#L24-L28) · [Settings resume result](https://github.com/Seyrix-Labs/Seyrix-Linux/blob/7c57a935367acd8c7865e76db977949986c3be0a/docs/phase2d3b5-acceptance-resume-attempt-2026-11-16.md#L1-L3) · [Settings resume evidence](https://github.com/Seyrix-Labs/Seyrix-Linux/blob/7c57a935367acd8c7865e76db977949986c3be0a/docs/phase2d3b5-acceptance-resume-attempt-2026-11-16.md#L30-L60)

Logs for fresh local builds are in `.git/phase-0.1/`. Historical results apply to the recorded source and image. [Phase 2D.2 Stage 1](../phase2d2-local-stage1-report.md) · [Phase 2D.2 graphical acceptance](../phase2d2-local-stage2-report.md)

## 11. Remaining defects and blockers

| Finding | Status |
| --- | --- |
| Phase 2C.2 EGL lifecycle | **INCOMPLETE**. Allocation ownership across wlroots and Mesa remains unresolved. |
| Settings recovery | Historical **FAIL** on the experimental Phase 2D.3B.5 line. The Phase 0.1 candidate excludes Settings and does not exercise this check. |
| Phase 2D.3B.5 acceptance | **INCOMPLETE**. Historical retest had five passing offline checks, one failed Settings recovery check, a missing snapshot-permission input, and zero executed graphical acceptance stages. |
| ThreadSanitizer | Unresolved shell findings on the stabilization lineage. |
| Additional sanitizer evidence | Phase 2D.2 retained Fontconfig/Pango findings. Pass 5 also recorded NVIDIA EGL/libdbus LeakSanitizer output. |
| Physical GPU acceleration | Unverified. Historical software-rendered QEMU evidence is limited to the tested virtual configuration. |
| Unavailable worktrees and fresh ISO build | The remaining seven registrations have no recovered working directory. The rootless ISO environment cannot represent the required desktop UID and GID. Headless software-rendered integration ran in an isolated namespace. |

[Phase 2C.2 report](../phase2c2-report.md) · [Phase 0.0 assessment](phase-0.0-linux-foundation-assessment.md)

## 12. Final local repository state

The candidate was prepared in `/home/quake/.codex/worktrees/phase-0.1/Seyrix-Linux`. Original worktrees and local artifacts remain in place. The primary checkout is clean under Git at its original `phase2d1-hybrid-window-management` commit. The original Phase 0.0 report was moved into the private evidence directory only after a byte-for-byte comparison to the committed copy passed. The audit, Runtime Pass 5, and Settings clone working edits remain in place as well as in their checkpoints.

## 13. GitHub synchronization

The configured fetch and push URL is `https://github.com/Andrew281003/Seyrix-Linux.git`. GitHub resolves that URL to `Seyrix-Labs/Seyrix-Linux` and reported `ADMIN` access for the authenticated viewer. The refreshed default branch was `main`. Fourteen development and recovery refs were pushed via the configured URL and verified with fresh GitHub ref listing. Phase 2D.2 was fast-forwarded from `d73e7385d1d2a17b1ca4e5129a644f8e389ec6bf` to `e05c66f0913c37a9009f5dafbd45e1326fef4cd1`. GitHub confirmed that the default branch and the remote Phase 2D.1 merge retained their pre-push tips. GitHub advertised the initial report-bearing candidate at `a39d143daac6e5ccca98ac831c29a66f00e19292`. Its Contents API returned the handoff blob `89d3a493d9a7820ea2828344170777bf7ccba28a`, matching the local Git object. The follow-up commit records this receipt. [Verified handoff snapshot](https://github.com/Seyrix-Labs/Seyrix-Linux/blob/a39d143daac6e5ccca98ac831c29a66f00e19292/docs/reports/phase-0.1-repository-consolidation.md)

## 14. Exact remote branch names and commit identifiers

Remote branch heads confirmed by GitHub after the development and recovery pushes.

| Branch | Commit |
| --- | --- |
| `audit/comprehensive-stabilization` | `13ff66099b43d9114b724150e17d689c4076da32` |
| `audit/preservation/settings-integration-5fd06c1` | `e2e9308fbd378a736c876d784ebb6b641c3adab0` |
| `audit/runtime-pass5` | `28ec0b11faf4e278607968c5f622fecbc142a063` |
| `codex/phase-0.1-development` (verified handoff snapshot) | `a39d143daac6e5ccca98ac831c29a66f00e19292` |
| `codex/phase2d2-graphical-qemu-acceptance` | `fcb6650ad4de5417ce02d8b95ec7de16a6e27692` |
| `codex/phase2d3b-rendering-diagnostics` | `68f2dc6aa3968889239fddcb030a258e6add1c7d` |
| `codex/phase2d3b5-smp-investigation` | `f492c8cf44ac4ee44cad485f265d3fbc9c9dc615` |
| `codex/phase2d3b5-system-settings` | `c3b1eeb886cb0caf79da6b51015b3fe986590943` |
| `codex/recovery/phase-0.1-audit-notes` | `e77dc2798397efec5ccce533b8175a1295e53d3d` |
| `codex/recovery/phase-0.1-orphaned-phase2d2-evidence` | `a29c9e30890a7e7afeae66b4199595cc40a542b0` |
| `codex/recovery/phase-0.1-runtime-pass5-wip` | `cc27579d5b58302c4bb52874df86fd771947ab95` |
| `codex/recovery/phase-0.1-settings-clone` | `10496cdef26d11baf9b760cf0c82e168eaa467ba` |
| `codex/recovery/phase-0.1-settings-digest-pre-rewrite` | `772282a69f427ede4d709c6c6a5061cd1c571d71` |
| `codex/recovery/phase-0.1-settings-source-snapshot` | `c0a3f825480b77c5adfaf4d18f8c292c7e39b6de` |
| `codex/recovery/phase-0.1-workspaces-pre-amend` | `cc5eb7a566b5a25a874c5feedaa46f395ccc3704` |
| `main` | `b3b30f5691a9e288837101def7760a9fe09d2eb4` |
| `phase2c-probe` | `07c901ffa6e376d35611bd7ad8df31fb070c6bd9` |
| `phase2c-workspaces` | `8a51166dfda8f06f818ea0dff5c886bc0e88c8aa` |
| `phase2d1-hybrid-window-management` | `7c57a935367acd8c7865e76db977949986c3be0a` |
| `phase2d2-desktop-shell` | `e05c66f0913c37a9009f5dafbd45e1326fef4cd1` |
| `phase2d3-system-settings` | `8368d5c9a1c641e15fae14a7d3264a6a7be58b7d` |

## 15. Recommended canonical development baseline

Use `codex/phase-0.1-development`, based on the historically accepted `e05c66f0913c37a9009f5dafbd45e1326fef4cd1` Phase 2D.2 source. Keep `main` separate while a newly built candidate image and full graphical QEMU acceptance remain outstanding.

## 16. Recommended next development assignment

Establish acceptance of an ISO built at the Phase 0.1 candidate in a disposable Arch builder. Then reproduce the Settings recovery regression on the preserved integration lineage. Capture the failing scenario, its test inputs, and a matching software-rendered baseline run before proposing isolated Settings or supervisor changes. Keep EGL lifecycle and ThreadSanitizer closure tied to their own reproducible checks.

## 17. Decisions requiring owner approval

- Provide or approve an isolated privileged Arch builder for a fresh ISO with a usable UID/GID mapping and matching graphical acceptance.
- Provide access to the remaining Windows or WSL working directories or backups to resolve their disk-only state.
- Authorize any physical disk or GPU testing separately.
- Decide licensing and release policy independently of repository consolidation.

## Resume here

Start on `codex/phase-0.1-development` for the accepted shell source and current instructions. Use the listed recovery refs to compare unfinished Settings, supervisor, and stabilization work, with the original local captures under `.git/phase-0.1/`. Verify a candidate-built ISO in disposable QEMU, then address the Settings recovery failure with the applicable fixed acceptance inputs. Preserve each finding's status until its corresponding checks produce new evidence.
