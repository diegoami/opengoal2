"""Compile src/pascal with the user's Turbo Pascal 5.5 and compare the result with the original.

The program that TPC links from committed source alone is the game: nothing is patched or put in place afterwards, and nothing
here needs the original executable, which is known by recorded hashes: of the whole, and of every code unit and the data.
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

from . import curated, emit
from .exe import BUILD, ROOT, header, sha256

SOURCES = ROOT / "src" / "pascal"
COMPILER = ROOT / ".cache" / "tp55"
HASHES = {"TPC.EXE": "3155758683fc993653ad7076a0fa2b7d269d8838f4725f424b791f43dc56a909",
          "TURBO.TPL": "98d24b53817139cb83b7f4ed2723de103772af93a43c9e1e9d8d6d01298b6949"}
SWITCHES = "/$A-,I-,S- /GD /B"
SHIFT = 202                         # the size of `pad` in library.pas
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


UNITS = {"GOAL": 0x0000, "NEWS": 0x000E, "MATCHDAY": 0x0791, "HELPVIEW": 0x16D6, "MANAGE": 0x1771, "EMPTY": 0x2138, "MEMORY": 0x2139,
         "UTILITY": 0x214B, "DOS": 0x235C, "CRT": 0x2382, "SYSTEM": 0x23E4}
DATA = 0x2581


@dataclass
class Piece:
    """A code unit, or the initialised data, of the compiled program."""
    name: str
    start: int                      # linear, in the original
    code: bytes
    matches: bool


def routine_names(unit: str) -> list[str]:
    """The routines of a unit in the order of their code: that of the source, a nested routine before the one around it, and the
    statements of the unit itself last."""
    body = re.split(r"^implementation$", (SOURCES / f"{unit.lower()}.pas").read_text(), flags=re.M)[-1]
    body = re.sub(r"'[^'\n]*'", "''", re.sub(r"\{[^}]*\}", "", body))
    names, around = [], []
    for m in re.finditer(r"^( *)(?:procedure|function) ([\w.]+)\s*(?:\([^)]*\))?\s*(?::\s*\w+)?\s*;(?:\s*(forward);)?", body, re.M):
        if not m[3]:
            while around and len(around[-1][0]) >= len(m[1]):
                names.append(around.pop()[1])
            around.append((m[1], m[2]))
    names += [name for _, name in reversed(around)]
    if re.search(r"^begin\n(?:(?!^end;).*\n)*end\.", body, re.M):
        names.append("main_program" if unit == "GOAL" else f"{unit.lower()}_start")
    return names


def sources_sha256() -> dict[str, str]:
    """What `make compile` records of the sources it has found to give the original, so that a change made without it shows."""
    return {p.name: sha256(p.read_bytes()) for p in sorted(SOURCES.glob("*.pas")) if p.name != "library.pas"}


def compile_game() -> tuple[bytes, Linked]:
    """The EXE exactly as TPC writes it, and what its MAP file says of it."""
    sources = {p.name: p.read_text() for p in SOURCES.glob("*.pas") if p.name != "library.pas"}
    built = compile_programs(sources, [("GOAL", "GOAL0", "")])["GOAL0"]
    return built[0], Linked.read(*built)


def pieces(game: Linked) -> list[Piece]:
    """Each unit of the compiled program against the original's, by recorded hash; the library units of the committed inventory
    have none, but the hash of the whole image covers them."""
    known = curated.recorded(curated.UNIT_RECORD)
    out = []
    for symbol, seg in UNITS.items():
        start, size = game.segments[symbol]
        code = game.image[start:start + (size + 15 & ~15)]
        record = known.get(f"seg_{seg:04X}.asm")
        if record:
            out.append(Piece(f"{seg:04X} {symbol}", seg * 16, code, sha256(code) == record["sha256"]))
    data = game.image[game.data:]
    out.append(Piece(f"{DATA:04X} data", DATA * 16, data, sha256(data) == known[f"seg_{DATA:04X}.asm"]["sha256"]))
    return out


def relocations_sha256(places) -> str:
    return sha256(b"".join(at.to_bytes(4, "little") for at in sorted(places)))


def author_bytes(game: Linked) -> dict[str, int]:
    """How the image divides between the author's source and the user's compiler."""
    code = sum(game.segments[u][1] + 15 & ~15 for u, seg in UNITS.items() if seg not in emit.RUNTIME)
    constants = game.symbols["OVRCODELIST"] - game.data - 2     # after the two bytes that start every data segment
    return {"code_bytes": code, "data_bytes": constants}
