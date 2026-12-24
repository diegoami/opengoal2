# opengoal2

Recover readable, compilable source from the owner's `GOAL.EXE` and rebuild a working DOS executable from it. Read
[README.md](README.md), [PLAN.md](PLAN.md) and [docs/toolchain.md](docs/toolchain.md), then the issue of the milestone at hand.
goal2-archaeology and goal2 have other purposes: do not duplicate or modify them.

## Rules
1. **The original decides.** Other repositories are leads. Record the source and commit of anything reused, and check it here before
   calling it verified.
2. **The build stays matching.** `make analyze build mixed verify test` passes before every commit that touches `src/` or `opengoal2/`.
   Without the private inputs (the original; Turbo Pascal 5.5) run `make test` and say what was not checked.
3. **Fidelity.** Keep integer widths, overflow, calling conventions, random draws, data layouts and quirks. No improvements,
   modernisation or guessed mechanics.
4. **Honest counts.** Keep the terms of docs/toolchain.md apart. Generated assembly is not recovered source; a binary in a
   wrapper is not a reconstruction. Never add an `incbin` or a percentage with an uncertain denominator. Unknown stays unknown.
5. **Private stays private.** Never commit the original, images, dumps, saves, `build/gen`, compiler files, run-time library
   code or credentials. Drive is read-only (`make fetch`, `rclone copyto`). The author's
   units, their texts and the data segment may be published (owner, 2026-12-24).
6. Public tests must pass without private files.
7. One branch and pull request per piece of work. The session goes from unit to unit without asking, and merges its own pull request
   (merge commit, pinned to the checked head) when a unit is complete, rule 2 holds and CI is green (owner, 2026-12-24). Only the owner tags.

## Adding a committed source
Take the range from `src/units/seg_SSSS.asm` (generated: never edit it), write it to `src/asm/SSSS_OOOO_name.asm` with `;@range SSSS:OOOO-OOOO` (end
exclusive) as the first line, explain it, name what it uses in `src/include/names.inc`, and run the commands of rule 2. `make analyze`
records its hash in `inventory/curated.json`. Add a behavioural test where a model exists.

## Recovering Pascal
Begin with `python3 -m opengoal2 lift SSSS` (or `lift SSSS source` for a whole unit with headings and nesting). It drafts Pascal from the
generated assembly; `opengoal2/layouts.py` tells it the records, globals and names known so far. Extend that file as layouts become clear. The draft
is not evidence: only `make mixed` is. Read it, name things, and explain what is not obvious.

Write the routine in its unit's file in `src/pascal/`, in the original's order, and give the globals it uses their address in `names.inc`.
List it in `src/pascal/recovered.tsv`: as `routine` (it then needs a `src/asm` file of its own as above), or, once a unit is complete, the
unit as `unit` and its typed constants as `data`. Run `make mixed`, then `make analyze` for the inventory. `make mixed` names what does not
match, with the first difference when the original is present. Routines called but not yet recovered are stubs marked `@stub`,
with their addresses in `src/pascal/stubs.tsv`.
Prefer a whole unit: its near calls, strings and private routines then need no names. docs/toolchain.md lists what source gives what code.
