# Seyrix-Linux

Seyrix-Linux is an x86-64 operating system in development. Its Arch Linux foundation uses the upstream Linux kernel through Arch's `linux` package, systemd, pacman, and Archiso. A native C17 compositor built on wlroots serves a Wayland-first desktop with a single configurable shell. Development prioritizes stability, security, maintainability, and measurable performance.

## Development status

The latest defensible accepted development baseline is Phase 0.2.6 (`95718eb`). It includes the Phase 2D.2 desktop, two consecutive full KVM runs with 134/134 stages passing in Phase 0.2.5, and the Phase 0.2.6 D-Bus verification (2/2 focused tests passed; 25 upstream tests were environment-gated skips). Phase 0.2.7 and later full-runtime acceptance is incomplete and is not included. The Phase 2D.2 graphical QEMU report applies to the image tested at that time. [Phase 2D.2 final integration](docs/phase2d2-final-integration-report.md) · [Phase 0.2 acceptance record](docs/reports/phase-0.2-runtime-acceptance.md)

| Area | Status |
| --- | --- |
| Window management | Floating, Automatic Tiling, and Hybrid modes. Hybrid is the default. The compositor maintains four workspaces and manages focus, input, outputs, and window state. |
| Desktop shell | Configurable dock or taskbar, searchable XDG application launcher, most-recently-used window switcher, workspace controls, and wallpaper. Settings are read at startup from `${XDG_CONFIG_HOME:-$HOME/.config}/seyrix/shell.conf`. |
| Settings and session supervisor | Experimental Phase 2D.3 work lives on separate development and recovery branches. Phase 2D.3B.5 acceptance remains **INCOMPLETE**, and Settings recovery has a recorded regression. |
| Windows compatibility | The proposed Seyrix Windows Subsystem (SWS) is a future research investigation. |

The development ISO uses a transient live root. Persistent installation, production authentication, an update and release process, Secure Boot policy, dock auto-hide, and a supported-hardware matrix remain open. Physical GPU acceleration is unverified. The Phase 2C.2 EGL lifecycle finding is unresolved, and separate stabilization work retains open ThreadSanitizer findings. The project-wide license is undecided. The copied Archiso profile and redistributed packages retain their upstream licensing. [Architecture](docs/architecture.md) · [Roadmap](docs/roadmap.md) · [EGL lifecycle findings](docs/phase2c2-report.md)

## Repository structure

| Path | Contents |
| --- | --- |
| [`config/archiso/`](config/archiso/) | Archiso profile, boot configuration, package lists, and base system files |
| [`config/compositor-overlay/`](config/compositor-overlay/) and [`config/graphics-overlay/`](config/graphics-overlay/) | Native Seyrix session and historical Weston reference session |
| [`build/`](build/) | Native desktop and historical ISO build entry points |
| [`desktop/compositor/`](desktop/compositor/) | Native C17 Wayland compositor |
| [`desktop/shell/`](desktop/shell/) | Native C17 shell client, app catalog, and desktop controls |
| [`desktop/common/`](desktop/common/) and [`desktop/protocol-probe/`](desktop/protocol-probe/) | Shared shell IPC definitions and Wayland test client |
| [`tests/`](tests/) | Component, session, protocol, and QEMU regression checks |
| [`docs/`](docs/), [`docs/reports/`](docs/reports/), and [`docs/evidence/`](docs/evidence/) | Architecture, planning, engineering reports, and historical evidence |

Experimental native applications and services remain on the Settings and stabilization branches listed in the consolidation report.

## Build and test

Use an Arch Linux development environment with a C compiler, Meson, Ninja, pkg-config, Wayland scanner, wlroots 0.20, Wayland and wlr protocol data, xkbcommon, and the shell's GLib/GIO, Cairo, Pango, and GDK-Pixbuf development libraries. From the repository root, use `dev.py`; its build output stays under ignored `.dev/`.

```sh
python3 dev.py check
python3 dev.py build
python3 dev.py test
python3 dev.py clean
```

`python3 dev.py run` and the default `python3 dev.py` workflow require explicit display authorization and a selected private Wayland socket. Start a separate Wayland session first, with its socket inside a current-user-only directory (mode `0700`) outside the active host session's `$XDG_RUNTIME_DIR`, then pass its absolute socket path:

```sh
python3 dev.py run --authorize-display --wayland-socket /path/to/private-runtime/wayland-dev
python3 dev.py --authorize-display --wayland-socket /path/to/private-runtime/wayland-dev
```

The tool rejects missing, invalid, symlink-traversing, or active-session targets before launching. Do not use the host session socket. `python3 dev.py clean` removes only the owned component directories `.dev/build/compositor`, `.dev/build/shell`, and `.dev/build/protocol-probe`; it preserves `.dev/`, `.dev/local-tools/`, evidence, and other build-directory files. The protocol probe participates in integration checks and defines no standalone Meson tests. The compositor and shell suites cover geometry, window policy, IPC, shell state and configuration, the application catalog, UI rendering, and session lock lifecycle.

Use a disposable, privileged Arch builder for a development ISO.

```sh
bash build/build-phase2d2-iso.sh
```

Use a fresh output directory for each run. Set `SEYRIX_BUILD_ROOT`, `SEYRIX_QEMU_TEST_DIR`, and `SEYRIX_QEMU_GRAPHICS_DIR` to unused paths to retain the build, boot, and graphical evidence. The UEFI and graphical QEMU harnesses take the generated ISO as an argument.

```sh
bash tests/qemu-uefi.sh /path/to/seyrix.iso
SEYRIX_QEMU_WORKFLOW=phase2d2 bash tests/qemu-graphics.sh /path/to/seyrix.iso
```

The full headless integration harness installs a temporary shell symlink under `/usr/bin` and requires root. Run it only in an authorized, disposable Arch environment. [Build guide](docs/build-guide.md) · [Compositor development](docs/compositor-development.md) · [Wayland testing](docs/wayland-testing.md) · [Historical graphical acceptance](docs/phase2d2-local-stage2-report.md)

## Constitutions

[ENGINEERING.md](ENGINEERING.md) defines system-wide engineering principles and release targets. [DESIGN.md](DESIGN.md) records the Seyrix Cosmic Design Language.

## Development workflow

Start every phase from the latest `main` in a phase-specific branch. Run and record that phase's mandatory acceptance checks before opening a pull request. Preserve unresolved findings in their engineering reports; incomplete phases cannot be integrated. [Agent instructions](AGENTS.md) · [Phase 0.0 assessment](docs/reports/phase-0.0-linux-foundation-assessment.md) · [Phase 0.1 handoff](docs/reports/phase-0.1-repository-consolidation.md)
