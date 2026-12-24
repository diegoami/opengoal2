"""MZ headers, the LZEXE 0.91 relocation table and the plain-executable layout.

The image itself is decoded by the repository's original `unpack.py`; `emu.py` is the independent check
of both the image and the relocations (it runs the packed file's own stub).
"""
from __future__ import annotations

import hashlib
import json
from dataclasses import dataclass
from pathlib import Path
import struct

import unpack

ROOT = Path(__file__).resolve().parents[1]
TARGET = json.loads((ROOT / "target.json").read_text())
ORIGINAL = ROOT / ".cache" / "original" / "GOAL.EXE"
BUILD = ROOT / "build"
FIELDS = ("magic", "last_page", "pages", "relocations", "header_paragraphs", "min_alloc", "max_alloc",
          "ss", "sp", "checksum", "ip", "cs", "relocation_table", "overlay")
PACKED_RELOCATIONS = 0x158  # LZEXE 0.91 only: the offset of the packed table inside the stub


class FormatError(ValueError):
    pass


def sha256(data: bytes) -> str:
    return hashlib.sha256(data).hexdigest()


def header(data: bytes) -> dict[str, int]:
    if len(data) < 28 or data[:2] != b"MZ":
        raise FormatError("not an MZ executable")
    return dict(zip(FIELDS, struct.unpack_from("<14H", data)))


def packed_relocations(table: bytes, image_size: int) -> list[int]:
    """Linear image offsets of the relocated words. Rejects truncation, disorder and out-of-image entries."""
    at, pos, found = 0, 0, []
    while True:
        if pos >= len(table):
            raise FormatError("relocation table ends early")
        step = table[pos]
        pos += 1
        if step == 0:
            if pos + 2 > len(table):
                raise FormatError("relocation table ends early")
            step = int.from_bytes(table[pos:pos + 2], "little")
            pos += 2
            if step == 0:
                at += 0xFFF0
                continue
            if step == 1:
                return found
        at += step
        if at + 2 > image_size:
            raise FormatError(f"relocation {at:#x} lies outside the image")
        found.append(at)


def relocate(image: bytes, relocations: list[int], load_segment: int) -> bytes:
    out = bytearray(image)
    for at in relocations:
        if not 0 <= at <= len(out) - 2:
            raise FormatError(f"relocation {at:#x} lies outside the image")
        word = int.from_bytes(out[at:at + 2], "little")
        out[at:at + 2] = ((word + load_segment) & 0xFFFF).to_bytes(2, "little")
    return bytes(out)


@dataclass(frozen=True)
class Program:
    image: bytes
    relocations: list[int]
    cs: int
    ip: int
    ss: int
    sp: int
    min_alloc: int
    max_alloc: int

    def segment_words(self) -> dict[int, int]:
        return {at: int.from_bytes(self.image[at:at + 2], "little") for at in self.relocations}


def unpack_program(data: bytes) -> Program:
    image, entry, stack = unpack.decode(data)
    head = header(data)
    stub = 16 * (head["header_paragraphs"] + head["cs"])
    growth = int.from_bytes(data[stub + 10:stub + 12], "little")
    cs, ip = (int(x, 16) for x in entry.split(":"))
    ss, sp = (int(x, 16) for x in stack.split(":"))
    # Not recovered from the pre-LZEXE file (it is gone): the packed values less the packer's growth.
    low = max(0, head["min_alloc"] - growth)
    high = head["max_alloc"] if head["max_alloc"] == 0xFFFF else max(low, head["max_alloc"] - growth)
    return Program(image, packed_relocations(data[stub + PACKED_RELOCATIONS:], len(image)),
                   cs, ip, ss, sp, low, high)


def plain_exe(program: Program) -> bytes:
    """The reference uncompressed executable: normalised relocations (offset < 16), 512-byte header units."""
    size = (0x1C + 4 * len(program.relocations) + 511) & ~511
    total = size + len(program.image)
    head = struct.pack("<14H", 0x5A4D, total % 512, (total + 511) // 512, len(program.relocations), size // 16,
                       program.min_alloc, program.max_alloc, program.ss, program.sp, 0, program.ip, program.cs, 0x1C, 0)
    head += b"".join(struct.pack("<HH", at & 15, at >> 4) for at in program.relocations)
    return head.ljust(size, b"\0") + program.image


def load_original(path: Path | None = None) -> tuple[bytes, Program]:
    path = path or ORIGINAL
    if not path.exists():
        raise SystemExit(f"{path} is missing: run tools/fetch_original.sh, or copy your own GOAL.EXE there")
    data = path.read_bytes()
    if sha256(data) != TARGET["sha256"]:
        raise SystemExit(f"{path} is not the pinned build (target.json)")
    return data, unpack_program(data)
