"""Tests that need no private file: synthetic fixtures and the committed sources."""
import json
from pathlib import Path
import re
import struct
import subprocess
import tempfile
import unittest

from opengoal2 import curated, dis, emit, exe, pascal, progress

ROOT = Path(__file__).resolve().parents[1]


class Relocations(unittest.TestCase):
    def test_spans(self):
        table = bytes([3, 0, 0x00, 0x01, 0, 0, 0, 5, 0, 1, 0])   # +3, word +0x100, skip 0xFFF0, +5, end
        self.assertEqual(exe.packed_relocations(table, 0x20000), [3, 0x103, 0x100F8])

    def test_out_of_image(self):
        self.assertEqual(exe.packed_relocations(bytes([8, 0, 1, 0]), 10), [8])
        with self.assertRaises(exe.FormatError):
            exe.packed_relocations(bytes([9, 0, 1, 0]), 10)

    def test_truncated(self):
        for table in (b"", b"\x03", b"\x00", b"\x00\x01"):
            with self.assertRaises(exe.FormatError):
                exe.packed_relocations(table, 100)

    def test_two_load_segments(self):
        image = b"\x9a\x00\x00\xe4\x23\xff\xff"
        self.assertEqual(exe.relocate(image, [3], 0x1000)[3:5], b"\xe4\x33")
        self.assertEqual(exe.relocate(image, [3], 0xF000)[3:5], b"\xe4\x13")    # wraps at 16 bits
        self.assertEqual(exe.relocate(image, [3], 0x1000)[5:], b"\xff\xff")
        with self.assertRaises(exe.FormatError):
            exe.relocate(image, [6], 0x1000)


SYNTHETIC = """
S_0000: callf 0002, start
        push cs
        call near local
        mov di, 0
        jmp near finish
local:  xor_ld bp, bp
        add dx, strict word 1
        mov cx, word [word bp+8]
        add word [es:di], strict byte -1
        rep es movsb
        retf 2
finish: jmp short finish
        align 16, db 0
S_0002: 
start:  movseg dx, 0004
        mov ds, dx
        mov di, OFS(0002, text)
        push cs
        push di
        retf
text:   db 2, 'ab'
        db 0xF1
        align 16, db 0
S_0004: db 1, 2, 3
"""


class RoundTrip(unittest.TestCase):
    """Assemble a small program, then disassemble and rebuild it from its bytes alone."""

    def program(self, folder):
        head = ('%include "goal.inc"\nsection .header start=0\nsection .image follows=.header align=16 vstart=0\n'
                "image_start:\n")
        # The synthetic layout has segment 0000 two paragraphs long and segment 0002 one or more.
        source = SYNTHETIC.replace("        align 16, db 0\nS_0002", "        times 0x30-($-image_start) db 0\nS_0002")
        source = source.replace("0002", "0003").replace("0004", "0005").replace(
            "        align 16, db 0\nS_0005", "        times 0x50-($-image_start) db 0\nS_0005")
        tail = ("image_end:\nSTACK_SEGMENT equ 9\nSTACK_POINTER equ 64\nMIN_ALLOC equ 1\nMAX_ALLOC equ 2\n"
                '%include "header.inc"\n')
        path = Path(folder, "in.asm")
        path.write_text(head + source + tail)
        built = emit.nasm(path, Path(folder, "in.exe")).read_bytes()
        h = exe.header(built)
        rel = [struct.unpack_from("<HH", built, h["relocation_table"] + 4 * i) for i in range(h["relocations"])]
        return built, exe.Program(built[h["header_paragraphs"] * 16:], [s * 16 + o for o, s in rel],
                                  h["cs"], h["ip"], h["ss"], h["sp"], h["min_alloc"], h["max_alloc"])

    def test_identical(self):
        with tempfile.TemporaryDirectory() as folder:
            built, p = self.program(folder)
            self.assertEqual(p.relocations, [3, 0x31])
            self.assertEqual(exe.plain_exe(p), built)
            a = dis.analyze(p)
            listing = emit.items(a)
            kinds = {i.kind for i in listing}
            self.assertEqual(kinds, {"instruction", "encoding-macro", "string", "unknown", "padding", "data"})
            none = Path(folder, "none")
            none.mkdir()
            main = emit.write(a, listing, Path(folder, "gen"), none)
            self.assertEqual(emit.nasm(main, Path(folder, "out.exe")).read_bytes(), built)

    def test_unprovable_encoding_is_reported_as_bytes(self):
        # 8B 06 is a second encoding of `mov ax,[disp16]` (NASM gives A1): it must not be counted as reassembled
        with tempfile.TemporaryDirectory() as folder:
            _, p = self.program(folder)
            image = p.image
            at = image.index(b"\xbf\x00\x00\xe9")
            image = image[:at - 4] + b"\x8b\x06\x34\x12" + b"\xeb\xfe\x90" + image[at + 3:]
            p = exe.Program(image, p.relocations, p.cs, p.ip, p.ss, p.sp, 1, 2)
            found = [i for i in emit.items(dis.analyze(p)) if i.kind == "instruction-bytes"]
            self.assertEqual([i.text[:26] for i in found], ["db 0x8B, 0x06, 0x34, 0x12 "])


