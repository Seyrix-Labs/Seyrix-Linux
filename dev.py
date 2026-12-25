#!/usr/bin/env python3
"""Validate, build, test, and run the Seyrix desktop components with Meson."""

import argparse
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent
BUILD = ROOT / ".dev" / "build"
COMPONENTS = ("compositor", "shell", "protocol-probe")
DEPENDENCIES = (
    "wlroots-0.20", "wayland-server", "wayland-client", "wayland-protocols",
    "wlr-protocols", "gio-unix-2.0", "cairo", "pango", "pangocairo",
    "gdk-pixbuf-2.0", "xkbcommon",
)


def command(args):
    return subprocess.run(args, cwd=ROOT).returncode


def check():
    missing = [tool for tool in ("meson", "ninja", "pkg-config", "wayland-scanner", "cc")
               if shutil.which(tool) is None]
    if missing:
        print("Missing required tools: " + ", ".join(missing), file=sys.stderr)
        return 1
    result = subprocess.run(["pkg-config", "--exists", *DEPENDENCIES], cwd=ROOT)
    if result.returncode:
        print("Missing required pkg-config dependencies: " + ", ".join(DEPENDENCIES),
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


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("action", nargs="?", choices=("check", "build", "test", "run", "clean"))
    parser.add_argument("run_args", nargs=argparse.REMAINDER)
    args = parser.parse_args()
    if args.action is None:
        for step in (check, build, test):
            result = step()
            if result:
                return result
        return run([])
    if args.action == "check":
        return check()
    if args.action == "build":
        return build()
    if args.action == "test":
        return test()
    if args.action == "run":
        return run(args.run_args[1:] if args.run_args[:1] == ["--"] else args.run_args)
    shutil.rmtree(BUILD.parent, ignore_errors=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
