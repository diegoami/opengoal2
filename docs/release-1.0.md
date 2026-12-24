# opengoal2 1.0: the complete source of Goal (version 2)

Proposed notes for the tag `v1.0.0`. The owner tags.

`make compile` runs your own copy of Turbo Pascal 5.5 (2 May 1989) on `src/pascal`, and the program it links is *Goal (version 2)*
(New Era Software, 1993): the whole load image, 185,216 bytes, and all 1,916 relocations are those of the original. The original is not needed
to build it, and nothing is patched afterwards.

## What is in it
- About 15,000 lines of Pascal: 609 routines, 144,832 bytes of code, and 31,530 bytes of constants (texts, tables, 104 packed screens).
- A separate disassembly (`src/units`) that NASM assembles to the same program, as an independent check.
- The tools that check all this, and [toolchain.md](toolchain.md) on the compiler, the executable and what source gives what code.

## What you need
- Turbo Pascal 5.5, which is not included: `make compiler ARCHIVE=file`. DOSBox, Python 3.10 and NASM.
- To play: the game's own `GOAL.DAT` and `GOAL.HLP`, which are not included either. The program is a 16-bit DOS program; on a present-day computer
  it runs in DOSBox.

## How it was checked
- By bytes: every code unit, the data, the whole image and the relocations, against recorded hashes (`make compile`) and against the original (`make verify`).
- By running the original and the compiled program in two DOSBoxes in step (`make scenarios`). Before every key the whole data
  segment, all arrays of the game and the random seed were compared, and were equal:
  - a new game and a watched match to the end, with 199 lines of commentary: 29 comparisons;
  - two whole seasons, from the first draw through all rounds and the finals, the ageing of the players and the next draw, with the matches of the managed team played
    in full: 25 rounds with 344 comparisons and 171 successive seeds, and 26 rounds with 379 and 184;
  - a game saved in both: the files are equal (169,553 bytes). Each was loaded by the other program and played on for three rounds: 31 and 50 comparisons.
- By screens: eight steps from the title to the main menu (`make play`).

How the comparison was made fair, as it is not one of untouched programs:
- Turbo Pascal does not clear its variables. Until the game sets them they hold what was in memory, and the original, which unpacks
  itself, leaves other things there. A byte that differs at the start is left out while each program still has in it what it had then.
- The first random seed is the hour and the minute, so the emulated clock is set to the same time in both.
- The pauses are shortened in both.
- When your team wins something, the crowd flickers in random colours until a key is pressed; how long that takes decides the seed after it. There both
  get the same seed again; the report counts these.
- Left out: the seed of the crowd noise and the measured length of a delay, which come from the clock, and the half of the
  random seed that the game does not use.

## What it is not
- The names, the comments and the division of some declarations are ours; a compiled program does not keep the author's. Conditions switched off by
  the author show as `true` and `false`.
- The file that was sold is packed with LZEXE 0.91. The unpacked program is reproduced, not the packed file.
- The heap limit in the header (`{$M 16384,0,305000}`) is inferred. The order of the relocation table in the original before packing is not known.
- The bugs of the original are kept. No behaviour is changed.
- 2,431 bytes of the disassembly are not classified. They do not concern the Pascal source. Most belong to Borland's library.

## Audit of the tracked files
No original executable, data or help file, image, saved game, dump, compiler file or credential is tracked, now or in the history. Runs of
16 bytes of Borland's library were searched for in all tracked files: there is one, a loop that makes letters upper case, inside a routine of
the game itself (`upcase_string`, 214B:009C) that has the same instructions.

## Licence
[LICENSE.md](../LICENSE.md): the tools, the documentation, and the names and comments are under the MIT licence. The game itself, which `src/` reconstructs, is not ours to
license; its rights remain with their owners.

## For the owner to decide
- Whether to tag this commit `v1.0.0`. No binary should be attached to the release: it would contain Borland's library.
