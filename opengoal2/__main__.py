"""python3 -m opengoal2 COMMAND

  unpack    validate the image, relocations and entry state against the packed file's own stub   (private input)
  analyze   disassemble, prove encodings, write build/gen, src/units, inventory                   (private input)
  build     assemble build/gen and src into build/GOAL.EXE; does not open the original
  verify    compare build/GOAL.EXE and every routine with the original                           (private input)
  progress  print the inventory
  play      run the original and the rebuilt program in DOSBox and compare the screens           (private input)
"""
import json
import sys

from . import curated, dis, emit, emu, exe, play, progress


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
    out = progress.write_progress(a, listing, progress.write_routines(a))
    print(f"{out['routines']['discovered']} routines, {out['instructions']['disassembled']} instructions, "
          f"{out['bytes']['unknown_in_code_segments']} unknown bytes; wrote build/gen, src/units and inventory/")


def do_build(*flags, name="GOAL.EXE"):
    main = exe.BUILD / "gen" / "goal.asm"
    if not main.exists():
        raise SystemExit("build/gen is missing: run `make analyze` (needs the private original). The run-time library and "
                         "the data segment are not committed; see inventory/progress.json, source_origin_bytes")
    out = emit.nasm(main, exe.BUILD / name, *flags)
    print(f"{out.relative_to(exe.ROOT)}: {out.stat().st_size} bytes, sha256 {exe.sha256(out.read_bytes())}")
    return out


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


COMMANDS = {"unpack": do_unpack, "analyze": do_analyze, "build": do_build, "verify": do_verify, "play": do_play,
            "progress": lambda: print((progress.INVENTORY / "progress.json").read_text(), end="")}
if __name__ == "__main__":
    if len(sys.argv) < 2 or sys.argv[1] not in COMMANDS:
        raise SystemExit(__doc__)
    COMMANDS[sys.argv[1]](*sys.argv[2:])
