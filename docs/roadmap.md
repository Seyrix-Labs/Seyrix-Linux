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

The Phase 0.1 handoff records the fresh baseline results and identifies the recovery refs. [Phase 2D.1](phase2d1-report.md) · [Phase 2D.2 final integration](phase2d2-final-integration-report.md) · [Phase 0.1 handoff](reports/phase-0.1-repository-consolidation.md)

## Next development assignment

Build the Phase 0.1 candidate ISO and run the matching graphical QEMU acceptance in a disposable Arch builder. Then reproduce the Settings recovery regression on the preserved integration lineage in a disposable Arch environment. Pin the revision, native dependencies, and test image. Record the first failing assertion and separately run the baseline regression suite before proposing changes to the canonical branch. Preserve the missing snapshot-permission input and ThreadSanitizer findings as open until their specific checks have evidence. Carry forward the Phase 2C.2 EGL finding independently.

## Longer-term work

Define release authentication, recovery and persistent installation, Secure Boot, an update process, and a supported hardware matrix before release. Establish performance baselines on documented virtual and physical systems. Physical GPU acceleration requires separately authorized testing.

The proposed **Seyrix Windows Subsystem (SWS)** is a future research effort for Windows application and installer compatibility. It has no implementation or finalized architecture. Start with measured compatibility and isolation requirements and make a separate decision before implementation. [SWS investigation scope](architecture.md#seyrix-windows-subsystem-research)
