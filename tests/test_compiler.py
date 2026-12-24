"""Tests with Turbo Pascal 5.5 in .cache/tp55. They do not use the original executable."""
import json
from pathlib import Path
import shutil
import tempfile
import unittest
from unittest import mock

from opengoal2 import emit, exe, library, pascal, progress


@unittest.skipUnless(pascal.available() and shutil.which("dosbox"), "Turbo Pascal 5.5 or DOSBox is missing")
class Compiler(unittest.TestCase):
    def test_whole_program_from_committed_source(self):
        files = pascal.build()
        results = pascal.check(files)
        self.assertEqual([a for a, ok in results if not ok], [])
        self.assertEqual(pascal.covered(files), progress.pascal_matches()["routines"])
        want = json.loads((progress.INVENTORY / "reference.json").read_text())["unpacked_reference_exe"]["sha256"]
        with tempfile.TemporaryDirectory() as folder:
            mixed = emit.nasm(emit.SOURCE / "goal.asm", Path(folder, "m.exe"), "-I", f"{pascal.overlay(files)}/",
                              "-I", f"{library.build()}/")
            self.assertEqual(exe.sha256(mixed.read_bytes()), want)

    def test_an_equivalent_but_different_source_is_reported(self):
        """The same sum with its operands exchanged has the same value but other code."""
        with tempfile.TemporaryDirectory() as folder:
            changed = Path(shutil.copytree(pascal.SOURCES, Path(folder, "pascal")))
            unit = changed / "u1771.pas"
            text = unit.read_text()
            other = text.replace("(33 - group_rank) * (5 - group)", "(5 - group) * (33 - group_rank)")
            self.assertNotEqual(text, other)
            unit.write_text(other)
            with mock.patch.object(pascal, "SOURCES", changed), mock.patch.object(pascal, "OUT", Path(folder, "out")):
                self.assertEqual([a for a, ok in pascal.check(pascal.build()) if not ok], ["1771:0000"])


if __name__ == "__main__":
    unittest.main()
