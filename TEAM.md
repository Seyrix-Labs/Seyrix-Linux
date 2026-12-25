# Seyrix-Linux — Team Ownership & Engineering Agreement

**Status:** Proposed v1.0 · 17 December 2026
**Repository:** https://github.com/Seyrix-Labs/Seyrix-Linux
**Scope:** All contributors and coding agents. Effective after both maintainers approve.

## 1. Mission

Build a reliable, secure, performant Arch-based Linux desktop with a native C17/wlroots compositor and a coherent cosmic design identity. Prioritize Linux applications before Windows compatibility. Use the upstream Linux kernel; kernel changes require demonstrated need and explicit approval. Stability gates take precedence over calendar targets.

## 2. Roles and ownership

| Area | Primary owner | Review / coordination |
|---|---|---|
| System architecture, Archiso, boot, packages | Quake (Core) | Desktop owner for integration impact |
| Compositor, Wayland, XWayland, window policy | Quake | Desktop owner for interface changes |
| Session services, security, graphics, performance | Quake | Desktop owner for consumer requirements |
| Installation, updates, release engineering | Quake | Joint release approval |
| SWS Windows compatibility research (later) | Quake | Joint scope and security approval |
| Orbit file explorer | Friend (Desktop) | Quake for security and system interfaces |
| Settings application UI | Friend | Quake for privileged operations and session APIs |
| Native utilities, app UX, icons, wallpapers | Friend | Quake for integration and performance |
| Cosmic design and Singularity visual reference | Friend | Joint design approval; Core owns boot integration |
| Shell UI, launcher, dock, switcher | Friend | Quake for IPC, compositor and lifecycle contracts |
| Shared protocols, dependencies, release gates | Joint | Both owners approve |

The friend’s identity, skills and acceptance of this assignment are not yet established. Ownership means accountability and review, not exclusive permission to contribute. Either contributor may propose changes in another area through an issue and PR. Neither may bypass the other owner's review for cross-boundary changes.

## 3. Boundaries

Core owns system behavior, privilege boundaries, process lifecycle, protocol implementation and system packaging. Desktop owns presentation, application behavior and user workflows. Settings UI must not independently implement privileged system operations; use a reviewed, narrow service interface. Shell UI changes must preserve compositor IPC contracts. Orbit must run as an ordinary user and must not silently elevate privileges. Singularity must never artificially delay boot.

Existing repository paths include `desktop/compositor/`, `desktop/shell/`, `desktop/common/`, `desktop/protocol-probe/`, `config/`, `build/`, and `tests/`. Proposed native application directories are not assumed to exist. Agree on new paths before introducing them. Shared build scripts and protocol definitions require joint review. Use issue labels for ownership rather than assuming every file under a directory belongs exclusively to one person.

## 4. Parallel work plan

| Stage | Core track | Desktop track | Gate |
|---|---|---|---|
| 0.2 | Fresh ISO and graphical runtime acceptance | Design references and non-invasive app planning | Traceable ISO, documented runtime results |
| 0.3 | Resolve or explicitly disposition foundation defects | Orbit prototype on standard Linux; inspect preserved Settings lineage | Baseline regression checks pass; unresolved risks recorded |
| 0.4 | Linux app compatibility: Wayland, XWayland, GTK, Qt, Electron | Orbit navigation, file operations and error handling; test representative apps | Representative apps launch, interact and exit reliably |
| 0.5 | Package lifecycle, portals, session services, persistence contracts | Settings UI, file associations, launcher integration | Install/remove and session workflows validated |
| 0.6 | Service and packaging integration | Native utilities, Orbit and Settings acceptance | Native apps meet functional and safety criteria |
| 0.7 | Boot integration and compositor motion support | Cosmic visual identity, icons, accessibility, Singularity assets | No regressions or artificial boot delays |
| 0.8 | Persistent installation, recovery, updates | Installer UX and recovery UI where appropriate | Disposable-disk installation and recovery tested |
| 0.9 | System security, performance, hardware validation | Usability, accessibility and app regression testing | Joint alpha readiness review |
| 1.0 | Linux alpha release | Linux alpha release | Both owners approve release scope |
| 1.1+ | SWS research after Linux foundation | Compatibility UX only after backend contracts | Separate compatibility and isolation acceptance |

This is a proposed dependency-driven plan, not a committed calendar. Use GitHub milestones for dates and issues for assignments. Start with small independently testable tasks. Desktop prototypes may run on ordinary Arch/Wayland before Seyrix integration. Do not treat prototype success as Seyrix runtime acceptance.

## 5. GitHub workflow

1. Create an issue with objective, owner, scope, dependencies and acceptance checks. Assign one accountable owner; split work if ownership is ambiguous.
2. Branch from the agreed integration baseline, not an arbitrary old branch. Examples: `core/123-xwayland`, `desktop/124-orbit-navigation`, `fix/125-session-cleanup`. Preserve existing Codex branches until reconciled.
3. Keep changes focused. Commit logical units with descriptive messages. Do not commit ISO images, secrets, local caches, machine-specific paths or unrelated generated artifacts.
4. Push the feature branch and open a PR referencing the issue. Include concise summary, tests, known limitations and interface changes.
5. Obtain the relevant owner's review. Cross-component, security, shared protocol and release changes require both owners' approval. An agent's review does not substitute for human approval.
6. Merge only into the agreed integration branch after required checks pass. Promote to main only at an approved milestone. Never force-push shared branches or rewrite another contributor's history without explicit agreement.
7. Synchronize frequently; resolve conflicts with the affected owner. Do not silently discard changes. Keep rollback paths available.

