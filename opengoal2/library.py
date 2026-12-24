"""The run-time library segments of the game, taken from the user's own Turbo Pascal 5.5.

src/pascal/library.pas is linked against TURBO.TPL; its Dos, Crt and System segments are written as linkable source to
build/gen/library. That is Borland's code: it stays there. Neither the original executable nor any byte of
the library is needed from this repository.
"""
from __future__ import annotations

from pathlib import Path
import shutil

from . import pascal, progress
from .exe import BUILD

OUT = BUILD / "gen" / "library"
UNITS = {"DOS": 0x235C, "CRT": 0x2382, "SYSTEM": 0x23E4}


def build() -> Path:
    text = (pascal.SOURCES / "library.pas").read_text()
    built = pascal.compile_programs({"library.pas": text}, [("LIBRARY", "L0", ""), ("LIBRARY", "L1", "/DPAD")])
    a, b = (pascal.Linked.read(*built[k]) for k in ("L0", "L1"))
    constants, variables = (a.symbols[n] - a.data for n in ("OVRCODELIST", "DOSERROR"))
    places = {a.segments[n][0]: seg for n, seg in UNITS.items()} | {a.data: 0x2581}
    routines = [r["address"] for r in progress.read_routines()]
    shutil.rmtree(OUT, ignore_errors=True)
    OUT.mkdir(parents=True)
    for unit, seg in UNITS.items():
        start, size = a.segments[unit]
        moved = b.segments[unit][0]
        labels = {int(r[5:], 16) for r in routines if r.startswith(f"{seg:04X}:")}
        lines = ["; Borland's code, from the user's TURBO.TPL. Never commit this folder.",
                 "%ifdef SHIFT_SEGMENTS", "        times 16 db 0", "%endif", f"S_{seg:04X}:"]
        pending = []

        def flush():
            if pending:
                lines.append("        db " + ", ".join(f"0x{x:02X}" for x in pending))
                pending.clear()
        at = 0
        while at < size:
            if at in labels:
                flush()
                lines.append(f"r_{seg:04X}_{at:04X}:")
                labels.discard(at)
            word, other = (int.from_bytes(p.image[s + at:s + at + 2], "little") for p, s in ((a, start), (b, moved)))
            if start + at in a.relocated:
                flush()
                lines.append(f"        dwseg {places[word * 16]:04X}")
                at += 2
            elif a.image[start + at] != b.image[moved + at]:
                if other - word != pascal.SHIFT:
                    raise SystemExit(f"{unit}:{at:04X}: unexplained difference between the two compilations")
                flush()
                base, name = (variables, "library_variables") if word >= variables else (constants, "library_constants")
                lines.append(f"        dw {name} + {word - base}")
                at += 2
            else:
                pending.append(a.image[start + at])
                at += 1
        flush()
        if labels:
            raise SystemExit(f"{unit}: routines inside a reference or beyond the segment: {sorted(labels)}")
        lines.append("        align 16, db 0")
        (OUT / f"seg_{seg:04X}.asm").write_text("\n".join(lines) + "\n")
    return OUT
