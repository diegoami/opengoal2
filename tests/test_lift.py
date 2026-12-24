"""The lifter's drafts for routines whose source is known."""
import unittest

from opengoal2 import lift


class Drafts(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.unit = lift.Unit("214B")

    def draft(self, label):
        return lift.draft(self.unit, label)

    def test_if_and_longints(self):
        self.assertIn("  if pA > p6 then\n    min := p6\n  else\n    min := pA;", self.draft("214B_0D1C"))

    def test_case_and_nested_if(self):
        text = self.draft("214B_1452")
        self.assertIn("case key of\n    #172:\n      if p8 > 1 then\n        dec(p8)\n      else\n        p8 := p6;", text)

    def test_for_and_repeat(self):
        text = self.draft("214B_1E09")
        self.assertIn("for v2 := 1 to p6 do", text)
        self.assertIn("until v6 = delay_count;", text)

    def test_every_compiled_routine_is_drafted(self):
        machine_code = {"16D6_0000", "16D6_055E", "214B_003C", "214B_007B", "214B_00DB", "214B_0147"}    # inline() bodies
        for label in self.unit.code:
            if label not in machine_code:
                with self.subTest(label):
                    self.draft(label)


if __name__ == "__main__":
    unittest.main()