Proposed protection: require PRs, passing CI and review by the other contributor where feasible; disable force pushes and branch deletion on protected branches. Configure CODEOWNERS only after GitHub usernames and actual paths are verified. GitHub Projects, labels and milestones are proposed, not configured by this document.

## 6. Engineering rules

- Use native systems languages consistent with the existing architecture. New language/runtime dependencies require a reason and review. Avoid introducing a second UI stack without evaluating integration cost.
- Maintain clear module boundaries, explicit ownership and lifetimes, checked arithmetic and error propagation. Follow existing formatting and build conventions.
- Preserve upstream licenses; review redistribution and dependency licenses. Never copy proprietary code or assets without authorization.
- Prefer upstream packages and supported APIs. Pin or record versions for reproducible acceptance. Do not silently patch the Linux kernel or fork dependencies.
- No premature optimization. Measure CPU, memory, latency and rendering performance under reproducible workloads before claiming improvement.
- Never claim tests passed unless executed successfully. Distinguish historical results, current results, blocked tests and unverified hardware.
- Treat secrets, credentials and private user data as sensitive. Never commit them or expose them in logs.
- No destructive host operations, physical storage writes, privilege changes or production deployment without explicit authorization. Use disposable VMs and virtual disks for destructive testing.
- Apply least privilege. Validate untrusted inputs, IPC messages, file paths and package metadata. Avoid shell command construction from untrusted data.

## 7. Application-specific requirements

Orbit: navigation, keyboard access, hidden files, permissions, symlinks, Unicode names, large directories and clear errors. File deletion and overwrite must have explicit safe behavior; never follow symlinks blindly in recursive operations. Test cancellation and partial failures. Avoid blocking the UI on filesystem operations.

Settings: separate presentation from privileged operations; authenticate sensitive changes through reviewed mechanisms. Validate settings before applying them, provide failure feedback and preserve recovery behavior. Reproduce the historical recovery regression before declaring it fixed.

Shell: preserve focus, workspace, window lifecycle and launcher semantics. Test repeated opening/closing, multiple windows, scaling and input. Coordinate changes to shared IPC and protocol versions.

Cosmic identity: monochrome-first, restrained astronomy-inspired geometry and motion, readable contrast, keyboard accessibility and reduced-motion support. Orbit and Singularity are established names; other cosmic names remain proposals. Preserve the HTML boot animation as a design reference; actual boot rendering must be tested independently.

## 8. Testing and acceptance

Every issue defines its own acceptance checks. At minimum, run affected component builds and tests; cross-component changes require integration tests. Use fresh build directories and disposable environments for ISO and graphical acceptance. Record commit, dependency versions, test commands and outcomes. Retain concise evidence for failures and safety-critical results.

Core checks: boot, session startup/shutdown, input, output, window lifecycle, IPC, memory/concurrency, graphics fallback and package operations as applicable. Desktop checks: launch/exit, interaction, keyboard navigation, error states, data safety, scaling and repeated use. Shared checks: representative Linux apps, session recovery, resource usage and regressions.

Definition of done: scope satisfied; code reviewed; relevant tests passed; no new unresolved critical defect; limitations recorded; integration and rollback considered. Blocked checks remain blocked, not passed. A known limitation may be accepted only by the appropriate owners, with explicit scope and rationale. Release-critical security or data-loss defects block release.

## 9. Codex and AI agents

Each contributor controls their own agent session and branch. Give agents exact repository, branch, scope, acceptance criteria and authorization boundaries. Agents must inspect applicable AGENTS.md and TEAM.md instructions, preserve unrelated work, and report conflicts instead of overriding them. Use relevant skills selectively; do not load every skill or run broad indexing without benefit.

Agents must not modify another owner's active branch, merge PRs, change repository protections, perform destructive operations or make architecture decisions outside their assigned scope without approval. Push only authorized branches. Verify claims with commands and evidence. Report blockers, assumptions, untested behavior and changes made. Human owners remain accountable for generated code.

## 10. Minimal documentation

Maintain TEAM.md for ownership and rules, AGENTS.md for agent instructions, and the existing `docs/roadmap.md` for planning. Prefer updating existing architecture, build, testing and design references. Do not create routine standalone reports, duplicate roadmaps or task-specific planning files. Use issues and PRs for routine plans and results. Preserve significant ADRs, reproducible evidence and security findings. Archive obsolete material after review rather than deleting historical evidence blindly. Existing mandatory reporting instructions remain in effect until explicitly reconciled by the maintainers.

## 11. Coordination and disputes

At the beginning of a work session, check assigned issues, open PRs and integration baseline. Announce changes to shared interfaces before implementation. Keep issue status current (Backlog, Ready, In Progress, Review, Blocked, Done). When blocked by the other track, agree on an interface or mock rather than modifying their branch. Review integration regularly; schedule dates together based on availability.

Resolve disagreements using evidence, tests, security implications and maintainability. The primary owner decides routine implementation within approved contracts. Shared architecture, release, security and breaking interface decisions require joint agreement; defer unresolved decisions rather than bypassing review. Emergency fixes must be narrowly scoped, reviewed as soon as practical and documented in the issue.

## 12. Adoption checklist

- Both contributors approve or revise ownership and rules.
- Record the friend's GitHub username and actual responsibilities.
- Confirm repository access and least-privilege permissions.
- Confirm integration baseline after Phase 0.2 and reconcile preserved branches.
- Update existing roadmap with owners, dependencies and agreed dates.
- Configure GitHub issues, project board, milestones, review rules and CODEOWNERS where supported.
- Reconcile AGENTS.md with the minimal-documentation policy.
- Assign first independent tasks and verify local build/test setup for both contributors.

**Approval:** Quake — pending; Desktop owner — pending. No repository settings, permissions or branches are changed by this draft.
