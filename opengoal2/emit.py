"""Turn the analysis into NASM source, proving each instruction's encoding on the way.

An instruction whose bytes NASM does not reproduce from any spelling tried is emitted as `db` and counted
separately: it is disassembled, not reassembled.
"""
from __future__ import annotations

from dataclasses import dataclass
from pathlib import Path
import re
import subprocess
import tempfile

from capstone import x86

from .dis import Analysis, Ins
from .exe import BUILD, ROOT

ALU = "add or adc sbb and sub xor cmp".split()
STRING_OPS = {0xA4: "movsb", 0xA5: "movsw", 0xA6: "cmpsb", 0xA7: "cmpsw", 0xAA: "stosb", 0xAB: "stosw",
              0xAC: "lodsb", 0xAD: "lodsw", 0xAE: "scasb", 0xAF: "scasw", 0xD7: "xlatb"}
PREFIXES = {0x26: "es", 0x2E: "cs", 0x36: "ss", 0x3E: "ds", 0xF0: "lock", 0xF2: "repne", 0xF3: "rep"}
SOURCE = ROOT / "src"
RUNTIME = {0x235C: "Dos", 0x2382: "Crt", 0x23E4: "System"}


def split_prefixes(code: bytes):
    n = 0
    while code[n] in PREFIXES:
        n += 1
    return code[:n], code[n:]


def number(value):
    return str(value) if value < 10 else f"{value:#x}"


def memory(ins, op, prefix, sized=True):
    m, parts = op.mem, []
    for reg in (m.base, m.index):
        if reg:
            parts.append(ins.reg_name(reg))
    size = {1: "byte ", 2: "word ", 4: "dword "}.get(op.size, "") if sized else ""
    seg = "".join(PREFIXES[p] + ":" for p in prefix if p in (0x26, 0x2E, 0x36, 0x3E))
    if not parts:
        return f"{size}[{seg}{number(m.disp & 0xFFFF)}]"
    text, width = "+".join(parts), ins.disp_size
    if ins.disp_offset and width:
        disp = m.disp
        if width == 1:
            disp = ins.bytes[ins.disp_offset]
            disp -= (disp & 0x80) << 1
            force = "byte " if disp == 0 and parts != ["bp"] else ""
        else:
            disp = int.from_bytes(ins.bytes[ins.disp_offset:ins.disp_offset + 2], "little")
            signed = disp - ((disp & 0x8000) << 1)
            force = "word " if -128 <= signed <= 127 else ""
        text = f"{force}{seg}{text}{'-' if disp < 0 else '+'}{number(abs(disp))}"
        return f"{size}[{text}]"
    return f"{size}[{seg}{text}]"


def spell(row: Ins) -> str:
    """NASM text of a position-independent instruction."""
    ins = row.cs
    prefix, op = split_prefixes(bytes(ins.bytes))
    code = op[0]
    if code in STRING_OPS:
        return " ".join([PREFIXES[p] for p in prefix] + [STRING_OPS[code]])
    lead = "".join(PREFIXES[p] + " " for p in prefix if p >= 0xF0)
    name = {0x98: "cbw", 0x99: "cwd", 0x9C: "pushf", 0x9D: "popf", 0xCF: "iret"}.get(code, ins.mnemonic)
    operands = []
    far = code == 0xFF and ((op[1] >> 3) & 7) in (3, 5)
    if far:
        name = "call" if (op[1] >> 3) & 7 == 3 else "jmp"
    for o in ins.operands:
        if o.type == x86.X86_OP_REG:
            operands.append(ins.reg_name(o.reg))
        elif o.type == x86.X86_OP_IMM:
            width = ins.imm_size
            value = int.from_bytes(ins.bytes[ins.imm_offset:ins.imm_offset + width], "little") if width else o.imm
            if code == 0x83:
                value -= (value & 0x80) << 1
                operands.append(f"strict byte {number(value) if value >= 0 else '-' + number(-value)}")
            elif width == 2 and (code == 0x81 or code & 0xC7 == 5):
                operands.append(f"strict word {number(value)}")
            else:
                operands.append(number(value))
        else:
            operands.append(("far " if far else "") + memory(ins, o, prefix, not far and name not in ("les", "lds", "lea")))
    if code >= 0xD0 and code <= 0xD3 and len(operands) == 1:
        operands.append("1" if code < 0xD2 else "cl")
    if len(op) > 1 and op[1] >= 0xC0 and all(o.type == x86.X86_OP_REG for o in ins.operands):
        if code & 0xC6 == 2 and code < 0x40:
            name = ALU[code >> 3] + "_ld"
        elif code in (0x8A, 0x8B):
            name = "mov_ld"
        elif code in (0x86, 0x87):
            operands.reverse()
    return f"{lead}{name} {', '.join(operands)}".strip()


def nasm(source: Path, output: Path, *flags):
    done = subprocess.run(["nasm", "-f", "bin", "-w+error=number-overflow", *flags, "-I", f"{SOURCE}/include/",
                           "-I", f"{SOURCE}/", "-I", f"{BUILD}/gen/", "-o", str(output), str(source)],
                          capture_output=True, text=True, cwd=ROOT)
    if done.returncode:
        raise RuntimeError("nasm failed:\n" + "\n".join(done.stderr.splitlines()[:20]))
    return output


