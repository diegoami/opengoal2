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

- Verified, `make compile`: `TPC.EXE` compiles and links `src/pascal` with `TURBO.TPL` to the original's whole load image, with the same relocations.
  The code segments are in the reverse order of the `uses` clause of `goal.pas` (a unit that others use comes after them, System last), and the
  constants, and after them the variables, of the units are in the same order.
- Inferred: `{$M 16384,0,305000}`. The packed file asks for 4A77h paragraphs more at most than at least, and LZEXE adds the same to both; 305,000 is
  the only round number of bytes that gives this. It appears in the header only.
- Verified: E035's probes `t1.pas` and `t4.pas` compile here to the hashes it recorded. Reused from it (goal2-archaeology
  `experiments/E035-tp-version` at 272639d4): 4.0, 5.0, 6.0, 7.0 and 7.01 do not reproduce the System unit; they were not tried here.
- Verified: `/$A-,I-,S-`: data is not word-aligned, there are no I/O checks, and stack checking is off; with it on, every procedure and function starts with a call the original lacks. The defaults fit the routines recovered so far.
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

## From code to source

What the matched routines showed about this compiler and this author:

| In the code | In the source |
| --- | --- |
| The right operand is evaluated first | read expressions backwards; exchange operands when only the order differs |
| `jne +2 / jmp END` | `if ... then exit`; a plain `if` gives one jump unless the block is over 127 bytes long |
| `mov si,40 / mov es,si / es:[49]` | a variable declared `absolute $40:$49`; `mem[]` loads DI and pops ES |
| `mov al,0 / or al,al / je` | `if constant_false and ...`; with the constant alone the statement vanishes |
| An unused `00` among the string constants | a call with `''` in a statement compiled out that way |
| `di=[bp+4] / ss:[di+n]` | a nested routine using its parent's variables |
| `ret` in a routine nobody else calls | declared in the implementation part only |
| `[bp+disp16]` with a small offset | an identifier inside `inline()` |
| `23E4:025D` with a size | assignment of whole arrays or records |
| `cbw` on a byte | a `shortint`, or a boolean expression converted with `ord` or used in arithmetic |
| `xor ah,ah` on a boolean or `shortint` | an explicit `byte(...)` |
| `mov ax,N / push ax` against `mov al,N / push ax` | a `word` parameter against a `byte` one, whatever the callee reads |
| `jl`, `jg` or `cwd` on a function's result | the function is an `integer` one; its own code does not show it |
| `mov [bp-n],di / mov [bp-n+2],es` | `with ... do`; the statement ends where another temporary takes the place |
| `cmp byte ptr s,0` | `s = ''` (or `length(s) = 0`) |
| An odd address after a byte, an even one after a gap | variables of one `var` or `const` block are packed ({$A-}); each block starts even |
| A block of constants missing from the link | nothing refers to any constant of that block |
| `jbe +; jmp END` twice in a row | two statements `if … then exit`; one condition with `or` would jump directly to the end once |
| `cwd` and `sbb` in a sum of a word and a sign-extended byte | `word - shortint(…)` is computed as `longint`; with an `integer` variable it stays 16-bit |
| a field of an outer record inside two `with` | the inner record has no field of that name, so the author's two names differ |
| a record as the last parameter in dozens of `far` routines; in a `with` its pointer is passed on as it is | methods of a Turbo Pascal 5.5 `object`, with `Self`; seen only in 0791 (sprite, footballer, ball, referee) |
| `mov ax,[a] / mov [b],ax` and `les ax,[a] / mov dx,es` | assignments of whole records or arrays of 2 and 4 bytes; compared, they need `word(...)` |
| `mov ax,di / mov dx,es` before a pointer is stored | `p := @q^` |

## What counts as what

| Term | Meaning here |
| --- | --- |
| Raw inclusion | `incbin`; not used anywhere |
| Byte directives | the data segment, set constants and unknown bytes in the generated assembly |
| Disassembled | decoded and reached; `found_by` says how |
| Generated assembly | `src/units` (committed) and `build/gen` (private); reassemblable, not understood |
| Reassemblable | the mnemonic text gives the original bytes back under NASM, proved per instruction in `make analyze` |
| Manually understood assembly | `src/asm/`, committed, explained and named |
| High-level recovered | Pascal in `src/pascal`; counted only when the compiled program is the original (`make compile`) |
| Behaviourally verified | tested against an independent model or the original; `tests/` lists them |

`unknown` bytes are not guessed at. Most are run-time library routines that nothing references, their numeric
tables, and unreachable epilogues.
