# opengoal2

A decompilation of *Goal (version 2)* (New Era Software, 1993): human-readable, compilable source recovered from
the owner-supplied `GOAL.EXE`, and a reproducible build that reconstructs a working DOS executable from it. The
method is that of matching decompilations and OpenRT3: the original is the oracle, and mixed builds stay
runnable while recovered source replaces generated source.

[goal2-archaeology](https://github.com/diegoami/goal2-archaeology) documents the game's behaviour,
[goal2](https://github.com/diegoami/goal2) and [goal2rust](https://github.com/diegoami/goal2rust) are modern
implementations. This repository repeats none of that; it uses their findings as leads, with provenance.

## State

`make mixed` builds the complete game from this repository and the user's own copy of Turbo Pascal 5.5, **without the original
executable**. The result is an uncompressed `GOAL.EXE`, byte-identical to the unpacked original, that runs in DOSBox.
Of its 185,216 image bytes

- 149,847 are compiled from recovered Pascal (`src/pascal/`): **all 609 routines the author wrote**, 144,832 bytes of code, and 5,015 of their
  constants. The units are the main program, the news screens and main menu 000E, the match 0791, the help viewer 16D6, the state of the game 1771
  (countries, players, tactics, fixtures, competitions, saved games), the utility unit 214B (screens, prompts, keys, files, printing, sound,
  random numbers) and two small ones;
- 26,585 are the rest of the data segment, mostly packed screens, texts and tables, still a generated listing
  (`src/units/seg_2581.asm`), not yet Pascal constants;
- 8,784 are Borland's run-time library, linked from the user's `TURBO.TPL` and never committed.

`make progress` prints the counts
([inventory/progress.json](inventory/progress.json)).

## Use

Needs Python 3.10+, NASM 2.16 and DOSBox; `7zip mtools` for `make compiler`; `xvfb xdotool imagemagick` for `make play`.

    make bootstrap      # Python packages in .venv
    make compiler ARCHIVE=tp55.7z   # Turbo Pascal 5.5 from your own copy (a free download from Borland)
    make build          # build/GOAL.EXE from src/ and the compiler's library
    make mixed          # the same with the recovered routines compiled from Pascal: build/MIXED.EXE
    make test           # tests that need the compiler or the original are skipped without them

With the original as well, to check and to extend the work:

    make fetch          # the owner's Drive copy into .cache/original (or put your own GOAL.EXE and GOAL.DAT there)
    make unpack         # image, relocations and entry state, checked against the original's own unpacking stub
    make analyze        # disassembly into src/units and build/gen (private)
    make verify         # against the original, by routine and as a whole
    make play           # original and rebuilt in DOSBox with the same keys, screens compared
    make play-shifted   # the same with every segment moved, to show that segment references are symbolic

`python3 unpack.py GOAL.EXE [image.bin]` still decodes the image alone.

## Layout

| Path | What |
| --- | --- |
| `src/units/` | the author's units and the data segment as generated assembly; rewritten by `make analyze`, never edited |
| `src/pascal/` | recovered Pascal; `recovered.tsv` lists what it stands for |
| `src/asm/` | the same or further routines as hand-understood assembly; the first line of each names the range it replaces |
| `src/include/` | macros, names and the MZ header |
| `opengoal2/` | analysis and build tools |
| `inventory/` | routines, names (reused, with their source) and measured progress |
| `build/`, `.cache/` | private and generated; ignored |

[PLAN.md](PLAN.md) is the roadmap, [docs/toolchain.md](docs/toolchain.md) the compiler evidence and the
executable's structure, [CLAUDE.md](CLAUDE.md) the working rules.
