# opengoal2

A decompilation of *Goal (version 2)* (New Era Software, 1993): human-readable, compilable source recovered from
the owner-supplied `GOAL.EXE`, and a reproducible build that reconstructs a working DOS executable from it. The
method is that of matching decompilations and OpenRT3: the original is the oracle, and mixed builds stay
runnable while recovered source replaces generated source.

[goal2-archaeology](https://github.com/diegoami/goal2-archaeology) documents the game's behaviour,
[goal2](https://github.com/diegoami/goal2) and [goal2rust](https://github.com/diegoami/goal2rust) are modern
implementations. This repository repeats none of that; it uses their findings as leads, with provenance.

## State

`make build` reassembles all 726 discovered routines and produces an uncompressed `build/GOAL.EXE` whose load
image and relocations are byte-identical to the original's, and which runs in DOSBox. **It is reassembled,
not yet decompiled**: 752 of 185,216 image bytes come from hand-understood assembly, none from a high-level language. The rest is
generated. The author's units (144,080 bytes, texts included) and the data segment (31,600) are committed that way in `src/units/`.
The Borland run-time library (8,784 bytes) is not, so a clean checkout alone still cannot build the game. `make progress` prints the counts
([inventory/progress.json](inventory/progress.json)).

## Use

Needs Python 3.10+, NASM 2.16 and, for `make play`, `dosbox xvfb xdotool imagemagick`.

    make bootstrap      # Python packages in .venv
    make test           # public tests need no private file
    make fetch          # the owner's Drive copy into .cache/original (or put your own GOAL.EXE and GOAL.DAT there)
    make unpack         # image, relocations and entry state, checked against the original's own unpacking stub
    make analyze        # disassembly into src/units and build/gen (private)
    make build          # build/GOAL.EXE from src/ and build/gen
    make verify         # against the original, by routine and as a whole
    make play           # original and rebuilt in DOSBox with the same keys, screens compared
    make play-shifted   # the same with every segment moved, to show that segment references are symbolic

`python3 unpack.py GOAL.EXE [image.bin]` still decodes the image alone.

## Layout

| Path | What |
| --- | --- |
| `src/units/` | the author's units and the data segment as generated assembly; rewritten by `make analyze`, never edited |
| `src/asm/` | hand-understood sources; the first line of each names the range it replaces |
| `src/include/` | macros, names and the MZ header |
| `opengoal2/` | analysis and build tools |
| `inventory/` | routines, names (reused, with their source) and measured progress |
| `build/`, `.cache/` | private and generated; ignored |

[PLAN.md](PLAN.md) is the roadmap, [docs/toolchain.md](docs/toolchain.md) the compiler evidence and the
executable's structure, [CLAUDE.md](CLAUDE.md) the working rules.
