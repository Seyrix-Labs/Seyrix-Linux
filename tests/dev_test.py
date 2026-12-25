#!/usr/bin/env python3
"""Safety regressions for dev.py cleanup and graphical launching."""

import os
from pathlib import Path
import socket
import sys
import tempfile
import unittest
from unittest.mock import patch

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
import dev


class DevSafetyTests(unittest.TestCase):
    def test_clean_removes_only_owned_build_directories(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp) / ".dev"
            build = root / "build"
            for component in dev.COMPONENTS:
                (build / component).mkdir(parents=True)
                (build / component / "output").touch()
            local_tool = root / "local-tools" / "diagnostic.py"
            evidence = root / "evidence" / "run.log"
            unrelated_build_file = build / "keep.txt"
            for path in (local_tool, evidence, unrelated_build_file):
                path.parent.mkdir(parents=True, exist_ok=True)
                path.write_text("keep")

            with patch.object(dev, "BUILD", build):
                self.assertEqual(dev.clean(), 0)

            self.assertTrue(local_tool.is_file())
            self.assertTrue(evidence.is_file())
            self.assertTrue(unrelated_build_file.is_file())
            self.assertTrue(build.is_dir())
            self.assertFalse(any((build / name).exists() for name in dev.COMPONENTS))

    def test_clean_refuses_component_symlink(self):
        with tempfile.TemporaryDirectory() as temp:
            root = Path(temp)
            build = root / ".dev" / "build"
            build.mkdir(parents=True)
            outside = root / "outside"
            outside.mkdir()
            retained = outside / "evidence.log"
            retained.write_text("keep")
            (build / dev.COMPONENTS[0]).symlink_to(outside, target_is_directory=True)
            with patch.object(dev, "BUILD", build):
                self.assertEqual(dev.clean(), 1)
            self.assertTrue(retained.is_file())

    def private_socket(self, root):
        runtime = root / "private-session"
        runtime.mkdir(mode=0o700)
        runtime.chmod(0o700)
        path = runtime / "wayland-private"
        server = socket.socket(socket.AF_UNIX, socket.SOCK_STREAM)
        server.bind(str(path))
        self.addCleanup(server.close)
        return runtime, path

    def test_run_without_authorization_never_calls_launcher(self):
        with tempfile.TemporaryDirectory() as temp:
            _, target = self.private_socket(Path(temp))
            with patch.object(dev, "BUILD", Path(temp)), \
                 patch.object(dev.subprocess, "run") as launch:
                self.assertEqual(dev.run(False, target), 2)
            launch.assert_not_called()

    def test_default_workflow_without_authorization_stops_before_checks(self):
        with patch.object(sys, "argv", ["dev.py"]), \
             patch.object(dev, "check") as check, \
             patch.object(dev, "build") as build, \
             patch.object(dev, "test") as test, \
             patch.object(dev.subprocess, "run") as launch:
            self.assertEqual(dev.main(), 2)
        check.assert_not_called()
        build.assert_not_called()
        test.assert_not_called()
        launch.assert_not_called()

    def test_run_rejects_missing_or_non_socket_targets(self):
        with tempfile.TemporaryDirectory() as temp:
            not_socket = Path(temp) / "ordinary-file"
            not_socket.write_text("not a socket")
            with patch.object(dev.subprocess, "run") as launch:
                self.assertEqual(dev.run(True, None), 2)
                self.assertEqual(dev.run(True, not_socket), 2)
            launch.assert_not_called()

    def test_run_rejects_socket_in_active_runtime(self):
        with tempfile.TemporaryDirectory() as temp:
            runtime, target = self.private_socket(Path(temp))
            with patch.dict(os.environ, {"XDG_RUNTIME_DIR": str(runtime),
                                         "WAYLAND_DISPLAY": target.name}), \
                 patch.object(dev.subprocess, "run") as launch:
                self.assertEqual(dev.run(True, target), 2)
            launch.assert_not_called()

    def test_run_accepts_authorized_private_socket_without_spawning_shell(self):
        with tempfile.TemporaryDirectory() as temp:
            runtime, target = self.private_socket(Path(temp))
            build = Path(temp) / "build"
            executable = build / "shell" / "seyrix-shell"
            executable.parent.mkdir(parents=True)
            executable.touch()
            with patch.object(dev, "BUILD", build), \
                 patch.dict(os.environ, {"XDG_RUNTIME_DIR": str(Path(temp) / "active"),
                                         "WAYLAND_DISPLAY": "wayland-0"}), \
                 patch.object(dev.subprocess, "run", return_value=type("Result", (), {"returncode": 0})()) as launch:
                self.assertEqual(dev.run(True, target), 0)
            self.assertEqual(launch.call_args.kwargs["env"]["XDG_RUNTIME_DIR"], str(runtime))
            self.assertEqual(launch.call_args.kwargs["env"]["WAYLAND_DISPLAY"], target.name)

    def test_documented_authorized_run_command_parses_without_launch(self):
        with patch.object(sys, "argv", ["dev.py", "run", "--authorize-display",
                                         "--wayland-socket", "/tmp/private/wayland"]), \
             patch.object(dev, "display_target", return_value=Path("/tmp/private")), \
             patch.object(dev, "run", return_value=0) as run:
            self.assertEqual(dev.main(), 0)
        run.assert_called_once_with(True, Path("/tmp/private/wayland"))


if __name__ == "__main__":
    unittest.main()
