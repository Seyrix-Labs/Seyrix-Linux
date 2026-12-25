# Phase 0.2 — Foundation Runtime Acceptance

## Phase 0.2.1 acceptance closure

**Overall verdict — PARTIAL PASS for Phase 0.2.1.** Signed ISO reproducibility, standard KVM graphical acceptance and the stress campaign passed. Recovery after a guest logind abort was reproducibly broken at that phase close; the Phase 0.2.2 correction and acceptance are recorded below. Work started at `417690799886d0b4ffbedd79311f2d9259416f23` on `codex/phase-0.2.1-acceptance-closure`, with only the merged `TEAM.md` imported from the Phase 0.1 development branch.

### ISO comparison and rebuild

The original pair matched across 62,322 extracted EROFS metadata entries. Only `/var/cache/ldconfig/aux-cache` differed in content. Glibc records source filesystem device, inode and change-time data in that cache. Both differing EROFS 4 KiB blocks mapped to its extents. The two ISOs differed in 155 sectors and 196,072 bytes. The remaining differences mapped to ISO descriptors and Rock Ridge directory timestamps, the embedded EROFS checksum, and Archiso 92's HDT `modalias.gz`, which contained an absolute staging path before the gzip stream. The boot IDs and the extracted EFI partition matched.

The Archiso profile excludes the build-specific auxiliary cache, normalizes ISO file dates to `SOURCE_DATE_EPOCH`, and validates and removes the extra path line from the HDT gzip stream. Two offline builds used the original pinned repository databases and signed package archives, the same checkout path and `SOURCE_DATE_EPOCH=1797459526`. The builder and image package manifests and staged profile checksums matched. The ISOs were byte-identical at 1,071,677,440 bytes and SHA-256 `b325d6d9c669de10e83de86cdb3ece7b8f2d730154a5449e29c6c6a57fad4978`. Full EROFS extraction, embedded SHA-512, HDT gzip integrity and BIOS/UEFI boot catalog checks passed. The compositor embeds log source paths, which affect its GNU build ID, so the checkout path is part of the reproducibility inputs.

Fresh Meson runs passed **3/3 compositor** and **5/5 shell** tests. Headless integration passed **13** stages, including four Phase 2C protocol probe modes. Two pointer checks were **NOT RUN** because the headless backend had no pointer. The sanitizer scan was **NOT RUN** in the normal build. Headless logs are under `/var/tmp/seyrix-phase-0.2.1-headless/`. The comparison manifests, byte map and test output are retained under `/var/tmp/seyrix-phase-0.2.1-iso/`.

### Session recovery

The host journal places deep suspend between 18:41:38 CET on 17 December and 00:00:35 CET on 18 December 2026, matching the gap in the run 05 stage log. A journald watchdog timeout and five guest service aborts, including logind, appeared on resume. A controlled KVM run sent SIGABRT to guest logind and reproduced the unusable tty1. The compositor stopped cleanly, tty1's shell returned to the foreground, and the session type reverted to tty. The keyboard mode remained disabled and a command typed through QMP failed to execute. The original five recovery checks failed in the same way and the guest shut down cleanly.

