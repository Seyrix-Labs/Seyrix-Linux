#!/usr/bin/env python3
"""Validate, build, test, and run the Seyrix desktop components with Meson."""

import argparse
import os
import stat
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
    result = command([sys.executable, str(ROOT / "tests" / "dev_test.py")])
    if result:
        return result
    for component in COMPONENTS:
        result = command(["meson", "test", "-C", str(BUILD / component), "--print-errorlogs"])
        if result:
            return result
    return 0


def display_target(authorized, socket_path):
    if not authorized:
        print("Shell launch requires --authorize-display.", file=sys.stderr)
        return None
    if socket_path is None or not socket_path.is_absolute():
        print("Select an absolute private Wayland socket with --wayland-socket.", file=sys.stderr)
        return None
    try:
        socket_info = socket_path.lstat()
        parent = socket_path.parent.resolve(strict=True)
        parent_info = parent.stat()
    except OSError as error:
        print(f"Cannot validate Wayland socket: {error}", file=sys.stderr)
        return None
    if not stat.S_ISSOCK(socket_info.st_mode) or socket_info.st_uid != os.getuid():
        print("Wayland target must be a socket owned by the current user.", file=sys.stderr)
        return None
    if parent != Path(os.path.abspath(socket_path.parent)):
        print("Wayland socket path cannot traverse a symlinked directory.", file=sys.stderr)
        return None
    if parent_info.st_uid != os.getuid() or parent_info.st_mode & 0o077:
        print("Wayland socket must be in a current-user-only directory.", file=sys.stderr)
        return None
    runtime_dir = os.environ.get("XDG_RUNTIME_DIR")
    if not runtime_dir:
        print("Cannot verify a private socket without XDG_RUNTIME_DIR.", file=sys.stderr)
        return None
    active_dir = Path(runtime_dir).resolve()
    active_display = os.environ.get("WAYLAND_DISPLAY", "")
    active_socket = Path(active_display)
    if not active_socket.is_absolute():
        active_socket = active_dir / active_socket
    if parent == active_dir or socket_path.resolve() == active_socket.resolve():
        print("Refusing the active host Wayland session; select a private session socket.",
              file=sys.stderr)
        return None
    return parent


def run(authorized, socket_path):
    runtime_dir = display_target(authorized, socket_path)
    if runtime_dir is None:
        return 2
    executable = BUILD / "shell" / "seyrix-shell"
    if not executable.is_file():
        print("Build the shell first with: python3 dev.py build", file=sys.stderr)
        return 2
    environment = os.environ | {"XDG_RUNTIME_DIR": str(runtime_dir),
                                "WAYLAND_DISPLAY": socket_path.name}
    return subprocess.run([str(executable)], cwd=ROOT, env=environment).returncode


def clean():
    for component in COMPONENTS:
        build_dir = BUILD / component
        if build_dir.is_symlink():
            print(f"Refusing unexpected symlink: {build_dir}", file=sys.stderr)
            return 1
        if build_dir.is_dir():
            try:
                shutil.rmtree(build_dir)
            except OSError as error:
                print(f"Could not remove {build_dir}: {error}", file=sys.stderr)
                return 1
        elif build_dir.exists():
            print(f"Refusing unexpected non-directory: {build_dir}", file=sys.stderr)
            return 1
    return 0


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--authorize-display", action="store_true")
    parser.add_argument("--wayland-socket", type=Path)
    parser.add_argument("action", nargs="?", choices=("check", "build", "test", "run", "clean"))
    args = parser.parse_args()
    if args.action in (None, "run"):
        if display_target(args.authorize_display, args.wayland_socket) is None:
            return 2
    if args.action is None:
        for step in (check, build, test):
            result = step()
            if result:
                return result
        return run(args.authorize_display, args.wayland_socket)
    if args.action == "check":
        return check()
    if args.action == "build":
        return build()
    if args.action == "test":
        return test()
    if args.action == "run":
        return run(args.authorize_display, args.wayland_socket)
    return clean()


if __name__ == "__main__":
    raise SystemExit(main())
