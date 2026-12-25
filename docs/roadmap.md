# Seyrix-Linux roadmap

Seyrix-Linux develops one native, configurable Wayland desktop on the Arch Linux foundation. The former dual Aero/Chroma direction is discontinued. The upstream Linux kernel, C17/wlroots compositor, and native shell are the development foundation. Project priorities are security, stability, maintainability, and measurable performance. [Architecture](architecture.md)

## Milestones

| Phase | Recorded status and scope |
| --- | --- |
| 1, 2A, 2B | **PASS** within the historical scope for Archiso UEFI boot, the Weston reference session, and initial native compositor acceptance. |
| 2B.1 | **INCOMPLETE.** Boot and lifecycle checks passed. Mesa EGL LeakSanitizer and an earlier pre-userspace scheduler panic remain open. |
| 2C through 2C.2 | **INCOMPLETE.** Workspace and interaction improvements are retained. The Mesa/wlroots EGL lifecycle allocation ownership remains unresolved. |
| 2D.1 | **PASS** for the documented Floating, Automatic Tiling, and Hybrid window-management checks. |
| 2D.2 | **PASS** for the historical shell integration and graphical QEMU campaign at the tested source and image. |
| 2D.3 and 2D.3B.5 | **INCOMPLETE.** Separate branches contain the experimental Settings application, session supervisor, and diagnostics. Settings recovery has a recorded failure. |
| Stabilization audits | **INCOMPLETE.** Separate branches retain compositor, protocol, harness, Settings, and supervisor work. ThreadSanitizer findings and runtime acceptance remain open. |
| 0.2, 0.2.1 | **PARTIAL PASS.** Two signed builds produced byte-identical ISOs. Two consecutive full KVM runs and five resource stress cycles passed with clean shutdown. Tty1 recovery after a guest logind abort was reproducibly broken and is addressed in Phase 0.2.2. |
| 0.2.2 | **PASS** for the pinned systemd logind recovery correction, reproducible package build, focused graphical recovery checks, and compositor tests. A separate broader graphical run remained incomplete. |
| 0.2.3 | The output-relative resize and watcher fixes were added; full acceptance was incomplete at this phase. |
| 0.2.4 | **PASS** for focused nested-popup lifecycle checks. |
| 0.2.5 | **PASS** for two consecutive full KVM runs, each with 134/134 stages and clean guest shutdown. |
| 0.2.6 | **PASS** for focused systemd D-Bus verification (2/2 tests). Twenty-five environment-gated upstream tests were skipped; TCG, EGL lifecycle, ThreadSanitizer, and Settings recovery were not investigated. |
| 0.2.7 and later | **INCOMPLETE** for full TCG acceptance. These later phase changes are excluded from the current integrated baseline. |

The current integration baseline is the accepted Phase 0.2.6 tip `95718eb`, which includes the historical Phase 2D.2 desktop and the passing Phase 0.2.5/0.2.6 checks above. Later incomplete full-runtime attempts remain documented and are not treated as accepted. [Runtime acceptance](reports/phase-0.2-runtime-acceptance.md) · [Phase 2D.2 final integration](phase2d2-final-integration-report.md)

## Next development assignment

Close the full TCG acceptance gate with two consecutive full cold-boot runs, resolve the failing KVM resize geometry assertion, and investigate the retained EGL lifecycle and ThreadSanitizer findings. Reproduce the Settings recovery regression only on its preserved experimental branch in a disposable Arch environment. [Runtime acceptance](reports/phase-0.2-runtime-acceptance.md)

## Longer-term work

Define release authentication, recovery and persistent installation, Secure Boot, an update process, and a supported hardware matrix before release. Establish performance baselines on documented virtual and physical systems. Physical GPU acceleration requires separately authorized testing.

The proposed **Seyrix Windows Subsystem (SWS)** is a future research effort for Windows application and installer compatibility. It has no implementation or finalized architecture. Start with measured compatibility and isolation requirements and make a separate decision before implementation. [SWS investigation scope](architecture.md#seyrix-windows-subsystem-research)
