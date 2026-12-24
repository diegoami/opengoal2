"""Tests against the owner's GOAL.EXE and GOAL.DAT; skipped when .cache/original does not hold them."""
import json
import struct
import unittest

from opengoal2 import dis, emu, exe
from .test_public import Behaviour


@unittest.skipUnless(exe.ORIGINAL.exists(), "the private GOAL.EXE is not in .cache/original")
class Original(unittest.TestCase):
    @classmethod
    def setUpClass(cls):
        cls.data, cls.program = exe.load_original()

    def test_own_stub_agrees(self):
        p = self.program
        image, relocations, state = emu.recover(self.data, p.cs, p.ip, len(p.image))
        self.assertEqual(image, p.image)
        self.assertEqual(relocations, p.relocations)
        self.assertEqual((state["DS"], state["ES"], state["SS"], state["SP"]),
                         ("load-0x10", "load-0x10", "load+0x3052", "0x4000"))

    def test_first_three_far_calls_after_relocation(self):
        for load in emu.LOADS:
            loaded = exe.relocate(self.program.image, self.program.relocations, load)
            got = [struct.unpack_from("<BHH", loaded, 5 * i) for i in range(3)]
            self.assertEqual(got, [(0x9A, 0, 0x23E4 + load), (0x9A, 0, 0x2382 + load), (0x9A, 0x206A, 0x214B + load)])

    def test_analysis_is_consistent(self):
        a = dis.analyze(self.program)
        self.assertEqual(a.conflicts, [])
        self.assertEqual(a.data_segment, 0x2581)
        self.assertEqual([x for x in a.labels if x not in a.instructions], [])
        recorded = json.loads((exe.ROOT / "inventory" / "progress.json").read_text())
        self.assertEqual(recorded["routines"]["discovered"], len(a.routines))
        self.assertEqual(recorded["instructions"]["disassembled"], len(a.instructions))

    def test_built_exe(self):
        path = exe.BUILD / "GOAL.EXE"
        if not path.exists():
            self.skipTest("run make analyze build first")
        self.assertEqual(exe.sha256(path.read_bytes()), exe.sha256(exe.plain_exe(self.program)))


@unittest.skipUnless(exe.ORIGINAL.exists() and exe.ORIGINAL.with_name("GOAL.DAT").exists(), "private files missing")
class CountryTable(Behaviour):
    """The original routine 1771:9A40 fills the 128 country records from GOAL.DAT; 1771:10E7 rates them."""
    test_random = test_country_rating = None

    def test_records_and_ratings(self):
        import unicorn as uc
        _, p = exe.load_original()
        mu = uc.Uc(uc.UC_ARCH_X86, uc.UC_MODE_16)
        mu.mem_map(0, 0x100000)
        mu.mem_write(self.LOAD * 16, exe.relocate(p.image, p.relocations, self.LOAD))
        mu.mem_write(0x500, b"\xf4")
        mu.mem_write((self.LOAD + 0x1771) * 16 + 0x97CC, b"\xca\x02\x00")   # squads are not under test
        dat = exe.ORIGINAL.with_name("GOAL.DAT").read_bytes()
        at = 0x810 + 0x8387 + 0xBF5 + 0x6DB + 0x87 + 0x183
        extra, world, group = (dat[at + 0x81 * i:at + 0x81 * (i + 1)] for i in range(3))
        ds = self.DATA * 16
        for offset, table in ((0x9B7C, extra), (0x9BFD, world), (0x9C7E, group)):
            mu.mem_write(ds + offset, table)
        mu.mem_write(ds + 0xA917, struct.pack("<HH", 0, self.TABLE))
        mu.mem_write(ds + 0xA91F, struct.pack("<HH", 0x8000, self.TABLE))
        self.call(mu, 0x1771, 0x9A40, near=True)
        self.assertEqual(sorted(world[1:]), list(range(1, 129)))
        for country in range(1, 129):
            rank, place = world.index(country, 1), group.index(country, 1) - 1
            record = mu.mem_read(self.TABLE * 16 + 191 * country, 191)
            self.assertEqual(record[0x2A:0x2F], bytes([place % 32 + 1, rank, place // 32 + 1, extra[country], country]))
            self.assertEqual(self.call(mu, 0x1771, 0x10E7, country), self.rating(place // 32 + 1, place % 32 + 1, rank))


if __name__ == "__main__":
    unittest.main()
