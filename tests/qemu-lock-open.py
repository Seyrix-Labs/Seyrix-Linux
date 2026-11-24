#!/usr/bin/env python3
"""Open and lock a QEMU test lock file without following symlinks."""

from __future__ import annotations

import fcntl
import os
import stat
import sys
import time


def safe_lock_directory(owner_uid: int, mode: int, effective_uid: int) -> bool:
    if owner_uid not in (0, effective_uid):
        return False
    shared_writable = mode & (stat.S_IWGRP | stat.S_IWOTH)
    return not shared_writable or bool(mode & stat.S_ISVTX)


def safe_lock_file_owner(owner_uid: int, effective_uid: int) -> bool:
    return owner_uid == effective_uid


def safe_lock_directory_chain(
    path: str, effective_uid: int, create_missing: bool = False
) -> bool:
    absolute_path = os.path.abspath(path)
    current_path = os.path.sep
    components = absolute_path.split(os.path.sep)[1:]
    for component in components:
        current_path = os.path.join(current_path, component)
        try:
            component_status = os.lstat(current_path)
        except FileNotFoundError:
            if not create_missing:
                return False
            try:
                os.mkdir(current_path, 0o700)
            except FileExistsError:
                pass
            except OSError:
                return False
            try:
                component_status = os.lstat(current_path)
            except OSError:
                return False
        except OSError:
            return False
        if not stat.S_ISDIR(component_status.st_mode):
            return False
        if not safe_lock_directory(
            component_status.st_uid, component_status.st_mode, effective_uid
        ):
            return False
    return True


def main() -> int:
    if len(sys.argv) < 5 or sys.argv[3] != "--":
        print(
            f"Usage: {sys.argv[0]} lock-file timeout-seconds -- command [argument ...]",
            file=sys.stderr,
        )
        return 2

    lock_path = sys.argv[1]
    timeout_text = sys.argv[2]
    if len(timeout_text) > 4 or not timeout_text.isascii() or not timeout_text.isdecimal():
        print("QEMU lock timeout must be an integer from 0 through 3600.", file=sys.stderr)
        return 2
    timeout = int(timeout_text)
    if timeout > 3600:
        print("QEMU lock timeout must be an integer from 0 through 3600.", file=sys.stderr)
        return 2
    command = sys.argv[4:]
    if not hasattr(os, "O_NOFOLLOW"):
        print("Safe QEMU lock opening requires O_NOFOLLOW support.", file=sys.stderr)
        return 2

    parent_path = os.path.dirname(os.path.abspath(lock_path))
    if not safe_lock_directory_chain(parent_path, os.geteuid(), create_missing=True):
        print(
            f"QEMU lock directory chain contains an untrusted or symlinked component: {parent_path}",
            file=sys.stderr,
        )
        return 2

    flags = os.O_RDWR | os.O_CREAT | os.O_NOFOLLOW
    try:
        lock_fd = os.open(lock_path, flags, 0o666)
    except OSError as error:
        print(f"Could not safely open QEMU lock file {lock_path}: {error}", file=sys.stderr)
        return 2

    try:
        file_status = os.fstat(lock_fd)
        if not stat.S_ISREG(file_status.st_mode) or file_status.st_nlink != 1:
            print(
                f"QEMU lock path must be a single-link regular file: {lock_path}",
                file=sys.stderr,
            )
            return 2
        if not safe_lock_file_owner(file_status.st_uid, os.geteuid()):
            print(
                f"QEMU lock file must be owned by the invoking UID: {lock_path}",
                file=sys.stderr,
            )
            return 2

        deadline = time.monotonic() + timeout
        while True:
            try:
                fcntl.flock(lock_fd, fcntl.LOCK_EX | fcntl.LOCK_NB)
                break
            except BlockingIOError:
                if time.monotonic() >= deadline:
                    print(
                        f"Timed out after {timeout}s waiting for the QEMU test lock: {lock_path}",
                        file=sys.stderr,
                    )
                    return 75
                time.sleep(min(0.1, max(0.0, deadline - time.monotonic())))

        os.set_inheritable(lock_fd, True)
        os.environ["SEYRIX_QEMU_LOCK_FD"] = str(lock_fd)
        os.execvpe(command[0], command, os.environ)
    except OSError as error:
        print(f"Could not acquire or pass the QEMU lock: {error}", file=sys.stderr)
        return 2
    finally:
        if lock_fd >= 0:
            os.close(lock_fd)

    return 0


if __name__ == "__main__":
    raise SystemExit(main())
