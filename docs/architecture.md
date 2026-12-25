# Seyrix Linux architecture

Seyrix is an Arch Linux-based operating system under active development. The development baseline is the native desktop represented by the Phase 2D.2 source. Its historical image acceptance and the fresh Phase 0.1 checks are recorded separately. [Phase 0.1 consolidation](reports/phase-0.1-repository-consolidation.md)

## System foundation

- **Distribution:** Arch Linux, x86-64, using the official signed package repositories.
- **Kernel:** Upstream Linux through Arch kernel packages. Each image records its package versions.
- **Init and package management:** systemd and pacman.
- **Image tooling:** a project-owned Archiso profile derived from the upstream baseline profile.
- **Boot:** upstream Archiso GRUB for UEFI and Syslinux for BIOS. UEFI is the tested path.
- **Live root:** read-only EROFS with a temporary writable overlay in RAM. The development image does not provide a persistent installation.
- **Networking:** systemd-networkd and systemd-resolved for wired networking; iw and iwd are available for manual wireless use.
- **Graphics stack:** upstream Linux graphics infrastructure and package-provided drivers. The project does not provide a custom kernel or GPU driver.
- **Implementation language:** the compositor and desktop shell are native C17 components.

## Compositor and shell

The native compositor implements a Wayland display server using wlroots. The Phase 2D.2 graphical acceptance image used Arch's wlroots0.20 package, version 0.20.2. The compositor owns output and input handling, surface lifecycle, window state, workspaces, and window-management policy.

The Wayland-first desktop presents one unified, configurable shell. The former dual Aero/Chroma direction is discontinued. A separate C17 shell client communicates with the compositor over a bounded private IPC channel. The shell configuration is read from $XDG_CONFIG_HOME/seyrix/shell.conf, falling back to ~/.config/seyrix/shell.conf. It is data in a versioned key=value format, not executable code.

The shell supports a dock or taskbar presentation, top or bottom placement, dock alignment, icon sizing, wallpaper and background color, pinned applications, launcher shortcuts, and window-switcher shortcuts. Configuration is validated and loaded at startup; there is no graphical configuration editor or live reload in this milestone.

The desktop shell includes:

- **Dock/taskbar:** shows pinned and running applications, groups windows by application where identifiers are available, and can activate a running window.
- **Launcher:** searches visible XDG desktop entries and launches them through GLib desktop-entry APIs.
- **Window switcher:** presents windows in most-recently-used order and supports keyboard selection and activation.
- **Workspaces:** provides four workspaces with visible controls and selection state.

Dock auto-hide is represented in configuration but is not implemented; the panel remains visible.

## Window management

The compositor supports three window-management modes:

- **Floating:** windows keep independently positioned geometry.
- **Automatic Tiling:** eligible windows are arranged automatically.
- **Hybrid:** combines tiling and floating behavior, with the user able to change a window's classification. Hybrid is the default mode.

Mode and layout state are maintained per workspace. The Phase 2D.1 report records graphical and protocol-level checks for focus, movement, resizing, workspace migration, fullscreen, maximize, and restoration. Phase 2D.2 graphical acceptance exercised these behaviors as inherited regressions alongside shell integration.

## Development status and limits

| Phase | Recorded status |
|---|---|
| Phase 1, Phase 2A, Phase 2B | Complete according to their reports. |
| Phase 2B.1 | Acceptance incomplete: the normal llvmpipe/Mesa EGL LeakSanitizer finding remains unresolved, and an earlier pre-userspace scheduler panic remains unexplained and unreproduced. |
| Phase 2C, Phase 2C.1, Phase 2C.2 | Acceptance incomplete. Functional work is recorded, but the wlroots/Mesa EGL sanitizer allocation ownership was not established. |
| Phase 2D.1 | Pass for the documented window-management scope. |
| Phase 2D.2 | Historical PASS for staged local checks and the final graphical QEMU acceptance. |
| Phase 2D.3B.5 | INCOMPLETE. Experimental Settings and the session supervisor are preserved on separate branches. Settings recovery has a recorded regression. |
| Stabilization audits | INCOMPLETE. Separate stabilization branches retain ThreadSanitizer findings and pending runtime verification. |

Phase 2D.2 also records Fontconfig/Pango allocations in the sanitized shell UI test. The findings are retained without suppressions or speculative cleanup. The session uses process-group cleanup but does not claim strict containment of processes that deliberately leave the group.

The minimal image does not provide System Settings, a package manager, browser, or file manager. Seyrix has no production installer, supported-hardware matrix, production authentication policy, or release/update process. QEMU acceptance is evidence for the tested virtual configuration only. The repository has not selected a project-wide license; the copied Archiso profile retains its upstream GPL-3.0-or-later notice, and Arch packages retain their package licenses.

For detailed results and limits, see the [Phase 2D.1 report](phase2d1-report.md), [Phase 2D.2 Stage 1 report](phase2d2-local-stage1-report.md), [Phase 2D.2 graphical acceptance report](phase2d2-local-stage2-report.md), and the [Phase 2D.2 final integration report](phase2d2-final-integration-report.md).

## Development priorities

Keep the Arch Linux foundation and native Wayland desktop while improving security, stability, maintainability, and measurable performance. Evaluate changes to the compositor and session services against their runtime and regression evidence. Physical GPU acceleration remains unverified. [Roadmap](roadmap.md) · [Phase 0.1 handoff](reports/phase-0.1-repository-consolidation.md)

## Seyrix Windows Subsystem research

The proposed **Seyrix Windows Subsystem (SWS)** is a future investigation into Windows application and installer compatibility. Its architecture and implementation remain open. Research areas include:

- Integrating Windows executables and installers with the desktop.
- Evaluating Wine-derived API compatibility and targeted compatibility-engine modifications against reproducible application failures.
- Managing runtimes and dependencies automatically with reproducible per-application environments.
- Translating DirectX and measuring compatibility and performance on the tested graphics stack.
- Sandboxing applications and installers, including their access to files, devices, and the network.
- Integrating launch, windows, files, and uninstall flow with the native desktop.
- Evaluating optional virtualization fallback for selected compatibility gaps.
- Considering kernel improvements only where measured evidence supports them.

Use reproducible application tests and an explicit isolation model to evaluate candidates before selecting an architecture. [Phase 0.0 foundation assessment](reports/phase-0.0-linux-foundation-assessment.md)
