"""Historical: the tool that drafted src/pascal from Turbo Pascal 5.5 code. The source is complete, and neither the build nor the
checks use this; it is kept to show how the source was found, and for another program of that compiler.

    python3 -m opengoal2 lift SSSS [OOOO ...]

Each routine is run symbolically. The compiler keeps values in AX/DX between two statements at most and has one shape for
each construct, so expressions, calls and control structures can be read back. The result is a draft: names, types and what
the lifter marks with ??? are left to the reader, and only `make compile` says whether a source is right.
"""
from __future__ import annotations

import copy
from dataclasses import dataclass, field
import re

from . import emit, progress
from .exe import ROOT
from .layouts import GLOBALS, METHODS, POINTERS, RECORDS, RECOVERED, ROUTINES

ARITH = {"add": "+", "sub": "-", "and": "and", "or": "or", "xor": "xor"}
PREC = {"+": 3, "-": 3, "or": 3, "xor": 3, "and": 2, "*": 2, "div": 2, "mod": 2, "shl": 2, "shr": 2}
JCC = {"je": "=", "jne": "<>", "ja": ">", "jae": ">=", "jb": "<", "jbe": "<=", "jg": ">", "jge": ">=", "jl": "<", "jle": "<="}
NEGATE = {"=": "<>", "<>": "=", ">": "<=", "<=": ">", "<": ">=", ">=": "<"}
SWAP = {"=": "=", "<>": "<>", ">": "<", "<": ">", ">=": "<=", "<=": ">="}
SIZES = {"byte": 1, "char": 1, "boolean": 1, "shortint": 1, "word": 2, "integer": 2, "longint": 4, "pointer": 4}


def num(v):
    return str(v) if v < 1000 else f"${v:X}"


@dataclass(frozen=True)
class E:
    """A value: its Pascal text, precedence (1 atom .. 4 relation), type and, for addresses, its linear form."""
    text: str
    prec: int = 1
    type: str = "word"
    lin: tuple = None          # ((E, factor), ...), constant
    const: int = None
    tree: tuple = None         # ("and" or "or", E, E)

    def linear(self):
        if self.const is not None:
            return (), self.const
        if self.type == "char":
            return ((E(f"ord({self.text})", 1, "byte"), 1),), 0
        if self.type in PACKED:
            return ((as_word(self), 1),), 0
        return self.lin if self.lin else (((self, 1),), 0)

    def wrap(self, p):
        return f"({self.text})" if self.prec > p else self.text


def constant(v, type="word"):
    return E(num(v & 0xFFFF), 1, type, None, v & 0xFFFF)


def binary(op, a, b, right=True, type="word"):
    a, b = (E(f"ord({x.text})", 1, "byte") if x.type in ("boolean", "char") else as_word(x) for x in (a, b))
    p = PREC[op]
    if op in ("+", "-", "*"):                       # negative constants, or the sum becomes a longint
        a, b = (E(str(x.const - 0x10000), 1 if x is a else 9, x.type) if x.const is not None and x.const >= 0x8000 and "$" in x.text else x
                for x in (a, b))
    return E(f"{a.wrap(p)} {op} {b.wrap(p - 1 if right or op == '+' and b.prec == p else p)}", p, type)


@dataclass(frozen=True)
class P:
    """An address: segment kind (ds, ss, cs, or the text of a pointer) with a linear offset."""
    base: str
    terms: tuple = ()
    off: int = 0
    record: str = ""           # the record type a with-statement or a typed pointer gives
    content: str = None        # a string temporary holds this expression
    seg: str = ""

    def plus(self, e: E):
        t, c = e.linear()
        return P(self.base, self.terms + t, self.off + (c if c < 0x8000 else c - 0x10000), self.record, None, self.seg)


@dataclass
class State:
    regs: dict = field(default_factory=dict)
    stack: list = field(default_factory=list)
    flags: tuple = None
    pending: object = None
    out: list = field(default_factory=list)

    def copy(self):
        return State(dict(self.regs), list(self.stack), self.flags, self.pending, list(self.out))


# Run-time library routines that are called like any other: name and bytes of arguments
LIBRARY = {"235C_00DE": ("findfirst", 10), "235C_011C": ("findnext", 4), "235C_0159": ("exec", 8), "235C_01F2": ("getenv", 4),
           "235C_000B": ("intr", 6), "235C_0000": ("msdos", 4), "235C_006C": ("getdate", 16), "2382_0215": ("gotoxy", 4),
           "2382_016D": ("textmode", 2), "23E4_1779": ("assign", 8), "23E4_17B0": ("rewrite", 6), "23E4_1828": ("close", 4),
           "23E4_1899": ("blockwrite", 14), "23E4_0341": ("freemem", 6), "23E4_0329": ("getmem", 2),
           "23E4_11D7": ("randomize", 0)}


