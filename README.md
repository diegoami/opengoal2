# opengoal2

A decompilation of *Goal (version 2)* (New Era Software, 1993): human-readable, compilable source recovered from
the owner-supplied `GOAL.EXE`, and a reproducible build that makes the working DOS program from it. The
method is that of matching decompilations and OpenRT3: the original is the oracle, and source counts when it compiles to its bytes.

[goal2-archaeology](https://github.com/diegoami/goal2-archaeology) documents the game's behaviour,
[goal2](https://github.com/diegoami/goal2) and [goal2rust](https://github.com/diegoami/goal2rust) are modern
implementations. This repository repeats none of that; it uses their findings as leads, with provenance.

## State

**The source is complete.** `make compile` runs the user's own copy of Turbo Pascal 5.5 on `src/pascal`, without the original executable,
and what the compiler links is the original program: all 185,216 bytes of the load image and all 1,916 relocations. Nothing is
patched or added afterwards. The result is an uncompressed EXE that runs in DOSBox. Of its bytes

- 144,832 are the code of all 609 routines the author wrote, and 31,530 their constants: texts, tables, packed screens;
- 8,854 are Borland's run-time library, which the compiler links from the user's `TURBO.TPL`; it is never committed.

| File in `src/pascal/` | Segment | What |
| --- | --- | --- |
| `goal.pas` | 0000 | the main program |
| `matchday.pas` | 0791 | the match: engine, pitch, commentary, action replay, line-ups. Written with Turbo Pascal 5.5 objects |
| `manage.pas` | 1771 | countries, squads, players, tactics, fixtures, competitions, saved games |
| `news.pas` | 000E | news, bulletins, the main menu |
| `globals.pas` | | shared types, tables, screens and the state of the game; no code |
| `utility.pas` | 214B | screens, prompts, keys, files, printing, sound, random numbers |
| `helpview.pas` | 16D6 | the help viewer |
| `memory.pas`, `empty.pas` | 2139, 2138 | the heap; a unit without content |

The segment is where the unit stands in the original program. The comment before each routine gives its offset there.

What a compiled program does not keep is not recovered but ours: the names, the comments, the names of the units, and the split of some
declarations. Conditions that the author had switched off with constants show as `true` and `false`. The packed file that was sold (LZEXE 0.91) is not reproduced.

`make progress` prints the counts
([inventory/progress.json](inventory/progress.json)).

## Use

Needs Python 3.10+, DOSBox, and NASM 2.16 for the disassembly; `7zip mtools` for `make compiler`; `xvfb xdotool imagemagick` for `make play`.

    make bootstrap      # Python packages in .venv
    make compiler ARCHIVE=tp55.7z   # Turbo Pascal 5.5 from your own copy (a free download from Borland)
    make compile        # build/COMPILED.EXE from src/pascal, checked by hashes
    make build          # build/GOAL.EXE from the disassembly in src/units instead: an independent check
    make test           # tests that need the compiler or the original are skipped without them

With the original as well, to check and to extend the work:

    make fetch          # the owner's Drive copy into .cache/original (or put your own GOAL.EXE and GOAL.DAT there)
    make unpack         # image, relocations and entry state, checked against the original's own unpacking stub
    make analyze        # disassembly into src/units and build/gen (private)
    make verify         # against the original, by routine and as a whole
    make play           # original and compiled in DOSBox with the same keys, screens compared
    make scenarios      # both in step through a match, two seasons, saving and loading: their memory compared (about 7 minutes)
    make play-shifted   # the same with every segment moved, to show that segment references are symbolic

`python3 unpack.py GOAL.EXE [image.bin]` still decodes the image alone.

## Layout

| Path | What |
| --- | --- |
| `src/pascal/` | **the source**. `library.pas` is not part of the game: it makes the compiler's library available to `make build` |
| `src/units/` | the author's units and the data segment as generated assembly; rewritten by `make analyze`, never edited |
| `src/asm/` | some routines as hand-understood assembly; the first line of each names the range it replaces |
| `src/include/` | macros, names and the MZ header |
| `opengoal2/` | analysis and build tools |
| `inventory/` | routines, names (reused, with their source) and measured progress |
| `build/`, `.cache/` | private and generated; ignored |

[PLAN.md](PLAN.md) is the roadmap, [docs/architecture.md](docs/architecture.md) how the game works, above all the match engine, [docs/toolchain.md](docs/toolchain.md) the compiler evidence and the
executable's structure, [CLAUDE.md](CLAUDE.md) the working rules.

## Licence

[LICENSE.md](LICENSE.md). The game is New Era Software's, and no licence to it is given here. The tools, the documentation, and the names and comments added
to the source are under the MIT licence. No executable is included, and none may be added.
