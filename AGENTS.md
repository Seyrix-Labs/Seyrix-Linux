# Seyrix-Linux — Agent Instructions

## Repository Hygiene and Script Policy

- Never commit or push temporary scripts, diagnostic utilities, experimental benchmarks, or one-off automation.
- Keep temporary tooling and generated artifacts in Git-ignored local directories.
- When persistent development automation is necessary, consolidate it into the single root-level Python script `dev.py`.
- `dev.py` must support environment validation, compilation, testing, and application launching when those operations exist in the repository.
- Reuse existing native build systems.
- Return accurate exit codes and stop when mandatory checks fail.
- Additional standalone automation scripts require explicit owner approval.
- Permanent regression tests, essential build-system files, and CI/CD workflows are exempt from this policy.
- Review staged files before every commit and push.