class Unit:
    def __init__(self, seg: str):
        self.seg = seg
        self.names = {r["address"].replace(":", "_"): r["name"] for r in progress.read_routines()}
        self.names.update(ROUTINES)
        self.code, self.constants, self.returns, self.string_functions, self.parents = {}, {}, {}, set(), {}
        self.short = set()
        for s in ("000E", "0791", "16D6", "1771", "214B", "2138", "2139"):
            self.read(s)
        for label, code in self.code.items():
            join_longints(code)
            far = any(c[1] == "retf" for c in code)
            ret = next((c for c in code if c[1] in ("ret", "retf")), None)
            n = int(ret[2] or "0", 0) if ret else 0
            self.returns[label] = (n, far)
            first = 6 if far else 4
            if any(re.search(rf"\[bp\+{progress_number(first + n)}\]", c[2]) for c in code if c[1] == "les"):
                self.string_functions.add(label)
        self.string_functions |= {"214B_009C", "214B_09DA", "235C_01F2"}
        for label, (name, size) in LIBRARY.items():
            self.names[label], self.returns[label] = name, (size, True)
        self.by_name = {}
        for label, n in self.names.items():
            if isinstance(n, str) and re.fullmatch(r"\w{4}_\w{4}", label):
                self.by_name.setdefault(n, []).append(label)
        self.usage, self.frames, self.notes, self.result_offsets, self.outer = {}, {}, set(), {}, {}
        self.touched, self.given = {}, {}
        self.declared, self.elements, self.arrays, self.signed = {}, {}, {}, {}
        self.wide, self.lengths = {}, {}            # parameters pushed as words; lengths of string results
        self.params, self.pointers, self.results = {}, {}, {}       # by routine: offset -> type; what calls and bodies show

    def read(self, seg):
        lines = (ROOT / "src" / "units" / f"seg_{seg}.asm").read_text()
        lines = re.sub(r'%include "(asm/[^"]+)"', lambda m: (ROOT / "src" / m[1]).read_text(), lines)
        defines = dict(re.findall(r"%define (\w+)\s+(r_\w+)", (ROOT / "src/include/names.inc").read_text()))
        equs = dict(re.findall(r"^(\w+)\s+equ (0x[0-9A-F]+)", (ROOT / "src/include/names.inc").read_text(), re.M))
        current, labels = None, []
        for line in lines.split("\n"):
            line = line.split(";")[0].rstrip()
            if m := re.match(r"(\w+):$", line):
                name = defines.get(m[1], m[1])
                if name.startswith("r_"):
                    current = self.code.setdefault(name[2:], [])
                    labels = []
                elif name.startswith("k_"):
                    current = self.constants.setdefault(name[2:], [])
                else:
                    labels.append(name[2:])
            elif line.startswith("        ") and current is not None:
                op, _, args = line.strip().partition(" ")
                if op == "jmp" and args.startswith("short "):
                    self.short.add((id(current), len(current)))
                args = args.replace("strict ", "").replace("short ", "").replace("near ", "")
                args = re.sub(r"\b(?:byte|word) (?=-?(?:0x|\d))", "", args)
                if op != "db":                      # not in the text of a string
                    args = re.sub(r"\b[a-zA-Z_]\w+\b", lambda m: defines.get(m[0], equs.get(m[0], m[0])).lower()
                                  if m[0] in equs else defines.get(m[0], m[0]), args)
                current.append((tuple(labels), op.replace("_ld", ""), args))
                labels = []

    def constant_text(self, label, as_set=False):
        data = ", ".join(a for _, _, a in self.constants[label])
        if as_set:
            raw = [int(x, 16) for x in data.split(", ")]
            return "[" + ", ".join(ranges([i for i in range(256) if raw[i // 8] >> i % 8 & 1])) + "]"
        text = "".join(p[1:-1] if p[0] == "'" else chr(int(p, 0)) for p in re.findall(r"'[^']*'|0x\w+|\d+", data)[1:])
        return quote(text)


def quote(text):
    out = "".join(c if 32 <= ord(c) < 127 else f"'#{ord(c)}'" for c in text.replace("'", "''"))
    return re.sub(r"(?<=\d)''(?=#)|^''(?=#)|(?<=\d)''$", "", f"'{out}'")


def second_word(operand):
    """The operand two bytes on, for the high half of a longint."""
    m = re.fullmatch(r"word \[(.*?)(?:([+-])(0x[0-9a-f]+|\d+)|(0x[0-9a-f]+))?\]", operand)
    if not m:
        return None
    if m[4]:
        return f"word [{m[1]}{int(m[4], 0) + 2:#x}]"
    off = int(m[3] or "0", 0) * (-1 if m[2] == "-" else 1) + 2
    return f"word [{m[1]}{'+' if off > 0 else '-'}{progress_number(abs(off))}]" if off else f"word [{m[1]}]"


def join_longints(code):
    """Replace the 32-bit sequences by single operations, with nops to keep the positions."""
    def plain(i, n):
        return i + n <= len(code) and not any(code[k][0] for k in range(i + 1, i + n))
    for i in range(len(code)):
        labels, op, args = code[i]
        nop = ((), "nop", "")
        if op == "cmp" and args.startswith("dx, ") and plain(i, 4) and code[i + 1][1] == "jne" and code[i + 2][1] == "cmp" \
                and code[i + 2][2].startswith("ax, ") and code[i + 3][1] in ("jne", "je"):
            code[i:i + 3] = [(labels, "nop", ""), nop, ((), "cmpl", code[i + 2][2])]
        elif op == "cmp" and args == "dx, bx" and i + 6 < len(code) and code[i + 1][1] in ("jg", "jl"):
            to = code[i + 1][2]                     # high halves; to a boolean, or with a long jump
            if code[i + 2][1] in ("jg", "jl") and code[i + 3][1:] == ("cmp", "ax, cx") and code[i + 4][1] in JCC \
                    and code[i + 5][0] == (code[i + 2][2][2:],) and code[i + 5][1:] == ("mov", "al, 0"):
                code[i:i + 4] = [(labels, "nop", ""), nop, nop, ((), "cmpl", "ax, cx")]
                code[i + 5] = ((),) + tuple(code[i + 5][1:])
            elif code[i + 2][1] in ("jge", "jle") and code[i + 3][1] == "jmp" and code[i + 4][0] == (code[i + 2][2][2:],) \
                    and code[i + 4][1:] == ("cmp", "ax, cx") and code[i + 5][2] == to:
                code[i:i + 5] = [(labels, "nop", ""), nop, nop, nop, ((), "cmpl", "ax, cx")]
        elif op == "not" and args == "ax" and plain(i, 4) and [c[1:] for c in code[i + 1:i + 4]] == \
                [("not", "dx"), ("add", "ax, 1"), ("adc", "dx, 0")]:
            code[i:i + 4] = [(labels, "neg", "ax"), nop, nop, nop]
        elif op == "or" and args == "ax, ax" and plain(i, 3) and code[i + 1][1] == "jns" and code[i + 2][1:] == ("neg", "ax"):
            code[i:i + 3] = [(labels, "abs", "ax"), nop, nop]
        elif op in ("add", "sub") and args.startswith("word [") and plain(i, 2) and code[i + 1][1] in ("adc", "sbb") \
                and code[i + 1][2].split(", ")[0] == second_word(args.split(", ")[0]):
            code[i:i + 2] = [(labels, op + "l", args), nop]
        elif op == "xor" and args == "ax, ax" and plain(i, 3) and code[i + 1][1] == code[i + 2][1] == "mov" \
                and code[i + 1][2].endswith("], ax") and code[i + 2][2] == f"{second_word(code[i + 1][2][:-4])}, ax":
            code[i:i + 3] = [(labels, "clearl", code[i + 1][2][:-4]), nop, nop]


def progress_number(v):
    return str(v) if v < 10 else f"{v:#x}"


def character(v):
    return f"'{chr(v)}'" if 32 <= v < 127 and v != 39 else f"#{v}"


def ranges(values):
    out, i = [], 0
    while i < len(values):
        j = i
        while j + 1 < len(values) and values[j + 1] == values[j] + 1:
            j += 1
        out.append(num(values[i]) if i == j else f"{num(values[i])}..{num(values[j])}")
        i = j + 1
    return out


def indices(dims, terms, off):
    """Array indices for an offset from the array's zero point: (texts, offset left, terms left)."""
    merged = {}                                     # i * 4 + i * 2 is an element of 6 bytes
    for e, f in terms:
        merged[e.text] = (e, merged.get(e.text, (e, 0))[1] + f)
    if len(merged) < len(terms) and {f for _, f in merged.values()} & {s for s, _, _ in dims}:
        terms = list(merged.values())
    left, index, rest = list(terms), [None] * len(dims), off + sum(s * low for s, low, _ in dims)
    for k, (stride, low, _) in enumerate(dims):
        hit = next((t for t in left if t[1] == stride), None)
        if hit:
            left.remove(hit)
            index[k] = hit[0].text
    inside = sum(f for _, f in left)                # arrays in the element start from 1 too
    rest += inside
    for k in sorted(range(len(dims)), key=lambda k: -dims[k][0]):
        if index[k] is None:
            stride, low, _ = dims[k]
            rest -= stride * low
            index[k] = num(rest // stride + low)
            rest %= stride
    return index, rest - inside, left


def lookup(record, terms, off, size):
    """The field at an offset in a record: (text, type); terms are (E, factor) of the arrays inside it. With size None,
    a field that is itself a record."""
    if record in PACKED and size == 2 and off == 0 and not terms:
        return "", record                           # all of it
    other = None
    for start, name, ftype, dims in RECORDS[record]:
        inner = RECORDS.get(ftype)
        span = sizeof(ftype)
        for s, _, n in dims:
            span = max(span, s * n)
        here = [t for t in terms if t[1] in [s for s, _, _ in dims]]
        rest = [t for t in terms if t not in here]
        if rest and not inner:
            continue
        index, at, _ = indices(dims, here, off - start) if dims else ([], off - start, [])
        if any(re.fullmatch(r"-?\d+", i) and not low <= int(i) < low + n for i, (_, low, n) in zip(index, dims)):
            continue
        if not dims and not (start <= off < start + span or rest and off - start > -sizeof(ftype)):
            continue
        text = name + (f"[{', '.join(index)}]" if index else "")
        if inner:
            if at == 0 and not rest and (size is None or ftype in PACKED and size == 2):
                return text, ftype
            if deeper := lookup(ftype, rest, at, size):
                return f"{text}.{deeper[0]}", deeper[1]
        elif at == 0 and size is not None:
            if sizeof(ftype) == size or not other:
                other = text, ftype                 # a variant part may have fields of two sizes at one place
            if sizeof(ftype) == size:
                break
    return other


def sizeof(t):
    if t.startswith("ptr:"):
        return 4
    if m := re.match(r"array\[(\d+)\.\.(\d+)\] of (.*)", t):
        return (int(m[2]) - int(m[1]) + 1) * sizeof(m[3])
    if t in SIZES:
        return SIZES[t]
    if m := re.match(r"string\[(\d+)\]", t):
        return int(m[1]) + 1
    if t == "set":
        return 32
    return RECORDS[t + ".size"]


class Lifter:
    def __init__(self, unit: Unit, label: str):
        self.u, self.label, self.code = unit, label, unit.code[label]
        self.at = {l: i for i, c in enumerate(self.code) for l in c[0]}
        n, far = unit.returns.get(label, (0, False))
        self.first = 6 if far else 4
        self.nested = label in unit.parents
        self.limit = self.first + n
        self.s = State()
        self.vars, self.temps, self.aliases, self.string_params = {}, set(), {}, {}
        self.direct, self.array_bases = set(), {}
        self.epilogue = next((i for i in range(len(self.code) - 1, -1, -1)
                              if self.code[i][1] == "mov" and self.code[i][2] == "sp, bp"), len(self.code))
        self.result = None
        if self.epilogue and (m := re.match(r"(?:ax|al), (?:word|byte) \[bp-(\w+)\]", self.code[self.epilogue - 1][2])) \
                and self.code[self.epilogue - 1][1] in ("mov",):
            self.result = -int(m[1], 0)
            self.epilogue -= 1
        elif self.epilogue > 1 and self.code[self.epilogue - 2][1] == "les" \
                and (m := re.match(r"ax, \[bp-(\w+)\]", self.code[self.epilogue - 2][2])):
            self.result = -int(m[1], 0)
            self.epilogue -= 2
            unit.results[label] = "longint"
        self.loops = {}
        if self.result is not None:
            unit.result_offsets[label] = self.result
        self.names = ROUTINES.get(label + ".names", {})

    # ---- names and addresses
    def default_name(self, off, label=None):
        """The default name of a variable: v, w, x, y (parameters p, q, r, s) by the depth of nesting."""
        depth, up = 0, label or self.label
        while up in self.u.parents and depth < 3:
            up, depth = self.u.parents[up], depth + 1
        return ("vwxy" if off < 0 else "pqrs")[depth] + f"{abs(off):X}"

    def frame(self, off, type="word", label=None):
        names = ROUTINES.get((label or self.label) + ".names", {})
        if label is None and off == self.result:
            if type == "boolean" or off not in self.vars:
                self.vars[off] = type
            return self.u.names.get(self.label) or f"f_{self.label}"
        if label is not None and off == self.u.result_offsets.get(label):
            if type == "boolean":
                self.u.results[label] = "boolean"
            return self.u.names.get(label) or f"f_{label}"
        if label is not None and off < 0:
            old = self.u.outer.setdefault(label, {}).get(off)
            if old is None or old == "word" or type == "boolean" and old != "shortint":
                self.u.outer[label][off] = type
        if label is None and off < 0:
            old = self.vars.get(off)
            if old is None or old == "pointer" and type == "longint" or SIZES.get(type, 9) > SIZES.get(old, 9) or old == "word" and type == "integer" or type == "boolean" and old != "shortint":
                self.vars[off] = type
        if off > 0:
            known = self.u.params.setdefault(label or self.label, {})
            if off not in known or known[off] == "word" and type in ("integer", "longint"):
                known[off] = type
        return names.get(off) or self.default_name(off, label)

    def place(self, p: P, size=2):
        """The variable at an address: (text, type)."""
        if p.content is None and not p.terms and not p.record and (p.base == "ss" or p.base.startswith("outer")):
            self.u.touched.setdefault(p.base[6:] or self.label, {}).setdefault(p.off, set()).add(size)
        text, t = self.find_place(p, size)
        return text.rstrip("."), t

    def find_place(self, p, size):
        default = {1: "byte", 2: "word", 4: "pointer"}.get(size, "word")
        if p.content is not None:
            return p.content, "string"
        if p.record:
            hit = lookup(p.record, list(p.terms), p.off, size)
            prefix = "" if p.seg == "with" else p.base + "."
            if hit:
                return prefix + hit[0], hit[1]
            return prefix + self.raw(p), default
        if p.base == "ss":
            kinds = {k: v for k, v in ROUTINES.get(self.label + ".types", {}).items()}
            for off, (count, stride, low, t) in ((o, k) for o, k in kinds.items() if isinstance(k, tuple)):
                hit = next((x for x in p.terms if x[1] == stride), None)
                if hit and t.startswith("string[") and (got := self.string_array(
                        ROUTINES.get(self.label + ".names", {}).get(off, self.default_name(off)), t, stride, low, p, off, size)):
                    self.frame(off, f"array[{low}..{low + count - 1}] of {t}")
                    return got
                if not hit and p.off == off and size == 2 and stride == 1 and count == 2:
                    self.frame(off, f"array[{low}..{low + count - 1}] of {t}")
                    return ROUTINES.get(self.label + ".names", {}).get(off, self.default_name(off)), "whole"
                if hit and off - stride * low <= p.off < off + stride * count or not hit and off <= p.off < off + stride * count:
                    self.frame(off, f"array[{low}..{low + count - 1}] of {t}")
                    name = ROUTINES.get(self.label + ".names", {}).get(off, self.default_name(off))
                    return (f"{name}[{hit[0].text}]" if hit else f"{name}[{(p.off - off) // stride + low}]" if size < 4 else name), t
            known = {**self.u.frames.get(self.label, {}), **{k: v for k, v in kinds.items() if isinstance(v, str)}}
            for off, t in known.items():
                if t == "word_point" and off <= p.off <= off + 1 and not p.terms:
                    name = ROUTINES.get(self.label + ".names", {}).get(off, self.default_name(off))
                    self.frame(off, t)              # a word that is a point too: function results cannot be records
                    return (name, "word") if size == 2 else (f"point({name}).{'xy'[p.off - off]}", "shortint")
                if t in RECORDS and off <= p.off < off + sizeof(t) and (hit := lookup(t, list(p.terms), p.off - off, size)):
                    self.frame(off, t)
                    return f"{ROUTINES.get(self.label + '.names', {}).get(off, self.default_name(off))}.{hit[0]}", hit[1]
                if t.startswith("string[") and (p.terms and [f for _, f in p.terms] == [1] and off - 2 < p.off <= off + 2
                                                or not p.terms and off < p.off < off + sizeof(t)):
                    self.frame(off, t)
                    name = ROUTINES.get(self.label + ".names", {}).get(off, self.default_name(off))
                    k = p.off - off
                    index = f"{p.terms[0][0].wrap(3)}{f' {chr(43 if k > 0 else 45)} {abs(k)}' if k else ''}" if p.terms else str(k)
                    return f"{name}[{index}]", "char"
            if len(p.terms) == 1 and p.off < 0:
                return self.local_array(p, size, default)
            if p.terms:
                return f"{self.frame(p.off, default)}[{self.terms(p)}]", default
            if size != 4:
                self.direct.add(p.off)
            for start, (t, stride, low) in self.u.arrays.get(self.label, {}).items():
                if start <= p.off < start + sizeof(t):
                    self.vars[start] = t
                    name = ROUTINES.get(self.label + ".names", {}).get(start, self.default_name(start))
                    return (f"{name}[{(p.off - start) // stride + low}]", re.sub(r".* of ", "", t)) if size < 4 and p.off != start or size == 1 \
                        else (name, t)
            kinds = {k: v for k, v in kinds.items() if isinstance(v, str)}
            t = kinds.get(p.off) or self.u.params.get(self.label, {}).get(p.off, default)
            if p.off < 0:
                t = kinds.get(p.off) or self.vars.get(p.off) or self.u.frames.get(self.label, {}).get(p.off, default)
            if self.u.outer.get(self.label, {}).get(p.off) in ("boolean", "char", "shortint", "integer") and SIZES.get(t) == size:
                t = self.u.outer[self.label][p.off]
            if p.off == self.result:
                t = self.u.results.get(self.label, t)
            return self.frame(p.off, t if isinstance(t, str) else default), t if isinstance(t, str) else default
        if p.base.startswith("outer"):
            owner = p.base[6:]
            if hit := self.outer_element(owner, p, size):
                return hit
            t = ROUTINES.get(owner + ".types", {}).get(p.off) or self.u.frames.get(owner, {}).get(p.off) \
                or self.u.params.get(owner, {}).get(p.off, default)
            if p.off == self.u.result_offsets.get(owner):
                t = self.u.results.get(owner, t)
            if p.terms:
                return f"{self.frame(p.off, default, owner)}[{self.terms(p)}]", default
            text = self.frame(p.off, default, owner)
            self.last_outer = (owner, p.off, text)
            return text, t if isinstance(t, str) else default
        if p.base == "ds":
            for low, high, name, dims, t in GLOBALS:
                if not dims and t.startswith("string") and low - 1 <= p.off < high and (p.terms or p.off > low) and size == 1:
                    if p.terms and [f for _, f in p.terms] != [1]:
                        continue
                    k = p.off - low
                    index = p.terms[0][0].text + (f" + {k}" if k > 0 else f" - {-k}" if k else "") if p.terms else str(k)
                    return f"{name}[{index}]", "char"
                if not dims and low <= p.off < high and not p.terms:
                    if t in RECORDS:
                        hit = lookup(t, [], p.off - low, size)
                        if hit:
                            return f"{name}.{hit[0]}", hit[1]
                    if p.off == low:
                        return name, t
                if dims and not p.terms and p.off == low and size in (2, 4) and high - low == size and dims[-1][0] < size:
                    return name, "whole"            # a small array copied in one go
                if dims:
                    index, at, left = indices(dims, p.terms, p.off - low)
                    width = min(s for s, _, _ in dims)
                    if t in RECORDS and left and -0x400 < p.off - low < high - low and (hit := lookup(t, left, at, size)):
                        return f"{name}[{', '.join(index)}].{hit[0]}", hit[1]
                    if left or not 0 <= at < width or not -0x400 < p.off - low < high - low:
                        continue
                    whole = [i for i in index if re.fullmatch(r"-?\d+", i)]
                    if any(int(i) < lb or int(i) >= lb + n for i, (_, lb, n) in zip(index, dims) if i in whole):
                        continue
                    text = f"{name}[{', '.join(index)}]"
                    if t in RECORDS:
                        hit = lookup(t, [], at, size)
                        return (f"{text}.{hit[0]}", hit[1]) if hit else (text, t)
                    return text, t
            if size == 4 and not p.terms and p.off in POINTERS:
                return POINTERS[p.off][0], "pointer"
            return self.unknown_global(p, size, default)
        if p.base[0:1] == "@":
            name, dims, t = pointer_layout(p.base)
            index, at, left = indices(dims, p.terms, p.off)
            text = f"{name}^" + (f"[{', '.join(index)}]" if index else "")
            if t in RECORDS:
                hit = lookup(t, left, at, size)
                if hit:
                    return f"{text}.{hit[0]}", hit[1]
                if at == 0 and not left:
                    return text, t
                return f"{text}.{self.raw(P('', tuple(left), at))}", default
            if at == 0 and not left:
                return text, t
            return f"{text}???{self.raw(P('', tuple(left), at))}", default
        if p.off == 0 and not p.terms:
            return p.base, "string" if self.label in self.u.string_functions and p.base == self.u.names.get(self.label) else default
        return f"{p.base}.{self.raw(p)}", default

    def whole(self, p: P):
        """The record or array that starts at an address: (text, type), or None."""
        if p.record and not p.terms and p.off == 0 and p.seg != "with":
            return p.base, p.record
        if p.record and (hit := lookup(p.record, list(p.terms), p.off, None)):
            return ("" if p.seg == "with" else p.base + ".") + hit[0], hit[1]
        if p.base == "ds":
            for low, high, name, dims, t in GLOBALS:
                if t not in RECORDS or not (dims or low <= p.off < high):
                    continue
                index, at, left = indices(dims, p.terms, p.off - low) if dims else ([], p.off - low, p.terms)
                if not -0x400 < p.off - low < high - low or any(
                        re.fullmatch(r"-?\d+", i) and not lb <= int(i) < lb + n for i, (_, lb, n) in zip(index, dims)):
                    continue
                text = name + (f"[{', '.join(index)}]" if index else "")
                if at == 0 and not left:
                    return text, t
                if hit := lookup(t, left, at, None):
                    return f"{text}.{hit[0]}", hit[1]
            return None
        if p.base[0:1] == "@":
            name, dims, t = pointer_layout(p.base)
            if not p.terms and (not dims or p.off == 0 and len(dims) == 2):
                return name + "^", t if not dims else "array"
            index, at, left = indices(dims, p.terms, p.off)
            if at == 0 and not left and (p.terms or p.off):
                return f"{name}^[{', '.join(index)}]", t
            if t in RECORDS and (hit := lookup(t, left, at, None)):
                return f"{name}^[{', '.join(index)}].{hit[0]}", hit[1]
        return None

    def outer_element(self, owner, p, size):
        """A part of a string, record or array among the variables of a surrounding routine."""
        names, kinds = ROUTINES.get(owner + ".names", {}), ROUTINES.get(owner + ".types", {})
        called = lambda off: names.get(off, self.default_name(off, owner))
        known = {**self.u.frames.get(owner, {}), **{k: v for k, v in kinds.items() if isinstance(v, str)}}
        for off, t in known.items():
            if t in RECORDS and off <= p.off < off + sizeof(t) and (hit := lookup(t, list(p.terms), p.off - off, size)):
                return f"{called(off)}.{hit[0]}", hit[1]
            if t.startswith("string[") and size == 1 and (p.terms and [f for _, f in p.terms] == [1] and off - 2 < p.off <= off + 2
                                                          or not p.terms and off < p.off < off + sizeof(t)):
                k = p.off - off
                index = f"{p.terms[0][0].wrap(3)}{f' {chr(43 if k > 0 else 45)} {abs(k)}' if k else ''}" if p.terms else str(k)
                return f"{called(off)}[{index}]", "char"
        arrays = {o: (f"array[{k[2]}..{k[2] + k[0] - 1}] of {k[3]}", k[1], k[2]) for o, k in kinds.items() if isinstance(k, tuple)}
        for start, (t, stride, low) in {**self.u.arrays.get(owner, {}), **arrays}.items():
            if "string[" in t and p.terms:
                if hit := self.string_array(called(start), t, stride, low, p, start, size):
                    return hit
            element = re.sub(r"^array\[.*?\] of ", "", t)
            if len(p.terms) == 1 and p.terms[0][1] == stride and p.off in (start, start - stride * low):
                shift = f" + {(p.off - start) // stride + low}" if (p.off - start) // stride + low else ""
                return f"{called(start)}[{p.terms[0][0].text}{shift}]", element
            if not p.terms and start <= p.off < start + sizeof(t) and size < 4:
                return f"{called(start)}[{(p.off - start) // stride + low}]", element
        return None

    def string_array(self, name, t, stride, low, p, start, size):
        """An element of an array of strings, or a character of one."""
        element = re.sub(r"^array\[.*?\] of ", "", t)
        outer = [e for e, f in p.terms if f == stride]
        chars = [e for e, f in p.terms if f == 1]
        if len(outer) != 1 or len(outer) + len(chars) != len(p.terms) or not -stride < p.off - start < stride:
            return None
        text = f"{name}[{outer[0].text}{f' + {low}' if low else ''}]"
        if chars or p.off != start:
            k = p.off - start
            index = " + ".join([c.text for c in chars] + ([str(k)] if k else []))
            return f"{text}[{index}]", "char"
        return text, element

    def local_array(self, p, size, default):
        """An array among the local variables: its extent is known after the first pass, from its neighbours."""
        e, stride = p.terms[0]
        size = stride if stride > 4 else size
        self.array_bases[p.off] = (stride, min(size, stride) if size < 4 else stride)
        for start, (t, step, low) in self.u.arrays.get(self.label, {}).items():
            if step == stride and p.off in (start, start - stride * low):
                self.vars[start] = t
                name = ROUTINES.get(self.label + ".names", {}).get(start, self.default_name(start))
                shift = f" + {(p.off - start) // stride + low}" if (p.off - start) // stride + low else ""
                return f"{name}[{e.text}{shift}]", re.sub(r".* of ", "", t)
        return f"{self.default_name(p.off)}[{e.text}]", default

    def find_arrays(self):
        found = {}
        taken = {o for o in self.vars if o not in self.array_bases} | set(self.temps)
        for base, (stride, size) in self.array_bases.items():
            low = 0 if base in self.direct else 1
            start = base + low * stride
            above = min([o for o in taken | {b for b in self.array_bases if b > base} if o > start] + [0])
            t = f"string[{stride - 1}]" if stride > 2 and size == stride else {1: "byte", 2: "word"}.get(size, "byte")
            count = max((above - start) // stride, 1)
            found[start] = (f"array[{low}..{low + count - 1}] of {t}", stride, low)
        return found

    def unknown_global(self, p, size, default):
        """A variable or table with no name yet: called by its address and declared from the way it is used."""
        name = f"g_{p.off & 0xFFFF:04X}"
        if not p.terms:
            if size < 4 or name not in self.u.declared:
                old = self.u.declared.get(name)
                if old in (None, "byte") or old == "pointer" and size < 4:
                    self.u.declared[name] = default if size < 4 else "byte"
            t = self.u.declared[name]
            return name, t if size < 4 or t.startswith("string") else default
        terms = sorted(p.terms, key=lambda t: -t[1])
        strides, index = [f for _, f in terms], [e.text for e, _ in terms]
        size = min(size, strides[-1]) if size < 4 else strides[-1]
        text = self.u.elements.get(name)
        if text or size >= 3:
            unit_type = text or f"string[{size - 1}]"
            size = strides[-1]
        else:
            unit_type = {1: "byte", 2: "word"}[size]
        if any(a % b for a, b in zip(strides, strides[1:] + [size])):
            return f"{name}???[{self.terms(p)}]", default
        bounds = ["0..255" if len(strides) == 1 and size < 3 else "0..31"]
        bounds += [f"0..{a // b - 1}" for a, b in zip(strides, strides[1:])]
        if strides[-1] != size:
            bounds.append(f"0..{strides[-1] // size - 1}")
            index.append("0")
        self.u.declared.setdefault(name, f"array[{', '.join(bounds)}] of {unit_type}")
        return f"{name}[{', '.join(index)}]", unit_type

    def terms(self, p):
        return " + ".join(f"{e.wrap(2)}*{f}" if f != 1 else e.text for e, f in p.terms)

    def raw(self, p):
        return f"f_{p.off & 0xFFFF:02X}" + (f"[{self.terms(p)}]" if p.terms else "")

    def address(self, text):
        """[..] operand -> P"""
        m = re.fullmatch(r"(?:(?:byte|word|dword) )?\[(?:(?:byte|word) )?(?:(\w\w):)?(.*)\]", text)
        seg, inner = m[1], m[2]
        parts = re.findall(r"([+-]?)(\w+)", inner)
        off, reg = 0, None
        off = sum(int(t, 0) * (-1 if sign == "-" else 1) for sign, t in parts if re.fullmatch(r"0x[0-9a-f]+|\d+", t))
        for sign, t in parts:
            if re.fullmatch(r"0x[0-9a-f]+|\d+", t):
                pass
            elif t == "bp":
                reg = "bp"
            else:
                second = t if reg == "bp" else None
                reg = reg or t
                if second:
                    p = P("ss", (), 0).plus(self.reg(second))
                    return P("ss", p.terms, p.off + signed(off))
        if reg == "bp":
            return P("ss", (), signed(off))
        if reg is None:
            if seg == "es":
                es = self.s.regs.get("es")
                return P(f"mem[{es.text if isinstance(es, E) else es}]", (), off)
            return P("ds", (), off)
        value = self.s.regs.get(reg)
        if isinstance(value, P):
            return P(value.base, value.terms, value.off + signed(off), value.record, None, value.seg)
        if value is None:
            return P(f"?{reg}", (), off)
        t, c = value.linear()
        if seg == "ss" and value.type == "link":
            return P(value.text, (), signed(off))
        return P("ds", t, (c + off) & 0xFFFF)

    # ---- registers
    def reg(self, r):
        if r in ("ax", "al", "dx") and self.s.pending is not None and r != "dx":
            self.s.pending = None
        v = self.s.regs.get("ax" if r == "al" else r)
        return v if v is not None else E(f"?{r}")

    def set(self, r, v):
        if r in ("ax", "al"):
            self.flush()
        self.s.regs["ax" if r == "al" else r] = v

    def flush(self):
        if self.s.pending is not None:
            text, self.s.pending = self.s.pending, None
            self.say(text)

    def say(self, text):
        if TOUCHED and isinstance(text, str):
            text = f"{{temp {' '.join(str(o) for o in sorted(set(TOUCHED)))}}}" + text
            TOUCHED.clear()
        self.s.out.append(text)

    def value(self, operand, size=2):
        if re.fullmatch(r"-?(0x[0-9a-f]+|\d+)", operand):
            return constant(int(operand, 0))
        if "[" in operand:
            p = self.address(operand)
            text, t = self.place(p, 1 if operand.startswith("byte") else 2)
            if t.startswith("string"):
                return E(f"length({text})", 1, "byte")
            return E(text, 1, t)
        if operand in ("bl", "cl", "dl"):
            return self.reg(operand[0] + "x")
        if operand.startswith("OFS"):
            return P("cs", (), 0, "", None, operand[operand.index("k_") + 2:-1])
        return self.reg(operand)

    def literal(self, e: E, other_type):
        """Give a constant the look of the type it is used with."""
        if e.const is None:
            return e.text
        v = e.const & 0xFF if SIZES.get(other_type) == 1 else e.const
        if other_type == "char":
            return character(v)
        if other_type == "boolean" and v < 2:
            return ("false", "true")[v]
        if other_type == "shortint" and v > 127:
            return str(v - 256)
        if other_type == "integer" and v > 0x7FFF:
            return str(v - 0x10000)
        return num(v)

    # ---- instructions
    def step(self, i):
        """Execute a straight-line instruction."""
        _, op, args = self.code[i]
        a = [x.strip() for x in re.split(r",\s*(?![^(]*\))", args)] if args else []
        s = self.s
        if op in ("nop", "cld"):
            return
        if op == "mov":
            d, src = a
            if d in ("es",):
                s.regs["es"] = self.reg(src)
            elif d == "dh" or d == "ah":
                s.regs["note"] = args
            elif d in ("ax", "al", "bx", "bl", "cx", "cl", "dx", "dl", "di", "si"):
                r = {"bl": "bx", "cl": "cx", "dl": "dx"}.get(d, d)
                if src in ("ds", "es", "ss", "cs"):
                    v = ("seg", src, s.regs.get("di"))
                elif src == "sp":
                    v = E("?sp")
                elif src in ("bl", "cl", "dl"):
                    v = self.reg({"bl": "bx", "cl": "cx", "dl": "dx"}[src])
                else:
                    v = self.value(src)
                    if d == "di" and src == "word [bp+4]" and self.nested:
                        v = E("outer " + self.u.parents[self.label], 1, "link")
                    elif d == "di" and src == "word [ss:di+4]":
                        up = self.s.regs.get("di")
                        if isinstance(up, E) and up.type == "link" and up.text[6:] in self.u.parents:
                            v = E("outer " + self.u.parents[up.text[6:]], 1, "link")
                self.set(r, v)
            elif "[" in d:
                self.store(i, d, src)
            return
        if op == "movseg":
            self.set(a[0], ("seg", a[1], None))
            return
        if op in ("les", "lds"):
            if a[0] == "ax":
                text, t = self.place(self.address(a[1]), 4)
                self.set("ax", E(text, 1, "longint"))
                s.regs["es"] = ("hi", E(text, 1, "longint"))
                return
            p = self.address(a[1])
            self.set(a[0], self.pointer(p))
            return
        if op == "lea":
            p = self.address(a[1])
            self.set(a[0], P(p.base, p.terms, p.off, p.record, None, "ss"))
            return
        if op == "push":
            x = a[0]
            if x in ("es", "ss", "ds", "cs"):
                s.stack.append(("seg", x))
            elif x == "di" and s.stack and isinstance(s.stack[-1], tuple) and s.stack[-1][0] == "seg":
                seg = s.stack.pop()[1]
                v = s.regs["di"]
                if isinstance(v, E):
                    t, c = v.linear()
                    v = P("ds", t, c)
                elif seg == "ss" and v.base == "ss" and not v.terms and v.off < 0:
                    pass
                s.stack.append(v)
            elif x == "bp":
                s.stack.append(("link", self.label))
            elif x == "word [bp+4]" and self.nested:
                s.stack.append(("link", self.u.parents[self.label], E("p4")))
            elif x == "word [ss:di+4]" and isinstance(s.regs.get("di"), E) and s.regs["di"].type == "link":
                up = self.u.parents.get(s.regs["di"].text[6:])
                s.stack.append(("link", up, self.value(x)) if up else self.value(x))
            else:
                byte = x == "ax" and self.last_byte
                v = self.reg(x) if "[" not in x else self.value(x)
                s.stack.append(("byte", v) if byte else v)
            return
        if op == "pop":
            v = s.stack.pop() if s.stack else E("?pop")
            if isinstance(v, tuple) and v[0] == "byte":
                v = v[1]
            self.set(a[0], v)
            return
        if op in ("callf", "call"):
            self.call(a[-1])
            return
        if op == "xor" and a == ["ah", "ah"]:
            v = s.regs.get("ax")
            if isinstance(v, E) and v.type == "boolean":
                s.regs["ax"] = E(f"byte({v.text})", 1, "byte")
            elif isinstance(v, E) and v.type == "shortint":
                s.regs["ax"] = E(f"byte({v.text})", 1, "byte")
        if op == "xor" and a[0] == a[1]:
            if a[0] in ("ax", "dx", "bx", "cx", "si"):
                self.set(a[0], ("hi", s.regs.get("ax")) if a[0] == "dx" else constant(0))
            return
        if op == "cbw":
            v = self.reg("al")
            owner, at, text = getattr(self, "last_outer", ("", 0, ""))
            if text and v.text == text and v.type in ("boolean", "byte", "shortint") and at != self.u.result_offsets.get(owner):
                if at < 0:
                    self.u.outer.setdefault(owner, {})[at] = "shortint"
                else:
                    self.u.signed.setdefault(owner, set()).add(at)
                    self.u.params.setdefault(owner, {})[at] = "shortint"
                v = E(v.text, 1, "shortint")
            off = self.offset_of(v.text)
            if off > 0 and v.type in ("boolean", "byte", "shortint"):
                self.u.signed.setdefault(self.label, set()).add(off)
                self.u.params.setdefault(self.label, {})[off] = "shortint"
                v = E(v.text, 1, "shortint")
            if v.type == "boolean" and (not re.fullmatch(r"\w+", v.text) or v.text in self.u.names.values()):
                v = E(f"shortint({v.text})", 1, "shortint")
            elif self.offset_of(v.text) < 0 and self.offset_of(v.text) in self.vars:
                self.vars[self.offset_of(v.text)] = "shortint"
                v = E(v.text, 1, "shortint")
            elif v.type != "shortint" and v.const is None:
                self.u.notes.add(f"cbw {self.label} {v.text}")
            s.regs["ax"] = v
            return
        if op == "cwd":
            v = s.regs.get("ax")
            if isinstance(v, E) and v.type == "word":
                self.signed_value(v)
            s.regs["dx"] = ("hi", s.regs.get("ax"))
            return
        if op in ARITH and a[0] in ("ax", "al", "di", "dx", "cx", "bx"):
            if op == "add" and a[0] == "di":
                v = s.regs["di"]
                e = self.value(a[1])
                if isinstance(v, E) and v.type == "link":
                    s.regs["di"] = P(v.text, (), 0).plus(e)
                elif isinstance(v, P):
                    s.regs["di"] = v.plus(e)
                else:
                    t1, c1 = v.linear()
                    t2, c2 = e.linear()
                    s.regs["di"] = E(f"{v.text} + {e.text}", 3, "word", (t1 + t2, c1 + c2))
                return
            x, y = self.reg(a[0]), self.value(a[1])
            if op == "or" and a[0] == a[1]:
                if x.const in (0, 1) and a[0] == "al":
                    x = E(("false", "true")[x.const], 1, "boolean")
                if a[0] == "al" and isinstance(x, E) and x.type in ("byte", "word") and self.called(i):
                    x = E(x.text, x.prec, "boolean")
                    self.u.results[self.code[i - 1][2].split(", ")[-1][2:]] = "boolean"
                s.flags = ("cmp", x, constant(0))
                s.regs["ax"] = x
                return
            if isinstance(x, tuple):
                return
            if op == "add" and isinstance(y, E) and x.lin and y.lin and len(x.lin[0]) == len(y.lin[0]) == 1 \
                    and x.lin[0][0][0].text == y.lin[0][0][0].text and x.lin[1] == y.lin[1] == 0:
                inner, f = x.lin[0][0][0], x.lin[0][0][1] + y.lin[0][0][1]
                self.set(a[0], E(f"{inner.wrap(2)} * {f}", 2, "word", (((inner, f),), 0)))
                return
            t = "longint" if "longint" in (x.type, getattr(y, "type", "")) else "word"
            if op == "add" and getattr(y, "const", None) is not None and y.const > 0xFF00:
                y = E(f"({y.const - 0x10000})", 1, "word", None, y.const)
            if op == "xor" and x.type == "boolean" == getattr(y, "type", ""):
                self.set(a[0], E(f"{x.wrap(2)} xor {y.wrap(2)}", 3, "boolean"))
                return
            v = binary(ARITH[op], x, y if isinstance(y, E) else E("?"), op != "add", t)
            self.set(a[0], v)
            return
        if op in ("adc", "sbb"):
            return
        if op in ("add", "sub", "inc", "dec") and "[" in a[0]:
            text, t = self.place(self.address(a[0]), 1 if a[0].startswith("byte") else 2)
            if t.startswith("string"):
                text += "[0]"
            word = "inc" if op in ("inc", "add") else "dec"
            extra = ""
            if len(a) > 1:
                extra = ", " + self.value(a[1]).text
            self.emit(f"{word}({text}{extra})")
            return
        if op in ("inc", "dec"):
            v = self.reg(a[0])
            one = constant(1)
            self.set(a[0], binary("+" if op == "inc" else "-", v, one, op == "dec", v.type))
            return
        if op in ("shl", "shr"):
            v = self.reg(a[0])
            by = constant(1) if a[1] == "1" else self.reg("cx")
            if op == "shl" and by.const is not None:
                f = 1 << by.const
                inner, g = (v.lin[0][0] if v.lin and len(v.lin[0]) == 1 and v.lin[1] == 0 else (v, 1))
                inner = E(f"ord({inner.text})", 1, "byte") if inner.type == "char" else inner
                self.set(a[0], E(f"{inner.wrap(2)} * {f * g}", 2, "word", (((inner, f * g),), 0)))
            elif a[0] == "al" and a[1] == "1":
                s.flags = ("odd", v)
            else:
                self.set(a[0], binary(op, v, by))
            return
        if op in ("mul", "imul"):
            v, by = self.reg("ax"), self.value(a[0])
            v = E(f"ord({v.text})", 1, "byte") if v.type == "char" else v
            if by.const is not None:
                self.set("ax", E(f"{v.wrap(2)} * {num(by.const)}", 2, "word", (((v, by.const),), 0)))
            else:
                self.set("ax", binary("*", v, by, False))
            return
        if op in ("div", "idiv"):
            v, by = self.reg("ax"), self.value(a[0])
            self.set("ax", binary("div", v, by))
            s.regs["dx"] = binary("mod", v, by)
            return
        if op == "xchg" and set(a) == {"ax", "dx"}:
            s.regs["ax"], s.regs["dx"] = s.regs.get("dx"), s.regs.get("ax")
            return
        if op == "not":
            if isinstance(self.reg(a[0]), tuple):
                return
            self.set(a[0], E("not " + self.reg(a[0]).wrap(1), 1.5))
            return
        if op == "abs":
            self.set("ax", E(f"abs({self.reg('ax').text})", 1, "integer"))
            return
        if op == "neg":
            self.set(a[0], E("-" + self.reg(a[0]).wrap(1), 3))
            return
        if op == "cmpl":
            x = self.reg("ax")
            y = self.reg("cx") if a[1] == "cx" else self.value(a[1])
            s.flags = ("cmp", x, y if a[1] == "cx" else E(y.text, y.prec, "longint", None, y.const))
            return
        if op in ("addl", "subl", "clearl"):
            p = self.address(a[0])
            text, _ = self.place(p, 4)
            if p.base == "ss" and p.off < 0:
                self.frame(p.off, "longint")
            by = "" if op == "clearl" or a[1] == "1" else ", " + self.value(a[1]).text
            self.emit(f"{text} := 0" if op == "clearl" else f"{'inc' if op == 'addl' else 'dec'}({text}{by})")
            return
        if op == "cmp":
            if a[0] not in ("ax", "al") and a[1] not in ("ax", "al"):
                self.flush()
            x, y = self.value(a[0]), self.value(a[1])
            if a[0] in ("ax", "al"):
                s.regs["ax"] = x
            s.flags = ("cmp", x, y, a[0] in ("ax", "al") and getattr(y, "const", None) is not None)
            return
        self.emit(f"??? {op} {args}")

    last_byte = False

    def signed_value(self, v):
        """A word that is widened with its sign, or compared as a signed one, was declared an integer."""
        name = re.match(r"\w+", v.text)
        if self.offset_of(v.text) < 0:
            self.vars[self.offset_of(v.text)] = "integer"
        elif re.fullmatch(r"g_[0-9A-F]{4}(\[.*\])?", v.text):
            t = self.u.declared.get(name[0])
            if t and t.endswith("word"):
                self.u.declared[name[0]] = t[:-4] + "integer"
        elif name:
            for lib in self.u.by_name.get(name[0], ()):
                if self.u.results.get(lib) == "word" and re.fullmatch(r"\w+(\(.*\))?", v.text):
                    self.u.results[lib] = "integer"

    def called(self, i):
        return self.code[i - 1][1] in ("call", "callf")

    def emit(self, text):
        self.flush()
        self.say(text)

    def pointer(self, p: P):
        """The address held in the pointer variable at p."""
        if p.base == "ss" and p.off in self.aliases:
            return self.aliases[p.off]
        if p.base == "ss" and p.off >= self.limit:
            return P(self.u.names.get(self.label) or f"f_{self.label}")
        if p.base == "ds" and not p.terms and p.off in POINTERS:
            return P(f"@{p.off:04X}")
        text, t = self.place(p, 4)
        kinds = {}
        if p.base == "ss":
            kinds = ROUTINES.get(self.label + ".types", {})
        elif p.base.startswith("outer"):
            kinds = ROUTINES.get(p.base[6:] + ".types", {})
        t = kinds.get(p.off, t) if kinds else t
        if p.base == "ss" or p.base.startswith("outer"):
            owner = self.label if p.base == "ss" else p.base[6:]
            if p.off > 0:
                self.u.pointers.setdefault(owner, {}).setdefault(p.off, "")
                t = ROUTINES.get(owner + ".pointers", {}).get(p.off) or self.u.pointers[owner][p.off] or t
        if t.startswith("ptr:"):
            return P("@" + t[4:])
        if p.off == 6 and METHODS.get(owner_label := self.label if p.base == "ss" else p.base[6:]):
            return P("self", (), 0, METHODS[owner_label], None, "with")     # the fields are in scope
        if t in RECORDS:
            return P(text, (), 0, t)
        if t == "pointer" and p.base != "ds":
            return P(text)
        return P(text if (p.base == "ss" or p.base.startswith("outer")) and p.off > 0 else text + "^")

    def store(self, i, d, src):
        p = self.address(d)
        size = 1 if d.startswith("byte") else 2
        raw = self.s.regs.get(src)
        if src in ("es", "ds") or (src == "dx" and isinstance(raw, tuple)):
            return                                  # the high half of a pointer or longint already stored
        after = self.code[i + 1] if i + 1 < len(self.code) else ("", "", "")
        if after[1] == "mov" and after[2].endswith("], ds") and p.base == "ss" and isinstance(raw, E):
            terms, c = raw.linear()                 # a record or array element of the data segment
            raw = P("ds", tuple(terms), c & 0xFFFF)
        if src == "di" and isinstance(raw, P) and p.base == "ss":
            text, t = self.whole(raw) or self.place(raw)
            record = raw.record if raw.record and not raw.terms and not raw.off else t if t in RECORDS else ""
            self.temps.add(p.off)
            self.aliases[p.off] = P(text, (), 0, record, None, "with") if record else P(text)
            self.emit(f"{{with {p.off}}} with {text} do")
            return
        if isinstance(raw, tuple) and raw and raw[0] == "seg":
            self.emit(f"??? {d} := segment")
            return
        if isinstance(raw, P):
            text, _ = self.place(p, 4)
            self.emit(f"{text} := @{self.place(raw)[0]}")
            self.s.regs.pop(src, None)
            return
        if src == "ax" and isinstance(raw, E) and raw.const and isinstance(self.s.regs.get("dx"), tuple) \
                and self.s.regs["dx"][:2] == ("seg", "ds") \
                and self.code[i + 1][2].endswith(", dx"):
            self.emit(f"{self.place(p, 4)[0]} := @{self.place(P('ds', (), raw.const), 4)[0]}")
            return
        v = self.reg("ax" if src in ("ax", "al") else {"bl": "bx", "cl": "cx", "dl": "dx"}.get(src, src)) \
            if re.fullmatch(r"[abcd][xl]", src) else self.value(src)
        if isinstance(v, tuple):
            self.emit(f"??? {d} := {v}")
            return
        if isinstance(v, P):
            v = E("@" + self.place(v)[0])
        text, t = self.place(p, size)
        if p.base == "ss" and not p.terms and p.off < 0 and v.type == "boolean" and t in ("byte", "word"):
            t = v.type
            self.frame(p.off, t)
        if p.base == "ss" and p.off == self.result and v.type == "char":
            self.u.results[self.label] = "char"
        if p.base.startswith("outer") and v.type == "boolean" and t == "byte":
            t = "boolean"
            self.frame(p.off, t, p.base[6:])
        if t in PACKED and v.type not in PACKED:
            text = f"word({text})" if size == 2 else f"longint({text})"
        elif v.type in PACKED and t not in PACKED:
            v = as_word(v)
        value = self.literal(v, t)
        if t.startswith("string"):
            if v.const != 0:
                text, value = f"{text}[0]", character(v.const) if v.const else f"chr({v.text})"
            else:
                value = "''"
        if t == "shortint" and v.type == "boolean":
            value = f"shortint({v.text})"
        if t == "boolean" and v.type in ("byte", "shortint") and v.const is None:
            value = f"boolean({v.text})"
        elif t in ("byte", "word") and v.type == "char":
            value = f"ord({v.text})"
        elif t == "byte" and v.type == "boolean":
            value = f"byte({v.text})"
        elif t == "char" and v.type in ("byte", "shortint", "word") and v.const is None:
            value = f"chr({v.text})"
        follows = self.code[i + 1] if i + 1 < len(self.code) else ((), "", "")
        if v.type == "longint" and p.base == "ss" and p.off < 0 and follows[1] == "mov" and follows[2].endswith(", dx"):
            self.frame(p.off, "longint")
        self.emit(f"{text} := {value}")

    # ---- calls
    def text_of(self, item, kind=""):
        if isinstance(item, E) and (item.type in PACKED) != (kind in PACKED):
            item = as_word(item) if item.type in PACKED else E(f"{kind}({item.text})", 1, kind)
        if isinstance(item, tuple):
            if item[0] == "byte":
                if kind == "shortint" and item[1].type == "boolean":
                    return f"shortint({item[1].text})"
                return self.literal(item[1], kind or "byte")
            if item[0] == "hi":
                return "?hi"
            if item[0] == "link":
                return item[2].text if len(item) > 2 else "?link"
            return "?" + str(item[0])
        if isinstance(item, E) and item.type == "char" and kind in ("byte", "word") and item.const is None:
            return f"ord({item.text})"
        if isinstance(item, P):
            if item.base == "cs":
                return self.u.constant_text(item.seg)
            if item.base == "ds" and item.content is None and len(item.terms) == 1 and item.terms[0][1] > 4:
                self.note_string(item)
            if item.content is None and (whole := self.whole(item)):
                return whole[0]
            return self.place(item)[0]
        return self.literal(item, kind)

    def array_name(self, item, length):
        """The name of a global array that is copied completely."""
        if isinstance(item, P) and item.base == "ds" and not item.terms and item.content is None:
            for low, high, name, dims, t in GLOBALS:
                if dims and item.off == low and high - low == length:
                    return name
        return None

    def call(self, target):
        s = self.s
        lib = target[2:]
        st = s.stack
        name = self.u.names.get(lib, "") or f"f_{lib}"
        near_far = st and st[-1] == ("seg", "cs")
        if near_far:
            st.pop()
        self.flush()
        text = lambda k=1: self.text_of(st[-k])
        if lib in ("23E4_062A", "23E4_06B7", "23E4_072F") and st:
            self.note_string(st[-1])
        if lib == "23E4_062A":                      # temp := s
            v = text(); st.pop(); st[-1] = temporary(st[-1], v); return
        if lib == "23E4_06B7":
            v = text(); st.pop(); st[-1] = temporary(st[-1], f"{st[-1].content} + {v}"); return
        if lib == "23E4_075A":
            x = st.pop(); e = x[1] if isinstance(x, tuple) and x[0] == "byte" else x
            v = self.text_of(x, "char")
            if isinstance(e, E) and e.const is None and e.type != "char":
                v = f"chr({v})"
            st[-1] = temporary(st[-1], v); return
        if lib == "23E4_0676":
            n, i, v = text(1), text(2), text(3); del st[-3:]; st[-1] = temporary(st[-1], f"copy({v}, {i}, {n})"); return
        if lib == "23E4_192A":
            v = text(); st.pop(); st[-1] = temporary(st[-1], f"paramstr({v})"); return
        if lib == "23E4_0644":
            limit, dest, src = st[-1], st[-2], st[-3]
            for x in (dest, src):
                self.note_string(x, limit.const if x is dest else None)
            value = self.text_of(src)
            del st[-3:]
            if dest.base == "ss" and not dest.terms:
                if not s.out and isinstance(src, P) and re.fullmatch(r"p[0-9A-F]+|\w+", value) and src.base != "ss" and not src.terms \
                        and dest.off < 0 and src.content is None and self.is_param(value):
                    self.string_params[value] = (dest.off, limit.const)
                    self.vars.pop(dest.off, None)
                    ROUTINES.setdefault(self.label + ".names", {})[dest.off] = value
                    ROUTINES.setdefault(self.label + ".types", {})[dest.off] = f"string[{limit.const}]"
                    return
                self.frame(dest.off, f"string[{limit.const}]")
                self.vars.setdefault(dest.off, f"string[{limit.const}]")
            text = self.place(dest)[0]
            if text == self.u.names.get(self.label) or text == f"f_{self.label}":
                self.u.lengths[self.label] = limit.const
            self.emit(f"{text} := {value}")
            return
        if lib == "23E4_072F":
            b, a = text(1), text(2); del st[-2:]; s.flags = ("cmp", E(a), E(b)); return
        if lib in ("23E4_06E3",):
            b, a = text(1), text(2); del st[-2:]; self.result_call(f"pos({a}, {b})", "word"); return
        if lib == "23E4_0787":
            i, m, d, c = st[-1], st[-2], st[-3], st[-4]
            del st[-4:]; self.emit(f"insert({self.text_of(c)}, {self.text_of(d)}, {self.text_of(i)})"); return
        if lib == "23E4_07DB":
            n, i, d = text(1), text(2), text(3); del st[-3:]; self.emit(f"delete({d}, {i}, {n})"); return
        if lib == "23E4_025D":
            length = st[-1].const if isinstance(st[-1], E) else None
            d, a = (self.array_name(st[-k], length) or text(k) for k in (2, 3)); del st[-3:]; self.emit(f"{d} := {a}"); return
        if lib == "23E4_08DF":
            item, value = st[-1], st[-2]
            del st[-2:]
            v = value[1] if isinstance(value, tuple) else value
            box = self.u.constant_text(item.seg, True) if isinstance(item, P) and item.base == "cs" else self.text_of(item)
            if v.type == "char" and box[0] == "[":
                box = re.sub(r"\d+", lambda m: character(int(m[0])), box)
            s.flags = ("in", E(f"{v.wrap(3)} in {box}", 4, "boolean")); return
        if lib == "23E4_19B2":
            self.result_call(f"upcase({self.text_of(st.pop(), 'char')})", "char"); return
        if lib == "23E4_0279":
            a = self.reg("ax"); b = s.regs.get("cx"); self.set("ax", binary("*", a, b, False, "longint")); return
        if lib == "23E4_0294":
            a = self.reg("ax"); b = s.regs.get("cx"); self.set("ax", binary("div", a, b, True, "longint")); return
        if lib == "23E4_00D8":
            self.reg("ax"); self.emit("halt"); return
        if lib == "23E4_12F6":
            limit, dest, width, low = st[-1], st[-2], st[-3], st[-4]
            del st[-5:]
            width = "" if getattr(width, "const", 0) == 0 else f": {self.text_of(width)}"
            if dest.base == "ss" and not dest.terms:
                self.frame(dest.off, f"string[{limit.const}]")
                self.vars[dest.off] = f"string[{limit.const}]"
            self.emit(f"str({self.text_of(low)}{width}, {self.place(dest)[0]})")
            return
        if lib == "23E4_0207":
            self.result_call("ioresult", "word"); return
        size, far = self.u.returns.get(lib, (0, True))
        known = ROUTINES.get(lib + ".params")
        args, taken, kinds = [], 0, []
        while taken < size and st:
            item = st.pop()
            if isinstance(item, tuple) and item[0] == "link" and not args and not far:
                self.u.parents.setdefault(lib, item[1])
                taken += 2
                args.append(None)
                continue
            if isinstance(item, P):
                args.append(item); taken += 4; kinds.append("p")
            else:
                if isinstance(item, E) and st and isinstance(st[-1], tuple) and st[-1][0] == "hi":
                    st.pop(); args.append(item); taken += 4; kinds.append("l")
                elif isinstance(item, E) and st and isinstance(st[-1], tuple) and st[-1][0] == "seg" and len(st[-1]) > 2:
                    st.pop(); args.append(item); taken += 4; kinds.append("a")
                else:
                    args.append(item); taken += 2; kinds.append("b" if isinstance(item, tuple) and item[0] == "byte" else "w")
        off = 6 if far else 4
        target = ""
        if lib in METHODS and args and isinstance(args[0], P):
            it = args.pop(0)                        # the object comes last
            kinds.pop(0)
            off += 4
            if it.seg != "with" or it.off or it.terms:
                target = ((self.whole(it) or self.place(it))[0]) + "."
        for x in args:                              # last argument first: tell the callee's parameters their types
            if isinstance(x, P):
                whole = self.whole(x) if x.content is None and x.base != "cs" else None
                given = ROUTINES.get(lib + ".pointers", {}).get(off)
                t = given if given else whole[1] if whole else self.place(x)[1] if x.content is None and x.base != "cs" else "string"
                known_as = self.u.pointers.setdefault(lib, {})
                if t in RECORDS or not known_as.get(off):
                    known_as[off] = t
                off += 4
            else:
                t = x[1].type if isinstance(x, tuple) and x[0] == "byte" else x.type if isinstance(x, E) else ""
                if off in ROUTINES.get(lib + ".types", {}):
                    pass
                elif t in ("boolean", "char", "shortint", "longint", "point", "cell") and off not in self.u.signed.get(lib, ()):
                    self.u.params.setdefault(lib, {})[off] = t
                if isinstance(x, E):
                    self.u.wide.setdefault(lib, set()).add(off)
                off += 4 if t == "longint" else 2
        args = [x for x in args if x is not None][::-1]
        kinds = kinds[::-1]
        self.u.usage.setdefault(lib, {}).setdefault("".join(kinds), 0)
        self.u.usage[lib]["".join(kinds)] += 1
        if not known and lib in self.u.params:
            offs, o = [], (6 if far else 4) + (4 if lib in METHODS else 0)
            for x in [x for x in reversed(args)]:
                offs.append(o)
                o += 4 if isinstance(x, P) or isinstance(x, E) and x.type == "longint" else 2
            if not far and lib in self.u.parents:
                offs = [o + 2 for o in offs]
            known = [self.u.params[lib].get(o, "") for o in reversed(offs)]
        texts = [self.text_of(x, (known or [""] * 99)[n] if known and n < len(known) else "") for n, x in enumerate(args)]
        call = target + name + (f"({', '.join(texts)})" if texts else "")
        if lib in self.u.string_functions:
            if st and isinstance(st[-1], P):
                st[-1] = temporary(st[-1], call)
            else:
                self.emit(call + " {??? string result}")
            return
        self.result_call(call, ROUTINES.get(lib + ".result") or self.u.results.get(lib, "word"))

    def note_string(self, p, length=None):
        if isinstance(p, P) and p.base == "ds" and p.content is None:
            name = f"g_{p.off & 0xFFFF:04X}"
            if p.terms:
                self.u.elements.setdefault(name, f"string[{min(f for _, f in p.terms) - 1}]")
            elif name in self.u.declared and (length or not self.u.declared[name].startswith("string")):
                self.u.declared[name] = f"string[{length or 255}]"

    def is_param(self, text):
        return True

    def result_call(self, text, type):
        self.flush()
        self.s.regs["ax"] = E(text, 1, type)
        self.s.regs["dx"] = ("hi", E(text, 1, type))
        self.s.pending = text

    # ---- conditions
    def condition(self, op):
        f = self.s.flags
        if op in ("jb", "jae") and f and f[0] == "odd":
            return E(f"odd({f[1].text})" if op == "jb" else f"not odd({f[1].text})", 1.5, "boolean")
        if f is None:
            return E(f"???{op}", 1, "boolean")
        if f[0] == "in":                            # ZF set means not a member
            return f[1] if op == "jne" else E(f"not ({f[1].text})", 1.5, "boolean")
        x, y = f[1], f[2]
        rel = JCC[op]
        if isinstance(x, tuple) or isinstance(y, tuple):
            return E(f"???{op} {x} {y}", 4, "boolean")
        x, y = as_word(x), as_word(y)
        if x.type == "char" and y.const is None and y.type != "char":
            x = E(f"ord({x.text})", 1, "byte")
        elif y.type == "char" and x.type != "char" and x.const is None:
            y = E(f"ord({y.text})", 1, "byte")
        if x.type == "boolean" and y.type in ("shortint", "byte") and y.const is None:
            y = E(f"boolean({y.text})", 1, "boolean")
        elif y.type == "boolean" and x.type in ("shortint", "byte") and x.const is None:
            x = E(f"boolean({x.text})", 1, "boolean")
        if x.type == "boolean" and y.const == 0 and rel in ("=", "<>"):
            return x if rel == "<>" else negate(x)
        if op in ("jg", "jl", "jge", "jle"):
            for e in (x, y):
                if e.type == "word":
                    self.signed_value(e)
                if e.type == "byte" and self.offset_of(e.text) < 0:
                    self.vars[self.offset_of(e.text)] = "shortint"
        if (m := re.fullmatch(r"length\((.*)\)", x.text)) and y.const == 0 and rel in ("=", "<>"):
            return relation(rel, m[1], "''")
        t = x.type if op not in ("jg", "jl", "jge", "jle") else {"byte": "shortint", "word": "integer"}.get(x.type, x.type)
        return relation(rel, x.wrap(3), self.literal(y, t) if y.const is not None else y.wrap(3))

    def condition_type(self, e, kind):
        if self.offset_of(e.text) < 0:
            self.vars[self.offset_of(e.text)] = kind

    def target(self, i):
        return self.at.get(self.code[i][2][2:], None)

    def is_jcc(self, i):
        return self.code[i][1] in JCC

    def long_compare(self, i):
        """cmp dx,X / jg A / jl B / cmp ax,Y / jcc T  ->  the index of the last jump."""
        c = self.code
        if i + 4 < len(c) and c[i][1] == "cmp" and c[i][2].startswith("dx,") and [c[i + k][1] for k in (1, 2)] in (["jg", "jl"], ["jl", "jg"]):
            return i + 4
        return None

    def pure(self, i, hi):
        """Run on from i while no statement is produced. Returns the index of the next conditional jump, or None."""
        n = len(self.s.out)
        while i < hi:
            if i in self.loops_at:
                return None
            c = self.code[i]
            if (j := self.long_compare(i)) is not None:
                self.long_flags(i)
                return j
            if c[1] in JCC:
                m = self.materialize(i, hi)
                if m is None:
                    return i
                i = m
                continue
            if c[1] in ("jmp", "loop", "jcxz", "ret", "retf"):
                return None
            self.track(i)
            self.step(i)
            i += 1
            if len(self.s.out) != n:
                return None
        return None

    def track(self, i):
        _, op, args = self.code[i]
        if op == "mov" and args.startswith("al,"):
            self.last_byte = True
        elif args.startswith("ax") or op in ("cbw", "xor", "mul", "imul", "pop") or op == "les":
            if not (op == "push"):
                self.last_byte = False
        elif op in ("callf", "call"):
            self.last_byte = (ROUTINES.get(args.split(", ")[-1][2:] + ".result") or self.u.results.get(args.split(", ")[-1][2:], "word")) in ("byte", "char", "boolean", "shortint")

    def long_flags(self, i):
        c = self.code
        y = c[i][2].split(", ")[1]
        if y == "bx":
            y = self.s.regs.get("cx")
        elif "[" in y:
            y = self.value(c[i + 3][2].split(", ")[1])
            y = E(y.text, 1, "longint")
        else:
            y = self.value(c[i + 3][2].split(", ")[1])
        self.s.flags = ("cmp", self.reg("ax"), y)

    def materialize(self, i, hi):
        """A condition turned into a boolean in AL: returns the index after it."""
        got = self.chain(i, hi)
        if got is None:
            return None
        cond, p, q, state = got
        c = self.code
        if q is None or p + 2 != q or q + 1 >= len(c) or c[p][1] != "mov" or c[p + 1][1] != "jmp" or c[q][1] != "mov" \
                or not c[p][2].startswith("al, ") or not c[q][2].startswith("al, ") or self.target(p + 1) != q + 1:
            return None
        if any(i < (self.target(j) or 0) <= q for j in range(i) if c[j][1] in JCC or c[j][1] == "jmp"):
            return None                             # the last test of a longer condition
        a, b = c[p][2][4:], c[q][2][4:]
        if {a, b} != {"0", "1"}:
            return None
        self.s = state
        self.s.pending = None
        self.s.regs["ax"] = cond if a == "1" else negate(cond)
        self.last_byte = True
        return q + 1

    def chain(self, i, hi):
        """The condition that starts with the jump at i: (condition to go on at p, p, other exit q, state at p)."""
        saved, self.s = self.s, self.s.copy()
        nodes, best, start = [], None, i
        first = i
        while True:
            c = self.code[i]
            cond, t = self.condition(c[1]), self.target(i)
            nxt = i + 1
            if nxt < len(self.code) and self.code[nxt][1] == "jmp" and not self.code[nxt][0] and t is not None and t >= nxt + 1:
                other, pos = self.target(nxt), nxt + 1
            else:
                other, pos = nxt, nxt
            nodes.append([start, cond, t, other])
            starts = {n[0] for n in nodes[1:]}
            outside = {x for n in nodes for x in n[2:] if x not in starts and x != pos}
            if len(outside) <= 1:
                reduced = reduce_nodes(copy.deepcopy(nodes), pos, next(iter(outside), None))
                if reduced is not None:
                    best = (reduced, pos, next(iter(outside), None), self.s.copy())
            start = pos
            if any(l for l in self.code[pos][0]) and pos in self.loops_at if pos < len(self.code) else True:
                break
            j = self.pure(pos, hi)
            if j is None:
                break
            i = j
        self.s = saved
        return best

    # ---- structure
    def parse(self, lo, hi):
        """Statements of [lo, hi) as nested lists."""
        outer, self.s.out = self.s.out, []
        i = lo
        while i < hi:
            c = self.code[i]
            back = [j for j in range(i, hi) if (self.code[j][1] in JCC or self.code[j][1] == "jmp") and self.target(j) == i
                    and j < self.loops.get(i, len(self.code))]
            if back and i in self.loops and self.code[back[-1]][1] != "jmp" and back[-1] == self.loops[i] - 1:
                back = []                           # the two halves of one long jump
            if back:
                self.flush()
                i = self.loop(i, back[-1], hi)
                continue
            if c[1] == "jmp":
                self.flush()
                t = self.target(i)
                if t is not None and i + 1 < hi and t == i + 2 and self.code[i + 1][1] in ("inc", "dec"):
                    i = self.for_loop(i, hi)
                    continue
                if t is not None and t >= self.epilogue:
                    self.say("exit")
                else:
                    self.say(f"??? goto {c[2]}")
                i += 1
                continue
            if (j := self.long_compare(i)) is not None:
                self.long_flags(i)
                i = j
                c = self.code[i]
            if c[1] in JCC:
                m = self.materialize(i, hi)
                if m is not None:
                    i = m
                    continue
                f = self.s.flags
                if f and f[0] == "cmp" and len(f) > 3 and f[3] and self.is_case(i):
                    i = self.case(i, hi)
                    continue
                i = self.if_statement(i, hi)
                continue
            self.track(i)
            self.step(i)
            i += 1
        self.flush()
        out, self.s.out = self.s.out, outer
        return out

    def if_statement(self, i, hi):
        got = self.chain(i, hi)
        if got is None:
            self.say("??? " + self.condition(self.code[i][1]).text + " goto " + self.code[i][2])
            return i + 1
        cond, p, q, state = got
        out = self.s.out
        self.s = state
        self.s.out = out
        self.s.pending = None
        if q is None:
            self.say(f"if {cond.text} then")
            return p
        if q < p:
            self.say(f"??? until {cond.text}")
            return p
        if q > hi and q >= self.epilogue:
            self.say([f"if {negate(cond).text} then", ["exit"]])
            return p
        if q > hi:
            self.say(f"??? if not ({cond.text}) goto {self.code[q][0]}")
            return p
        end, body_end = q, q
        stop = self.code[q - 1]
        if stop[1] == "jmp" and q - 1 >= p and not self.is_jcc_pair(q - 1):
            e = self.target(q - 1)
            if e is not None and q <= e <= max(hi, q) and e > q - 1:
                end, body_end = e, q - 1
        if q - p == 1 and self.code[p][1] == "jmp" and self.target(p) is not None and self.target(p) >= self.epilogue and end == q:
            self.say([f"if {cond.text} then", ["exit"]])
            return q
        if q >= self.epilogue and end == q and self.code[p - 1][1] == "jmp" and (id(self.code), p - 1) in self.u.short and q > p and q == hi:
            self.say([f"if {negate(cond).text} then", ["exit"]])
            return p
        body = self.parse(p, body_end)
        if len(body) == 1 and isinstance(body[0], list) and re.sub(r"\{limit.*?\}", "", body[0][0]).startswith("for ") and end == q:
            m = re.match(r"(?:\{limit.*?\})?for (\S+) := (.*) (to|downto) (.*) do$", body[0][0])
            bound = m and re.fullmatch(r"(.*) (<=|>=) (.*)", cond.text)
            if bound and bound[1] == m[2] and bound[3] == m[4] and re.fullmatch(r"\$?\w+", m[4]) and m[4][0] in "$0123456789":
                self.say(body[0])
                return q
            last = cond.tree if cond.tree and cond.tree[0] == "and" else None
            if m and last and last[2].text in (f"{m[2]} <= {m[4]}", f"{m[2]} >= {m[4]}"):
                self.say([f"if {last[1].text} then", body])
                return q
            if bound and out and isinstance(out[-1], str) and out[-1].startswith(m[4] + " := "):
                limit = out.pop()[len(m[4]) + 4:]
                self.temps.add(self.offset_of(m[4]))
                self.say([f"{{limit {self.offset_of(m[4])}}}for {m[1]} := {m[2]} {m[3]} {limit} do", body[0][1]])
                return q
        node = [f"if {cond.text} then", body]
        if end != q:
            node += ["else", self.parse(q, end)]
        self.say(node)
        return end

    def offset_of(self, name):
        for o, n in ROUTINES.get(self.label + ".names", {}).items():
            if n == name:
                return o
        m = re.fullmatch(r"([p-sv-y])([0-9A-F]+)", name)
        return (-1 if m[1] in "vwxy" else 1) * int(m[2], 16) if m else 0

    def is_jcc_pair(self, j):
        """The jump at j is the second half of `jcc +; jmp far`."""
        return self.is_jcc(j - 1) and self.target(j - 1) == j + 1

    def is_case(self, i):
        reg = self.code[i - 1][2].split(",")[0]
        if self.code[i - 1][1] != "cmp" or reg not in ("ax", "al"):
            return False
        if self.code[i][1] in ("ja", "jg", "jbe", "jle"):
            return False
        t = self.target(i)
        if self.code[i][1] in ("je", "jae", "jge") and self.code[i + 1][1] == "jmp":
            t = self.target(i + 1)
        nxt = i + 1 if self.code[i][1] == "je" and self.code[i + 1][1] == "cmp" else t
        if self.code[i][1] in ("jb", "jl") and self.code[i + 1][1] == "cmp":
            return True
        if nxt is not None and nxt < len(self.code) and self.code[nxt][1] == "cmp" and self.code[nxt][2].startswith(reg + ","):
            return True
        load = self.code[i - 2]
        return load[1] == "mov" and load[2].startswith(reg + ", ") and "[" in load[2] and self.code[i - 1][2].count(",") == 1

    def case(self, i, hi):
        reg = self.code[i - 1][2].split(",")[0]
        selector = self.s.flags[1]
        self.s.pending = None
        kind = selector.type
        negative = False
        show = lambda v: v
        node, pos, end = [f"case {selector.text} of"], i - 1, None
        arms = []
        while True:
            labels = []
            while True:
                k = self.code[pos][2].split(", ")[1]
                op = self.code[pos + 1][1]
                negative = negative or op in ("jl", "jge")
                if op == "je" and self.code[pos + 2][1] == "cmp":
                    labels.append(show(k)); pos += 2; continue
                if op == "je":
                    labels.append(show(k)); body, nxt = pos + 3, self.target(pos + 2); break
                if op == "jne":
                    labels.append(show(k)); body, nxt = pos + 2, self.target(pos + 1); break
                if op in ("jae", "jge") and self.code[pos + 2][1] == "jmp" and self.code[pos + 3][1] == "cmp":
                    k2, op2 = self.code[pos + 3][2].split(", ")[1], self.code[pos + 4][1]
                    labels.append(f"{show(k)}..{show(k2)}")
                    if op2 in ("jbe", "jle") and self.code[pos + 5][1] == "jmp":
                        body, nxt = pos + 6, self.target(pos + 5); break
                    if op2 in ("jbe", "jle"):
                        pos += 5; continue
                    body, nxt = pos + 5, self.target(pos + 4); break
                if op in ("jb", "jl"):
                    k2, op2 = self.code[pos + 2][2].split(", ")[1], self.code[pos + 3][1]
                    labels.append(f"{show(k)}..{show(k2)}")
                    if op2 in ("jbe", "jle") and self.code[pos + 4][1] == "cmp":
                        pos += 4; continue
                    if op2 in ("jbe", "jle"):
                        body, nxt = pos + 5, self.target(pos + 4); break
                    body, nxt = pos + 4, self.target(pos + 3); break
                self.say(f"??? case label {op}")
                return pos + 2
            stop = self.code[nxt - 1]
            body_end = nxt
            if stop[1] == "jmp" and not self.is_jcc_pair(nxt - 1) and self.target(nxt - 1) >= nxt and (end is None or self.target(nxt - 1) == end):
                end, body_end = self.target(nxt - 1), nxt - 1
            arms.append([labels, self.parse(body, body_end)])
            if self.code[nxt][1] == "cmp" and self.code[nxt][2].startswith(reg + ", ") and nxt < hi and (end is None or nxt < end):
                pos = nxt
                continue
            break
        if negative and kind in ("word", "byte"):
            kind = {"word": "integer", "byte": "shortint"}[kind]
            for lib, n in self.u.names.items():
                if n == selector.text and lib in self.u.results:
                    self.u.results[lib] = kind
            self.condition_type(selector, kind)
        final = lambda v: "..".join(self.literal(constant(int(x, 0)), kind) for x in v.split(".."))
        node.append([[", ".join(final(v) for v in labels) + ":", body] for labels, body in arms])
        if end is not None and end > nxt:
            node += ["else", self.parse(nxt, min(end, hi))]
        self.say(node)
        return max(nxt, min(end or nxt, hi))

    def for_loop(self, i, hi):
        word = "to" if self.code[i + 1][1] == "inc" else "downto"
        name = self.place(self.address(self.code[i + 1][2]), 1 if self.code[i + 1][2].startswith("byte") else 2)[0]
        j = max(k for k in range(i + 2, hi) if self.code[k][1] in (*JCC, "jmp") and self.target(k) == i + 1)
        k = j - 1 if self.code[j][1] == "jne" else j - 2
        cmp = self.code[k]
        end = k
        a, b = cmp[2].split(", ")
        if a in ("ax", "al"):
            end = k - 1
        limit = self.literal(self.value(b), "word" if a in ("ax", "al") or "word" in a else "byte")
        first = self.s.out.pop() if self.s.out and isinstance(self.s.out[-1], str) and self.s.out[-1].startswith(name + " := ") else f"{name} := ???"
        body = self.parse(i + 2, end)
        self.say([f"for {first} {word} {limit} do", body])
        return j + 1

    def loop(self, i, j, hi):
        self.loops[i] = j
        self.loops_at.add(i)
        out = self.s.out
        try:
            if self.code[j][1] == "jmp" and not self.is_jcc_pair(j):
                saved, self.s = self.s, self.s.copy()
                self.loops_at.discard(i)
                k = self.pure(i, j)
                got = self.chain(k, j) if k is not None else None
                self.loops_at.add(i)
                if got and got[2] == j + 1:
                    cond, p, q, state = got
                    self.s = state
                    self.s.out = out
                    self.s.pending = None
                    self.say([f"while {cond.text} do", self.parse(p, j)])
                    return j + 1
                self.s = saved
                self.say(["repeat", self.parse(i, j), "until false"])
                return j + 1
            self.loops_at.discard(i)
            body = self.parse(i, j + 1)
            cond = "???"
            if body and isinstance(body[-1], str) and body[-1].startswith("??? until "):
                cond = body.pop()[10:]
            self.say(["repeat", body, f"until {cond}"])
            return j + 1
        finally:
            self.loops_at.discard(i)


    def result_type(self):
        t = self.vars.get(self.result) or self.u.results.get(self.label)
        byte = self.code[self.epilogue][2].startswith("al") if self.epilogue < len(self.code) else False
        known = self.u.results.get(self.label)
        if known in ("boolean", "integer", "char", "shortint", "longint"):
            return known
        return t if t and t != "word" else "byte" if byte and t != "boolean" else t or "word"

    def finish(self):
        self.u.lifters = getattr(self.u, "lifters", {})
        self.u.lifters[self.label] = self

    def lift(self):
        self.loops_at = set()
        i = 0
        while i < 3 and self.code[i][1] in ("push", "mov", "sub"):
            if self.code[i][1] == "sub" and not self.code[i][2].startswith("sp"):
                break
            if i == 0 and self.code[i][2] != "bp":
                break
            i += 1
        if self.code[2][1] != "sub":
            i = 2
        body = self.parse(i, self.epilogue)
        return body


def pointer_layout(base):
    key = base[1:]
    return POINTERS[key] if key in POINTERS else POINTERS[int(key, 16)]


def signed(v):
    v &= 0xFFFF
    return v - 0x10000 if v & 0x8000 else v


TOUCHED = []


def temporary(p, text):
    if isinstance(p, P) and p.base == "ss" and p.off < 0:
        TOUCHED.append(p.off)
    return P(p.base, p.terms, p.off, "", text, "")


TYPE_NAMES = {}                                     # record -> the name of its Pascal type, if not NAME_record


def as_word(e):
    """Small records and arrays are copied through a register; anything else needs a cast."""
    return E(f"word({e.text})", 1, "word") if e.type in PACKED else e


PACKED = ("point", "cell", "whole")


def relation(rel, x, y):
    return E(f"{x} {rel} {y}", 4, "boolean", None, None, ("rel", rel, x, y))


def negate(e: E):
    if e.tree and e.tree[0] == "rel":
        return relation(NEGATE[e.tree[1]], e.tree[2], e.tree[3])
    if e.tree:
        return logical("or" if e.tree[0] == "and" else "and", negate(e.tree[1]), negate(e.tree[2]))
    if e.text.startswith("not ") and e.prec == 1.5:
        inner = e.text[4:]
        return E(inner[1:-1] if inner[0] == "(" and inner[-1] == ")" else inner, 4 if inner[0] == "(" else 1, "boolean")
    return E(f"not {e.wrap(1)}", 1.5, "boolean")


def logical(op, a, b):
    p = 3 if op == "or" else 2
    return E(f"{a.wrap(p)} {op} {b.wrap(p)}", p, "boolean", None, None, (op, a, b))


def reduce_nodes(nodes, yes, no):
    """Merge tests [start, condition, target if true, target if false] into one that goes to yes when true."""
    while len(nodes) > 1:
        for k in range(len(nodes) - 1):
            a, b = nodes[k], nodes[k + 1]
            if any(b[0] in n[2:] for n in nodes if n is not a and n is not b):
                continue
            if a[2] == b[0] and a[3] in b[2:]:
                a[1], a[2], a[3] = negate(a[1]), a[3], a[2]
            if a[3] != b[0]:
                continue
            if a[2] == b[2]:
                merged = [a[0], logical("or", a[1], b[1]), b[2], b[3]]
            elif a[2] == b[3]:
                merged = [a[0], logical("and", negate(a[1]), b[1]), b[2], b[3]]
            else:
                continue
            nodes[k:k + 2] = [merged]
            break
        else:
            return None
    _, cond, t, f = nodes[0]
    if t == yes and f in (no, None) or f == no and t == yes:
        return cond
    if f == yes:
        return negate(cond)
    return None


def reuses(node, off):
    """Whether a statement puts another temporary where the pointer of a with-statement was, which ends that statement."""
    if isinstance(node, str):
        if t := re.match(r"\{temp ([^}]*)\}", node):
            if any(off - 256 < int(o) < off + 4 for o in t[1].split()):
                return True
        m = re.match(r"(?:\{temp [^}]*\})?\{(with|limit) (-?\d+)\}", node)
        return bool(m) and off - 4 < int(m[2]) < off + 4 and not (m[1] == "limit" and int(m[2]) == off - 2)
    return any(reuses(n, off) for n in node)


def render(body, depth=1):
    out, pad = [], "  " * depth
    k = 0
    while k < len(body):
        b = body[k]
        if isinstance(b, str):
            if m := re.match(r"(?:\{temp [^}]*\})?\{with (-?\d+)\} (with .*)", b):
                last = next((n for n in range(k + 1, len(body)) if reuses(body[n], int(m[1]))), len(body))
                inside = body[k + 1:last]
                if len(inside) == 1 and "{with" not in inside[0][:40]:
                    out += block(pad + m[2], inside, depth, ";")
                else:
                    out += [pad + m[2], pad + "begin", *render(inside, depth + 1), pad + "end;"]
                k = last
                continue
            out.append(pad + re.sub(r"\{temp [^}]*\}", "", b) + ";")
        elif b[0].startswith("case "):
            out.append(pad + b[0])
            for label, inner in b[1]:
                out += block(pad + "  " + label, inner, depth + 1, ";")
            if len(b) > 2:
                out.append(pad + "else")
                out += render(b[3], depth + 1)
            out.append(pad + "end;")
        elif b[0] == "repeat":
            out += [pad + "repeat", *render(b[1], depth + 1), pad + b[2] + ";"]
        elif len(b) == 4:
            out += block(pad + b[0], b[1], depth, "")
            if len(b[3]) == 1 and isinstance(b[3][0], list) and b[3][0][0].startswith("if "):
                inner = render(b[3], depth)
                out += [pad + "else " + inner[0].strip()] + inner[1:]
            else:
                out += block(pad + "else", b[3], depth, ";")
        else:
            out += block(pad + b[0], b[1], depth, ";")
        k += 1
    return out


def block(head, body, depth, end):
    inner = render(body, depth + 1)
    head = re.sub(r"\{limit -?\d+\}", "", head)
    pad = "  " * depth
    simple = len(body) == 1 and not (end == "" and isinstance(body[0], list) and re.sub(r"\{limit.*?\}", "", str(body[0][0])).startswith(("if ", "for ", "while ")))
    if simple and not (isinstance(body[0], str) and body[0].startswith("{with") and end == ""):
        if end == "" and inner[-1].endswith(";"):
            inner[-1] = inner[-1][:-1]
        return [head, *inner]
    if not body:
        return [head + (" begin end" + end)]
    return [head, pad + "begin", *inner, pad + "end" + end]


def find_points(unit, label):
    """Two bytes that are also used as one word are a position, x and y."""
    sizes = unit.touched.get(label, {})
    for off, used in sizes.items():
        if 2 in used and 1 in sizes.get(off + 1, ()) and 2 not in sizes.get(off + 1, ()) and off + 1 != unit.result_offsets.get(label):
            ROUTINES.setdefault(label + ".types", {}).setdefault(off, "point")
            if off > 0:
                unit.params.setdefault(label, {})[off] = "point"


def draft(unit: Unit, label: str):
    find_points(unit, label)
    for off, t in ROUTINES.get(label + ".types", {}).items():
        if off > 0 and isinstance(t, str) and not t.startswith(("ptr:", "string")) and t != "untyped":
            unit.params.setdefault(label, {})[off] = t
        if isinstance(t, tuple):                    # it may be used only by nested routines
            count, _, low, element = t
            unit.given.setdefault(label, {})[off] = f"array[{low}..{low + count - 1}] of {element}"
    lifter = Lifter(unit, label)
    body = render(lifter.lift())
    n, far = unit.returns[label]
    name = unit.names.get(label) or f"f_{label}"
    unit.frames[label] = dict(lifter.vars)
    if lifter.array_bases:
        unit.arrays[label] = lifter.find_arrays()
    if lifter.result is not None:
        unit.results[label] = ROUTINES.get(label + ".result") or lifter.result_type()
    lifter.finish()
    skip = {o for o in lifter.vars if o in lifter.temps or o in lifter.string_params or o == lifter.result}
    decl = [f"  v{-o:X}: {t};" for o, t in sorted(lifter.vars.items(), reverse=True) if o not in skip]
    frame = next((c[2] for c in lifter.code[:4] if c[1] == "sub" and c[2].startswith("sp")), "")
    head = f"{{ {label} {'far' if far else 'near'} ret {n} frame {frame[4:]} parent {unit.parents.get(label, '')} result {lifter.result} " \
           f"strings {lifter.string_params} temps {sorted(lifter.temps)} }}"
    return "\n".join([head, name, *(["var"] + decl if decl else []), "begin", *body, "end;"])


def declaration(unit, label):
    """The heading of a routine, from its frame and its calls."""
    lifter = unit.lifters[label]
    n, far = unit.returns[label]
    off, out = lifter.first + (2 if lifter.nested else 0), []
    params, pointers = unit.params.get(label, {}), {**unit.pointers.get(label, {}), **ROUTINES.get(label + ".pointers", {})}
    names = ROUTINES.get(label + ".names", {})
    end, kind = off + n - (2 if lifter.nested else 0), METHODS.get(label)
    if kind:
        off += 4                                    # Self
    while off < end:
        name = names.get(off, lifter.default_name(off))
        if name in lifter.string_params:
            out.append(f"{name}: string{lifter.string_params[name][1]}")
            off += 4
        elif off in pointers:
            t = pointers[off] or "???"
            if ROUTINES.get(label + ".types", {}).get(off) == "untyped":
                out.append(f"var {name}")
                off += 4
                continue
            out.append(f"var {name}: {TYPE_NAMES.get(t, t + '_record') if t in RECORDS else t.replace('[', '').replace(']', '')}")
            off += 4
        else:
            t = params.get(off, "word")
            if t == "byte" and off in unit.wide.get(label, ()):
                t = "word"
            out.append(f"{name}: {'word' if t == 'word_point' else t}")
            off += 4 if t in ("longint", "pointer") else 2
    result = unit.results.get(label)
    if label in unit.string_functions:
        result = f"string{unit.lengths.get(label, '')}"
    if result is None and label in ROUTINES.get("functions", ()):
        result = "word"
    name = unit.names.get(label) or f"f_{label}"
    head = ("function " if result else "procedure ") + (f"{TYPE_NAMES.get(kind, kind)}." if kind else "") + name + (f"({'; '.join(out[::-1])})" if out else "")
    return head + (f": {result}" if result else "") + ";"


def source(unit, seg):
    """The whole unit, nested routines inside their parents."""
    labels = sorted(l for l in unit.code if l.startswith(seg))
    children = {}
    for l in labels:
        children.setdefault(unit.parents.get(l) if unit.parents.get(l) in labels else None, []).append(l)

    def emit_routine(label, depth):
        lifter = unit.lifters[label]
        pad = "  " * depth
        lines = [f"{pad}{{ {label[5:]} }}", pad + declaration(unit, label)]
        strings = {off for off, _ in lifter.string_params.values()}
        temps = set(lifter.temps)
        skip = temps | strings | {lifter.result}
        types = {k: v for k, v in ROUTINES.get(label + ".types", {}).items() if isinstance(v, str)}
        outer = unit.outer.get(label, {})
        both = {**outer, **unit.given.get(label, {}), **lifter.vars, **{o: t for o, t in outer.items() if t in ("boolean", "char", "shortint", "integer")}, **types}
        local = [(o, t) for o, t in sorted(both.items(), reverse=True) if o not in skip and o < 0
                 and not any(q < o < q + sizeof(u) for q, u in both.items() if q < 0)]
        # what the frame holds between known variables was declared too, unless the compiler put it there
        known = sorted([(o, sizeof(t)) for o, t in local] + [(o, 4 if o in lifter.aliases else 2) for o in temps]
                       + [(o, sizeof(f"string[{n}]")) for o, n in lifter.string_params.values()]
                       + ([(lifter.result, 0)] if lifter.result else []), reverse=True)
        edge, gaps = 0, []
        for o, size in known:
            if o + size < edge and o != lifter.result:
                gaps.append((o + size, edge - o - size))
            edge = min(edge, o)
        frame = next((int(c[2][4:], 0) for c in lifter.code[:4] if c[1] == "sub" and c[2].startswith("sp")), 0)
        leas = [int(m[1], 0) for c in lifter.code if c[1] == "lea" and (m := re.search(r"\[bp-(\w+)\]", c[2]))]
        leas += [0x10000 - int(m[1], 0) for c in lifter.code if c[1] == "lea" and (m := re.search(r"\[bp\+(0xf\w+)\]", c[2]))]
        lowest = -min([o for o, _ in known] + [0])
        if frame - lowest > 1 and not any(x > lowest for x in leas):
            gaps.append((-frame, frame - lowest))
        rows = [(o, f"{ROUTINES.get(label + '.names', {}).get(o, lifter.default_name(o))}: {t.replace('[', '[')};") for o, t in local]
        rows += [(o, f"unused_{-o:X}: array[1..{n}] of byte;") for o, n in gaps if n > 0]
        if rows:
            lines += [pad + "var"] + [pad + "  " + text for _, text in sorted(rows, reverse=True)]
        for child in children.get(label, []):
            lines += [""] + emit_routine(child, depth + 1)
        body = render(Lifter(unit, label).lift(), 1)
        return lines + [pad + "begin"] + [pad + b for b in body] + [pad + "end;"]
    out = []
    for label in children[None]:
        out += emit_routine(label, 0) + [""]
    return "\n".join(out)


def stubs(unit, seg):
    """Headings for the routines of other units that are not recovered yet."""
    out = []
    for lib in sorted(unit.usage):
        if lib[:4] == seg or lib in RECOVERED or lib[:4] in ("23E4", "2382", "235C"):
            continue
        out.append(f"{{ {lib} {'far' if unit.returns[lib][1] else 'near'} }} {declaration(unit, lib) if lib in unit.lifters else lib}")
    return "\n".join(out)


def main(seg, *offsets):
    unit = Unit(seg)
    labels = list(unit.code) if offsets[:1] == ("source",) else [l for l in unit.code if l.startswith(seg)]
    for _ in range(6):                              # each pass finds more of the nesting and the types
        drafts = {}
        for label in labels:
            try:
                drafts[label] = draft(unit, label)
            except Exception as error:              # a draft tool: report and go on
                drafts[label] = f"{{ {label}: {type(error).__name__} {error} }}"
    if offsets[:1] == ("source",):
        print(source(unit, seg))
        print(stubs(unit, seg))
        print("{", "\n  ".join(sorted(n for n in unit.notes if n[4:8] == seg)), "}")
        return
    for label in labels:
        if not offsets or label[5:] in offsets:
            print(drafts[label], end="\n\n")
    if not offsets:
        print("{ callee: argument kinds }")
        for lib, use in sorted(unit.usage.items()):
            print("{", lib, unit.names.get(lib), use, "}")
