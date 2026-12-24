"""Compile src/pascal with the user's Turbo Pascal 5.5 and take each recovered routine's code from the result.

Every program is compiled twice, the second time with all data moved. A word that moves with it is a data
reference; a relocated word belongs to a far call. Both become symbols, so the compiled code can be
linked into the assembly build at the original addresses. Nothing here reads the original executable.
"""
from __future__ import annotations

from dataclasses import dataclass
import hashlib
import json
import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile

import capstone

from . import curated, emit, progress
from .exe import BUILD, ROOT, header, sha256

SOURCES = ROOT / "src" / "pascal"
COMPILER = ROOT / ".cache" / "tp55"
HASHES = {"TPC.EXE": "3155758683fc993653ad7076a0fa2b7d269d8838f4725f424b791f43dc56a909",
          "TURBO.TPL": "98d24b53817139cb83b7f4ed2723de103772af93a43c9e1e9d8d6d01298b6949"}
LIBRARY = ROOT / "inventory" / "runtime.json"
SWITCHES = "/$A-,I-,S- /GD /B"
SHIFT = 202                         # the size of `pad` in globals.pas
OUT = BUILD / "gen" / "pascal"
CONFIG = """[sdl]
output=surface
[cpu]
core=auto
cycles=max
[mixer]
nosound=true
[autoexec]
mount c "{folder}"
c:
{commands}
exit
"""


def available() -> bool:
    return all((COMPILER / n).exists() for n in HASHES)


def compile_programs(sources: dict[str, str], jobs: list[tuple[str, str, str]]) -> dict[str, tuple[bytes, str]]:
    """jobs: (program, output name, extra switches). Returns {output name: (EXE, MAP)}; one DOSBox session."""
    for name, want in HASHES.items():
        path = COMPILER / name
        if not path.exists() or sha256(path.read_bytes()) != want:
            raise SystemExit(f"{path} is missing or is not the pinned Turbo Pascal 5.5 (docs/toolchain.md)")
    with tempfile.TemporaryDirectory() as folder:
        for name in HASHES:
            shutil.copy(COMPILER / name, folder)
        for name, text in sources.items():
            Path(folder, name.upper()).write_text(text)
        commands = []
        for program, output, extra in jobs:
            commands += [f"TPC {SWITCHES} {extra} {program}.PAS > {output}.LOG", f"copy {program}.EXE {output}.X",
                         f"copy {program}.MAP {output}.M", f"del {program}.EXE"]
        conf = Path(folder, "dosbox.conf")
        conf.write_text(CONFIG.format(folder=folder, commands="\n".join(commands)))
        env = dict(os.environ, SDL_VIDEODRIVER="dummy", SDL_AUDIODRIVER="dummy")
        subprocess.run(["dosbox", "-conf", str(conf), "-noconsole"], env=env, timeout=90,
                       stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        out = {}
        for _, name, _ in jobs:
            log = Path(folder, f"{name}.LOG")
            exe, table = Path(folder, f"{name}.X"), Path(folder, f"{name}.M")
            if not exe.exists() or not table.exists():
                raise SystemExit(f"{name} did not compile:\n{log.read_text(errors='replace') if log.exists() else '(no log)'}")
            out[name] = exe.read_bytes(), table.read_text()
        return out


@dataclass
class Linked:
    """A compiled program: its image, relocated words, and the symbols of its MAP file."""
    image: bytes
    relocated: set[int]
    symbols: dict[str, int]         # linear
    segments: dict[str, tuple[int, int]]
    data: int                       # linear start of the data segment

    @classmethod
    def read(cls, exe: bytes, table: str):
        h = header(exe)
        rel = {int.from_bytes(exe[i + 2:i + 4], "little") * 16 + int.from_bytes(exe[i:i + 2], "little")
               for i in range(h["relocation_table"], h["relocation_table"] + 4 * h["relocations"], 4)}
        segments = {m[3]: (int(m[1], 16), int(m[2], 16))
                    for m in re.finditer(r"^ (\w{5})H \w{5}H (\w{5})H (\S+) ", table, re.M)}
        data = segments["DATA"][0]
        symbols = {m[3]: int(m[1], 16) * 16 + int(m[2], 16)
                   for m in re.finditer(r"^ (\w{4}):(\w{4})\s+(\S+)$", table, re.M) if m[3] != "@"}
        return cls(exe[h["header_paragraphs"] * 16:], rel, symbols, segments, data)

    def start_up(self, n: int) -> int:
        at = 5 * n
        if self.image[at] != 0x9A:
            raise ValueError(f"the program has no start-up call {n}")
        return int.from_bytes(self.image[at + 3:at + 5], "little") * 16 + int.from_bytes(self.image[at + 1:at + 3], "little")


def decoder():
    md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_16)
    md.detail = True
    return md


