#!/usr/bin/env python3
"""Regression tests for the repository setup checker."""

from pathlib import Path
import subprocess
import sys
import unittest


ROOT = Path(__file__).resolve().parents[2]


class SetupCheckerTests(unittest.TestCase):
    def test_checker_reads_repository_text_without_default_encoding(self) -> None:
        result = subprocess.run(
            [
                sys.executable,
                "-X",
                "warn_default_encoding",
                "-W",
                "error::EncodingWarning",
                str(ROOT / "scripts/check_setup.py"),
            ],
            cwd=ROOT,
            capture_output=True,
            text=True,
            timeout=30,
        )

        self.assertEqual(result.returncode, 0, result.stdout + result.stderr)


if __name__ == "__main__":
    unittest.main()
