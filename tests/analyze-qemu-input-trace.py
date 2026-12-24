#!/usr/bin/env python3
"""Compare the QEMU, evdev, libinput and Wayland records of a traced run."""
import difflib
from collections import Counter
from pathlib import Path
import re
import sys

run = Path(sys.argv[1])
log_path = run / "test.log"
if not log_path.exists():
    log_path = run / "test-transcript.txt"
log = log_path.read_text(errors="replace")
trace = (run / "qemu-input.trace").read_text()
guest = log.split("INPUT_TRACE_BEGIN", 1)[1].split("INPUT_TRACE_END", 1)[0]
names = dict((name, int(code)) for code, name in
             re.findall(r"Event code (\d+) \((KEY_[A-Z0-9_]+)\)", guest))
aliases = dict(shift="LEFTSHIFT", meta_l="LEFTMETA", ctrl="LEFTCTRL",
               alt="LEFTALT", ret="ENTER", spc="SPACE", esc="ESC")
qmp = [(names["KEY_" + aliases.get(key, key.upper())], int(state))
       for key, state in re.findall(r"key qcode (\w+), down (\d)", trace)]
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
if not evdev or not pre_monitor_only or evdev != li_events or unmatched_wayland or invalid_states or pressed:
    sys.exit(1)
