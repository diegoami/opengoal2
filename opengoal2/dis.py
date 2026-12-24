"""Recursive-descent disassembly of the segmented image.

Every decoded byte records how it was reached:
  entry      reached from the entry point through direct calls and jumps
  prologue   reached only from a `push bp / mov bp,sp` found in the remaining bytes (a heuristic)
Everything else in a code segment is a constant that decoded code points at (`string` or `set`) or
`unknown`. Nothing is guessed to be code or data beyond that.
"""
from __future__ import annotations

from collections import defaultdict
from dataclasses import dataclass, field

import capstone
from capstone import x86

from .exe import Program

STOPS = {"ret", "retf", "iret", "jmp", "ljmp", "hlt"}


@dataclass
class Ins:
    at: int           # linear image offset
    seg: int
    cs: object        # the capstone instruction
    how: str
    target: int | None = None   # linear target of a direct transfer
    target_seg: int | None = None

    @property
    def end(self):
        return self.at + self.cs.size


@dataclass
class Analysis:
    program: Program
    code_segments: list[int]
    data_segment: int
    instructions: dict[int, Ins] = field(default_factory=dict)
    routines: dict[int, tuple[int, str]] = field(default_factory=dict)    # linear -> (segment, how)
    labels: set[int] = field(default_factory=set)
    constants: dict[int, tuple[int, str]] = field(default_factory=dict)   # linear -> (size, string or set)
    indirect: list[int] = field(default_factory=list)
    conflicts: list[tuple[int, int]] = field(default_factory=list)
    calls: dict[int, set[int]] = field(default_factory=lambda: defaultdict(set))

    def segment_end(self, seg):
        after = [s for s in self.code_segments + [self.data_segment] if s > seg]
        return min(after) * 16

    def segment_of(self, at):
        return max(s for s in self.code_segments + [self.data_segment] if s * 16 <= at)

    def routine_ranges(self):
        """(start, end, segment, how); a routine ends after its last decoded instruction before the next start."""
        starts = sorted(self.routines)
        out = []
        ordered = sorted(self.instructions)
        import bisect
        for i, start in enumerate(starts):
            seg, how = self.routines[start]
            limit = min(self.segment_end(seg), starts[i + 1] if i + 1 < len(starts) else 1 << 30)
            k = bisect.bisect_left(ordered, limit) - 1
            out.append((start, self.instructions[ordered[k]].end, seg, how))
        return out


def find_segments(program: Program):
    """Segments named by relocated words. The data segment is the one the start-up routine loads into DS."""
    segments = sorted(set(program.segment_words().values()) | {program.cs})
    first = program.image[program.cs * 16 + program.ip:][:5]
    if first[0] != 0x9A:
        raise ValueError("the entry point does not begin with a far call")
    start = int.from_bytes(first[3:5], "little") * 16 + int.from_bytes(first[1:3], "little")
    code = program.image[start:start + 5]
    if code[0] != 0xBA or code[3:5] != b"\x8e\xda" or start + 1 not in set(program.relocations):
        raise ValueError("the start-up routine does not begin with mov dx,DATA / mov ds,dx")
    data = int.from_bytes(code[1:3], "little")
    return [s for s in segments if s != data], data


def analyze(program: Program) -> Analysis:
    md = capstone.Cs(capstone.CS_ARCH_X86, capstone.CS_MODE_16)
    md.detail = True
    code_segments, data_segment = find_segments(program)
    out = Analysis(program, code_segments, data_segment)
    image, owner = program.image, {}
    relocated = set(program.relocations)

    def descend(start, seg, how):
        out.routines.setdefault(start, (seg, how))
        work = [(start, seg)]
        while work:
            at, seg = work.pop()
            low, limit = seg * 16, out.segment_end(seg)
            while low <= at < limit and at not in out.instructions:
                if at in owner:
                    out.conflicts.append((at, owner[at]))
                    break
                ins = next(md.disasm(image[at:min(limit, at + 15)], at - low, 1), None)
                if ins is None or any(b in owner for b in range(at, at + ins.size)):
                    out.conflicts.append((at, owner.get(at, -1)))
                    break
                row = Ins(at, seg, ins, how)
                out.instructions[at] = row
                owner.update((b, at) for b in range(at, at + ins.size))
                op = ins.bytes
                first = op[0]
                if first in (0x9A, 0xEA):
                    offset, segment = (int.from_bytes(op[i:i + 2], "little") for i in (1, 3))
                    if at + 3 in relocated and segment in code_segments:
                        row.target, row.target_seg = segment * 16 + offset, segment
                        if first == 0x9A:
                            out.calls[at].add(row.target)
                            out.routines.setdefault(row.target, (segment, how))
                        work.append((row.target, segment))
                elif first == 0xE8 or first in (0xE9, 0xEB) or 0x70 <= first <= 0x7F or 0xE0 <= first <= 0xE3:
                    row.target, row.target_seg = low + (ins.operands[0].imm & 0xFFFF), seg
                    out.labels.add(row.target)
                    if first == 0xE8:
                        out.calls[at].add(row.target)
                        out.routines.setdefault(row.target, (seg, how))
                    work.append((row.target, seg))
                elif first == 0xFF and ((op[1] >> 3) & 7) in (2, 3, 4, 5):
                    out.indirect.append(at)
                at += ins.size
                if ins.mnemonic in STOPS or (limit - at < 16 and not any(image[at:limit])):
                    break       # the second case: only zero padding follows (the main program's final Halt)

    descend(program.cs * 16 + program.ip, program.cs, "entry")
    for seg in code_segments:
        for at in range(seg * 16, out.segment_end(seg) - 3):
            if at not in owner and image[at:at + 3] in (b"\x55\x89\xe5", b"\x55\x8b\xec"):
                descend(at, seg, "prologue")
    _constants(out, owner)
    return out


# The System unit's set routines. Reused names (goal2-archaeology static/goal-exe/annotations/routines.tsv);
# checked here by what they are given: 32-byte constants, the size of a Pascal `set of 0..255`.
SET_ROUTINES = {0x23E40 + offset for offset in (0x08DF, 0x0900)}


def _constants(out: Analysis, owner):
    """`mov di,OFFSET / push cs / push di`: the compiler's address of a constant in the code segment.

    The next call decides what it is: the set routines take a 32-byte set, everything else a string."""
    image = out.program.image
    ordered = sorted(out.instructions)
    place = {at: i for i, at in enumerate(ordered)}
    found = {}
    for row in out.instructions.values():
        if row.cs.bytes[0] != 0xBF or image[row.end:row.end + 2] != b"\x0e\x57":
            continue
        at = row.seg * 16 + int.from_bytes(row.cs.bytes[1:3], "little")
        following = (out.instructions[x] for x in ordered[place[row.at] + 1:place[row.at] + 14])
        call = next((r for r in following if r.cs.bytes[0] in (0x9A, 0xE8)), None)
        is_set = call is not None and call.target in SET_ROUTINES
        found[at] = max(found.get(at, (0, "")), (32, "set") if is_set else (image[at] + 1, "string"))
    last = -1
    for at, (size, kind) in sorted(found.items()):
        if at < last:
            raise ValueError(f"overlapping constants at {at:#x}")
        if at + size > out.segment_end(out.segment_of(at)) or any(b in owner for b in range(at, at + size)):
            raise ValueError(f"the constant at {at:#x} overlaps code or its segment's end")
        out.constants[at] = (size, kind)
        last = at + size
