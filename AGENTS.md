
# Seyrix-Linux — Agent Instructions

## Engineering principles

- Prioritize correctness, stability, and security over speed.
- Preserve existing architecture unless a change is justified.
- Never claim a test passed without execution evidence.
- Distinguish PASS, FAIL, INCOMPLETE, and NOT RUN.
- Do not merge, push, promote an ISO, or modify physical disks without authorization.
- Preserve existing worktrees, build artifacts, and diagnostic evidence.
- Avoid unbounded debugging loops and repeated identical tests.

## Execution mode

- Work in single-agent mode.

## Repository Hygiene and Script Policy

- Never commit or push temporary scripts, diagnostic utilities, experimental benchmarks, or one-off automation.
- Keep temporary tooling and generated artifacts in Git-ignored local directories.
- When persistent development automation is necessary, consolidate it into the single root-level Python script `dev.py`.
- `dev.py` must support environment validation, compilation, testing, and application launching.
- Reuse existing native build systems.
- Return accurate exit codes and stop when mandatory checks fail.
- Additional standalone automation scripts require explicit owner approval.
- Permanent regression tests, essential build-system files, and CI/CD workflows are exempt from this policy.
- Review staged files before every commit and push.

## Completion criteria

A development task is complete only when its required
verification passes and its documentation reflects the
actual results.

An incomplete task must retain a resumable checkpoint.

## Constitutions

Follow [ENGINEERING.md](ENGINEERING.md) for system-wide engineering and acceptance requirements and [DESIGN.md](DESIGN.md) for the Seyrix Cosmic Design Language.
