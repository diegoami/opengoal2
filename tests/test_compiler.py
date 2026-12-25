"""Tests with Turbo Pascal 5.5 in .cache/tp55. They do not use the original executable."""
import json
from pathlib import Path
import shutil
import tempfile
import unittest
from unittest import mock

from opengoal2 import exe, pascal, progress


@unittest.skipUnless(pascal.available() and shutil.which("dosbox"), "Turbo Pascal 5.5 or DOSBox is missing")
class Compiler(unittest.TestCase):
    def test_the_compiled_program_is_the_original(self):
        """What TPC links from the committed source, with nothing done to it afterwards."""
        data, game = pascal.compile_game()
        self.assertEqual([p.name for p in pascal.pieces(game) if not p.matches], [])
        want = json.loads((progress.INVENTORY / "reference.json").read_text())["load_image"]
        head = exe.header(data)
        self.assertEqual(exe.sha256(data[head["header_paragraphs"] * 16:]), want["sha256"])
        self.assertEqual(pascal.relocations_sha256(game.relocated), want["relocations_sha256"])
        self.assertEqual((head["cs"], head["ip"], head["sp"]), (0, 0, 0x4000))

    def test_an_equivalent_but_different_source_is_reported(self):
        """The same sum with its operands exchanged has the same value but other code."""
        with tempfile.TemporaryDirectory() as folder:
            changed = Path(shutil.copytree(pascal.SOURCES, Path(folder, "pascal")))
            unit = changed / "manage.pas"
            text = unit.read_text()
            other = text.replace("(33 - group_rank) * (5 - group)", "(5 - group) * (33 - group_rank)")
            self.assertNotEqual(text, other)
            unit.write_text(other)
            with mock.patch.object(pascal, "SOURCES", changed):
                self.assertEqual([p.name for p in pascal.pieces(pascal.compile_game()[1]) if not p.matches], ["1771 MANAGE"])

    def test_a_changed_constant_is_reported(self):
        with tempfile.TemporaryDirectory() as folder:
            changed = Path(shutil.copytree(pascal.SOURCES, Path(folder, "pascal")))
            unit = changed / "globals.pas"
            text = unit.read_text()
            other = text.replace("class_first_fixture: array[0..1] of word = (1, 1361)", "class_first_fixture: array[0..1] of word = (1, 1360)")
            self.assertNotEqual(text, other)
            unit.write_text(other)
            with mock.patch.object(pascal, "SOURCES", changed):
                self.assertEqual([p.name for p in pascal.pieces(pascal.compile_game()[1]) if not p.matches], ["2581 data"])


if __name__ == "__main__":
    unittest.main()