class CommittedSources(unittest.TestCase):
    def test_byte_identity_by_hash(self):
        record = curated.recorded()
        sources = emit.curated_sources()
        self.assertEqual({c.path.name for c in sources}, set(record))
        for c in sources:
            with self.subTest(c.path.name):
                code = curated.assemble(c)
                self.assertEqual((c.start, len(code)), (record[c.path.name]["start"], record[c.path.name]["size"]))
                self.assertEqual(exe.sha256(code), record[c.path.name]["sha256"])

    def test_units_by_hash(self):
        record = curated.recorded(curated.UNIT_RECORD)
        self.assertEqual({p.name for p in curated.UNITS.glob("*.asm")}, set(record))
        for unit in curated.units(record):
            with self.subTest(unit.path.name):
                self.assertEqual(exe.sha256(curated.assemble(unit)), record[unit.path.name]["sha256"])

    def test_library_is_not_published(self):
        private = {f"seg_{s:04X}.asm" for s in emit.RUNTIME}
        tracked = subprocess.run(["git", "ls-files"], cwd=ROOT, capture_output=True, text=True).stdout.split()
        self.assertEqual({Path(n).name for n in tracked} & private, set())
        for path in curated.UNITS.glob("*.asm"):
            self.assertNotRegex(path.read_text(), r"(?m)^\w_(235C|2382|23E4)_\w+:", path.name)

    def test_no_byte_directives(self):
        for c in emit.curated_sources():
            self.assertNotRegex(c.path.read_text(), r"(?mi)^\s*(\w+:\s*)?(d[bwd]|incbin|times)\b")


class Behaviour(unittest.TestCase):
    """The committed assembly, assembled here and run on an emulated 8086, against independent models."""
    LOAD, DATA, TABLE, STACK = 0x1000, 0x4000, 0x5000, 0x7000

    def machine(self, name):
        import unicorn as uc
        source = next(c for c in emit.curated_sources() if c.path.name == name)
        mu = uc.Uc(uc.UC_ARCH_X86, uc.UC_MODE_16)
        mu.mem_map(0, 0x100000)
        mu.mem_write(self.LOAD * 16 + source.start, curated.assemble(source))
        mu.mem_write(0x500, b"\xf4")
        return mu

    def call(self, mu, seg, off, *args, near=False):
        from unicorn import x86_const as x86
        sp = 0x1000 - 2 * len(args) - (2 if near else 4)
        frame = struct.pack("<HH", 0x500, 0)[:2 if near else 4] + b"".join(struct.pack("<H", a & 0xFFFF) for a in reversed(args))
        mu.mem_write(self.STACK * 16 + sp, frame)
        for r, v in (("SS", self.STACK), ("SP", sp), ("DS", self.DATA), ("CS", self.LOAD + seg), ("BP", 0x1234)):
            mu.reg_write(getattr(x86, "UC_X86_REG_" + r), v)
        mu.emu_start((self.LOAD + seg) * 16 + off, 0x500 + (self.LOAD + seg) * 16 * near)
        self.assertEqual(mu.reg_read(x86.UC_X86_REG_SP), 0x1000, "the callee removes its arguments")
        self.assertEqual(mu.reg_read(x86.UC_X86_REG_BP), 0x1234)
        self.assertEqual(mu.reg_read(x86.UC_X86_REG_DS), self.DATA)
        return mu.reg_read(x86.UC_X86_REG_AX)

    def test_random(self):
        mu = self.machine("214B_0688_random.asm")
        mu.mem_write(self.DATA * 16 + 0xA978, struct.pack("<HH", 0x7B62, self.DATA))
        for word in (0, 1, 0x7FFF, 0x8000, 0xFFFF, 0x1234):
            step = (word * 31421 + 6927) & 0xFFFF
            for n in (0, 1, 2, 5, 100, 0x8000, 0xFFFF):
                want = ((step * n) >> 16) + 1
                for entry, args, result in ((0x06B1, (n,), want), (0x06D0, (n,), int(want == 1)),
                                            (0x06FA, (), int((step * 2 >> 16) + 1 == 1))):
                    mu.mem_write(self.DATA * 16 + 0x7B62, struct.pack("<H", word))
                    got = self.call(mu, 0x214B, entry, *args)
                    self.assertEqual(got if entry == 0x06B1 else got & 0xFF, result, (word, n, hex(entry)))
                    self.assertEqual(mu.mem_read(self.DATA * 16 + 0x7B62, 2), struct.pack("<H", step))

    def rate(self, mu, group, group_rank, world_rank, country=1):
        record = self.TABLE * 16 + country * 191
        mu.mem_write(record + 0x2A, bytes([group_rank, world_rank, group]))
        return self.call(mu, 0x1771, 0x10E7, country)

    @staticmethod
    def rating(group, group_rank, world_rank):
        s16 = lambda v: ((v + 0x8000) & 0xFFFF) - 0x8000
        total = s16((5 - group) * (33 - group_rank) + 129 - world_rank)
        return int(total / 2) & 0xFFFF          # Pascal div truncates toward zero

    def test_country_rating(self):
        mu = self.machine("1771_10E7_country_rating.asm")
        mu.mem_write(self.DATA * 16 + 0xA917, struct.pack("<HH", 0, self.TABLE))
        cases = [(g, r, w) for g in (1, 2, 3, 4) for r in (1, 16, 32) for w in (1, 64, 128)]
        cases += [(0, 0, 0), (6, 0, 255), (5, 33, 128), (5, 33, 130), (255, 255, 255), (255, 60, 0), (255, 0, 0)]
        for i, case in enumerate(cases):
            self.assertEqual(self.rate(mu, *case, country=i % 128 + 1), self.rating(*case), case)


