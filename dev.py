#!/usr/bin/env python3
"""Small Meson workflow for Seyrix desktop development."""

import argparse
import difflib
import re
import shutil
import subprocess
import sys
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parent
BUILD = ROOT / ".dev" / "build"
COMPONENTS = ("compositor", "shell", "protocol-probe")
PKG_CONFIG = (
    "wlroots-0.20",
    "wayland-server",
    "wayland-client",
    "wayland-protocols",
    "wlr-protocols",
    "gio-unix-2.0",
    "cairo",
    "pango",
    "pangocairo",
    "gdk-pixbuf-2.0",
    "xkbcommon",
)


def command(args):
    return subprocess.run(args, cwd=ROOT).returncode


def check():
    missing = [tool for tool in ("meson", "ninja", "pkg-config", "wayland-scanner", "cc")
               if shutil.which(tool) is None]
    if missing:
        print("Missing required tools: " + ", ".join(missing), file=sys.stderr)
        return 1
    result = subprocess.run(["pkg-config", "--exists", *PKG_CONFIG], cwd=ROOT)
    if result.returncode:
        print("Missing one or more required pkg-config dependencies: " + ", ".join(PKG_CONFIG),
              file=sys.stderr)
    return result.returncode


def build():
    for component in COMPONENTS:
        build_dir = BUILD / component
        if not build_dir.exists():
            result = command(["meson", "setup", str(build_dir),
                              str(ROOT / "desktop" / component),
                              "--buildtype=debugoptimized", "--wrap-mode=nofallback"])
            if result:
                return result
        result = command(["meson", "compile", "-C", str(build_dir)])
        if result:
            return result
    return 0


def test():
    for component in COMPONENTS:
        result = command(["meson", "test", "-C", str(BUILD / component), "--print-errorlogs"])
        if result:
            return result
    return 0


def run(args):
    executable = BUILD / "shell" / "seyrix-shell"
    if not executable.is_file():
        print("Build the shell first with: python3 dev.py build", file=sys.stderr)
        return 2
    return command([str(executable), *args])


def analyze_input_trace(args):
    if len(args) != 1:
        print("Usage: python3 dev.py analyze-input-trace <run-directory>", file=sys.stderr)
        return 2
    run = Path(args[0])
    log_path = run / "test.log"
    if not log_path.exists():
        log_path = run / "test-transcript.txt"
    try:
        log = log_path.read_text(errors="replace")
        trace = (run / "qemu-input.trace").read_text()
        guest = log.split("INPUT_TRACE_BEGIN", 1)[1].split("INPUT_TRACE_END", 1)[0]
    except (OSError, IndexError) as error:
        print(f"Could not read complete input trace evidence: {error}", file=sys.stderr)
        return 1
    names = dict((name, int(code)) for code, name in
                 re.findall(r"Event code (\d+) \((KEY_[A-Z0-9_]+)\)", guest))
    aliases = dict(shift="LEFTSHIFT", meta_l="LEFTMETA", ctrl="LEFTCTRL",
                   alt="LEFTALT", ret="ENTER", spc="SPACE", esc="ESC")
    try:
        qmp = [(names["KEY_" + aliases.get(key, key.upper())], int(state))
               for key, state in re.findall(r"key qcode (\w+), down (\d)", trace)]
    except KeyError as error:
        print(f"QEMU trace references an unmapped key: {error}", file=sys.stderr)
        return 1
    evdev = [(int(key), int(state)) for key, state in
             re.findall(r"type 1 \(EV_KEY\), code (\d+) \([^)]*\), value (\d+)", guest)]
    libinput = [(int(time), int(key), int(state)) for time, key, state in
                re.findall(r"LIBINPUT time_usec=(\d+) key=(\d+) state=(\d+)", guest)]
    wayland = [(int(time), int(key), int(state)) for time, key, state in
               re.findall(r"wl_keyboard#\d+\.key\(\d+, (\d+), (\d+), (\d+)\)", guest)]
    match = difflib.SequenceMatcher(None, qmp, evdev, autojunk=False)
    differences = [(tag, a, b, c, d) for tag, a, b, c, d in match.get_opcodes()
                   if tag != "equal"]
    li_events = [(key, state) for _, key, state in libinput]
    li_times = {}
    for time, key, state in libinput:
        li_times.setdefault((key, state), set()).add(time // 1000)
    unmatched_wayland = [(time, key, state) for time, key, state in wayland
                         if time not in li_times.get((key, state), set())]
    pressed = set()
    invalid_states = []
    for key, state in evdev:
        if state == 1:
            if key in pressed:
                invalid_states.append((key, state))
            pressed.add(key)
        elif state == 0:
            if key not in pressed:
                invalid_states.append((key, state))
            pressed.discard(key)
    pre_monitor_only = all(tag == "delete" and a == 0 and c == d == 0
                           for tag, a, b, c, d in differences)
    print(f"QMP={len(qmp)} evdev={len(evdev)} libinput={len(libinput)} Wayland={len(wayland)}")
    print(f"QMP/evdev differences (including pre-monitor input): {differences}")
    print(f"evdev/libinput identical: {evdev == li_events}")
    print(f"Wayland events without matching libinput timestamp: {len(unmatched_wayland)}")
    print(f"Invalid evdev states: {len(invalid_states)}, keys held at end: {sorted(pressed)}")
    print("Wayland focus events:", {event: len(re.findall(r"wl_keyboard#\d+\." + event + r"\(", guest))
                                  for event in ("enter", "leave", "modifiers")})
    modifiers = re.findall(r"wl_keyboard#\d+\.modifiers\(\d+, (\d+), (\d+), (\d+), (\d+)\)", guest)
    print("Wayland modifier masks (depressed, latched, locked, group):", dict(Counter(modifiers)))
    print(f"QEMU HID queue-full events: {trace.count('hid_kbd_queue_full')}")
    print("Wayland receives only unconsumed keys for focused clients.")
    return 1 if (not evdev or not pre_monitor_only or evdev != li_events or
                 unmatched_wayland or invalid_states or pressed) else 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", nargs="?", choices=("check", "build", "test", "run", "clean",
                                                         "analyze-input-trace"))
    parser.add_argument("run_args", nargs=argparse.REMAINDER)
    args = parser.parse_args()
    action = args.action
    if action is None:
        for step in (check, build, test):
            result = step()
            if result:
                return result
        return run([])
    if action == "check":
        return check()
    if action == "build":
        return build()
    if action == "test":
        return test()
    if action == "run":
        return run(args.run_args[1:] if args.run_args[:1] == ["--"] else args.run_args)
    if action == "clean":
        shutil.rmtree(BUILD.parent, ignore_errors=True)
        shutil.rmtree(ROOT / "__pycache__", ignore_errors=True)
        return 0
    if action == "analyze-input-trace":
        return analyze_input_trace(args.run_args)
    return 2


if __name__ == "__main__":
    raise SystemExit(main())
