# Seyrix Engineering Constitution

**Scope:** Seyrix-Linux system engineering and release acceptance
**Status:** Consolidated engineering requirements; formal ratification is not recorded.

## Engineering priorities

- Stability and correctness take priority over schedule and optimization.
- Use the upstream Linux kernel by default. Kernel changes require demonstrated need and explicit approval.
- Apply least privilege at process, service, IPC, packaging, and user interface boundaries. Validate untrusted inputs and fail safely.
- Protect user privacy and sensitive data. Collect and expose only what a feature needs; never commit secrets or private data.
- Make builds reproducible by recording source and dependency versions, controlling build inputs, and retaining useful build and test evidence.
- Build accessibility into native interfaces: keyboard use, visible focus, readable contrast, display scaling, accessible labels, non-color-only status, and reduced motion.
- Measure before making performance claims. Report results with the hardware, workload, method, and software revision used.

## Performance targets

These are required targets, not achieved results. They become enforceable release gates after reference hardware and repeatable measurement procedures are established and documented.

| Metric | Target |
|---|---:|
| Total idle system RAM | ≤256 MiB |
| Total idle CPU | ≤0.5% |
| Boot to usable desktop | ≤10 seconds |
| Idle compositor RAM | ≤100 MiB |
| Idle shell RAM | ≤30 MiB |
| Reference refresh rate | 144 Hz |
| Frame interval | 6.944 ms |

Until that baseline exists, report measurements as unverified against these targets; do not present the targets as achieved results.

## Acceptance gates

- Define acceptance checks for each change and run the affected builds and tests. Cross-component changes require integration checks.
- Validate system images and graphical behavior in fresh, disposable environments where applicable; do not infer runtime acceptance from a successful build.
- Record the revision, relevant dependency versions, commands, outcomes, and limitations. Mark blocked or unrun checks as such.
- Stability, security, accessibility, and data safety take precedence over visual effects or performance goals. Unresolved release-critical security or data-loss defects block release.
- A release requires its applicable acceptance gates to pass. Unverified hardware or performance requirements remain explicit limitations.
