# Seyrix Phase 0.0 — Repository Audit and Linux Foundation Feasibility

**Assessment date:** 2026-12-16

**Scope:** Read-only audit and feasibility assessment. No migration or implementation was performed.

**Verdict:** **CONDITIONAL GO**. The Linux userspace and desktop direction is technically credible and already partly demonstrated in this checkout. The repository identity and the independent-kernel source named in the assignment are unresolved. Those must be reconciled and preservation requirements agreed before a separately authorized Linux foundation prototype.

## Evidence conventions

- **Verified** means observed in the inspected checkout, preserved project records, executed checks, or an upstream source linked below.
- **Deduction** means an engineering conclusion from verified evidence.
- **Recommendation** is a proposed future choice, not an approved architecture.
- **Unverified** identifies information not established in this assessment.

Status labels use **PASS**, **FAIL**, **INCOMPLETE**, and **NOT RUN**. This report does not convert historical test records into tests run during this assessment.

## 1. Executive summary

The inspected checkout is already a Linux-based operating-system project. It builds an Arch Linux live image using the distribution's Linux kernel, systemd, pacman, and Archiso. The selected checkout contains a native C17 Wayland compositor based on wlroots, a small shell/panel process, and protocol and geometry tests. A separate Phase 2D.2 branch contains a larger C17 shell with app catalog, launcher, switcher and dock and has a recorded PASS. A Phase 2D.3 branch adds a GTK Settings application and session supervisor, but its acceptance remains **INCOMPLETE**. This branch-specific work demonstrates Seyrix desktop development over Linux while making clear that the checkout is not a merged representation of all local development.

The repository does **not** contain the custom kernel described in the assignment. It has no tracked kernel, architecture, driver, memory-management, filesystem, networking, syscall, or bootloader implementation. The local remote is `https://github.com/Andrew281003/Seyrix-Linux.git`, while the task identifies `https://github.com/Andrew281003/Seyrix`. An anonymous web/API request to the latter returned 404. A Git smart-protocol ref listing did return refs, but source content was not inspected. The relationship between these repositories and the independent kernel is therefore **unverified**. A nearby `MossOS` directory was not assumed to be Seyrix.

The checked-out branch is `phase2d1-hybrid-window-management`, at `9e81c43cbe440d1149de5dcef8d2f6661dc81b8`. Its working tree was clean at audit start. Its report records Phase 2D.1 as **PASS**, with Phase 2C.2 still **INCOMPLETE** due to a wlroots/Mesa EGL lifecycle finding. A separate local branch, `phase2d2-desktop-shell` at `e05c66f0913c37a9009f5dafbd45e1326fef4cd1`, records Phase 2D.2 final integration as **PASS** and cites a graphical QEMU acceptance run. That branch is not an ancestor of the checked-out branch. Branch `codex/phase2d3b5-system-settings` at `dd0c9231fe576e34d61cfda6f6d73ed83e1a3103` contains Settings, supervisor, and integration work; its acceptance report marks Phase 2D.3B.5 **INCOMPLETE**. Other audit branches and linked worktrees contain later experiments and modified work. They were read without changing them and are not treated as merged into this checkout.

Baseline builds and tests in isolated `/tmp` directories passed for the compositor (2/2 tests), shell (build passed, no Meson tests defined), and protocol probe (build passed, no Meson tests defined). ISO generation, QEMU, physical hardware, and physical GPU testing were **NOT RUN** in this assessment.

**Deduction:** A lightweight Linux foundation is feasible and already under way in the inspected codebase. Replacing an independent Seyrix kernel cannot be responsibly assessed as a migration until its source repository, current state, history, licenses, and independent build path are identified. No kernel modifications are justified by the evidence.

## 2. Repository state and development history

### 2.1 Inspected checkout

| Item | Verified value |
|---|---|
| Path | `/home/quake/Projects/Seyrix-Linux` |
| Branch | `phase2d1-hybrid-window-management` |
| HEAD | `9e81c43cbe440d1149de5dcef8d2f6661dc81b8` |
| HEAD date and subject | 2026-11-19, `docs/tests: capture acceptance findings and ISO link changes` |
| Working tree | Clean at audit start |
| Configured remote | `origin https://github.com/Andrew281003/Seyrix-Linux.git` |
| Tracked top-level areas | `build/`, `config/`, `desktop/`, `docs/`, `tests/` |
| Project-wide license | None selected in this checkout, as stated by its architecture docs |

The task's repository URL differs from the configured remote. The task URL returned 404 from anonymous GitHub web/API requests. `git ls-remote` advertised `main` at `b70e742409a0068d666ede924741747c298a34cd` and additional refs, including Phase 8 names. No content was fetched from those refs. **Unverified:** whether the URL is private, redirected, access-controlled, or otherwise related to this checkout.

The repository includes a local documentation-agent configuration at `.codex/agents/documentation.toml`. No nested repository instruction file was found under this checkout. This report follows the root `AGENTS.md` constraints and changes no other tracked files.

### 2.2 History and parallel work

The selected branch history includes the initial Archiso work, Wayland foundation, native compositor, workspace support, and Phase 2D.1 hybrid window-management work. The latest commits are chiefly documentation and test evidence. Additional local refs include `phase2d2-desktop-shell`, `phase2d3-system-settings`, `audit/comprehensive-stabilization`, and `audit/runtime-pass5`. Those refs are not ancestors of the selected HEAD. Several registered linked worktrees are marked prunable, and some other project directories have extensive uncommitted changes. No ref, worktree, build artifact, or diagnostic evidence was modified by this audit.

The separate Phase 2D.2 branch has a final integration report at `docs/phase2d2-final-integration-report.md` in commit `e05c66f0913c37a9009f5dafbd45e1326fef4cd1` (lines 1–5), which records **PHASE 2D.2 INTEGRATION PASS**. Its Stage 2 acceptance report at `docs/phase2d2-local-stage2-report.md` in the same branch (lines 1–7, 58–65 and 103–118) records the graphical QEMU acceptance PASS and exercised shell/dock and inherited window-management paths. The report records 111 passing stages, ten final-image cold boots, eight interaction cycles, and two complete end-to-end passes. These are preserved historical results for that branch and image, not tests rerun here.

A later stabilization checkpoint on `audit/runtime-pass5` ends at `28ec0b11faf4e278607968c5f622fecbc142a063` dated 2026-11-26. Its report describes offline stabilization as **INCOMPLETE**, runtime as **NOT VERIFIED**, and ISO/QEMU testing as **NOT RUN**. It records unresolved sanitizer findings, including an NVIDIA EGL/libdbus LeakSanitizer report and shell ThreadSanitizer failures. Those results belong to that separate source lineage and are not results for this checkout.

### 2.3 Historical documentation discrepancy