Systemd v262.2 reloads the live session controller without reopening the VT file descriptor, then skips VT restoration on release if that descriptor is missing. The release path runs through libseat. This issue remained open at the Phase 0.2.1 close and is resolved by the Phase 0.2.2 correction below. The graphical harness now requires successful Weston startup before attempting and checking its exit. The old exit predicate could pass solely because no Weston processes existed after startup failed. The historical fault injection and focused exit-check results are retained under `/var/tmp/seyrix-phase-0.2.1-recovery/`. [Systemd v262.2 logind session source](https://github.com/systemd/systemd/blob/v262.2/src/login/logind-session.c) · [libseat logind backend](https://github.com/kennylevinsen/seatd/blob/0.9.3/libseat/backend/logind.c)

### Phase 0.2.2 logind crash recovery — PASS

The recovery environment was rebuilt in a disposable Arch KVM guest using the signature-verified Arch Linux 2026.12.01 installer ISO and cached signed systemd 262.2-1 package. The baseline KVM run reproduced the defect: logind restarted under a new PID and the compositor exited safely, but a command typed through QMP was not received by tty1. The guest shut down cleanly. Durable artifacts, package inputs, checksums and logs are under the ignored project-local `recovery-artifacts/` directory.

The reproduced mechanism matches systemd v262.2 `src/login/logind-session.c`: deserialization restores the live controller through `session_set_controller(..., prepare=false)` without reopening `s->vtfd`; `session_restore_vt()` then returns when the descriptor is missing. libseat releases the D-Bus session control but does not own or reopen logind's VT descriptor. No applicable correction was present in upstream `main` when checked on 2026-12-19. The patch reopens the session VT through the existing `session_open_vt(s, false)` helper during controller restoration and, as a recovery fallback, before VT restoration when the descriptor is absent. It preserves controller authorization, device ownership and privilege boundaries; it does not change the kernel or host systemd. [systemd upstream logind-session.c](https://github.com/systemd/systemd/blob/main/src/login/logind-session.c)

The pinned Arch packaging recipe produced a locally signed systemd 262.2-2 package from the signed v262.2 source tag. Package signatures are required and verified, and the ISO builder rejects images without the corrected package. Five focused systemd login/session/terminal tests passed. The complete upstream package check reported 1,945 passed, 25 skipped and two failures (`test-bus-cleanup` and `test-bus-track`), both due to `EACCES` connecting to the unavailable session bus inside the isolated builder. Three consecutive KVM recovery-only acceptance runs each passed logind restart, compositor exit, restored tty display and independently injected keyboard input, fresh Seyrix startup, Weston fallback startup and exit, orphan-process cleanup and clean guest shutdown. The restored tty screenshot shows the active console prompt and executed keyboard probe. Relevant run evidence is under `recovery-artifacts/runs/logind-acceptance-01e`, `logind-acceptance-02` and `logind-acceptance-03`.

The patched ISO contains systemd 262.2-2 and is 1,071,677,440 bytes with SHA-256 `bf36ab042d77ec185267d067091f32b6c745108b131b5eaa6494188743802d08`. Two builds with identical pinned inputs and `SOURCE_DATE_EPOCH=1797459526` were byte-identical. The focused graphical recovery tests and the three compositor unit tests passed. A separate broader graphical run encountered a resize-grab stage failure and was stopped before its unrelated workspace checks completed; that suite result is **INCOMPLETE** and was not counted as a recovery acceptance run.

### TCG compatibility

With the same historical ISO, QEMU 11.1.4, OVMF, two vCPUs and 4 GiB of memory, the headless controls reached serial login in 92,589 ms on `qemu64` and 119,762 ms on `max`. A separate `qemu64` control using GTK on private Xvfb reached serial login in 150,238 ms. All three controls found ttyS0 and completed the dynamic linker cache and namespace manager stages. The original 360-second timeout did not recur. Its initial cause remains unresolved. Full graphical TCG acceptance was **NOT RUN** in these controls. Commands and logs are retained under `/var/tmp/seyrix-phase-0.2.1-tcg/`.

### Graphical and stress acceptance

In the first historical stress cycle, the fixed QMP point mapped to (320, 465), on the dock's workspace 4 button. The before and after captures show the test leaving the two terminals on workspace 1 and switching to empty workspace 4. The subsequent drag and Super+Q missed the terminals. The harness now derives points from live window geometry and refreshes them after movement. It verifies the window identity and geometry change through the compositor log and checks which terminal survives closing the intended one. The targeted geometry regression passed.

On the historical ISO, `closure-full-05` passed all 131 KVM stages, including both forced session cleanup checks and clean shutdown. The run and original stress captures are under `/var/tmp/seyrix-phase-0.2-runtime/acceptance/`. On the rebuilt ISO, `closure-candidate-stress-01` completed all five cycles, unexpected terminal exit, and terminal destruction during a verified grab. The same compositor went from 137,148 to 136,120 KiB RSS (−1,028 KiB), with 67 open file descriptors before and after. Zero terminal processes and one compositor remained after the workload, with its session anchor separately verified. The two consecutive candidate runs (`closure-candidate-01` and `closure-candidate-02`) each passed 131 stages. The candidate stress run passed 157 stages. All three exited zero and shut down cleanly. Each passed normal fallback, fresh-session startup and SIGTERM and SIGKILL process cleanup. The fault-injected logind restart remains a separate recovery failure. The Phase 2C.2 EGL lifecycle, stabilization ThreadSanitizer and experimental Settings recovery findings remain open.

### Phase 0.2.3 resize-grab regression — FIXED; full acceptance INCOMPLETE

The Phase 0.2.2 recovery log shows all ten `RESIZE_GRAB_STARTED=failed` stages despite each target becoming ready. Its QEMU guest output was `960x1025`, while `resize_start` converted client-space pointer pixels using fixed `640x480` extents. For the first target at `(260,339)`, the intended client click `(320,425)` was sent as `(16409,29073)`, which maps to approximately `(480,907)` on that output, outside the target. This confirms a harness coordinate-normalization failure; target identity, window geometry, compositor grab initialization, and session/device state were not the cause. Phase 0.2.1's recorded graphical acceptance run 04 passed all ten resize cases.

`tests/qemu-guest-helper.sh` now reads the active output dimensions from the compositor log and uses those extents to normalize the resize probe's client click and drag points. The click remains inside the client surface so the probe can send its xdg resize request. No compositor behavior or acceptance assertion changed, and the ISO inputs were unchanged.

The focused Phase 2D.2 KVM run passed all ten resize cases, including all eight edges/corners and the two bottom-right constraint cases. Each logged target PID/surface identity and before/after committed geometry. The independent pointer check passed (`POINTER_INPUT=passed`, compositor button and Alt-gesture deltas `1`, evdev button/absolute-axis deltas `2` each). Logind restart, tty keyboard recovery, fresh session startup, and clean guest shutdown also passed. Fresh Meson tests passed **3/3 compositor** and **5/5 shell** tests.

The full graphical run is **FAIL** (129 stages passed, 3 failed): nested popup creation, the dependent popup dismissal probe, and the visible pointer-watcher positive control. These are outside the resize correction; the run is retained at `recovery-artifacts/runs/resize-regression-acceptance-01/`. Because that full run failed, the second consecutive full KVM run is **NOT RUN**. The two-run full-acceptance gate and pointer-watcher positive-control gate remain unmet. No ISO rebuild or integrity check was needed because no image input changed.

### Phase 0.2.4 nested popup regression — FIXED; focused acceptance PASS

The first failing assertion in `resize-regression-acceptance-01` was nested popup creation/configure. The popup client remained alive and the root popup was visible, but the probe logged no nested-popup creation. The dependent dismissal validator then failed because that nested popup had never been created. The preserved screenshots identify the cause: the harness reused absolute QMP position `(17400,20480)` on a `1280x1385` output, which maps to approximately `(680,865)`, below the root popup. The previously passing graphical baseline used a `640x480` output, where the same input mapped to `(340,300)` inside the popup. This was a stale harness input target; compositor popup parenting, Wayland lifecycle, and synchronization did not cause the failure.

`tests/qemu-graphics.exp` now derives the popup anchor from the detected guest output dimensions and uses the existing pixel-to-QMP helper to click inside the popup for both creation and lifecycle recreation. The protocol validator now requires `POPUP_DONE` for both the nested popup and its parent, so dismissal cannot pass when only the parent closes. A positive/negative validator check confirmed that a missing nested dismissal is rejected. No compositor or shell behavior changed.

Two focused KVM popup-only runs passed against the retained ISO `patched-iso-04/seyrix-phase2d2-2026.12.16-x86_64.iso` (SHA-256 `bf36ab042d77ec185267d067091f32b6c745108b131b5eaa6494188743802d08`), using a private Xvfb display and a `1280x1385` guest output. The second run passed nested creation/configure, popup dismissal for both levels, workspace/minimize handling, client destruction during an active nested grab, protocol validation, and clean guest shutdown. Its evidence is retained at `recovery-artifacts/runs/phase-0.2.4-popup-focused-02/`; the run stopped before the separate pointer-watcher probe. Fresh Meson regression tests passed **3/3 compositor** and **5/5 shell** tests. No ISO rebuild was needed. The full graphical acceptance campaign had not yet been run at this phase; Phase 0.2.5 results follow.

### Phase 0.2.5 pointer-watcher regression — FIXED; full KVM acceptance PASS

**Root cause confirmed from the retained Phase 0.2.3 run.** The compositor output was `1280x1385`, and the mapped watcher target was scene position `(500,589)` with size `280x180`. The helper selected client point `(560,675)` but converted its y coordinate using the old `480`-pixel output height. That clamped QMP y to `32767`, sending the click to the output's bottom edge instead of the watcher. The watcher had reported readiness, while independent compositor and USB-tablet/evdev pointer checks passed; input delivery and readiness were not the cause. The failure evidence is `/var/tmp/seyrix-023-acceptance-01/serial.log` and `test.log`.

`tests/qemu-guest-helper.sh` now obtains the current output dimensions with the existing `qmp_output_size` helper and converts both watcher target axes with the existing `qmp_coordinate` helper. The resize path already used these helpers and needed no change. Review of the remaining graphical inputs found no other fixed output-size conversions; the remaining direct QMP positions are normalized absolute-axis values. No compositor code changed. The focused conversion check passed at `640x480`, `960x1025`, and `1280x1385`, including right/bottom endpoint clamping. An empty-event negative-control fixture made `watch-baseline` reject the missing button callback with status 1.

The retained ISO `patched-iso-04/seyrix-phase2d2-2026.12.16-x86_64.iso` was reused without rebuilding (SHA-256 `bf36ab042d77ec185267d067091f32b6c745108b131b5eaa6494188743802d08`). All graphical runs used KVM, OVMF, `gl=off`, the USB tablet, and isolated Xvfb. The first post-fix run passed the pointer-watcher checks but failed two later compositor restart/forced-cleanup stages; it is retained as a failed diagnostic at `/var/tmp/seyrix-025-acceptance-01/`. The next two ordinary full runs passed 131/131 stages each at `/var/tmp/seyrix-025-acceptance-02/` and `-03/`.

The required consecutive full runs also enabled the existing logind-recovery fault injection. Runs 04 and 05 each passed **134/134 stages**, with zero failed or incomplete stages. Both passed logind abort/restart, tty restoration and keyboard input, fresh compositor startup, resize and popup regressions, watcher positive control, hidden-workspace negative control, independent compositor and evdev pointer checks, process cleanup, and clean guest shutdown. Their durable logs, stage results, metadata, and captures are under `/var/tmp/seyrix-025-acceptance-04/` and `/var/tmp/seyrix-025-acceptance-05/`. The phase's remaining blockers are **none**. TCG, EGL lifecycle, ThreadSanitizer, and Settings recovery were not investigated, as constrained.

### Phase 0.2.6 systemd D-Bus test verification — PASS

The original full check recorded 1,945 passed, 25 skipped, and two failed. The retained Meson failure output and gdb traces confirm `test-bus-cleanup` received `r=-13` (`EACCES`) from `sd_bus_open_user()` at `test_bus_open()` and `test-bus-track` received the same error at its user-bus assertion. The upstream tests fall back to the system bus only for `ECONNREFUSED`, `ENOENT`, or `ENOMEDIUM`; `EACCES` is asserted as a failure. The isolated package-test environment had no usable session-bus address, so this was a builder setup limitation rather than a defect in the patched systemd build.

The existing Arch builder disk and patched systemd 262.2-2 build were reused in a headless KVM guest with QEMU snapshot mode; no systemd rebuild occurred. The tests ran as `seyrix-pkgbuild` with the builder's `/dev`, `/proc`, and `/sys` available, a private `dbus-run-session` bus, and `XDG_RUNTIME_DIR=/run/user/963`. The focused Meson run passed **2/2** (`test-bus-cleanup`, `test-bus-track`), exit status 0. Its retained JSON confirms both tests received the private `DBUS_SESSION_BUS_ADDRESS` and runtime directory. An initial chroot attempt could not start the bus because `/dev/null` was not mounted; after binding the guest devices, the valid isolated session run passed. No assertions or security restrictions changed. Since neither failure persisted, an unmodified upstream package comparison was not needed.

The other **25 upstream tests were reported as SKIP with exit status 77**, Meson's expected skip result for environment or capability-gated tests; none was a failed assertion. Their names and statuses are preserved in `recovery-artifacts/logs/phase-0.2.6-systemd-verification/upstream-skipped-tests.txt`. The Phase 0.2.2 logind correction and package are unchanged, so package rebuild and logind recovery reruns were not applicable. This phase closes the two package-test blockers; TCG, EGL lifecycle, ThreadSanitizer, and Settings recovery remain **NOT INVESTIGATED**.

The successful Phase 0.2.5 acceptance logs, stage results, metadata, and tty recovery captures from runs 04 and 05 were copied into `recovery-artifacts/runs/phase-0.2.5-acceptance-04/` and `recovery-artifacts/runs/phase-0.2.5-acceptance-05/`. The original screenshot manifests and selected-capture manifests are retained. Source captures passed their checksums before copying, and the copied artifacts passed their generated `SHA256SUMS`. Original systemd failure/build logs, focused passing output, Meson test metadata, package provenance, and the skip list are under `recovery-artifacts/logs/phase-0.2.6-systemd-verification/`; that directory's `SHA256SUMS` also verified.

### Phase 0.2.7 TCG compatibility — INCOMPLETE

**Verdict: INCOMPLETE; TCG runtime compatibility is not established.** Work started at `95718eb2cde9a5bc430ae76e19432e10dd1231c0` on `codex/phase-0.2.7-tcg-compatibility`. The retained verified Phase 0.2.2 ISO was reused without rebuilding: `patched-iso-04/seyrix-phase2d2-2026.12.16-x86_64.iso`, 1,071,677,440 bytes, SHA-256 `bf36ab042d77ec185267d067091f32b6c745108b131b5eaa6494188743802d08`.

All seven graphical TCG attempts explicitly selected `accel=tcg`; none used or fell back to KVM. The six default-thread runs used QEMU 11.1.4-1, OVMF 202611-1, q35, `qemu64`, two vCPUs, 4 GiB RAM, virtio-vga 2D, GTK on private Xvfb (`:99`, host screen 640×480), `gl=off`, and read-only ISO storage. QEMU's TCG multi-threaded diagnostic used the same configuration with `-accel tcg,thread=multi`. The guest output was 1280×1385. The compositor reported software rendering with llvmpipe (LLVM 23.1.5) and `WLR_RENDERER_ALLOW_SOFTWARE=1`. Effective commands and per-run metadata are retained with each run.

UEFI boot, serial login, compositor startup, and the initial logind abort/restart, tty restoration, and fresh-session recovery stages passed in these attempts. Boot-to-login took 75,074–84,345 ms and graphical readiness took 124,893–154,011 ms in the default-thread runs. The multi-threaded diagnostic took 78,141 ms and 144,006 ms respectively. These are separate TCG measurements and are not compared with the KVM performance targets. The historic headless controls took 92,589 ms (`qemu64`) and 119,762 ms (`max`) to serial login; the historic graphical control took 150,238 ms. The original 360-second boot timeout did not recur. Because the original timeout's detailed run evidence is no longer available at its recorded `/var/tmp/seyrix-phase-0.2.1-tcg/` location, its cause cannot be assigned conclusively to guest initialization, host contention, or emulation performance. The current controls show slow but repeatable boot and did not reproduce the old namespace-manager failure.

No full graphical run passed. The attempts terminated during early input/focus checks, before the resize, popup, workspace, independent pointer, watcher, fallback, process-cleanup, and clean-shutdown gates. Captures show QMP-injected text reaching a previously focused terminal while the acceptance checks awaited a marker in another terminal; launcher search input was also absent from the captured search field. The graphical tests therefore cannot distinguish delayed input/focus handling in the test harness from a guest input/focus defect. Multi-threaded TCG did not resolve the early failure. These failures are recorded as harness/guest-runtime unresolved, not as a confirmed Seyrix operating-system defect. Mandatory stages not reached are **NOT RUN**. Guest clean shutdown was not established; the harness did clean up its owned QEMU process.

The TCG-only Expect timeout is now 1,800 seconds, based on historical graphical serial-login measurements up to 150,238 ms. It preserves the existing timeout protection and stage assertions; KVM retains 360 seconds. The extended budget did not resolve the input/focus failures. No guest image or operating-system changes were made. The required two consecutive full graphical runs and every mandatory graphical gate remain unmet.

Run logs, serial output, QEMU commands, metadata, process-state records, screenshots, and screenshot checksums are under `recovery-artifacts/runs/phase-0.2.7-tcg-qemu64-01/` through `-06/` and `phase-0.2.7-tcg-qemu64-multi-01/`. All runs are **INCOMPLETE**; none is counted as a full acceptance pass.

### Phase 0.2.8 TCG input and focus synchronization — INCOMPLETE

**Verdict: INCOMPLETE; full TCG graphical acceptance is not established.** Work started from `06bbd9cad91d6e6b6e6f190c15d021a4dd0f8ab6` on `codex/phase-0.2.8-tcg-focus-regression`. The verified Phase 0.2.2 ISO was reused without rebuilding: `patched-iso-04/seyrix-phase2d2-2026.12.16-x86_64.iso`, SHA-256 `bf36ab042d77ec185267d067091f32b6c745108b131b5eaa6494188743802d08`.

The earliest confirmed failures were harness synchronization and input routing. QMP keyboard events acknowledged in 0–2 ms, which only confirmed QEMU accepted the event; it did not confirm delivery to the active terminal. The previous 30 ms key-down cadence produced a malformed shell redirection (`pwd >>>...`) and missing terminal identity under TCG even while the title decoration appeared active. QMP mouse events also lacked a display target, and the full-suite screenshot showed the launcher still covering the dock after the script sent Enter and Escape without waiting for dismissal. These observations do not establish a compositor or shell defect.

The harness now disables the unused PS/2 controller and routes USB keyboard and tablet input through the named `seyrix-display`. Key presses use a 10 ms down interval and a 150 ms release interval, with per-key QMP acknowledgements and timestamps recorded. Terminal focus checks wait for stable active title pixels and independently verify the client identity marker; launcher search is verified separately, and a negative control confirms that input to the other terminal is rejected. Before full-suite dock input, the harness waits for the screen pixel at `(640,600)` to return to its captured pre-launch value over three observations. This barrier passed in full run 03 and the dock then selected workspace two successfully.

Focused TCG runs `phase-0.2.8-tcg-focus-32`, `-33`, and `-34` passed consecutively, including first-terminal input, wallpaper-click focus retention, launcher Escape focus, launcher search and second-terminal identity, negative control, and clean guest shutdown. An additional focused run `-35` failed the launcher Escape identity check; its screenshot showed the command only partially entered despite an active title pixel. This remains a TCG input/focus flake and limits confidence in repeatability. KVM focused run `phase-0.2.8-kvm-focus-04` passed with clean shutdown. KVM run `-03` passed focus assertions but timed out during guest poweroff and was marked **INCOMPLETE**.

Full TCG run `phase-0.2.8-tcg-full-02` passed logind recovery and the early terminal/launcher checks but left the launcher open before the dock click; later dock stages failed and the harness stopped its QEMU process. Full run `-03` passed logind recovery, the early focus checks, launcher dismissal synchronization, and workspace-two dock selection. It then failed the switcher keyboard cycle, launcher reopen and crash-focus checks, the top-edge resize geometry assertion, and the panel pixel assertion. The test exited at the panel assertion and stopped its QEMU process; clean guest shutdown was **NOT ESTABLISHED**. The required two consecutive complete TCG runs, including cleanup and clean shutdown, therefore remain unmet. Stages after each run's first terminating failure are **NOT RUN**.

Complete per-run logs, serial captures, QEMU commands, screenshots, checksums, metadata, and cleanup records are retained under `recovery-artifacts/runs/phase-0.2.8-tcg-focus-28/` through `-35/`, `phase-0.2.8-kvm-focus-02/` through `-04/`, and `phase-0.2.8-tcg-full-01/` through `-03/`. Runtime source and the ISO were not changed. EGL, ThreadSanitizer, and Settings recovery were **NOT INVESTIGATED**.

### Phase 0.2.9 deterministic input validation

Baseline `3ff8dbdd40a4a914b836170774ab13fafa00868f`, branch
`codex/phase-0.2.9-input-validation`. The accepted patched ISO was reused
with SHA-256 `bf36ab042d77ec185267d067091f32b6c745108b131b5eaa6494188743802d08`.
All runs use headless QEMU with a read-only ISO and private firmware variables.

#### Investigation

TCG focus 32–34 passed, focus 35 failed the launcher Escape identity check,
KVM focus 03 passed its focus checks but did not establish shutdown, and
KVM focus 04 passed. Full TCG 03 failed switcher navigation, launcher reopen
and crash focus, then later unrelated checks. The old QMP acknowledgements
had median 1 ms and maxima of 3–7 ms across these runs. They establish QEMU
acceptance only. The old runs contain no evdev, libinput or Wayland key trace.

Focus 35's screenshot was taken immediately after injection and showed a
partial command. Its identity file remained absent after the check's timeout.
The screenshot alone cannot locate the missing input. Full 03's switcher
and crash checks read state immediately after injection, before command
execution or launcher mapping was observed. These checks share a harness
ordering problem. The exact event lost in focus 35 remains unknown.

The new traced TCG diagnostic 02 recorded 636 QMP transitions, 634 evdev
transitions and 634 identical libinput transitions. The first QMP Enter
preceded the guest monitor. All 323 observed Wayland client key events matched
libinput key, state and millisecond timestamp. No QEMU HID queue-full event
was recorded. Shortcut keys and keys sent to the console need not reach a
Wayland client. The trace also showed two tiled terminals side by side,
exposing the incorrect second-title pixel location in the harness.

Run `python3 tests/analyze-qemu-input-trace.py <run-directory>` to compare
the retained `phase-0.2.9-tcg-diagnostic-02` records. The diagnostic itself
failed the old second-title readiness check and separately reached clean
shutdown. Its evidence is under `recovery-artifacts/runs/`.

The traced KVM diagnostic 05 recorded 1,096 QMP transitions, 1,094 evdev
transitions and 1,094 identical libinput transitions. All 772 observed
Wayland key events matched libinput timestamps. Both traces had balanced
modifier and key transitions and zero HID queue-full events. KVM recorded
19 keyboard enters, 15 leaves and 55 modifier notifications. TCG recorded
9 enters, 7 leaves and 25 modifier notifications. The workloads differ, so
these counts do not measure relative speed. Trace copies and analysis are in
`docs/evidence/phase-0.2.9-input-validation/`.

An evdev-only TCG experiment still produced a truncated terminal command
after all injected transitions were acknowledged. A later run showed text
reaching a terminal before launcher keyboard focus was established.
The harness now observes client key delivery and waits for keyboard enter
and surface mapping before typing into overlays. No USB queue overflow or
production compositor defect was demonstrated.

#### Corrections

The shared Phase 2D.2 input helper now waits for guest evdev transitions.
Text injection also waits for the focused Wayland client's key events, including
releases and modifiers. The first text event resynchronizes past pending
shortcut events. Terminal identity files remain the execution and focus
assertion. The second-terminal check no longer assumes a vertical layout.
Switcher and crash checks wait for their observable results. The focused
workflow exercises ten consecutive launcher and switcher sequences in one
guest session, with a missing-event control and the existing wrong-surface
control. Full-workflow dock checks remain in the full workflow.

Focused TCG 06 passed nine sequences before the tenth failed. Its screenshot
showed `ppwd > /tmp/s` and Bash reported `ppwd: command not found`. The client
advertised a 600 ms repeat delay. The harness waited for the down acknowledgement
before sending the release, and the failing P key's client debug timestamps
were 618 ms apart. This demonstrated a harness-induced key-repeat window.
The helper now sends each text press/release pair before waiting for both
evdev and client acknowledgements. Modifier transitions remain checked.

The guest debug stream and acknowledgement monitors are test instrumentation.
Seat behavior is inferred from client enter/leave and modifier events; no
compositor-internal instrumentation or USB bus capture was performed. No
production compositor or ISO changes were made.

#### Validation results

| Check | Result |
|---|---|
| Focused TCG 08 | **PASS** — ten consecutive sequences in one boot, launcher Escape, switcher transitions, terminal working-directory identity, modifier checks and both negative controls. |
| Focused KVM 06 | **PASS** — focused launcher, switcher, crash-focus and identity regression checks. |
| Guest shutdown | **PASS** — both final runs observed guest poweroff and the owned QEMU process exited. |
| Full TCG acceptance | **NOT RUN** — outside the focused acceptance scope. |

Final transcripts, stage results, commands and process states are in
`docs/evidence/phase-0.2.9-input-validation/{tcg-focus-08,kvm-focus-06}/`.
The failed run 06 screenshot is a scaled copy of the captured PPM, with its
failure excerpt in `tcg-focus-06/`. Original run artifacts remain under
`recovery-artifacts/runs/`, including aborted attempts. The final TCG run
covers ten sequences within one boot and does not establish ten cold boots.
Phase 0.2 remains open.

## Phase 0.2 historical acceptance

## 1. Executive summary

**Overall verdict: PARTIAL PASS.** The candidate ISO passed integrity and image checks, one full graphical run, and eight cold-boot interaction cycles. The original TCG run timed out. A repeat full KVM run failed five recovery checks, and the stress variant stopped at its first window-close check. A second build produced a different ISO digest.

## 2. Starting source revision

Branch `codex/phase-0.2-runtime-validation` starts at `845c84252e3fb92752e04747ceae050df271e78b`, verified against the remote development branch. The builder recorded a clean source checkout. The previously accepted Phase 2D.2 revision is an ancestor.

## 3. ISO build blocker investigation

Phase 0.1's root-only user namespace could not represent UID/GID 1000. On this host, `unshare --user --map-auto --map-root-user` mapped subordinate IDs and a test file successfully retained `1000:1000`. A private tmpfs mount worked, but a loop-backed filesystem mount failed with permission denied. This did not establish that rootless Archiso could build. A disposable KVM guest provided normal guest-side mount and ownership capabilities; the host configuration was not modified. [Arch unshare manual](https://man.archlinux.org/man/unshare.1.en); [QEMU direct boot documentation](https://www.qemu.org/docs/master/system/linuxboot.html).

## 4. Build environment and dependencies

The builder used a signature-verified Arch Linux 2026.12.01 installation medium, QEMU 11.1.4, KVM, four virtual CPUs, 8 GiB RAM and a 32 GiB file-backed virtual disk. The source bundle was exported read-only. The installer image SHA-256 was `f8afaefe7db7f33017f6b510526f565867b4482977c68e8b2d3b6471f274f468`. Guest DNS initially failed; setting the guest interface DNS resolved it. Package signatures remained required.

The source bundle was made on the host with `git bundle create /var/tmp/seyrix-phase-0.2-runtime/share/phase-0.2-source.bundle codex/phase-0.2-runtime-validation`. QEMU ran inside bubblewrap with a synthetic `/dev` and only `/dev/kvm` passed through, plus user-owned files. Its exact guest arguments, with paths inside the bubblewrap `/tmp` bind, were:

```sh
/usr/bin/qemu-system-x86_64 -name seyrix-phase02-builder \
  -machine q35,accel=kvm -cpu host -smp 4 -m 8G \
  -kernel /tmp/boot/arch/boot/x86_64/vmlinuz-linux \
  -initrd /tmp/boot/arch/boot/x86_64/initramfs-linux.img \
  -append 'archisobasedir=arch archisosearchuuid=2026-12-01-16-10-24-00 console=ttyS0' \
  -cdrom /tmp/archlinux-2026.12.01-x86_64.iso \
  -drive file=/tmp/builder-disk.raw,format=raw,if=virtio \
  -virtfs local,path=/tmp/share,mount_tag=source,security_model=mapped-xattr,readonly=on \
  -nic user,model=virtio-net-pci -nographic -no-reboot
```

Only guest virtual `/dev/vda` was formatted ext4; no host physical device was exposed to the guest. In the guest the mirrorlist contained `Server = https://geo.mirror.pkgbuild.com/$repo/os/$arch`. Setup commands were:

```sh
resolvectl dns enp0s2 1.1.1.1
pacman -Syu --noconfirm --needed archiso base-devel meson ninja pkgconf git \
  wlroots0.20 wlr-protocols wayland-protocols wlr-randr weston qemu-system-x86 \
  qemu-ui-gtk qemu-hw-display-virtio-gpu qemu-hw-display-virtio-vga edk2-ovmf expect
git clone --branch codex/phase-0.2-runtime-validation /mnt/phase-0.2-source.bundle /builddisk/source
```

Builder packages included Archiso 92-1, GCC 16.2.1+r23+gd564253eb6c8-1, Meson 1.12.1-2, Ninja 1.13.2-3, wlroots 0.20.2-1, wlr-protocols r112.a741f0a-1, and wayland-protocols 1.50-1. The guest ran kernel 7.3.6-arch1-2; the image contains Arch Linux 7.3.8.arch1-1 and systemd 262.2-1. Full package and environment manifests are in the local evidence directory below. Build command in the clean guest checkout:

```sh
SOURCE_DATE_EPOCH=1797459526 SEYRIX_BUILD_ROOT=/builddisk/phase02 \
  timeout 2400s bash build/build-phase2d2-iso.sh
meson test -C /builddisk/phase02/shell-build --print-errorlogs
```

**Comparison build PASS. Byte reproducibility FAIL.** An interrupted comparison produced no ISO. The next attempt timed out refreshing the mirror. A signed offline retry succeeded in a disposable VM on a copy of the builder disk using the original cached repository databases and package archives, clean source `845c842`, and the same `SOURCE_DATE_EPOCH=1797459526`. The guest initialized and populated its Arch keyring, and package verification remained required. The build used `SEYRIX_BUILD_ROOT=/builddisk/phase02-comparison-signed`.

The builder and image package manifests and staged profile checksums matched the first build. Both ISOs were 1,071,677,440 bytes. The comparison ISO SHA-256 was `eff5a538fa47f2230f20d1495bd2ffbc1754303cbcf19d24647eea4b28139f87`; the first difference was at byte 32,946 in the ISO primary volume descriptor’s root-directory timestamp. Embedded EROFS payloads also differed, and both passed their own SHA-512 checks. The cause of the root filesystem differences remains unverified. The graphical results below use the original ISO.

## 5. Source modifications and justification

The image was built from clean source `845c84252e3fb92752e04747ceae050df271e78b`. Test-only commit `759cfdf2280a354b3b168d09d0a7001e87f882f6` requires a line terminator after the output height; `tests/qemu-output-size-test.exp` reproduced the split-response failure before the fix and passed after it. Test-only commit `82974f635e09b3bd90f8022af797fe6f4dfd13e3` selects and verifies the USB tablet monitored by evtest. A controlled diagnostic established that QEMU had selected the VMware mouse instead; after tablet selection, the recorder captured motion and button events. The full suite then passed its independent event and geometry assertions. See the [Expect manual](https://www.tcl-lang.org/man/expect5.31/expect.1.html) and [QEMU monitor documentation](https://www.qemu.org/docs/master/system/monitor.html). No image source files or acceptance assertions changed.

## 6. ISO generation results and checksum

**PASS:** compositor, protocol probe and shell compiled; compositor tests passed 3/3 and shell tests 5/5. ISO `seyrix-phase2d2-2026.12.16-x86_64.iso` is 1,071,677,440 bytes. SHA-256:

```text
7be3ecff228b303b0293f30e4573b8caaa35d08d5c132ce92b2fdd809dba5a0e
```

The checksum matched after transfer to the host. Verification included `sha512sum -c airootfs.sha512` in the mounted ISO's `seyrix/x86_64` directory; `fsck.erofs --extract=/builddisk/extracted-root /builddisk/mount-iso/seyrix/x86_64/airootfs.erofs`; `xorriso -indev /builddisk/phase02/out/seyrix-phase2d2-2026.12.16-x86_64.iso -report_el_torito plain`; `stat -c '%u:%g %a %n'` on extracted paths; and `chroot /builddisk/phase02/work/x86_64/airootfs /usr/bin/ldd /usr/bin/<binary>` for each native binary. The embedded EROFS SHA-512 check and full `fsck.erofs` extraction passed. The ISO boot catalog lists BIOS and UEFI boot entries. In the extracted image, `/home/seyrix` is `1000:1000` mode `700`, its `.bash_profile` is `1000:1000` mode `600`, `/root` is `0:0` mode `750`, and the three native binaries are `0:0` mode `755`. Chrooted `ldd` found no missing shared libraries for those binaries. This is not a substitute for exercising them at runtime.

Archiso warned that `/root` did not exist when it first applied permissions; subsequent staging and extracted-image inspection verified the intended mode. GRUB emitted an SBAT level mismatch warning; Secure Boot is **NOT VERIFIED**. Pacman also reported `.pacnew` files for `issue` and `shadow`; their runtime implications remain unverified.

## 7. Graphical acceptance results

| Run | Result | Evidence |
|---|---|---|
| Original OVMF/TCG, `qemu64` | **FAIL** | Timed out after 360 seconds before serial login; zero graphical stages. Guest logged a ttyS0 timeout, namespace-service failure and slow linker-cache setup. |
| OVMF/TCG, `-cpu max` diagnostic | **PARTIAL PASS** | UEFI reached login in 114,040 ms; compositor started and the idle probe ran. This ended before the graphical acceptance stages and is not a suite pass. The namespace-service failure did not recur in this bounded diagnostic. |
| KVM, host Wayland display | **FAIL** | 63 stages passed, 15 failed, then a 950×1097 PPM had two extra bytes per row and was rejected. Its serial height was truncated to `10` before the remaining `97` arrived. |
| KVM, private Xvfb display, height fix | **FAIL** | 130 stages passed, one failed: the compositor moved the window, but the independent tablet recorder saw no events. Guest shutdown was clean. |
| KVM, private Xvfb display, both fixes, run 04 | **PASS** | 131 stages passed, zero failed or incomplete, including pointer movement, ten resize cases, workspace, focus, shell recovery, fallback and shutdown. |
| KVM, private Xvfb display, run 05 | **FAIL** | 126 stages passed and five fallback and forced-exit recovery checks failed. The restart-budget test and guest shutdown passed. |
| KVM, private Xvfb display, stress enabled, run 06 | **FAIL** | 124 standard stages passed before the stress campaign stopped in cycle 1 on `STRESS_CLOSE_TOP=failed`. The harness terminated its QEMU process with exit status 1. Later recovery and clean guest shutdown checks were not reached. |
| Eight additional KVM cold-boot interaction cycles | **PASS** | Eight of eight exited zero, each with 76 passing workspace interaction checks, selected tablet and clean shutdown. These were the existing workspace-only subset, not eight complete full-suite runs. |
| KVM, full suite plus resource stress | **FAIL** | Main interaction path completed, but the first stress cycle failed the “close top window” assertion. Baseline reported 13,672 KiB compositor RSS, zero terminals and two compositor processes. Post-stress RSS was not reached; the harness stopped QEMU after the assertion failure, so clean shutdown was not established. |

All KVM graphical runs used OVMF, `gl=off` and guest llvmpipe. The eight-cycle campaign used the existing `SEYRIX_QEMU_WORKSPACE_ONLY=1` workload. In run 05, the post-exit tty1 captures retained the same frame through the fallback and fresh-session probes. The stage log shows a gap of about five hours during the workspace workload. Around the end of that gap, the guest journal recorded a journald watchdog timeout and five service aborts, including logind, which restarted. The cause of the service aborts and their connection to the recovery failures remain unverified.

## 8. Stability and performance measurements

Run 04 measured serial login at 18,732 ms, graphical-ready proxy at 41,117 ms, compositor readiness startup at 6,831 ms and initial compositor RSS at 109,188 KiB. Run 05 measured 17,021 ms, 38,906 ms and 112,608 KiB, respectively, before later recovery failures. A separate five-second idle sample under KVM/llvmpipe recorded guest CPU active time at approximately 0.3%, 440 MiB used of 3,900 MiB, compositor RSS 117,324 KiB and shell RSS 17,488 KiB. A headless KVM control reported kernel plus userspace time 12.057 seconds and uncontrolled 363 MiB used of 3,900 MiB; it is not an idle desktop comparison. Frame timing and multi-hour sustained stability were **NOT RUN**. The built-in five-cycle resource workload was attempted once but **FAILED** in cycle 1 before the post-stress resource sample. It reported one movement and ten resize events cumulatively, but emitted `STRESS_MOVE_RESIZE=INCOMPLETE` because it cannot establish that the same window moved and resized. It captured only a 13,672 KiB initial compositor RSS, zero initial terminals, and two initial compositor processes; it did not capture post-operation RSS growth. Eight cold boots exercised the workspace interaction subset, not long continuous uptime. These measurements characterize software-rendered QEMU.

## 9. Regression findings

The original qemu64 TCG timeout remains unresolved as a performance issue; the `-cpu max` diagnostic reached login and compositor startup in 114 seconds, so a separate CPU-model comparison is promising but does not demonstrate acceptable TCG performance or complete acceptance. The harness now waits for complete dimensions and selects the device it monitors. QEMU's padded PPM at width 950 remains an environment-dependent issue; the passing run used a 640-pixel-wide display without relaxing pixel assertions. The harness's `run-metadata.txt` statically labels KVM runs WSLg/TCG; per-run corrections, effective commands and renderer logs document the actual environment. No source regression has been established.

## 10. Remaining technical debt

The Phase 2C.2 EGL lifecycle finding remains **INCOMPLETE**; ownership across wlroots and Mesa is unresolved. ThreadSanitizer findings on the stabilization lineage remain unresolved. Settings recovery previously failed on the experimental Settings lineage, and its acceptance remains **INCOMPLETE**. None is claimed fixed by this build.

## 11. Security and permission observations

The builder used a signed Arch medium and required trusted package signatures. The VM was given a virtual disk and a read-only source export; no physical storage device was passed through. Image ownership was checked after extraction, as recorded above. Read-only `debugfs` inspection of the extracted guest root on the file-backed virtual disk found `/etc/shadow` owned by `0:0` with mode `0400`. This development image permits passwordless root console access, observed in the KVM control; release policy and the GRUB SBAT warning require review. Secure Boot was not tested.

## 12. GitHub synchronization results

The test fixes were published on `origin/codex/phase-0.2-runtime-validation`. Before this report was committed, `git ls-remote` confirmed the branch tip at `82974f635e09b3bd90f8022af797fe6f4dfd13e3`.

## 13. Recommended next assignment

Investigate the TCG startup timeout and the image differences produced by the comparison build. Determine why tty1 failed to recover in run 05. Replace the fixed stress coordinates with window-relative targets before repeating run 06.

## 14. Decisions requiring owner approval

Physical disk and hardware GPU testing require separate authorization. Decide release and Secure Boot policy after the SBAT warning is investigated. Privileged host operations require authorization if they become necessary.

## Skills and resumable checkpoint

Discovered: the requested skill catalog and Graphify were available. Executed after reading their instructions: source-driven development, constraint-driven development, debugging and error recovery, Git workflow, security and hardening, documentation, test-driven development (red/green output-parser regression and input diagnostics), performance optimization (bounded measurements), code review, Ponytail full mode and Graphify. The documentation subagent prepared the initial report draft; later factual updates are being applied directly. `graphify extract .` built a local code-only graph with 813 nodes and 2,104 edges; a query was run and findings checked against source. Extraction skipped configuration and other unsupported files and reported one partially extracted header, so the graph is not a complete dependency inventory.

Local evidence under `/var/tmp/seyrix-phase-0.2-runtime/` includes the ISO and build logs in `received/`, the parser regression in `regression/`, and the graphical runs and diagnostics in `acceptance/`. The eight completed cycles are recorded in `acceptance/interaction-campaign-resume.tsv`. The interrupted first cycle exited 143 before clean shutdown and is recorded separately in `acceptance/interaction-campaign.tsv`. The file-backed builder disk and read-only source bundle are preserved for resumption. The comparison console log, procedure and copy of the virtual disk are under `comparison-retry/`. The comparison ISO is also retained in `comparison-retry/`.

### Phase 0.2.10 full TCG acceptance and KVM regression — INCOMPLETE

**Verdict: INCOMPLETE.** The existing `tests/qemu-graphics.sh` entry point with `SEYRIX_QEMU_WORKFLOW=phase2d2` is the full-system acceptance workflow. The separate `tests/qemu-cold-boot-campaign.sh` remains a minimum-20-cold-boot campaign and was not changed or counted as satisfying this request. The previously verified ISO was reused read-only with SHA-256 `bf36ab042d77ec185267d067091f32b6c745108b131b5eaa6494188743802d08`.

Both consecutive TCG full runs reached the native panel workspace selection checks and then failed the panel pixel assertion. The first run recorded 61 passing stages before that assertion; the second recorded 62. In both, the active-workspace probe observed `PANEL_WORKSPACE_ACTIVE_BEFORE=[]` and `PANEL_WORKSPACE_ACTIVE_AFTER=[2]`, while the pixel check expected workspace 1 before and workspace 3 after. The full runner stopped at the assertion and terminated its owned QEMU process. Guest clean shutdown was **NOT ESTABLISHED** in either run. Later mandatory assertions and shutdown checks were **NOT RUN**. These two failed runs do not meet the two-run TCG acceptance requirement.

The subsequent full KVM `phase2d2` regression passed, including the forced compositor SIGKILL cleanup and `CLEAN_SHUTDOWN=passed`. No ISO or production source changes were made. Evidence, screenshots, logs, hashes, and host snapshots are retained under `/var/tmp/seyrix-phase-0.2.10-acceptance-20261225T000017Z/`. Recorded host snapshots showed approximately 50 GiB available memory, low I/O wait, and CPU temperatures below the reported thermal limits. Ordinary background load was present and did not prevent the KVM pass. A sensors subfeature emitted an I/O warning, while temperature readings remained available.

The TCG panel pixel failure needs diagnosis before retrying. Do not count the two failed runs as completed passes or infer clean shutdown from harness-owned QEMU cleanup.

### Phase 0.2.11 focused panel runtime diagnosis and acceptance — PASS

**Verdict: focused panel acceptance PASS; the Phase 0.2.10 full TCG suite remains NOT RUN.** The verified ISO was reused read-only with SHA-256 `bf36ab042d77ec185267d067091f32b6c745108b131b5eaa6494188743802d08`. No production files or ISO contents were changed.

The initial “missing active workspace” observation was a harness coordinate defect. The pixel helper assumed the centered panel was always 214 px wide. With one running application group the panel content was 272 px wide and workspace button centers were x=528, 563, 599 and 635 at y=756. The old helper sampled x=557, 592, 628 and 664. In the original Phase 0.2.10 TCG captures, the before frame had the terminal group and workspace 1 was visibly selected at `(528,756)` with RGB `(61,110,153)`, while the old probe sampled `(557,756)` and reported RGB `(35,49,62)`. After selecting workspace 3, the terminal group disappeared and the panel recentered to 214 px. Workspace 3 was visibly selected at `(628,756)` with RGB `(61,110,153)`, which the old probe interpreted as its third workspace sample. This produced the reported `BEFORE=[]`, `AFTER=[2]` result. Both retained full-run captures are under `/var/tmp/seyrix-phase-0.2.10-acceptance-20261225T000017Z/tcg-01/qemu-run/` and `tcg-02/qemu-run/`.

The focused runner now locates the four workspace-button centers independently in each screenshot and clicks the current frame's requested button. This handles the panel recentering when the running-app group disappears. The existing selected-color thresholds and 50-point transition threshold are unchanged. Rechecking the original Phase 0.2.10 TCG captures with the corrected locator finds centers at `528,564,600,636` before the switch and `557,593,629,665` after it. The original expected workspace 1 and observed workspace 3 pixels are both present at their respective centers, and the assertion passes. The runner verifies the initial indicator before interaction, checks ten transitions against both the latest compositor workspace-switch log and the visual indicator, and includes incorrect-state and incorrect-indicator negative controls. Workspace notification checks poll for the expected state within a bounded 15-second window, without a fixed delay before capture. Surface protocol logs include layer-surface configuration and buffer commits. In the TCG diagnostic, the panel surface was configured at 1280×58 and committed by 01:16:16 UTC. The initial capture marker was 01:16:26 UTC, after panel mapping and the recorded commits. The initial compositor workspace is workspace 1 (`active_workspace_index` starts at zero); shell startup sends a snapshot immediately after its IPC channel is registered. The guest does not log that initial private IPC packet, so initial delivery is evidenced by the correctly rendered workspace 1 indicator. Subsequent workspace notifications are timestamped in the compositor log and agree with every captured indicator.

The first KVM attempt exposed and fixed Tcl capture-list handling in the new runner. Early focused attempts also retained a state-check synchronization miss before the bounded notification poll was added. Those attempts are preserved in the same Phase 0.2.11 evidence directory and are not counted as acceptance. The final focused runs report zero failed stages:

| Run | Result | Evidence |
|---|---|---|
| Focused KVM control, initial single transition | **PASS** | Panel initialized, workspace 1 indicator was present before interaction, workspace 3 was selected, pixel assertion passed, and guest shutdown was clean. `/var/tmp/seyrix-phase-0.2.11-panel-runtime/kvm-control-final/` |
| Focused TCG diagnostic, one vCPU | **PASS** | Workspace 1 indicator was present before interaction, workspace 3 was selected, timestamped surface and capture evidence was retained, and guest shutdown was clean. `/var/tmp/seyrix-phase-0.2.11-panel-runtime/tcg-diagnostic/` |
| Focused KVM regression, final runner | **PASS** | Ten transitions across workspaces 1–4, state and visual agreement, both negative controls, zero failed stages, and clean guest shutdown. `/var/tmp/seyrix-phase-0.2.11-panel-runtime/kvm-regression-dynamic-locator/` |
| Focused TCG cold boot 5, one vCPU | **PASS** | Initial indicator passed before interaction, ten transitions, state and visual agreement, both negative controls, zero failed stages, and clean guest shutdown. `/var/tmp/seyrix-phase-0.2.11-panel-runtime/tcg-cold-boot-05/` |
| Focused TCG cold boot 6, one vCPU | **PASS** | Same acceptance checks as cold boot 5, zero failed stages, and clean guest shutdown. `/var/tmp/seyrix-phase-0.2.11-panel-runtime/tcg-cold-boot-06/` |

TCG cold boots 5 and 6 are independent and consecutive final-geometry acceptance runs. They reached serial login in 112,332 ms and 101,071 ms, with graphical readiness at 177,893 ms and 161,978 ms. One-vCPU TCG was used to limit contention with the active Orbit workload. The focused result establishes the panel path under this configuration only. It does not establish full TCG suite acceptance or replace the outstanding full-workflow result from Phase 0.2.10.

### Phase 0.2.12 full TCG acceptance and KVM regression — INCOMPLETE

**Verdict: INCOMPLETE.** The existing full `phase2d2` workflow was run once under TCG and once under KVM. Both runs exited with failure status. The mandatory two-run TCG cold-boot gate was not met, so a second full TCG run was **NOT RUN**. EGL lifecycle investigation remains **NOT RUN**.

#### Result propagation and inputs

The existing ISO was reused read-only without a rebuild. Its size is 1,071,677,440 bytes and its SHA-256 is `bf36ab042d77ec185267d067091f32b6c745108b131b5eaa6494188743802d08`. Runtime metadata records QEMU 11.1.4-1 and OVMF 202611-1. TCG used q35, `qemu64`, one vCPU, 4 GiB RAM, headless virtio-vga 2D, a USB keyboard and tablet, and the read-only ISO. KVM used q35, the host CPU, two vCPUs and the same memory, display, input, firmware and storage configuration. Both runs were wrapped with Orbit's existing thermal guard. The host's active Orbit Mesa ThreadSanitizer build had exited before the runtime runs began. The recorded thermal peaks were 49.125°C for TCG and 44.000°C for KVM.

An intentional propagation control exposed that the shell runner trusted a zero process exit status even when its transcript contained a mandatory `STAGE_RESULT ... result=FAIL`. Before the change, the control wrote `Run result: PASS`. The Phase 0.2.12 runner now rejects a process-level PASS when a mandatory stage is failed or incomplete, when started and completed stage names do not match, when the aggregate acceptance-failure count is nonzero, or when passing-stage or clean-shutdown evidence is missing. Controls confirmed that an injected failure returns status 1 and is recorded as FAIL, missing or unmatched stage evidence returns status 1 and is recorded as INCOMPLETE, missing shutdown evidence returns status 1 and is recorded as INCOMPLETE, and a passing stage with clean shutdown remains PASS.

The KVM failure transcript also showed stage markers concatenated with serial output. The prior anchored extraction omitted its failing resize result from the derived `stage-results.log`. Extraction now retains embedded stage markers. Reconciled files record every stage entry and result. Original derived files were retained as `stage-results.log.before-phase-0.2.12-audit`. Raw transcripts and screenshots were not changed. The synthetic failure control also placed the failure marker after `RESIZE_ASSERTION_FAILED` on the same line. The runner rejected the false PASS and retained the result.

#### Full workflow results

| Run | Result | Mandatory stage accounting | Shutdown and cleanup |
|---|---|---|---|
| Full TCG cold boot 01 | **FAIL** | 39 started, 39 results, 36 PASS, 3 FAIL, 0 INCOMPLETE. The first failed stage was `mark the first terminal's private working directory`. The expected `/tmp/seyrix-first-terminal-cwd` identity file was missing after the harness sent `cd /tmp/seyrix-first` and redirected `pwd` to the identity file. Later failures included background-focus verification and dock workspace selection. The last input check reported `WAYLAND_ACK_MISSING expected=25 1`. It ended after the first 39 stages shared with KVM, leaving 145 later stages not reached. | Guest clean shutdown was not recorded. The owned QEMU process exited during harness cleanup. The corrected panel indicator and transition stages were not reached. |
| Full TCG cold boot 02 | **NOT RUN** | The first full TCG run failed, so the requested second independent cold boot was not attempted. | Not applicable. |
| Full KVM regression | **FAIL** | 184 started, 184 results, 183 PASS, 1 FAIL, 0 INCOMPLETE. The corrected panel check passed the initial workspace indicator and all ten transitions across workspaces 1–4. | `CLEAN_SHUTDOWN=passed` was recorded. The owned QEMU process exited. |

The KVM failure was `committed geometry and constraints for xdg resize bottom-right normal`. The compositor recorded a resize from 440×320 to 500×380 and a committed 500×380 surface at `(420,201)`. The helper then emitted `RESIZE_ANCHOR_ASSERTION_FAILED` with an incomplete initial/expected anchor value. The failure stage and supporting compositor evidence are preserved in the test log. No resize assertion was weakened.

The TCG run reported serial login at 100,011 ms and graphical readiness at 162,223 ms before the first failed identity check. Both failed run directories, launcher logs, host snapshots, process states, stage reconciliation and the failure summary are under `/var/tmp/seyrix-phase-0.2.12-acceptance-20261225T020130Z/`. Screenshot manifests for both runs passed verification. No production source or ISO content changed. Phase 0.2.12 acceptance remains open because the TCG run failed, the independent second TCG run was not run, and the KVM regression contained one failed mandatory stage.

### Phase 0.2.13 systemic harness reliability — INCOMPLETE, stopped at owner request

Baseline `0a75c61a50566c6be69e019eca3920c303c03b31`, branch `codex/phase-0.2.13-harness-reliability`. Work stopped during the second cold boot of the latest TCG identity gate. No further validation was started. The existing ISO was used read-only, with recorded SHA-256 `bf36ab042d77ec185267d067091f32b6c745108b131b5eaa6494188743802d08`. Production code and the ISO were not changed.

#### Evidence audit and confirmed causes

The Phase 0.2.12 TCG capture `diagnostic-first-terminal.png` shows the first terminal in `/tmp/seyrix-first` and the subsequent `pwd` redirection with repeated letters and hyphens in the filename. The expected identity file was absent. QMP acceptance, evdev events and Wayland events did not establish the shell's actual input buffer or command execution. A mapped window and a PTY did not establish that Bash was at its prompt. The delayed keyboard-enter counter could also lag the compositor log. The earlier Phase 0.2.9 diagnostic matched 634 evdev and libinput transitions and 323 Wayland client key events, with balanced modifiers and no HID queue-full events. That evidence covered the diagnostic run and did not prove correct text in the failing shell.

The Phase 0.2.12 KVM bottom-right probe reported 440×320 to 500×380. The 1280×800 output gave a start pixel of (480,313), end (540,373), and QMP coordinates (12297,12836) to (13834,15296). The committed scene position was (420,201). The grab-start log was interrupted after `x=4` by client Wayland debug output; the old field reader interpreted the partial value and could not obtain y. The retained probe trace shows configure, acknowledgment and buffer commit for the resizing 500×380 state, followed by the final non-resizing configure and commit. The compositor recorded the geometry commit before grab-end. The incomplete grab-start record cannot establish a historical anchor violation. The old failure did not establish screenshot freshness or a visual anchor violation.

The shared validation changes wait for a guest prompt, check the exact Readline buffer before Return, and verify the executed working directory. They use compositor-side Wayland logging and direct keyboard-enter counts, wait for dock workspace restoration and selection, and sample paired pixels from one screenshot. Wayland acknowledgments now establish server dispatch; Readline and the working-directory result establish application receipt and execution. Resize evidence requires complete geometry records, correlates the frame-start record to the same PID and surface, checks the original exact anchor and size constraints, and captures a new screenshot after the committed-geometry check. Screenshots are not used to infer an earlier frame. A standalone fixture covers split records and an incorrect anchor.

#### Remaining hypotheses and limits

The full TCG attempt `full-tcg-01` failed when Readline reported `pwd` for an expected `pwd > /tmp/s` despite matching upstream acknowledgments. The verification chord previously waited between key transitions. Its transitions are now queued together before waiting for acknowledgments, as are individual text strokes. The precise cause of the truncated buffer remains unproven. One subsequent focused TCG boot passed with the change. No production defect has been confirmed, and no production modification is authorized by this checkpoint.

The older KVM focused results predate the final chord change. The latest TCG focused gate has only one completed boot. The failed full TCG run predates the chord change and cannot count toward full acceptance. No second full TCG run or final-code full KVM regression was run.

#### Results at the stop

| Evidence directory under `.cache/phase-0.2.13/` | Result |
|---|---|
| `resize-05`, `resize-06` | PASS on the then-current code. Each boot recorded 161 passing stages, 10 consecutive bottom-right sequences, 19 incorrect-anchor controls and clean guest shutdown. |
| `identity-05`, `identity-06` | PASS before the final chord change. Each boot recorded 202 passing stages, 5 consecutive sequences, an incorrect-identity control and clean guest shutdown. |
| `full-tcg-01` | FAIL before the final chord change. 96 PASS and 1 FAIL, at Readline buffer verification. Owned QEMU exited; guest clean shutdown was not established. |
| `identity-07` | PASS with the final chord change. Five consecutive sequences, incorrect-identity control and clean guest shutdown. |
| `identity-08` | INCOMPLETE by owner request during guest boot, before any acceptance stage. A QMP powerdown connection timed out while the harness held the monitor. The owned QEMU process then exited on SIGTERM. Guest clean shutdown was not established. The campaign loop and guard exited. |

The local logs, screenshots, metadata and process-state records remain in the ignored evidence directory. Earlier diagnostic attempts are retained there as well. Only the campaign's processes were stopped. The shared lock file remains as a normal lock file; no active campaign process was found. Orbit's thermal guard wrapped the serial runs, with no concurrent campaign boots.

#### Remaining blockers and resumption

Await explicit owner authorization. Then rerun the second TCG identity cold boot on the unchanged checkpoint, and require five consecutive sequences, the incorrect-identity control and clean shutdown. Revalidate two KVM resize cold boots on the final code, including ten consecutive sequences per boot, incorrect-anchor controls and clean shutdown. Only after both focused gates pass, run full TCG acceptance and the full KVM regression. Preserve every result and investigate any new failure before retrying. No ISO rebuild or production change is authorized.
