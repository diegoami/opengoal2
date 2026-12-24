"""Assemble one committed source on its own, without the original or any generated file.

Labels outside the file resolve from their names (r_SSSS_OOOO is SEGMENT:OFFSET), so the result can be
compared with the sha256 recorded in inventory/curated.json: a public test of byte identity.
"""
from __future__ import annotations

import json
from pathlib import Path
import re
import tempfile

from . import emit
from .exe import ROOT, sha256

RECORD = ROOT / "inventory" / "curated.json"


def assemble(source: emit.Curated) -> bytes:
    names = dict(re.findall(r"%define (\w+)\s+(r_\w+)", (emit.SOURCE / "include" / "names.inc").read_text()))
    text = re.sub(r";.*", "", source.path.read_text())
    used = {names.get(w, w) for w in re.findall(r"\w+", text)}
    defined = {names.get(w, w) for w in re.findall(r"^(\w+):", text, re.M)}
    segments = {f"{int(s, 16):04X}" for s in re.findall(r"(?:callf|OFS\(|PARA\()\s*([0-9A-F]{4})\b", text)}
    segments |= {s for s in re.findall(r"movseg \w+, ([0-9A-F]{4})", text)}
    lines = ['%include "goal.inc"', "image_start:"]
    lines += [f"S_{s} equ image_start + 0x{s}0" for s in sorted(segments)]
    for label in sorted(used - defined):
        if m := re.fullmatch(r"[rLk]_([0-9A-F]{4})_([0-9A-F]{4})", label):
            lines.append(f"{label} equ image_start + 0x{m[1]}0 + 0x{m[2]}")
    lines += [f"times {source.start} db 0", f'%include "{source.path.resolve()}"']
    with tempfile.TemporaryDirectory() as folder:
        main = Path(folder, "one.asm")
        main.write_text("\n".join(lines) + "\n")
        return emit.nasm(main, Path(folder, "one.bin")).read_bytes()[source.start:]


def recorded() -> dict:
    return json.loads(RECORD.read_text())


def record(image: bytes) -> dict:
    """Written from the original image by `analyze`; hashes only."""
    out = {c.path.name: {"start": c.start, "size": c.end - c.start, "sha256": sha256(image[c.start:c.end])}
           for c in emit.curated_sources()}
    RECORD.write_text(json.dumps(out, indent=2) + "\n")
    return out