def fingerprint(image: bytes, at: int, limit: int = 40) -> str:
    """A run-time routine's shape up to its first return: 16-bit numbers, which may be addresses, are left out,
    jumps count by distance."""
    shape = []
    for ins in decoder().disasm(image[at:at + 300], 0):
        text = ins.op_str
        if ins.mnemonic[0] == "j" or ins.mnemonic.startswith("loop"):
            text = str(ins.operands[0].imm - ins.address)
        elif ins.mnemonic in ("call", "lcall") or ins.imm_size == 2 or ins.disp_size == 2:
            text = re.sub(r"0x[0-9a-f]+|\b[0-9]+", "N", text)
        shape.append(f"{ins.mnemonic} {text} {ins.size}")
        if ins.mnemonic.startswith("ret") or len(shape) == limit:
            break
    return hashlib.sha256("\n".join(shape).encode()).hexdigest()[:24]


def record_library(a) -> None:
    """Shapes of the original's run-time routines, as hashes: enough to recognise them, not to rebuild them."""
    rows: dict[str, list[str]] = {}
    for start, (seg, _) in sorted(a.routines.items()):
        if seg in emit.RUNTIME:
            rows.setdefault(fingerprint(a.program.image, start), []).append(f"{seg:04X}:{start - seg * 16:04X}")
    LIBRARY.write_text(json.dumps({k: v[0] for k, v in rows.items() if len(v) == 1}, indent=1) + "\n")


def manifest() -> list[tuple[str, str, str]]:
    """(place, kind, symbol) of src/pascal/recovered.tsv."""
    return [tuple(l.split("\t")) for l in (SOURCES / "recovered.tsv").read_text().splitlines() if l and l[0] != "#"]


def known_names():
    text = (emit.SOURCE / "include" / "names.inc").read_text()
    routines = {m[1].upper(): m[2] for m in re.finditer(r"%define (\w+)\s+(r_\w+)", text)}
    data = {m[1].upper(): m[1] for m in re.finditer(r"^(\w+)\s+equ 0x[0-9A-F]{4}\s", text, re.M)}
    return routines, data


def stub_addresses() -> dict[str, str]:
    """Routines that the sources only declare: src/pascal/stubs.tsv gives their addresses."""
    rows = [l.split("\t") for l in (SOURCES / "stubs.tsv").read_text().splitlines() if l and l[0] != "#"]
    return {name.upper(): f"r_{address.replace(':', '_')}" for address, name in rows}


class Names:
    """Symbols for the addresses in one compiled program."""

    def __init__(self, a: Linked):
        self.a = a
        self.routines, self.data_names = known_names()
        self.library = json.loads(LIBRARY.read_text())
        self.stubs = stub_addresses()
        self.sizes = curated.recorded(curated.UNIT_RECORD)
        self.starts = {v: k for k, v in a.symbols.items()}
        self.bases = sorted((v - a.data, k) for k, v in a.symbols.items() if v >= a.data)
        self.unit_starts = {v[0]: k for k, v in a.segments.items()}

    def call(self, target: int) -> str:
        for where, kind, symbol in manifest():       # a complete unit has every routine at its original offset
            if kind == "unit" and symbol in self.a.segments:
                start, size = self.a.segments[symbol]
                whole = (size + 15) // 16 * 16 == self.sizes[f"seg_{where[:4]}.asm"]["size"]    # not reduced by the linker
                if whole and start <= target < start + size:
                    return f"r_{where[:4]}_{target - start:04X}"
        name = self.starts.get(target)
        if name in self.stubs:
            return self.stubs[name]
        if name in self.routines:
            return self.routines[name]
        # Unit start-up parts have no symbol of their own: the order of the first calls names them.
        for n, known in enumerate(["system_init", "crt_init", "unit_214b_init", "allocate_arrays", "unit_2138_init", "unit_0791_init"]):
            if self.a.image[5 * n] == 0x9A and self.a.start_up(n) == target:
                return self.routines[known.upper()]
        found = self.library.get(fingerprint(self.a.image, target))
        if found:
            return f"r_{found.replace(':', '_')}"
        raise SystemExit(f"cannot name the call target at {target:#x} ({name})")

    def data(self, value: int) -> str:
        """A data offset as an address in the original: a named global, or a place in the library's two blocks."""
        constants, variables = (self.a.symbols[n] - self.a.data for n in ("OVRCODELIST", "DOSERROR"))
        if value >= variables:
            return f"library_variables + {value - variables}"
        base, name = max((b for b in self.bases if b[0] <= value), default=(0, "GAP_"))
        if name.startswith("GAP_"):                     # before an array from 1: its first element less an element's size
            base, name = min(b for b in self.bases if b[0] > value)
        if name in self.data_names:
            return f"{self.data_names[name]} + ({value - base})"
        if name.startswith("PACKED_"):                  # a screen of a unit not recovered yet, named by its offset
            return f"0x{name[7:]} + {value - base}"
        if value >= constants and base <= self.a.symbols["TEST8087"] - self.a.data:
            return f"library_constants + {value - constants}"
        raise SystemExit(f"no address in names.inc for the data symbol {name}")


