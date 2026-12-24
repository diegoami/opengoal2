"""python3 -m opengoal2 COMMAND

  unpack    validate the image, relocations and entry state against the packed file's own stub   (private input)
  analyze   disassemble, prove encodings, write src, build/gen, inventory                        (private input)
  build     assemble src and the run-time library into build/GOAL.EXE; does not open the original
  mixed     the same with recovered routines from compiled Pascal, as build/MIXED.EXE    (Turbo Pascal 5.5)
  verify    compare build/GOAL.EXE and every routine with the original                           (private input)
  progress  print the inventory
  lift SSSS [OOOO ...]   draft Pascal for a unit from src/units (lift.py)
  play      run the original and the rebuilt program in DOSBox and compare the screens           (private input)
"""
import json
import sys

from . import curated, dis, emit, emu, exe, library, pascal, play, progress


def do_unpack():
    data, p = exe.load_original()
    image, relocations, state = emu.recover(data, p.cs, p.ip, len(p.image))
    if image != p.image:
        raise SystemExit("the stub and unpack.py produce different images")
    if relocations != p.relocations:
        raise SystemExit("the stub and the packed table give different relocations")
    calls = [f"{int.from_bytes(p.image[i + 3:i + 5], 'little'):04X}:{int.from_bytes(p.image[i + 1:i + 3], 'little'):04X}"
             for i in (0, 5, 10)]
    print(json.dumps({"image_sha256": exe.sha256(image), "image_bytes": len(image), "relocations": len(relocations),
                      "entry_state": state, "first_far_calls": calls, "plain_exe_sha256": exe.sha256(exe.plain_exe(p)),
                      "independent_loader": "agrees"}, indent=2))


def do_analyze():
    _, p = exe.load_original()
    a = dis.analyze(p)
    listing = emit.items(a)
    emit.write(a, listing, units=curated.UNITS)
    curated.record(p.image)
    curated.record_units(a)
    pascal.record_library(a)
    out = progress.write_progress(a, listing, progress.write_routines(a))
    print(f"{out['routines']['discovered']} routines, {out['instructions']['disassembled']} instructions, "
          f"{out['bytes']['unknown_in_code_segments']} unknown bytes; wrote build/gen, src/units and inventory/")


def library_folder():
    """Where the run-time library units come from: the user's compiler, else an earlier `make analyze`."""
    if pascal.available():
        print("run-time library: linked from .cache/tp55/TURBO.TPL")
        return library.build()
    if (exe.BUILD / "gen" / "seg_23E4.asm").exists():
        print("run-time library: disassembled from the private original (no Turbo Pascal 5.5 in .cache/tp55)")
        return exe.BUILD / "gen"
    raise SystemExit("the run-time library units are not committed: put Turbo Pascal 5.5 in .cache/tp55 (docs/toolchain.md), "
                     "or run `make analyze` with the private original")


def report(path):
    want = json.loads((progress.INVENTORY / "reference.json").read_text())["unpacked_reference_exe"]["sha256"]
    got = exe.sha256(path.read_bytes())
    print(f"{path.relative_to(exe.ROOT)}: {path.stat().st_size} bytes, sha256 {got}\n"
          f"{'identical to' if got == want else 'DIFFERS FROM'} the unpacked reference (by its recorded hash)")
    return got == want


def do_build(*flags, name="GOAL.EXE"):
    exe.BUILD.mkdir(exist_ok=True)
    out = emit.nasm(emit.SOURCE / "goal.asm", exe.BUILD / name, "-I", f"{library_folder()}/", *flags)
    if not report(out) and not flags:
        raise SystemExit("build: the result does not match")
    return out


def do_mixed():
    files = pascal.build()
    matches = pascal.check(files)
    for address, ok in matches:
        print(f"{address}  {'matches' if ok else 'DIFFERS'}")
    if exe.ORIGINAL.exists():
        image = exe.load_original()[1].image
        for f, (address, ok) in zip(files, matches):
            code = pascal.compiled_bytes(f)
            at = next((i for i, x in enumerate(code) if x != image[f.start + i]), None)
            if not ok and at is not None:
                print(f"{address}: first difference at +{at:#x}, compiled {code[at:at + 6].hex(' ')}, "
                      f"original {image[f.start + at:f.start + at + 6].hex(' ')}")
    if not all(ok for _, ok in matches):
        raise SystemExit("mixed: a compiled routine does not match the original")
    folder = pascal.overlay(files)
    out = emit.nasm(emit.SOURCE / "goal.asm", exe.BUILD / "MIXED.EXE", "-I", f"{folder}/", "-I", f"{library_folder()}/")
    if not report(out):
        raise SystemExit("mixed: the result does not match")
    (progress.INVENTORY / "pascal.json").write_text(json.dumps({"routines": pascal.covered(files), "code_bytes": sum(f.end - f.start for f in files if f.kind != "data"),
                    "data_bytes": sum(f.end - f.start for f in files if f.kind == "data")}, indent=1) + "\n")


def do_verify():
    data, p = exe.load_original()
    path = exe.BUILD / "GOAL.EXE"
    if not path.exists():
        raise SystemExit("build/GOAL.EXE is missing: run `make build`")
    built, want = path.read_bytes(), exe.plain_exe(p)
    head = exe.header(built)
    size = head["header_paragraphs"] * 16
    image, ranges = built[size:], dis.analyze(p).routine_ranges()
    entries = sorted(int.from_bytes(built[i + 2:i + 4], "little") * 16 + int.from_bytes(built[i:i + 2], "little")
                     for i in range(head["relocation_table"], head["relocation_table"] + 4 * head["relocations"], 4))
    match = sum(image[s:e] == p.image[s:e] for s, e, _, _ in ranges)
    report = {"byte_matching_routines": f"{match} of {len(ranges)}", "load_image_identical": image == p.image,
              "relocations_identical": entries == p.relocations,
              "unpacked_reference_exe_identical": built == want, "packed_original_identical": built == data}
    print(json.dumps(report, indent=2))
    if image != p.image:
        at = next((i for i, (x, y) in enumerate(zip(image, p.image)) if x != y), min(len(image), len(p.image)))
        where = next((f"{g:04X}:{s - g * 16:04X}" for s, e, g, _ in ranges if s <= at < e), "no routine")
        print(f"first difference at image offset {at:#x} (routine {where})")
    if built != want:
        raise SystemExit("verify: FAILED")
    print("verify: OK (against the unpacked original; the LZEXE-packed file itself is not reproduced)")


def do_play(kind="rebuilt"):
    if kind == "shifted":
        target = do_build("-DSHIFT_SEGMENTS", name="GOALSHFT.EXE")
    else:
        target = exe.BUILD / "GOAL.EXE"
    rows = play.compare(target)
    for r in rows:
        print(f"{r['step']:14s} {r['colours']:3d} colours, {r['different_pixels']} different pixels")
    if any(r["different_pixels"] or r["colours"] < 4 for r in rows):
        raise SystemExit("play: screens differ or are blank")
    print("play: OK, all screens identical")


COMMANDS = {"unpack": do_unpack, "analyze": do_analyze, "build": do_build, "mixed": do_mixed, "verify": do_verify, "play": do_play,
            "progress": lambda: print((progress.INVENTORY / "progress.json").read_text(), end="")}
if __name__ == "__main__":
    if sys.argv[1:2] == ["lift"]:
        from . import lift
        lift.main(*sys.argv[2:])
        raise SystemExit
    if len(sys.argv) < 2 or sys.argv[1] not in COMMANDS:
        raise SystemExit(__doc__)
    COMMANDS[sys.argv[1]](*sys.argv[2:])