class Repository(unittest.TestCase):
    def test_the_pascal_is_what_was_compiled(self):
        """Without Turbo Pascal this cannot compile the source; it tells that a change has not been through `make compile`."""
        recorded = json.loads((progress.INVENTORY / "pascal.json").read_text())["sources_sha256"]
        self.assertEqual(pascal.sources_sha256(), recorded, "src/pascal has changed: run `make compile` and commit inventory/pascal.json")

    def test_routines_have_the_names_of_the_pascal(self):
        rows = [r for r in progress.read_routines() if r["unit"] == "game"]
        for unit, seg in pascal.UNITS.items():
            if seg in emit.RUNTIME:
                continue
            here = {r["address"][5:]: r["name"] for r in rows if r["address"].startswith(f"{seg:04X}:")}
            with self.subTest(unit):
                self.assertEqual(list(here.values()), pascal.routine_names(unit), "run `make analyze`")
                source = (pascal.SOURCES / f"{unit.lower()}.pas").read_text()
                for offset, name in re.findall(r"\{ ([0-9A-F]{4})\b[^}]*\}\s*(?:procedure|function) ([\w.]+)", source):
                    self.assertEqual(here[offset], name, f"{unit}:{offset}")

    def test_pascal_lines_fit_the_compiler(self):
        for path in pascal.SOURCES.glob("*.pas"):
            for number, line in enumerate(path.read_text().split("\n"), 1):
                self.assertLessEqual(len(line), 126, f"{path.name}:{number}")

    def test_no_private_material_is_tracked(self):
        names = subprocess.run(["git", "ls-files", "-z"], cwd=ROOT, capture_output=True, text=True).stdout.split("\0")
        for name in filter(None, names):
            path = ROOT / name
            self.assertFalse(name.startswith(("build/", ".cache/", "private/")), name)
            # LICENSE.md: no program, no file of the game (saved ones included) and no file of Turbo Pascal
            self.assertNotRegex(name.lower(), r"\.(exe|com|dat|hlp|gl|hil|sum|tpl|tpu|obj|lib|zip|7z)$")
            if path.exists():
                data = path.read_bytes()
                self.assertNotIn(data[:2], (b"MZ", b"ZM"), name)
                self.assertNotIn(b"\0", data, f"{name} is binary")
                self.assertNotRegex(data, rb"1//0[\w-]{20}|ya29\.[\w-]{20}|GOCSPX-[\w-]{20}", name)


if __name__ == "__main__":
    unittest.main()