def listing(a: Linked, b: Linked, at: int, at_b: int, size: int, seg: int, labels: dict[int, str]) -> str:
    """NASM text of a stretch of compiled code whose near calls stay inside it."""
    names, lines, pending = Names(a), [], []

    def flush():
        if pending:
            lines.append("        db " + ", ".join(f"0x{x:02X}" for x in pending))
            pending.clear()
    own = next(start for start, n in a.segments.values() if start <= at < start + max(n, 1) and start != a.data)
    i = 0
    while i < size:
        if i in labels:
            flush()
            lines.append(labels[i] + ":")
        here = at + i
        if a.image[here] == 0x9A and here + 3 in a.relocated:
            flush()
            target = names.call(int.from_bytes(a.image[here + 3:here + 5], "little") * 16
                                + int.from_bytes(a.image[here + 1:here + 3], "little"))
            lines.append(f"        callf {target[2:6]}, {target}")
            i += 5
        elif here in a.relocated:
            flush()
            value = int.from_bytes(a.image[here:here + 2], "little") * 16
            if value not in (own, a.data):
                raise SystemExit(f"unexpected segment value at {here:#x}")
            lines.append(f"        dwseg {seg if value == own else 0x2581:04X}")
            i += 2
        elif a.image[here] != b.image[at_b + i]:
            word, other = (int.from_bytes(p.image[x:x + 2], "little") for p, x in ((a, here), (b, at_b + i)))
            if other - word != SHIFT:
                raise SystemExit(f"unexplained difference between the two compilations at {here:#x}")
            flush()
            lines.append(f"        dw {names.data(word)}")
            i += 2
        else:
            pending.append(a.image[here])
            i += 1
    flush()
    return "\n".join(lines) + "\n"


@dataclass
class Compiled:
    """What one manifest row stands for: a routine, a whole unit or a block of typed constants."""
    name: str
    path: Path
    start: int
    end: int
    kind: str


def public_symbols(text: str) -> list[str]:
    """The routines, typed constants and variables of a unit's interface."""
    part = re.sub(r"\{[^}]*\}", "", text.split("implementation")[0])
    found = re.findall(r"^(?:procedure|function) (\w+)", part, re.M)
    for block in re.findall(r"^(?:const|var)\n(.*?)(?=^\w|\Z)", part, re.M | re.S):
        for left in re.findall(r"^  ([\w, ]+):", block, re.M):
            found += re.split(r",\s*", left)
    return found


