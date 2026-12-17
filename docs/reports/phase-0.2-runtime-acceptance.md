# Phase 0.2 — Foundation Runtime Acceptance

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