The checked-out `README.md` still presents Aero and Chroma as two desktop directions ([lines 9–14](../../README.md#L9-L14)). The current project direction supplied for this assessment discontinues Chroma and retains one Aero-inspired unified desktop. The separate Phase 2D.2 branch README already describes one unified, configurable desktop shell and records Phase 2D.2 PASS, while saying no graphical settings editor exists on that branch. The Phase 2D.3 branch later adds an early GTK Settings application with incomplete acceptance. This is cross-branch documentation drift. The checked-out README also summarizes only earlier phases ([lines 18–35](../../README.md#L18-L35)). The checked-out `docs/roadmap.md` labels desktop prototypes as planned ([lines 24–28](../roadmap.md#L24-L28)) despite later compositor implementations and acceptance reports. Treat these docs as branch-specific records, not a canonical current state.

### 2.4 Primary checkout evidence

- The selected image uses Arch's Linux kernel, systemd, pacman and Archiso, with a RAM overlay and no persistent installation ([architecture overview](../architecture.md#L7-L24)).
- The image configuration selects `linux` and a UEFI GRUB plus BIOS Syslinux boot path ([package list](../../config/archiso/packages.x86_64#L1-L11), [profile](../../config/archiso/profiledef.sh#L4-L15)).
- The native compositor declares C17 and a wlroots 0.20 dependency with Wayland server, xkbcommon and protocol dependencies ([Meson definition](../../desktop/compositor/meson.build#L1-L16)).
- The graphical launcher requires an unprivileged user and logind, then starts the compositor with software-rendering environment settings ([launcher](../../config/compositor-overlay/airootfs/usr/local/bin/start-seyrix#L1-L38)).
- The checked-in Phase 2D.1 report records its PASS boundary and the still-open Phase 2C.2 issue ([report](../phase2d1-report.md#L1-L9)). The latest Phase 2D.3B.5 resume record keeps acceptance INCOMPLETE and says QEMU was not started ([resume report](../phase2d3b5-acceptance-resume-attempt-2026-11-16.md#L1-L3), [acceptance status](../phase2d3b5-acceptance-resume-attempt-2026-11-16.md#L30-L60)).

## 3. Last verified development milestone

The latest completed milestone found among the inspected local refs is **Phase 2D.2, PASS**, documented on the separate `phase2d2-desktop-shell` branch in commit `e05c66f0913c37a9009f5dafbd45e1326fef4cd1`. The final integration report records an integration PASS, and its Stage 2 report records the graphical QEMU acceptance PASS. This result is not in the checked-out `phase2d1-hybrid-window-management` branch. Within the selected checkout itself, Phase 2D.1 remains the latest included PASS report (`docs/phase2d1-report.md`).

Important carried status includes:

- **Phase 2C.2: INCOMPLETE.** `docs/phase2c2-report.md` leaves the EGL/LSan allocation ownership unresolved. The report does not claim a Seyrix-owned defect or a fix.
- **Phase 2D.3B.5: INCOMPLETE.** `docs/phase2d3b5-acceptance-resume-attempt-2026-11-16.md` records five offline regressions passing, one Settings recovery regression failing, a missing snapshot-permission regression input, zero executed acceptance stages, and no QEMU launch.
- **Side-branch stabilization: INCOMPLETE.** Later audit refs include engineering and test work, but they are not integrated into this checkout and have no runtime image verification in the cited Pass 5 checkpoint.

**Conclusion:** The project cannot be summarized as having a fully accepted desktop release. Phase 2D.1 is the last PASS milestone in the checked-out branch. Later work and blockers must remain separately tracked until the authoritative project branch and repository are confirmed.

## 4. Current architecture overview

The present system image is an Arch Linux live environment. `config/archiso/` owns a project copy of the Archiso baseline profile. `config/archiso/packages.x86_64` selects the Arch `linux` package and userspace packages. `config/archiso/profiledef.sh` selects EROFS and BIOS Syslinux plus UEFI GRUB. The architecture is described in `docs/architecture.md` and `docs/boot-architecture.md`.

The selected checkout's graphical image has two historical launch paths. The reference path packages Weston. The compositor overlay launches the native Seyrix compositor. The launcher in `config/compositor-overlay/airootfs/usr/local/bin/start-seyrix` requires an unprivileged `seyrix` user, tty1, and active logind. It sets software-rendering-related environment variables, then starts the compositor. `desktop/compositor/meson.build` selects C17, warnings-as-errors, wlroots 0.20, Wayland server, xkbcommon, and wlr-protocols. The separate Phase 2D.2 branch adds a shell client with desktop entries, app catalog, launcher/switcher and dock. The Phase 2D.3 Settings/supervisor integration remains on its own branch and unaccepted.

The native compositor handles Wayland outputs, input, xdg-shell windows, popups, decorations, layer-shell surfaces, workspaces, window state, and window-management policy. The shell/panel is a separate small Wayland client. The project delegates kernel drivers, DRM/KMS device management, input stack, renderer, and many protocol details to Linux and upstream graphics libraries.

There is no installed operating-system ABI of Seyrix's own. Applications use the Linux ELF and Linux system-call environment provided by the Arch base. There is no custom kernel or syscall layer in the tracked source.

The user-space runtime is Arch's base and package dependency closure rather than a Seyrix libc or runtime. Phase 1/2 images use systemd for PID 1 and session/logind infrastructure, and systemd-networkd/resolved for the basic wired network path. The compositor uses Wayland protocols and a private Unix-domain channel to its shell; the Phase 2D.2 branch adds XDG desktop-entry discovery and unprivileged application launch. The terminal included in the graphical profile is Weston Terminal, a development/test client. Filesystem access uses the Linux VFS and ordinary distribution paths; there is no Seyrix filesystem abstraction, package manager, installer, or custom executable loader. The later Settings client and per-session supervisor use Linux userspace services and Unix/Wayland interfaces, not a custom kernel ABI.

## 5. Subsystem implementation inventory

| Subsystem | Status in inspected source | Evidence and limits |
|---|---|---|
| Bootloader integration | Partially implemented through Archiso | [GRUB UEFI and Syslinux BIOS configuration](../../config/archiso/profiledef.sh#L9-L15). No custom bootloader. |
| BIOS boot | Configured, not demonstrated by this assessment | `config/archiso/profiledef.sh` lists BIOS Syslinux. Historical reports mainly document UEFI QEMU acceptance. |
| UEFI boot | Previously verified for selected development images | Phase reports document OVMF/QEMU paths. No new QEMU test was run. Secure Boot is not established. |
| Kernel | Linux distribution kernel, no Seyrix fork | [`config/archiso/packages.x86_64`](../../config/archiso/packages.x86_64#L1-L4) selects `linux`. No kernel source/configuration tree is tracked. |
| Physical/virtual memory management | Provided by upstream Linux | No Seyrix implementation. QEMU runs exercise Linux's VM, not Seyrix code. |
| Interrupts and exceptions | Provided by upstream Linux | No Seyrix IDT, exception, or interrupt implementation is present. |
| Processes and threads | Provided by Linux and userspace libraries | The compositor and shell spawn/manage some child processes. No process manager or kernel task implementation. |
| Scheduling and synchronization | Provided by Linux; application-local synchronization only | No Seyrix scheduler. Historical reports mention a scheduler panic in an earlier guest kernel but it was not reproduced or fixed. |
| System calls and executable loading | Linux ABI and ELF loader | No custom syscall ABI or executable loader. PE loading is absent. |
| User-space isolation | Linux UID/session boundaries | The compositor launcher checks for the unprivileged `seyrix` account and active logind ([lines 4–17](../../config/compositor-overlay/airootfs/usr/local/bin/start-seyrix#L4-L17)). No Seyrix policy service or general app sandbox. |
| Kernel/application security | Upstream Linux and Arch defaults, development-profile exceptions | No Seyrix hardening policy. Empty-password root console access is documented for development live images. |
| Hardware abstraction | Linux kernel drivers and wlroots abstractions | No custom hardware abstraction layer. |
| PCI and ACPI | Linux and firmware | Test scripts inspect QEMU PCI inventory. No Seyrix PCI/ACPI subsystem. |
| USB | Linux kernel and userspace utilities | USB utilities are present in image profile. No Seyrix USB stack or driver. |
| Storage/filesystems | Archiso EROFS live root plus Linux VFS/filesystems | Writable runtime overlay is transient. No persistent installer or Seyrix filesystem layer. |
| Networking | Linux plus systemd-networkd/resolved and Arch packages | Existing wired configuration and packages are documented in [`docs/architecture.md`](../architecture.md#L19-L20). No Seyrix network stack or manager. |
| Graphics/display | Linux DRM/KMS, Mesa, wlroots; native compositor owns desktop policy | QEMU evidence covers software-rendered virtual devices. Physical GPU acceleration and broad device coverage are not established. |
| Seyrix desktop shell, apps and settings | Shell/panel in selected checkout; larger shell PASS on Phase 2D.2 branch; GTK Settings and session supervisor present on incomplete Phase 2D.3 branch | Branch-specific features are not integrated into the selected checkout. Phase 2D.3 graphical Settings acceptance is incomplete; there is no general application sandbox. |

All kernel-side rows are classified as **provided by Linux**, not as partially implemented Seyrix kernel features. A candidate independent kernel's implementation status is **unverified** because its source is absent from this checkout.

## 6. Component reuse and migration matrix

Complexity is a planning estimate for integration work, not a measured schedule. Security implications identify key future review needs.

| Component and path | Current status and dependencies | Classification | Complexity | Security/reliability implications and future treatment |
|---|---|---|---|---|
| Archiso profile `config/archiso/` | Used to produce a Linux live image; Archiso, pacman repositories, systemd, kernel packages | **Adapt** | Medium | Useful boot and profile knowledge. Reassess live authentication, package snapshots, signatures, SBOM, Secure Boot, persistent install, and update/rollback before production. |
| Arch package lists and overlays `config/*-overlay/` | Development image package and account/session setup; Arch package names and paths | **Adapt** | Medium | Keep desktop-specific config where possible. Replace development autologin/empty root policy for production and avoid brittle paths tied to one distro. |
| Build scripts `build/build-*.sh` | Root-only Archiso image builders with build metadata | **Adapt** | Medium | Reuse provenance/manifest concepts. Add pinned inputs, isolated builders, reproducible outputs, policy gates, signatures, and SBOMs. Current rolling package inputs are mutable. |
| Native compositor `desktop/compositor/` | Implemented C17 Wayland compositor; wlroots 0.20, Wayland, xkbcommon, DRM/KMS/libinput/Mesa via upstream | **Preserve** | Low–Medium | This is the strongest reusable product component. Keep kernel- and distro-independent interfaces. wlroots is currently unstable API series and has known recorded lifecycle investigations. Test protocol, privilege, and failure paths. |
| Layout and WM policy `desktop/compositor/src/layout-engine.*`, `window-management.*`, `wm-config.*` | Native logic with geometry/WM unit tests | **Preserve** | Low | Mostly policy-level and portable. Keep allocator/error handling tests and config bounds. Avoid embedding distro assumptions. |
| Wayland shell `desktop/shell/` | Selected checkout has small panel. Separate Phase 2D.2 PASS branch adds C17 app catalog, launcher, switcher, dock, Manual viewer and shell state/config/UI modules; depends on Wayland, GTK-independent Cairo/Pango/GIO and XDG desktop entries | **Adapt** | Medium | Reuse the richer shell and preserve branch/evidence provenance. It still needs completion, accessibility, portal support, localization, and stable interface/security policy. Review integration with the incomplete Settings branch before combining work. |
| Settings app and supervisor `desktop/settings/`, `desktop/session-supervisor/` on `codex/phase2d3b5-system-settings` | C17/GTK4 Settings UI, GLib/GIO read-only IPC client/model and a Wayland-aware session supervisor; build and tests defined in branch. Phase 2D.3B.5 graphical acceptance is **INCOMPLETE** | **Investigate** | Medium–High | Preserve current work and findings. Resolve stale page/rendering and acceptance blockers before reuse claims. The supervisor handles user-session app recovery and is not a replacement for PID 1 or system service management. |
| Protocol probe `desktop/protocol-probe/` | Test client for compositor protocols | **Preserve** | Low | Useful regression harness. Keep tests independent of distribution packaging. |
| QEMU/test tooling `tests/` | Shell, Expect/Tcl, C and Python tests, QEMU automation | **Adapt** | Medium | Valuable evidence discipline. Separate host-only unit tests from privileged/rootful image flows and classify NOT RUN outcomes rigorously. Preserve historical raw logs. |
| Architecture/phase records `docs/` | Detailed but branch-specific phase history and evidence | **Preserve** | Low | Preserve as historical evidence. Mark branch/revision scope and avoid retroactively editing results. Reconcile stale README and roadmap only after project owner decisions. |
| Existing independent kernel | Not present in inspected checkout; repository identity unclear | **Investigate** | Unknown | Do not delete, rewrite, or migrate it. Identify its repository, exact refs, build method, license, and artifacts. Keep a verified recoverable copy and independent build instructions. |
| Upstream Linux hardware, memory, scheduling, storage and networking | Already consumed through Arch image | **Replace** | High if reconstructing, low as current dependency | Prefer upstream maintained implementations over recreating kernel subsystems. Track distro/kernel CVEs and configuration provenance. No Seyrix kernel patch is justified by current evidence. |
| Weston reference session | Present as an early graphical baseline; not the Seyrix desktop | **Archive** | Low | Preserve for fallback/reference testing. Avoid treating it as the product shell. |
| Chroma dual-desktop direction | Present in older README, explicitly discontinued by current direction | **Archive** | Low | Preserve historical designs and notes. Do not expand it or represent it as current architecture. |
| Wine/Proton integration, Windows installers and general app sandbox | Not present on inspected refs | **Investigate** | High | No existing functionality to migrate. Design only after a Linux prototype is separately approved and app/security requirements are defined. |
| Nearby `MossOS` folder | Separate name, outside this checkout, no verified relation to Seyrix | **Investigate** | Unknown | Do not classify it as Seyrix's independent kernel absent owner/source evidence. |

## 7. Existing technical debt and architectural weaknesses

1. **Repository identity is unresolved.** The supplied `Seyrix` URL and inspected `Seyrix-Linux` remote differ. The described independent kernel is not in the inspected source.
2. **No project-wide licensing decision exists.** The Archiso profile carries its upstream GPL-3.0-or-later license text, while the repository does not declare a license for Seyrix code. Third-party dependency licensing needs a distribution policy.
3. **Build inputs are mutable.** Arch's rolling repositories make versions and dependency closures time-dependent. Existing manifests record package state, but the repository does not establish independent reproducible byte-identical images.
4. **Security defaults are explicitly development-only.** The documented root console empty password and graphical tty1 autologin require a production policy before release.
5. **Desktop work is branch-distributed and incomplete.** The checked-out compositor/panel is smaller than the separate Phase 2D.2 shell PASS branch. That branch adds launcher, switcher, application catalog and dock. A GTK Settings and session-supervisor prototype exists on the Phase 2D.3 branch, with graphical acceptance still **INCOMPLETE**. Portals, a general app permission system, complete accessibility, update UI, and final unified desktop integration are not established.
6. **Graphics runtime evidence is bounded.** Historical QEMU tests use virtual hardware and software rendering. They do not prove physical GPU support or performance. The EGL lifecycle issue remains unresolved in the Phase 2C.2 report.
7. **Phase records span divergent refs.** Some apparently newer work sits in separate branches/worktrees. The selected checkout does not incorporate all records or code. A canonical source and status view is needed.
8. **README and roadmap are stale.** They conflict with later phases and the current single-desktop direction.
9. **Windows app security/lifecycle is unimplemented.** No manager or sandbox policy exists. A prefix alone must not be used as a security boundary.

## 8. Linux foundation comparison

### Strategy comparison

| Strategy | Benefits | Costs and risks | Assessment |
|---|---|---|---|
| 1. Seyrix assembles and maintains a minimal Linux system | Maximum control over base, service graph, package composition, and release cadence | Seyrix owns integration, package tracking, security response, init, boot, hardware support, update signing, compatibility testing, and recovery. Large ongoing workload before desktop differentiation is mature. | **Not recommended as first step.** Revisit only if a concrete requirement cannot be met by a maintained base and the team can staff operations. |
| 2. Established distribution foundation with custom Seyrix infrastructure | Immediate package ecosystem, broad drivers, security updates, installers and established application ABI. Allows focus on Seyrix shell, settings, services, policy, and integration. | Distribution choices and release cadence constrain design. Rolling distributions complicate stability and reproducibility. Package and filesystem conventions can leak into the product. | **Best prototype starting point.** The existing Arch foundation demonstrates this route, but production base choice remains unapproved. |
| 3. Reproducible image-based Linux foundation | Atomic deployment, versioned OS images, signed updates, rollback, reduced in-place drift, improved release provenance | Requires image builder, trusted signing/update service, boot compatibility, data migration strategy, app/runtime separation, recovery and hardware validation. It is a release architecture, not a substitute for a maintained package source. | **Recommended target direction layered on strategy 2.** Start after stabilizing a distro and update policy. |

**Recommendation:** Prototype on a maintained distribution base with Seyrix-owned user experience and policy, then move toward versioned, signed, rollback-capable system images. This combines strategies 2 and 3 without prematurely owning an entire distribution or kernel. Do not select Arch, Fedora, Debian, or another distribution permanently in this report.

### Technology candidates

License notes are high-level and do not replace per-version compliance review. Integration effort is relative to Seyrix's current code.

| Technology | Suitability and Seyrix relationship | Upstream maintenance/security | License and integration/performance notes | Sustainability recommendation |
|---|---|---|---|---|
| Upstream Linux kernel | Strong fit. Already used by the image. Provides scheduling, memory, drivers, filesystems, networking, security interfaces and Linux ABI. | Requires kernel/config updates, CVE response, firmware and hardware validation. Keep local patches near zero. Kernel self-protection guidance documents hardening options. | GPL-2.0-only with syscall exception. Low incremental integration because current system already boots it. Performance and hardware support benefit from upstream drivers. | Use packaged upstream kernel. Carry only reviewed, upstreamable patches for demonstrated needs. |
| Linux LTS | Appropriate for predictable maintenance and release qualification. Kernel.org listed 6.18, 6.12, 6.6 and 6.1 as longterm branches on 2026-12-01. LTS does not guarantee every hardware vendor feature or distro support period. | Select an LTS actually maintained by the chosen distribution and plan upgrades before EOL. Stable releases receive fixes on a faster cadence. | Same Linux GPL obligations. Lower update frequency can aid validation, but may delay drivers/features. | Prefer distro-supported LTS for a product channel, with a separately tested newer-kernel option if needed. Recheck kernel.org at decision time. |
| glibc | Best default for maximum mainstream Linux binary compatibility and vendor application expectations. | Large upstream and distribution-maintained surface. Needs routine security updates. | LGPL-2.1-or-later with additional terms, with components under other terms. Mature compatibility, larger footprint than musl. | Use distro glibc for system ABI unless a concrete product requirement supports another libc. |
| musl / alternative libc | Useful in small, static or controlled environments. | Smaller compatibility ecosystem for desktop software and proprietary applications. More testing and packaging work. | MIT-licensed musl. Some application builds and glibc-specific assumptions need changes. Runtime/performance depends on workload. | Do not make it the primary desktop ABI during early prototype. Could be used for isolated utilities. |
| systemd | Already used by the Arch image, logind, systemd-networkd/resolved and service lifecycle. Offers integrated service management, logind seats and sandboxing controls. | Active upstream and distro maintenance. Broad privilege and configuration surface must be minimized. | LGPL-2.1-or-later and mixed component licenses. Moderate integration already demonstrated. Comparable performance to alternatives depends on service selection. | Retain for initial prototype unless a concrete requirement justifies another init. Keep services least-privileged. |
| OpenRC, runit, s6 or other init | Viable in some product designs, but no current need shown. | Seyrix must integrate session/seat/logind-compatible services and test hardware event handling. | OpenRC BSD-2-Clause, runit BSD, s6 ISC. Compatibility with desktop stack varies. Replacement cost high due current systemd integration. | Evaluate only against defined service/security requirements, not to avoid systemd by preference. |
| Wayland | Strong fit. Existing compositor and clients already use Wayland. Protocol and compositor are separate from Linux kernel. | Wayland protocol libraries are maintained upstream. Protocol extension compatibility and secure global exposure require active review. Wayland's model uses Unix-domain sockets and protocol objects. | MIT licensing. Moderate integration. Native clients can avoid X compatibility overhead. Protocol design alone does not sandbox applications. | Keep Wayland as the native desktop protocol and pair it with portals and OS-level isolation. |
| DRM/KMS | Required Linux display foundation for direct display, modesetting and GPU access. Already reached through wlroots. | Kernel driver and userspace ioctl compatibility require distro/kernel/Mesa coordination. Device access is a security-sensitive boundary. | Kernel DRM code follows Linux licensing, libdrm is MIT. High driver validation burden is delegated upstream. | Consume through wlroots/libdrm, keep device access through logind/seat management, test physical devices later. |
| Mesa | Strong default userspace graphics driver/compiler stack for broad open hardware coverage and GL/Vulkan. | Requires frequent driver/compiler updates and GPU matrix testing. Proprietary GPU drivers remain optional compatibility cases. | MIT/BSD and other component licenses. Large integration surface; GPU acceleration is workload- and hardware-dependent. | Use distro Mesa. Record renderer, driver and versions in tests. Don't claim GPU performance without physical measurements. |
| OpenGL and Vulkan | OpenGL offers mature desktop application support. Vulkan is essential for modern applications and DirectX translation layers. | Driver/API versions and extension support vary by GPU. | Khronos APIs/specs have permissive terms; loader and driver license varies. Existing compositor test forced software rendering. | Support both through Mesa and drivers. Treat DXVK/VKD3D support as dependent on Vulkan device capabilities. |
| PipeWire | Suitable audio/video routing and screen-capture system. Not found as a development dependency in current host checks. | Needs session policy, portal integration, service lifecycle and device permissions. | MIT/LGPL-family mixed component licensing. Adds service/resource coordination. | Adopt if desktop audio, capture and conferencing requirements are in scope. Keep it optional until service policy exists. |
| libinput | Strong fit for pointer, keyboard and touch. Present in existing graphics stack through wlroots. | Upstream device quirks and kernel event integration. | MIT. Low incremental effort. | Use upstream and test hardware classes without adding custom input drivers. |
| udev / systemd-udevd | Device discovery and permission management; already indirectly used by the image/systemd graphics path. | Rule quality directly affects device exposure. Keep rules narrow and auditable. | LGPL-2.1-or-later and mixed systemd components. Low cost if retaining systemd. | Use distro-provided device manager and avoid Seyrix-specific broad device permissions. |
| D-Bus | Standard desktop IPC for services, settings, portal and session integration. Present in dependency closure. | Bus policy and service activation need review. Avoid unrestricted bus access for apps. | Mostly AFL-2.1 or GPL alternatives depending component. Moderate integration. | Use scoped session/system bus policy and portals rather than inventing a new global IPC bus. |
| NetworkManager | Full connectivity management and UI APIs. Current image instead uses systemd-networkd/resolved with iwd available. | Adds privileged network service and a stable management API. | GPL-2.0-or-later. Moderate to high integration with settings UI. | Compare with existing networkd+iwd path after defining Wi-Fi, VPN, modem and captive-portal requirements. No decision now. |
| systemd-networkd / resolved | Existing image has wired networking and resolver integration. | Lighter feature scope than a complete user-facing manager. GUI and VPN integration need additional components. | systemd component licensing. Already low integration cost. | Retain for image and developer baseline unless product networking UI needs justify NetworkManager. |
| KVM and QEMU | Essential for disposable OS integration testing; QEMU available on host. KVM is a Linux virtualization interface. | Test virtual devices are not physical compatibility evidence. VM boundary/configuration and host workload require care. | QEMU GPL-2.0-or-later, KVM part of Linux GPL. Low test setup in this host, high effort for a full runtime matrix. | Keep QEMU as primary automated test path. Treat KVM acceleration as optional and never confuse with GPU passthrough proof. |

## 9. Windows compatibility assessment

### Compatibility architecture options

| Approach | Advantages | Disadvantages, maintenance and limits | Recommendation |
|---|---|---|---|
| Standard Wine integration | Mature upstream Win32/Win64 compatibility layer; maps Windows APIs to POSIX/Linux; supports desktop integration. | Per-app behavior varies. Installer, COM, .NET, licensing, anti-tamper and service dependencies can fail. No security sandbox by default. | Use upstream Wine behind an ordinary-user-friendly Seyrix manager. |
| Seyrix-managed compatibility service built around Wine | Centralizes .exe/.msi intake, prefix creation, version selection, app icons, launchers, file associations, sandbox policy, logs, updates, rollback and uninstall. Hides unnecessary prefix/runtime detail. | Seyrix owns the service, metadata database, runtime tests, UX, app upgrades and security response. Depends on Wine interfaces and must avoid privileged install execution. | Preferred product layer after a separately approved prototype. Keep it userspace and upstream-oriented. |
| Maintained Wine fork | Can carry a narrowly needed compatibility fix. | Continuous rebasing and security backports, ABI divergence, reduced upstream review, legal attribution and regression cost. Risks repeating maintenance burdens. | Avoid. Upstream fixes first, temporary small patch only with a clear owner and retirement plan. |
| Virtualization-assisted compatibility | Runs a licensed Windows guest for applications requiring Windows services or kernel drivers. Stronger OS boundary and broad native Windows behavior. | Requires Windows license, guest storage/RAM, update and malware policy, integration/clipboard/filesystem/GPU constraints, and often GPU passthrough. Not seamless or universal. | Optional per-app escape hatch for explicitly supported hardware and licensed guest. |
| Kernel-level Windows compatibility extensions | Theoretical access to kernel APIs and drivers. | Would create a complex Linux kernel fork, enlarge privileged attack surface, conflict with Linux driver/security models, and still not reproduce Windows semantics reliably. | Not recommended. No verified requirement demonstrates that userspace is insufficient. |

### Runtime and application behavior

- **PE executables and installers:** Wine's loader and user-space implementation interpret Windows PE binaries and implement Windows API behavior. These are not Linux ELF executables. `.exe` and `.msi` intake needs an explicit trust, origin, file signature, hash, malware-scanning, non-root install and rollback policy. An extension alone cannot prove safety.
- **32-bit and 64-bit:** Wine supports both architectures where the selected build/runtime includes corresponding components. A product image must decide whether to ship multiarch dependencies or managed runtimes. A 32-bit application may require 32-bit graphics and system libraries. This is not established in the current checkout.
- **Prefixes and per-application environments:** Separate prefixes reduce configuration collisions and ease reset/rollback. They do **not** create a security boundary. A Wine process can access host paths and user permissions unless an external sandbox restricts it.
- **Graphics:** DXVK maps Direct3D 8/9/10/11 to Vulkan. VKD3D-Proton implements Direct3D 12 on Vulkan and expects modern Vulkan features/drivers. Games without required Vulkan features, unsupported API behavior, anti-cheat approval, or acceptable latency may fail. OpenGL-based WineD3D remains a possible fallback with different feature/performance limits.
- **Audio and window integration:** PipeWire integration, Wayland window protocol handling, clipboard, input methods, notifications, scaling, icons and file associations need explicit per-runtime testing. Compositor-native windows do not provide safe resource isolation by themselves.
- **Install, update, rollback and removal:** Record app origin, chosen Wine/Proton/runtime and dependency versions. Make installs per-user and transactional where possible. Never run an installer elevated by default. On uninstall remove only its application data after clear user confirmation and preserve user documents. Runtime updates need staged testing and a rollback path.
- **Proprietary Windows services:** Applications depending on undocumented services, Microsoft Store components, Office activation/licensing, Adobe Creative Cloud identity/updates, DRM, device-specific APIs or Windows-only drivers can fail despite basic UI rendering.

### Named compatibility targets and limits

| Target | Realistic assessment |
|---|---|
| Microsoft Office | Version-specific. Some older and selected versions may function under Wine. Current Microsoft 365 desktop apps depend on evolving activation, identity, update and service behavior and must not be promised. Prefer supported web applications or Windows virtualization where desktop parity is required. Validate exact versions and licensing with owner-approved test cases. |
| Adobe Creative Cloud | High uncertainty and maintenance burden due installer, identity, licensing and service dependencies. No universal working status is claimed. Treat exact applications/versions as investigate-only until reproducible tests exist. |
| Steam and Windows gaming | Proton is designed around Steam Play and packages Wine plus components such as DXVK and VKD3D-Proton. It is a strong gaming candidate, not a general compatibility guarantee. Games can be blocked by launchers, DRM, anti-cheat, GPU feature requirements or publisher configuration. |
| DirectX 9, 10, 11 | DXVK translates D3D8–11 to Vulkan. Compatibility and performance depend on game-specific behavior, Vulkan extensions, GPU driver quality, shader compilation and game integrity policy. |
| DirectX 12 | VKD3D-Proton maps D3D12 to Vulkan, with modern Vulkan driver requirements and no promise of full API coverage or all hardware. |
| Kernel-level anti-cheat | Windows kernel anti-cheat drivers cannot be loaded as Windows kernel drivers under Wine. Some vendors provide Linux/Wine-compatible user-space configurations, and publishers must enable them. Many games remain unavailable. Do not bypass anti-cheat or represent kernel-driver support as a planned feature. |
| Windows kernel drivers | No general Windows driver compatibility. Linux hardware drivers are required. Use a licensed Windows VM only when the device can be assigned and the requirement is justified. |
| Proprietary services | If the required service or kernel contract is Windows-specific and unsupported by Wine, use a tested VM or declare unsupported. Do not add kernel hooks without a proven need and security review. |

## 10. Linux application compatibility assessment

| Format/workflow | Current state | Product implications |
|---|---|---|
| Native ELF | Existing Arch userspace runs Linux ELF applications. Compositor and shell are native C executables. | Preserve the Linux ABI and mainstream glibc compatibility. Package dependencies and filesystem conventions remain the base distribution's contract. |
| Dynamically linked programs | Supported by system library package set. | Stable system library updates and application ABI testing matter. Avoid replacing core libraries without ABI compatibility and upgrade plans. |
| AppImage | No integration in current tree. | Portable but relies on host kernel, FUSE or extraction support and may bundle libraries. Treat as optional import/launch format with signature/source and permission review. |
| Flatpak | No integration in current tree. | Attractive for app/runtime consistency and sandbox permissions. Add portal UX and permission inspection. Broad permissions can weaken sandboxing, so inspect manifests and expose grants. |
| Distribution packages | Current Arch package workflow is direct. | Good for system packages and developer base. Supporting Arch, Debian and RPM simultaneously would multiply packaging and support work. Avoid fragmented system package surfaces. |
| Portable bundles | No generic Seyrix bundle manager. | Can complement Flatpak or vendor-native packages but may duplicate runtimes and update mechanisms. Define one endorsed GUI path. |
| Development toolchains | Host has GCC, Clang, Rust, Cargo, Meson, Ninja, CMake and pkg-config. Project source uses C17 and Meson. | Development environment is usable for current code. Reproducible builder images, pinned toolchain versions and artifact provenance are not yet proven. |
| Linux GUI apps | Wayland clients and Weston terminal are used. | Native Wayland is demonstrated. XWayland and portals are not identified as product-level integration in this checkout. Verify each protocol and app lifecycle. |

**Recommendation:** Keep distribution packages as the trusted system base and development path. Choose one primary user-facing app source and runtime model after desktop permission UX is defined. Flatpak provides runtime isolation and portals when permission declarations are sensible. Do not endorse AppImage, multiple distro packages and custom portable bundles as equivalent first-class channels at once.

## 11. Security architecture assessment

Linux provides process credentials, capabilities, namespaces, seccomp, LSMs and newer Landlock restrictions. These can support Seyrix's policy layer without a custom kernel. They do not automatically secure all applications. A security design must define privilege boundaries, default-deny access, broker services, user consent, auditability, recovery and supported kernel minimums.

### Proposed layers

1. **System foundation:** upstream kernel and signed distribution packages. Remove development root-empty-password and tty autologin policy. Disable unnecessary services and unneeded module loading where operationally safe. Keep Secure Boot signing/key management and recovery policy explicit.
2. **Application identity:** unprivileged per-user application processes, minimal capabilities, separate namespaces for mount, PID, network and IPC where needed, `no_new_privs`, seccomp syscall allowlists, and Landlock filesystem/network restrictions where supported. Account for kernel ABI differences and fail closed if required controls are missing.
3. **Mandatory policy:** select AppArmor or SELinux after considering base distribution, profile availability, support skill and compatibility testing. Avoid running both as a casual product feature. Use LSM profiles as an additional layer rather than replacing DAC or namespaces.
4. **Device and DMA policy:** use logind/seat mediation for GPU/input device descriptors; restrict USB and raw block access. Enable IOMMU where supported and configure device assignment deliberately. QEMU virtual hardware does not prove host IOMMU isolation.
5. **Updates and integrity:** signed image metadata and payloads, rollback-resistant versioning where appropriate, measured/verified boot policy, key rotation, SBOMs, and recovery media. Secure Boot alone does not establish a secure update chain.
6. **Desktop permissions:** use xdg-desktop-portal-style brokers for files, screenshots, screen capture, notifications and device handoff. Limit D-Bus names and socket access. Wayland narrows some cross-client inspection compared with legacy display models, but is not itself a sandbox.

### Windows runtime isolation requirements

Wine prefixes are data/configuration containers. They are not sandboxes. Windows installers and apps should run as the ordinary user, in a dedicated mount/PID/network namespace with a private application data root, access only to the selected executable, prefix and explicitly granted folders. Deny home, SSH/GPG keys, browser profiles, credential stores, unrelated processes, raw devices and broad system/session bus access by default. Provide file-open/save through portals and document grants. Filter or broker network access. Use seccomp, Landlock and an LSM profile where compatible, and test the effective boundary with adversarial path, `/proc`, socket, symlink, device and IPC cases.

A sandboxed runtime still has access to resources intentionally granted to it and can attack the kernel through available syscalls. Sandbox tests and threat models need review. Flatpak's default isolation is useful evidence and a potential implementation base, but its own documentation warns that declared filesystem, device and bus permissions determine effective exposure.

**Security feasibility:** High at an architectural level using Linux mechanisms. **Security readiness:** Low in this checkout because there is no app sandbox policy, policy broker, production boot/update trust chain, or Windows application integration.

## 12. Desktop and graphics architecture assessment

The current C17/wlroots compositor already owns window and workspace policy while delegating DRM/KMS, libinput, rendering, seat access and protocol implementation. This is a sound starting boundary for the unified Seyrix desktop. The requested dock, top menu bar, Control Center, traffic-light controls, rounded windows, animations and Spaces-style workspaces require product work and integration, not a custom kernel. The source tree has no separate component named Display Core; the compositor is the current display/session server.

The selected checkout provides four global workspaces with a small panel for selecting them ([compositor architecture](../compositor-architecture.md#L40-L46), [panel behavior](../compositor-architecture.md#L89-L96)), fullscreen/maximize window states, server-side title bars, and Hybrid/automatic tiling ([Phase 2D.1](../phase2d1-report.md#L18-L40)). The separate Phase 2D.2 PASS branch adds a launcher, switcher, app catalog and dock, with graphical test evidence in `docs/phase2d2-local-stage2-report.md` at `e05c66f` (lines 58–65). The separate Phase 2D.3 branch contains an early GTK Settings app and session supervisor, while its acceptance remains incomplete. These are reusable foundations, not the complete requested desktop. The current-checkout limits include no animated switching, launcher, taskbar, or per-monitor workspaces ([compositor limits](../compositor-architecture.md#L138-L145)). Across the inspected refs, rounded-window rendering, traffic-light-style controls, a top menu bar and finished Control Center behavior are not established. Automatic tiling exists, while drag-to-edge window snapping is **unverified**.

| Foundation | Complexity and control | Maintainability/security/performance | Suitability |
|---|---|---|---|
| wlroots | C library with established DRM, libinput, scene, protocol and headless backends. Existing code is already coupled to `wlroots-0.20`. | High control over compositor policy. Unstable API series causes upgrade work. Smaller internal abstraction surface than raw DRM. Security depends on protocol lifecycle and privilege boundaries. Performance is suitable when GPU renderer works, but current assessment has no hardware benchmark. BSD-licensed project with dependency license audit required. | **Best near-term foundation** because Seyrix already has code and acceptance evidence here. Keep wlroots behind local modules to limit API coupling. |
| Smithay | Rust compositor-building blocks with protocol and backend layers. Requires Rust architecture and rewriting the current compositor. | Rust can improve memory safety for new code but does not guarantee a secure compositor. Greater project rewrite and contributor/toolchain cost. It offers control with less existing Seyrix reuse. | Technically credible alternative if project chooses Rust for a new compositor. No current evidence supports a rewrite. |
| Direct Wayland + DRM/KMS | Maximum implementation control and no compositor framework dependency. | Highest protocol, input, GPU buffer, synchronization, hotplug, color-management, and security burden. More code must be maintained by Seyrix. Performance is not automatically better than wlroots. | Not recommended without a concrete requirement that wlroots/Smithay cannot satisfy. |
| Weston or other compositor | Proven reference and fallback. | Provides a complete maintained compositor but limits product-level behavior and UI integration. | Keep for diagnostics/reference, not as final Seyrix shell. |

**Recommendation:** Continue the existing compositor architecture in future authorized work. Preserve the C policy modules and unit tests. Keep wlroots-facing code modular and track the supported wlroots API. Evaluate animations using frame scheduling and tested renderer behavior, not a second desktop or one-off GPU path. No desktop redesign or implementation is in scope here.

## 13. Build and development infrastructure assessment

The existing build system uses Meson/Ninja for desktop projects and root-only Archiso scripts for ISO generation. It writes package/version and image metadata. The architecture is useful for a Linux prototype, while mutable rolling package repositories and missing cross-branch canonicalization limit repeatability.

Recommended future workflow after approval:

- Pin the source revision, kernel config, package repository snapshot, compiler/toolchain, build container/VM and environment. Record all inputs and hashes.
- Build as an unprivileged user where possible. Keep unavoidable privileged image assembly inside a disposable, narrowly scoped builder VM. Do not install packages on developer hosts as a prerequisite to routine validation.
- Use a declarative image definition and deterministic staging. Generate SPDX or CycloneDX SBOMs, source/license manifests and signed artifact attestations.
- Run Meson unit suites under GCC and Clang, ASan/UBSan and focused TSan where compatible. Keep sanitizer findings distinct from ordinary test status.
- Run boot and integration suites under QEMU/OVMF and BIOS only when required. Use disposable disks, unique output directories, no host passthrough by default, immutable candidate image identity and retained serial/screenshots/logs.
- Add CI for lint, build, unit, package-policy, license, SBOM and reproducibility checks. Treat hardware-specific jobs as explicitly labeled manual or lab jobs.
- Track kernel and userspace updates with a bounded support window, staging channel, boot fallback, signed image metadata and tested rollback.

No CI workflow or reproducible ISO pipeline was present in the listed tracked project files. This does not rule out external CI, which was not inspected. The current image's documented empty-password root console policy is development-only ([architecture security notes](../architecture.md#L26-L34)); the graphics profile also enables tty1 autologin for the development user ([getty drop-in](../../config/graphics-overlay/airootfs/etc/systemd/system/getty@tty1.service.d/20-seyrix-dev-autologin.conf#L1-L3)).

## 14. Licensing and upstream maintenance considerations

The Linux kernel is GPL-2.0-only with the syscall exception. Kernel module distribution and derivative kernel works require appropriate GPL compliance analysis. The Linux userspace stack is mixed-license. The repository includes Archiso's GPL-3.0-or-later text, while the Seyrix source has no project-wide license declaration in this checkout. wlroots, Mesa, systemd, Wine, Proton subcomponents, codecs, fonts and firmware each need package-level inventory and notice/source obligations review. Firmware blobs can have separate redistribution terms.

The Arch image already retains package metadata and license files in historical build evidence. This is a useful starting control, not complete legal approval. Before redistributing Seyrix images, decide the project source license, component contribution terms, third-party notice format, source availability obligations, trademark/branding policy, Microsoft Windows licensing for virtualization, and patent/export review where applicable.

**Upstream maintenance recommendation:** consume vendor/distribution packages for kernel, Mesa, systemd, Wayland and Wine/Proton. Keep local changes small, documented, submitted upstream where appropriate and linked to owner-reviewed issues. Assign owners for CVE intake, supported versions, patch retirement and end-of-life transitions. Avoid maintaining private forks of foundational components.

## 15. Baseline build and test results

### Executed during this assessment

| Command | Environment | Result | Limits and reproducibility |
|---|---|---|---|
| `meson setup /tmp/seyrix-phase0-baseline.E1emOC/compositor desktop/compositor --buildtype=debugoptimized --wrap-mode=nofallback && meson compile -C /tmp/seyrix-phase0-baseline.E1emOC/compositor && meson test -C /tmp/seyrix-phase0-baseline.E1emOC/compositor --print-errorlogs` | Arch Linux x86_64, GCC 16.2.1, Meson 1.12.1, Ninja 1.13.2, wlroots 0.20.2, Wayland server 1.26.0 | **PASS** — build completed, Meson tests 2/2 passed: compositor window management and compositor geometry, exit 0. Test log SHA-256 `44f013f029c906af2807a5ae3eb22d7e0b91eea8f94c274be5d15ff5abf0dff4`. | Build and test outputs are isolated in `/tmp/seyrix-phase0-baseline.E1emOC`. Re-run is possible on a compatible dependency set. It does not prove ISO or runtime behavior. |
| `set -e; root=/tmp/seyrix-phase0-baseline.E1emOC; for project in shell protocol-probe; do meson setup "$root/$project" "desktop/$project" --buildtype=debugoptimized --wrap-mode=nofallback; meson compile -C "$root/$project"; meson test -C "$root/$project" --print-errorlogs; done` | Same host and temporary root, GCC 16.2.1, installed Wayland deps | **PASS** — shell and protocol-probe builds succeeded. Meson reported no tests defined for either project. | Build is reproducible only if host dependency versions stay available. Test coverage for these subprojects was **NOT RUN / no tests defined**. |

No existing full-headless integration script was run because the checked-in script requires root and installs a temporary symlink under `/usr/bin`. The host session is unprivileged, and the restriction against host changes applies. No packages were installed. No Archiso build, QEMU run, physical disk operation, physical GPU initialization, or hardware test was performed. Those checks are **NOT RUN**.

### Historical results, not rerun here

Phase reports contain prior successful UEFI/QEMU and compositor acceptance evidence for specific image hashes and source revisions. They are useful but bounded by their own recorded hardware, renderer, ISO, commit and test scope. They are not evidence that the current checkout was just rebuilt or that a physical GPU was tested. The Phase 2C.2 EGL lifecycle finding and Phase 2D.3B.5 incomplete acceptance remain open as documented.

## 16. Proposed migration and preservation strategy

No migration or branch/repository creation is authorized by this report. Recommended sequence after the project owner resolves repository identity:

1. Identify the exact independent-kernel source repository and official project repository. Record URLs, default branches, refs, last known good commits, build instructions, license and release artifacts.
2. Preserve the independent kernel as an independently buildable historical project. Retain its remote and branches. Capture a verified source archive or mirror, checksums, toolchain and build logs. Keep buildable tags and artifacts in a separate backup location under existing preservation policy.
3. Decide whether Linux experimentation belongs in a separate repository or isolated workspace. Given the local `Seyrix-Linux` project already exists, do not repurpose or rewrite the kernel project to make this checkout canonical without owner approval.
4. If approved, create an isolated experimental branch/repository/worktree from an explicit source revision. Keep custom kernel and Linux prototype changes separate. Maintain a clear rollback path to the saved kernel commit and reproducible build instructions.
5. Define success gates before prototyping, including source provenance, boot/update integrity, app compatibility, Wine isolation, hardware matrix, desktop milestones, package/license compliance and reproducible build requirements.
6. Require separate approval before implementation, branch/ref changes, remote operations, migration or production decisions.

**Rollback:** Retain the original kernel repository, all refs and tags, ISO/build artifacts, reports and evidence unchanged. A Linux experiment can be discarded without altering those. Do not delete old code based on reuse classifications.

## 17. Risk register

Ranking uses severity and likelihood estimates for a future product. Likelihood is engineering judgment, not a measured probability.

| Rank | Risk | Severity | Likelihood | Evidence and mitigation |
|---:|---|---|---|---|
| 1 | The custom kernel and authoritative source repo are absent or mismatched | Critical | High until resolved | Local checkout contains no kernel source; task URL differs from configured remote. Identify and preserve the kernel before any migration decision. |
| 2 | Accidental loss or inability to rebuild the independent kernel | Critical | Medium | No kernel source/build verification was possible. Preserve exact refs, toolchain, artifacts and build instructions before any future structural changes. |
| 3 | Untrusted Windows applications gain access to user files, credentials or devices | Critical | High without explicit sandbox | Wine prefix is not a sandbox. Design independent OS sandbox and permission broker before app launch integration. |
| 4 | Unverified update chain, development root access and autologin reach users | Critical | Medium | Current docs identify permissive development image defaults. Establish signed boot/update policy and production identity model. |
| 5 | Linux image package inputs drift and cannot reproduce tested release | High | High with rolling repos | Existing Arch repo inputs are mutable. Pin snapshots/toolchains and require reproducibility and rollback evidence. |
| 6 | Windows compatibility expectations exceed Wine/Proton coverage | High | High | Office, Adobe, kernel anti-cheat, services and drivers are version/vendor-specific. Publish tested app/version matrix and unsupported limitations. |
| 7 | Compositor or graphics stack regression during upstream API updates | High | Medium | wlroots 0.20 API coupling and unresolved EGL lifecycle record. Keep adapter boundaries and run controlled upgrade/test matrix. |
| 8 | Lack of license and firmware redistribution compliance | High | Medium | No project-wide license; package licenses mixed. Generate SBOM and legal review for shipped artifacts. |
| 9 | Branch/worktree divergence causes status and evidence confusion | High | High | Multiple side refs, prunable worktrees and uncommitted changes in other directories. Define canonical branch and preserve artifacts before integration. |
| 10 | QEMU software tests are mistaken for hardware support/performance proof | Medium–High | Medium | Existing QEMU evidence is virtual/software-rendered. Build a later physical test matrix without conflating it with QEMU. |
| 11 | Minimal custom system creates a large maintenance burden | High | Medium | Strategy 1 would transfer kernel/userspace/security/update ownership to a small project. Start with maintained distro and focus on differentiation. |

## 18. Recommended architecture

**Recommendation, not an owner decision:**

- Upstream Linux kernel with distribution-maintained configuration and near-zero Seyrix patch carry.
- Maintained Linux distribution as the initial package and ABI foundation.
- A later immutable or image-based deployment model with signed metadata, tested rollback and recoverable user data.
- Existing C17 Seyrix compositor, initially continuing on wlroots, with a unified Aero-inspired shell and no Chroma desktop line.
- Native Wayland applications and Linux ELF ABI, with a coherent app installation policy and portals.
- Upstream Wine as an optional compatibility engine managed by an unprivileged Seyrix application service. Proton remains primarily the Steam path. No custom kernel extension or maintained Wine fork without a demonstrated requirement.
- Per-app Wine environments paired with OS-enforced filesystem, process, device, bus and network isolation. Prefix separation alone is insufficient.
- QEMU/OVMF and automated unit/integration tests as the primary development loop, followed by a separately approved physical hardware matrix.
- Signed, reproducible build pipeline, SBOM, license inventory, security update policy and owner-assigned maintenance duties before release.

This architecture keeps Seyrix differentiated in its desktop, permissions, application lifecycle and release experience while consuming upstream Linux functionality. The existing evidence supports feasibility, but kernel preservation and source identity remain prerequisites.

## 19. Proposed development roadmap

This is a proposal only. It authorizes no implementation.

1. **Repository provenance and preservation:** reconcile `Seyrix` and `Seyrix-Linux`, identify kernel source, history, build status and licensing. Record verified preservation checkpoints.
2. **Owner architecture decision:** approve whether and where a Linux prototype may exist, supported base/release cadence, LTS policy, license approach, update model and explicit non-goals.
3. **Prototype requirements:** define x86-64/UEFI target, minimum hardware, image reproducibility, signed boot/update/recovery requirements, performance measures and acceptance tests.
4. **Isolated Linux foundation prototype:** only after separate approval, build an image on a maintained base with a stock upstream kernel and minimal local patches. Boot in disposable QEMU and prove rollback/recovery.
5. **Desktop integration:** run the current compositor and shell as unprivileged Wayland session. Add only approved missing native services and accessibility/application integration.
6. **Application and security prototype:** choose one native Linux application path. Integrate a small, explicitly tested Wine app set with per-app sandbox and portal permission controls. Keep unsupported Office/Adobe/games out of claims until tested.
7. **Reliability and release gates:** reproducible signed images, SBOM/license checks, sanitizer disposition, QEMU regression, hardware matrix, CVE workflow, rollback and recovery tests.
8. **Owner review:** compare measured prototype outcomes with the preserved independent kernel and decide whether to continue, pause or abandon the experiment.

## 20. Decisions requiring project-owner approval

1. Confirm which repository is canonical and whether the supplied `Andrew281003/Seyrix` URL is private, redirected or a separate project from `Andrew281003/Seyrix-Linux`.
2. Identify the independent kernel source and confirm its owner, current branch/tag, license, independent build status and preservation obligations.
3. Approve an isolated Linux prototype assignment and its location. This report and its verdict do not authorize implementation.
4. Choose a distribution foundation, kernel/LTS policy and service model after requirements review.
5. Decide whether Seyrix targets an image-based, atomic update and rollback model, and who owns signing keys and recovery.
6. Select a project-wide license and third-party notice/source compliance policy.
7. Approve Windows compatibility support targets, app permission defaults, sandbox guarantees and whether VM-based Windows fallback is in scope.
8. Confirm the unified Aero-inspired visual direction and remove Chroma from current planning materials through a separately authorized documentation update.
9. Define hardware, Secure Boot, proprietary GPU driver, persistence and release-support commitments.
10. Assign maintainers for kernel updates, base packages, compositor API upgrades, Windows runtimes, security response and CI.

## 21. Unverified assumptions and outstanding questions

- Whether `Andrew281003/Seyrix` is the independent-kernel repository, a private repository, or an inaccessible project URL. Only its advertised Git refs were observed; content was not read.
- Whether the custom kernel exists in another local workspace, remote, archive or machine. It was not found in `/home/quake/Projects/Seyrix-Linux` and a neighboring MossOS project is not confirmed as Seyrix.
- Whether the latest audit branch's uncommitted `audit/report.md` and `audit/ledger.md` updates are intentional active work. They remain untouched and are not incorporated in the assessment's checked-out branch status.
- Whether old QEMU images and artifacts can be rebuilt with currently available Arch packages.
- Which Windows app versions and workflows are actual product requirements. No Wine/Proton execution occurred.
- Which supported hardware, GPU vendors, Secure Boot policy, update model, persistent storage and user data migration requirements Seyrix intends to support.
- Whether PipeWire, NetworkManager, Flatpak, AppArmor or SELinux are available and supported by the eventual selected base. Host package availability is not a product-level compatibility result.
- Whether the project has external CI, contribution policy or source licensing decisions outside this checkout. Those were not inspected.

## 22. Final feasibility verdict

**CONDITIONAL GO:** The evidence supports the technical feasibility of continuing an isolated Linux foundation prototype. This checkout already boots an upstream Arch Linux kernel and contains an independently developed Wayland desktop stack. The existing compositor and test structure provide tangible reusable work. A future architecture can keep local kernel changes minimal, use mainstream Linux application ABI, and build an original unified desktop.

The condition is material. The assignment describes transition from an independent Seyrix kernel, but the inspected repository does not contain that kernel and its configured remote differs from the supplied repository URL. No preservation, independent buildability, licensing, or migration comparison for that kernel can be established. The current Phase 2D.3B.5 work is also incomplete, and the later stabilization branch has no runtime verification. Before implementation, the project owner should assign a **read-only repository identity and kernel provenance reconciliation**, recording the authoritative repos, exact kernel refs, license, build instructions, artifact hashes, and preservation plan. After that, the owner can issue a separate, isolated Linux foundation prototype assignment with measurable gates. This verdict itself authorizes no branch, migration, source edit or release action.

---

## Upstream references

- [Linux kernel active release and longterm status](https://www.kernel.org/releases.html)
- [Linux kernel self-protection documentation](https://www.kernel.org/doc/html/latest/security/self-protection.html)
- [Linux Landlock userspace API and limitations](https://docs.kernel.org/userspace-api/landlock.html)
- [systemd service execution and sandbox controls](https://freedesktop.org/software/systemd/man/latest/systemd.exec.html)
- [Wayland protocol and model of operation](https://wayland.freedesktop.org/docs/book/Protocol.html)
- [Wine project overview](https://www.winehq.org/about)
- [Valve Proton source and runtime documentation](https://github.com/ValveSoftware/Proton)
- [DXVK implementation and supported Direct3D APIs](https://github.com/doitsujin/dxvk)
- [VKD3D-Proton Direct3D 12 implementation](https://github.com/HansKristian-Work/vkd3d-proton)
- [Flatpak sandbox permissions](https://docs.flatpak.org/en/latest/sandbox-permissions.html) and [basic concepts](https://docs.flatpak.org/en/latest/basic-concepts.html)
- [PipeWire multimedia framework](https://docs.pipewire.org/) and [NetworkManager reference manual](https://networkmanager.pages.freedesktop.org/NetworkManager/NetworkManager/NetworkManager.html)
- [Smithay compositor building blocks](https://github.com/Smithay/smithay)
- [wlroots modular compositor architecture](https://github.com/Seafoam-Labs/wlroots)