def build() -> list[Compiled]:
    """Compile, and write one linkable file per manifest row to build/gen/pascal."""
    sources = {p.name: p.read_text() for p in SOURCES.glob("*.pas") if p.name != "library.pas"}
    rows = manifest()
    units = re.search(r"uses ([^;]+);", sources["goal.pas"])[1]
    # The linker drops what nothing refers to; the game referred to everything in its units.
    kept = [s for _, kind, s in rows if kind == "routine"]
    for _, kind, s in rows:
        if kind == "unit" and s != "GOAL":
            kept += public_symbols(sources[s.lower() + ".pas"])
    sources["keep.pas"] = (f"program keep;\nuses {units};\n"
                           "{$IFDEF PADKEEP} const pad: string[201] = ''; {$ENDIF}\n"      # laid out before every unit
                           "var p: pointer;\nbegin\n{$IFDEF PADKEEP} p := @pad; {$ENDIF}\n"
                           + "".join(f"  p := @{s};\n" for s in kept) + "end.\n")
    built = compile_programs(sources, [("KEEP", "K0", ""), ("GOAL", "G0", ""), ("KEEP", "K1", "/DPADKEEP"), ("GOAL", "G1", "/DPAD")])
    linked = {k: Linked.read(*v) for k, v in built.items()}
    known = [(int(r["address"][:4], 16), int(r["address"][5:], 16)) for r in progress.read_routines()]
    pieces = curated.recorded(curated.UNIT_RECORD)
    shutil.rmtree(OUT, ignore_errors=True)
    (OUT / "units").mkdir(parents=True)
    (OUT / "asm").mkdir()
    out = []
    for where, kind, symbol in rows:
        a, b = (linked["G0"], linked["G1"]) if symbol == "GOAL" else (linked["K0"], linked["K1"])
        seg, off = int(where[:4], 16), int(where[5:9], 16)
        start = seg * 16 + off
        if kind == "unit":
            (at, size), at_b = a.segments[symbol], b.segments[symbol][0]
            text = listing(a, b, at, at_b, size, seg, {o: f"r_{s:04X}_{o:04X}" for s, o in known if s == seg})
            path = OUT / "units" / f"seg_{seg:04X}.asm"
            shift = "%ifdef SHIFT_SEGMENTS\n        times 16 db 0\n%endif\n" if seg else ""
            path.write_text(f"{shift}S_{seg:04X}:\n{text}        align 16, db 0\n")
            out.append(Compiled(where, path, start, start + pieces[path.name]["size"], kind))
        elif kind == "data":
            size = int(where[10:14], 16) - off
            at = a.symbols[symbol]
            path = OUT / f"data_{off:04X}.bin"
            path.write_bytes(a.image[at:at + size])
            out.append(Compiled(where, path, start, start + size, kind))
        else:
            at, at_b = a.symbols[symbol], b.symbols[symbol]
            size = 0
            for ins in decoder().disasm(a.image[at:at + 0x4000], at):
                size += ins.size
                if ins.mnemonic in ("ret", "retf"):
                    break
            source = next((c for c in emit.curated_sources() if c.start == start), None)
            if source is None:
                raise SystemExit(f"{where} has no file of its own in src/asm to stand in for")
            path = OUT / "asm" / source.path.name
            text = listing(a, b, at, at_b, size, seg, {0: f"r_{seg:04X}_{off:04X}"})
            path.write_text(f";@range {seg:04X}:{off:04X}-{off + size:04X}\n{text}")
            out.append(Compiled(where, path, start, start + size, kind))
    return out


def original_data() -> bytes:
    """The data segment, from the committed listing."""
    record = curated.recorded(curated.UNIT_RECORD)["seg_2581.asm"]
    return curated.assemble(emit.Curated(curated.UNITS / "seg_2581.asm", record["start"], record["start"] + record["size"]))


def compiled_bytes(piece: Compiled) -> bytes:
    if piece.kind == "data":
        return piece.path.read_bytes()
    return curated.assemble(emit.Curated(piece.path, piece.start, piece.end))


def check(pieces: list[Compiled]) -> list[tuple[str, bool]]:
    """Compare each piece with the original's bytes: by recorded hash, or with the committed data listing."""
    routines = {r["address"]: r["sha256"] for r in progress.read_routines()}
    units = curated.recorded(curated.UNIT_RECORD)
    rows = []
    for piece in pieces:
        code = compiled_bytes(piece)
        if piece.kind == "data":
            at = piece.start - 0x25810
            ok = code == original_data()[at:at + len(code)]
        else:
            ok = sha256(code) == (units[piece.path.name]["sha256"] if piece.kind == "unit" else routines[piece.name])
        rows.append((piece.name, ok))
    return rows


def covered(pieces: list[Compiled]) -> list[str]:
    """The addresses of the routines that the pieces contain."""
    return [r["address"] for r in progress.read_routines()
            if any(p.start <= int(r["address"][:4], 16) * 16 + int(r["address"][5:], 16) < p.end for p in pieces)]


def overlay(pieces: list[Compiled]) -> Path:
    """An include folder that puts the compiled pieces in place of the committed assembly and data."""
    data = bytearray(original_data())
    for p in pieces:
        if p.kind == "data":
            data[p.start - 0x25810:p.end - 0x25810] = p.path.read_bytes()
    lines = ["%ifdef SHIFT_SEGMENTS", "        times 16 db 0", "%endif", "S_2581:"]
    lines += ["        db " + ", ".join(f"0x{x:02X}" for x in data[i:i + 16]) for i in range(0, len(data), 16)]
    (OUT / "units" / "seg_2581.asm").write_text("\n".join(lines) + "\n")
    return OUT
