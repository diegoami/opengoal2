# Roadmap

Goal: `make bootstrap compile verify` produce the working game from recovered source, without the original. The original stays the verification oracle. Counts: `make progress`. Status: the issues.

A milestone is done when every criterion holds on a clean checkout with the private inputs. "Matching" means
byte-identical to the unpacked reference ([docs/toolchain.md](docs/toolchain.md)).

| | Milestone | Depends on | Deliverable | Commands |
| --- | --- | --- | --- | --- |
| [R0](https://github.com/diegoami/opengoal2/issues/1) | Binary analysis and reproducible toolchain | none | validated image, relocations, entry state; compiler identified | `make bootstrap fetch unpack test` |
| [R1](https://github.com/diegoami/opengoal2/issues/2) | Complete disassembly and executable reassembly | R0 | `build/GOAL.EXE` from assembly, running in DOSBox | `make analyze build verify play play-shifted` |
| [R2](https://github.com/diegoami/opengoal2/issues/3) | Symbol, type, record and run-time recovery | R1 | named, typed globals and records used by the build | `make analyze build verify progress` |
| [R3](https://github.com/diegoami/opengoal2/issues/4) | High-level decompilation with mixed builds | R0; per routine, R2's types | Pascal that compiles to the original's bytes | `make compiler compile verify` |
| [R4](https://github.com/diegoami/opengoal2/issues/5) | Simulation and management routines | R2, R3 | the game units in Pascal | `make compile verify progress` |
| [R5](https://github.com/diegoami/opengoal2/issues/6) | Complete source-based reconstruction | R4 | EXE built with the original absent | `make bootstrap compile` |
| [R6](https://github.com/diegoami/opengoal2/issues/7) | Verification and frozen release | R5 | verified build, coverage report, proposed tag | `make compile build verify test play scenarios` |

## R0: Binary analysis and reproducible toolchain
- The image and relocations agree between `unpack.py`, the packed table and a loader sharing no code with them.
- Header, entry registers, stack, data segment, calling conventions and run-time boundary are documented with their basis.
- The compiler is identified with evidence and a confidence; tools and versions are pinned.
- Tests run without private files, and cover two load segments and malformed relocation tables.

## R1: Complete disassembly and executable reassembly
- Every image byte is classified, with unknown bytes counted. The build is matching; every instruction is assembled from mnemonics.
- The rebuilt EXE and the original show identical screens for a recorded key sequence.
- Segment references are symbolic: the program still runs with every segment moved.
- Open: classify the remaining unknown bytes; make code offsets held in registers or data (interrupt handlers,
  exit procedures, `cs:` tables) symbolic, shown by a build with bytes inserted inside segments that still runs.

## R2: Symbols, types, records and run-time library
- The data segment is split into typed constants and variables with names; every DS reference in committed source is symbolic.
- The 191-byte country and 20-byte player records and the GOAL.DAT and save layouts are declared once, with field widths and
  signedness, and checked against the code that uses them. Unresolved fields are listed.
- Run-time library routines come from the compiler's own TURBO.TPL and leave the list of code to recover. (Done: `make build`.)
- Reused names are promoted from lead to checked one by one.

## R3: High-level decompilation with mixed builds
- One command compiles Pascal with the owner-supplied Turbo Pascal 5.5 under DOSBox, headless, and extracts each routine's code.
- The switches are determined by matching. The first routines match byte for byte: `random_1_to_n` (214B:06B1),
  `country_rating` (1771:10E7), the unit 2139 and the main program.
- Until everything was recovered, a mixed EXE took matched routines from compiled Pascal and the rest from assembly. It is not needed any more.
- A deliberate mismatch is reported at its first difference. A routine that is equivalent but not matching is listed as such, with its behavioural test.

## R4: Simulation and management routines
- The units 214B, 16D6, 1771, 000E and 0791 are recovered in Pascal, smallest and least dependent first. Each stays matching or is
  listed with its difference and a differential test of results, memory and the ordered random draws.
- Done, all byte-identical: 000E (58 routines), 0791 (283), 1771 (154), 214B (85), 16D6 (26), 2138, 2139, the main program.
- Original quirks (overflow, unused draws, uninitialised reads) are kept and noted.

## R5: Complete source-based reconstruction
- `make compile` succeeds without the original, using committed source and the user's own compiler and its library.
- No `source_origin_bytes` entry in the inventory is generated: every byte comes from recovered source or the user's own
  compiler library.
- Done 2026-12-24: the image and the relocations that TPC links are the original's.

## R6: Verification and frozen release
- The unpacked reference is matched, or every difference is listed and explained. The packed file is addressed separately.
- Held-out scenarios (a watched match, a season, save and resume) agree with the original in state and random draws. (Done 2026-12-24: `make scenarios`.)
- Tracked files are audited for private material. Release notes and a tag are proposed ([docs/release-1.0.md](docs/release-1.0.md)); the owner tags.

## Decided
- 2026-12-24, the owner: recovered code of whole game units, with the original texts in them, may be published in this public
  repository, and so may the data segment (2581: team names, tables, screens). The Borland run-time library units (235C, 2382, 23E4) are never committed.
- 2026-12-24, the owner: LICENSE.md. MIT for this project's own work, no licence claimed for the game, no executable in the repository or its releases.
- 2026-12-24, the owner: supplied Turbo Pascal 5.5. The compiler and its library stay out of the repository.
