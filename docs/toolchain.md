# Executable structure, compiler and toolchain

Each statement says where it comes from: **verified** (a command here reproduces it), **reused** (another repository's
finding, not repeated here) or **inferred**.

## The file

| Item | Value | Basis |
| --- | --- | --- |
| Packed file | 92,391 bytes, MZ, LZEXE 0.91 (`LZ91` at 1Ch), entry 15F1:000E, stack 2DE7:0080, min/max alloc 1F19h/6990h | verified, `make unpack` |
| Load image | 185,216 bytes, sha256 `9059cad0…` | verified: `unpack.py` and the file's own stub, run in Unicorn, give the same bytes |
| Relocations | 1,916, image offsets 3h to 254A8h, all in code segments | verified: the packed table equals the words that differ between loads at 1000h and 2345h |
| Entry | CS:IP = load+0000:0000, SS:SP = load+3052:4000, DS = ES = PSP | verified, stub run. The other registers hold stub leftovers (CX=4, DI=4000h, …) |
| Stack | 4000h bytes above the global data | verified; equals Turbo Pascal's default 16K |
| Data segment | 2581; `23E4:0000` loads it (`mov dx,2581 / mov ds,dx`). 31,600 bytes initialised, AD10h up to the stack | verified |
| First calls | 23E4:0000, 2382:0000, 214B:206A, then 2139, 2138, 0791:F3F2 | verified, at two load segments |
| Not recoverable | the pre-LZEXE min/max alloc, relocation order and header padding | LZEXE discards them. The build uses the packed allocations less the packer's growth word (7BFh/5236h) and normalised relocations |

Hence two targets: the **unpacked reference** (sha256 `6fd8c5ef…`, the same file goal2-archaeology's independently written
`unlzexe.py` produces), which `make verify` requires, and the **packed distribution file**, which is
not reproduced. That would need LZEXE 0.91 itself or a matching compressor, plus the lost header fields.

## Addresses

`SSSS:OOOO` is a segment paragraph in the unrelocated image and an offset; image offset = SSSS·16 + OOOO. At run
time add the load segment. File offset in `build/GOAL.EXE` = image offset + 2000h. DS offsets are relative to 2581.

| Segment | Unit | Kind |
| --- | --- | --- |
| 0000 | main program | game |
| 000E, 0791, 16D6, 1771, 214B | the author's units | game |
| 2138, 2139 | units with only an initialisation part (empty; heap arrays) | game |
| 235C, 2382, 23E4 | Dos, Crt, System | compiler run-time library |
| 2581 | global data | data |

The run-time boundary (117 routines) is reused from goal2-archaeology experiment E035 and agrees with what is seen here:
start-up and `Runtime error` text in 23E4, BIOS video and keyboard calls in 2382, and INT 21h/Intr wrappers in 235C.

## Conventions

Verified over the 609 game routines: all but the main program begin `push bp / mov bp,sp` in the 89 E5 form, and 607 end with
`mov sp,bp / pop bp`; the callee removes the arguments (`ret n` 269, `retf n` 211, no arguments 127); far calls
between units, near within, with `push cs / call near` to a far routine of the same unit. Results are in AX (DX:AX), and a function's result goes
through a local (`mov [bp-2],ax / mov ax,[bp-2]`). `random_step` loads DS for itself and restores it (tested). Arguments are pushed
left to right (checked on `get_mem_zeroed(var p; size)` and `random_step(var w; n)`). String and set constants stand in the code segment before the routine that uses them. No 80186 or later instruction and no 8087
instruction occurs; no stack-check call follows a prologue ({$S-}, inferred).

## Compiler

**Turbo Pascal 5.5**, the release of 2 May 1989. Confidence: as good as certain.

- Verified, `make build mixed`: `TURBO.TPL` of this copy links to the game's three library units byte for byte (8,784 bytes, data addresses
  symbolic), and `TPC.EXE` compiles the recovered Pascal to the original's exact code.
- Verified: E035's probes `t1.pas` and `t4.pas` compile here to the hashes it recorded. Reused from it (goal2-archaeology
  `experiments/E035-tp-version` at 272639d4): 4.0, 5.0, 6.0, 7.0 and 7.01 do not reproduce the System unit; they were not tried here.
- Verified: stack checking is off ({$S-}); with it on, every procedure and function starts with a call the original lacks. The defaults fit the routines recovered so far.
- The compiler evaluates the right operand first, so the order of the code shows the order of the source expression.
- Not established: the other switches, where no recovered routine depends on them.
- Inferred: 25 instructions in 214B (and 8 in 000E, not examined) use a 16-bit displacement where 8 bits suffice (`8B 8E 08 00`). That is what an
  `inline(…/param/…)` statement emits, and 5.5 has no `asm` block, so those bodies were probably inline machine code. `random_step` is one, and matches when written so.

| Candidate | Decision |
| --- | --- |
| Turbo Pascal 5.5 | the matching compiler and the source of the library units. Borland later offered 5.5 as a free download; secondary sources say for personal use, and its licence text was not checked here, so redistribution is not assumed. Run in DOSBox, never committed; `make fetch` checks its hash |
| Turbo Pascal 4, 5.0, 6, 7 / Borland Pascal | excluded by E035's comparison |
| Turbo C, Borland C++, Open Watcom, other C | excluded: length-prefixed strings, callee-cleaned stacks, 32-byte sets, 6-byte Reals and the unit start-up sequence are Turbo Pascal's |
| Free Pascal | not a matching compiler (different code generator and run-time library). Possibly useful later as a syntax check |
| NASM 2.16 | the assembler. It reproduces 53,787 of 57,509 instructions directly and the other 3,722 through macros that select the second register-register encoding |
| TASM / MASM family | not needed; TASM is proprietary |
| capstone 5.0.9 | decoder behind our own recursive descent; reassembly by NASM checks it |
| Unicorn 2.1.4 | runs the stub and single routines |
| Ghidra | not needed so far. goal2-archaeology already publishes a Ghidra view to consult |
| DOSBox 0.74-3 | end-to-end runs |

## What counts as what

| Term | Meaning here |
| --- | --- |
| Raw inclusion | `incbin`; not used anywhere |
| Byte directives | the data segment, set constants and unknown bytes in generated files; counted as opaque in the inventory |
| Disassembled | decoded and reached; `found_by` says how |
| Generated assembly | `src/units` (committed) and `build/gen` (private); reassemblable, not understood |
| Reassemblable | the mnemonic text gives the original bytes back under NASM, proved per instruction in `make analyze` |
| Manually understood assembly | `src/asm/`, committed, explained and named |
| High-level recovered | Pascal in `src/pascal`, listed in its `routines.tsv`; counted only when its bytes match (`make mixed`) |
| Behaviourally verified | tested against an independent model or the original; `tests/` lists them |

`unknown` bytes are not guessed at. Most are run-time library routines that nothing references, their numeric
tables, and unreachable epilogues.