def prove(spellings: dict[str, bytes]) -> set[str]:
    """The spellings NASM assembles to exactly the original instruction's bytes."""
    texts = list(spellings)
    with tempfile.TemporaryDirectory() as folder:
        src, out = Path(folder, "p.asm"), Path(folder, "p.bin")
        while True:
            lines = ['%include "goal.inc"', "image_start:"]
            for text in texts:
                lines += [text, "times 16 - (($ - $$) % 16) db 0x90"]
            src.write_text("\n".join(lines) + "\n")
            done = subprocess.run(["nasm", "-f", "bin", "-I", f"{SOURCE}/include/", "-o", str(out), str(src)],
                                  capture_output=True, text=True)
            if done.returncode == 0:
                break
            bad = {(int(m) - 3) // 2 for m in re.findall(r":(\d+): error", done.stderr)}
            if not bad:
                raise RuntimeError(done.stderr[:2000])
            texts = [t for i, t in enumerate(texts) if i not in bad]
        data = out.read_bytes()
    return {t for i, t in enumerate(texts) if data[16 * i:16 * i + 16] == spellings[t].ljust(16, b"\x90")}


@dataclass
class Item:
    at: int
    end: int
    kind: str       # instruction, encoding-macro, instruction-bytes, string, set, padding, data, unknown
    text: str
    how: str = ""


@dataclass
class Curated:
    path: Path
    start: int
    end: int


def curated_sources(folder: Path | None = None) -> list[Curated]:
    """Committed, hand-understood sources; the first line names the range they replace."""
    out = []
    for path in sorted((folder or SOURCE / "asm").glob("*.asm")):
        m = re.match(r";@range ([0-9A-F]{4}):([0-9A-F]{4})-([0-9A-F]{4})\s", path.read_text())
        if not m:
            raise ValueError(f"{path}: the first line must be ';@range SSSS:OOOO-OOOO' (end exclusive)")
        seg, a, b = (int(x, 16) for x in m.groups())
        out.append(Curated(path, seg * 16 + a, seg * 16 + b))
    out.sort(key=lambda c: c.start)
    for a, b in zip(out, out[1:]):
        if a.end > b.start:
            raise ValueError(f"{a.path} and {b.path} overlap")
    return out


def items(a: Analysis) -> list[Item]:
    image, relocated = a.program.image, set(a.program.relocations)
    name = lambda at, seg: (f"r_{seg:04X}_{at - seg * 16:04X}" if at in a.routines else f"L_{seg:04X}_{at - seg * 16:04X}")
    out, plain = [], {}
    for at, row in sorted(a.instructions.items()):
        code = bytes(row.cs.bytes)
        first, how, kind = code[0], row.how, "instruction"
        words = [x for x in range(at, row.end) if x in relocated]
        string = row.seg * 16 + int.from_bytes(code[1:3], "little") if first == 0xBF else -1
        if first == 0x9A and row.target is not None:
            text = f"callf {row.target_seg:04X}, {name(row.target, row.target_seg)}"
        elif words:
            if not 0xB8 <= first <= 0xBF or words != [at + 1]:
                raise ValueError(f"unexpected relocated instruction at {at:#x}")
            text = f"movseg {row.cs.op_str.split(',')[0]}, {int.from_bytes(code[1:3], 'little'):04X}"
        elif row.target is not None:
            size = "short" if first in (0xEB,) or 0x70 <= first <= 0x7F else "near" if first in (0xE8, 0xE9) else ""
            text = " ".join(x for x in (row.cs.mnemonic, size, name(row.target, row.target_seg)) if x)
        elif string in a.constants and image[row.end:row.end + 2] == b"\x0e\x57":
            text = f"mov di, OFS({row.seg:04X}, k_{row.seg:04X}_{string - row.seg * 16:04X})"
        else:
            text = spell(row)
            plain.setdefault(text, code)
            if plain[text] != code:             # two encodings, one spelling: keep the first, show the other
                text, kind = "db " + ", ".join(f"0x{b:02X}" for b in code) + f"  ; {text}", "instruction-bytes"
            elif "_ld " in text:
                kind = "encoding-macro"
        out.append(Item(at, row.end, kind, text, how))
    good = prove(plain)
    for it in out:
        if it.kind != "instruction-bytes" and it.text in plain and it.text not in good:
            it.text = "db " + ", ".join(f"0x{b:02X}" for b in plain[it.text]) + f"  ; {it.text}"
            it.kind = "instruction-bytes"
    for at, (size, kind) in a.constants.items():
        raw_bytes = image[at:at + size]
        text = pascal_string(raw_bytes) if kind == "string" else "db " + ", ".join(f"0x{b:02X}" for b in raw_bytes)
        out.append(Item(at, at + size, kind, text))
    out.sort(key=lambda i: i.at)
    filled, at = [], 0
    for it in out + [Item(len(image), len(image), "end", "")]:
        if it.at > at:
            filled += gap(a, at, it.at, relocated)
        if it.kind != "end":
            filled.append(it)
        at = it.end
    return filled


def pascal_string(raw: bytes) -> str:
    parts, run = [], ""
    for b in raw[1:]:
        if 32 <= b < 127 and b != 39:
            run += chr(b)
            continue
        if run:
            parts.append(f"'{run}'")
            run = ""
        parts.append(f"0x{b:02X}")
    if run:
        parts.append(f"'{run}'")
    return "db " + ", ".join([str(raw[0])] + parts)


def gap(a: Analysis, start: int, end: int, relocated) -> list[Item]:
    out, image = [], a.program.image
    data = a.data_segment * 16
    cuts = sorted({start, end} | {s * 16 for s in a.code_segments + [a.data_segment] if start < s * 16 < end})
    for lo, hi in zip(cuts, cuts[1:]):
        if lo >= data:
            out += raw(image, lo, hi, "data", relocated)
            continue
        tail = hi
        if hi == a.segment_end(a.segment_of(lo)):
            while tail > max(lo, hi - 15) and image[tail - 1] == 0:
                tail -= 1
        if tail > lo:
            out += raw(image, lo, tail, "unknown", relocated)
        if hi > tail:
            out.append(Item(tail, hi, "padding", "align 16, db 0"))
    return out


def raw(image, start, end, kind, relocated) -> list[Item]:
    out, at = [], start
    while at < end:
        if at in relocated:
            out.append(Item(at, at + 2, kind, f"dwseg {int.from_bytes(image[at:at + 2], 'little'):04X}"))
            at += 2
            continue
        stop = min([end, at + 16] + [r for r in relocated if at < r < at + 16])
        out.append(Item(at, stop, kind, "db " + ", ".join(f"0x{b:02X}" for b in image[at:stop])))
        at = stop
    return out


def preview(a: Analysis, it: Item) -> str:
    """The offset and the printable characters, as a comment (no backslash: NASM would continue the line)."""
    text = "".join(chr(b) if 32 <= b < 127 and b != 92 else "." for b in a.program.image[it.at:it.end])
    return f"  ; {it.at - a.data_segment * 16:04X}  {text}".rstrip()


def write(a: Analysis, listing: list[Item], folder: Path = BUILD / "gen", sources: Path | None = None,
          units: Path | None = None) -> Path:
    """The complete program: one generated file per segment, with hand-understood sources in place of their ranges.

    The author's units and the data segment go to `units` (committed: the owner allowed it on 2026-12-24). The
    run-time library always stays in `folder`, which is private."""
    split, units = units is not None, units or folder
    for path in (folder, units):
        path.mkdir(parents=True, exist_ok=True)
    curated = curated_sources(sources)
    starts = {i.at for i in listing} | {len(a.program.image)}
    for c in curated:
        if c.start not in starts or c.end not in starts:
            raise ValueError(f"{c.path}: the range cuts an instruction or a constant")
    segments = sorted(a.code_segments + [a.data_segment])
    main = ["; Generated by `make analyze`: the whole program, units in link order. The library units come from the build folder.",
            '%include "goal.inc"', "section .header start=0", "section .image follows=.header align=16 vstart=0", "image_start:"]
    names = set(a.labels) | set(a.routines) | set(a.constants)
    for seg in segments:
        end = a.segment_end(seg) if seg != a.data_segment else len(a.program.image)
        # -DSHIFT_SEGMENTS moves every later segment by a paragraph: the test that segment values are symbolic
        lines = ["%ifdef SHIFT_SEGMENTS", "        times 16 db 0", "%endif"] if seg != segments[0] else []
        public = seg not in RUNTIME
        if public:
            lines.insert(0, "; Generated by `make analyze`: disassembled, not hand-understood. Do not edit; move a range to src/asm.")
        lines.append(f"S_{seg:04X}:")
        inside = None
        for it in listing:
            if not seg * 16 <= it.at < end:
                continue
            owner = next((c for c in curated if c.start <= it.at < c.end), None)
            if owner:
                if owner is not inside:
                    lines.append(f'%include "asm/{owner.path.name}"')
                    inside = owner
                continue
            inside = None
            if it.at in names:
                kind = "r" if it.at in a.routines else "k" if it.at in a.constants else "L"
                lines.append(f"{kind}_{seg:04X}_{it.at - seg * 16:04X}:")
            lines.append("        " + it.text + (preview(a, it) if it.kind == "data" else ""))
        path = (units if public else folder) / f"seg_{seg:04X}.asm"
        path.write_text("\n".join(lines) + "\n")
        main.append(f'%include "{path.name if split and not public else "units/" + path.name if split else path.resolve()}"')
    p = a.program
    main += ["image_end:", f"STACK_SEGMENT equ PARA({a.data_segment:04X}) + {p.ss - a.data_segment:#x}", f"STACK_POINTER equ {p.sp:#x}",
             f"MIN_ALLOC equ {p.min_alloc:#x}", f"MAX_ALLOC equ {p.max_alloc:#x}", '%include "header.inc"']
    path = (units.parent if split else folder) / "goal.asm"
    path.write_text("\n".join(main) + "\n")
    return path
