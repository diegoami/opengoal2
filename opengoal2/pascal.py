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
SWITCHES = "/$S- /GD /B"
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


def fingerprint(image: bytes, at: int, limit: int = 24) -> str:
    """A run-time routine's shape: instructions without the numbers, up to its first return."""
    shape = []
    for ins in decoder().disasm(image[at:at + 200], 0):
        shape.append(f"{ins.mnemonic} {re.sub(r'0x[0-9a-f]+|[0-9]+', 'N', ins.op_str)} {ins.size}")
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


def manifest() -> list[tuple[int, int, str]]:
    rows = [l.split("\t") for l in (SOURCES / "routines.tsv").read_text().splitlines() if l and l[0] != "#"]
    return [(int(a[:4], 16), int(a[5:], 16), s) for a, s in rows]


def known_names():
    text = (emit.SOURCE / "include" / "names.inc").read_text()
    routines = {m[1].upper(): m[2] for m in re.finditer(r"%define (\w+)\s+(r_\w+)", text)}
    data = {m[1].upper(): m[1] for m in re.finditer(r"^(\w+)\s+equ 0x[0-9A-F]{4}\s", text, re.M)}
    return routines, data


def translate(a: Linked, b: Linked, at: int, at_b: int, size: int | None) -> tuple[str, int]:
    """NASM text of one compiled routine, with its references as symbols, and its size."""
    routines, data = known_names()
    library = json.loads(LIBRARY.read_text())
    starts = {v: k for k, v in a.symbols.items()}
    # Unit start-up parts have no symbol of their own: the manifest and the original's order name them.
    order = ["system_init", "crt_init", "unit_214b_init", "allocate_arrays", "unit_2138_init", "unit_0791_init"]
    lines, pending = [], []

    def flush():
        if pending:
            lines.append("        db " + ", ".join(f"0x{x:02X}" for x in pending))
            pending.clear()

    def label(target: int) -> str:
        name = starts.get(target)
        if name in routines:
            return routines[name]
        for n, known in enumerate(order):
            if a.image[5 * n] == 0x9A and a.start_up(n) == target:
                return routines[known.upper()]
        found = library.get(fingerprint(a.image, target))
        if found:
            return f"r_{found.replace(':', '_')}"
        raise SystemExit(f"cannot name the call target at {target:#x} ({name})")

    pos = at
    for ins in decoder().disasm(a.image[at:at + (size or 0x4000)], at):
        code = bytes(ins.bytes)
        other = b.image[at_b + pos - at:at_b + pos - at + len(code)]
        if code[0] == 0x9A and pos + 3 in a.relocated:
            flush()
            target = label(int.from_bytes(code[3:5], "little") * 16 + int.from_bytes(code[1:3], "little"))
            lines.append(f"        callf {target[2:6]}, {target}")
        elif code[0] == 0xE8:
            flush()
            lines.append(f"        call near {label((ins.operands[0].imm & 0xFFFFF))}")
        elif code != other:
            field = next((i for i in (ins.disp_offset, ins.imm_offset) if i and code[i:i + 2] != other[i:i + 2]), None)
            if field is None or code[:field] + code[field + 2:] != other[:field] + other[field + 2:]:
                raise SystemExit(f"unexplained difference at {pos:#x}: {ins.mnemonic} {ins.op_str}")
            value, moved = (int.from_bytes(x[field:field + 2], "little") for x in (code, other))
            if moved - value != SHIFT:
                raise SystemExit(f"a word at {pos:#x} moved by {moved - value}, not {SHIFT}")
            base = max((v for k, v in a.symbols.items() if v >= a.data and v - a.data <= value), default=None)
            name = starts.get(base)
            if name not in data:
                raise SystemExit(f"no address in names.inc for the data symbol {name}")
            pending.extend(code[:field])
            flush()
            lines.append(f"        dw {data[name]} + {value - (base - a.data)}")
            pending.extend(code[field + 2:])
        else:
            pending.extend(code)
        pos += len(code)
        if size is None and ins.mnemonic in ("ret", "retf"):
            break
    flush()
    return "\n".join(lines), pos - at


def build() -> list[emit.Curated]:
    """Compile, and write one linkable file per recovered routine to build/gen/pascal."""
    sources = {p.name: p.read_text() for p in SOURCES.glob("*.pas") if p.name != "library.pas"}
    rows = manifest()
    units = re.search(r"uses ([^;]+);", sources["goal.pas"])[1]
    keep = "".join(f"  p := @{s};\n" for _, _, s in rows if s[0] != "@")      # the linker drops unreferenced routines
    sources["keep.pas"] = f"program keep;\nuses {units};\nvar p: pointer;\nbegin\n{keep}end.\n"
    built = compile_programs(sources, [("KEEP", "K0", ""), ("GOAL", "G0", ""), ("KEEP", "K1", "/DPAD"), ("GOAL", "G1", "/DPAD")])
    linked = {k: Linked.read(*v) for k, v in built.items()}
    shutil.rmtree(OUT, ignore_errors=True)
    OUT.mkdir(parents=True)
    out = []
    for seg, off, symbol in rows:
        a, b = (linked["G0"], linked["G1"]) if symbol[0] == "@" else (linked["K0"], linked["K1"])
        size = None
        if symbol == "@main":
            at, at_b, size = 0, 0, a.segments["GOAL"][1]
        elif symbol[0] == "@":
            at, at_b = a.start_up(int(symbol[1:])), b.start_up(int(symbol[1:]))
        else:
            at, at_b = a.symbols[symbol], b.symbols[symbol]
        text, size = translate(a, b, at, at_b, size)
        path = OUT / f"{seg:04X}_{off:04X}.asm"
        path.write_text(f";@range {seg:04X}:{off:04X}-{off + size:04X}\nr_{seg:04X}_{off:04X}:\n{text}\n")
        out.append(emit.Curated(path, seg * 16 + off, seg * 16 + off + size))
    return out


def check(files: list[emit.Curated]) -> list[tuple[str, bool]]:
    """Compare each compiled routine with the recorded hash of the original's bytes."""
    record = {r["address"]: r for r in progress.read_routines()}
    rows = []
    for f in files:
        address = f.path.stem.replace("_", ":")
        code, want = curated.assemble(f), record[address]
        rows.append((address, len(code) == int(want["size"]) and sha256(code) == want["sha256"]))
    return rows


def overlay(files: list[emit.Curated]) -> Path:
    """An include folder whose asm/ files hold the compiled routines in place of the hand-written assembly."""
    left = {f.start: f for f in files}
    for source in emit.curated_sources():
        parts, at = [], source.start
        while at in left:
            f = left.pop(at)
            parts.append(f.path.read_text().split("\n", 1)[1])
            at = f.end
        if parts and at != source.end:
            raise SystemExit(f"{source.path.name} is only partly covered by Pascal routines")
        if parts:
            target = OUT / "asm" / source.path.name
            target.parent.mkdir(exist_ok=True)
            target.write_text("".join(parts))
    if left:
        raise SystemExit(f"no file in src/asm for the Pascal routines {[f.path.stem for f in left.values()]}")
    return OUT
