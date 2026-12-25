"""python3 -m opengoal2 COMMAND

  unpack    validate the image, relocations and entry state against the packed file's own stub   (private input)
  analyze   disassemble, prove encodings, write src, build/gen, inventory                        (private input)
  compile   compile src/pascal into build/COMPILED.EXE and check it by hashes; does not need the original (Turbo Pascal 5.5)
  build     assemble the disassembly in src and the run-time library into build/GOAL.EXE; does not open the original
  verify    compare both programs and every routine with the original                           (private input)
  progress  print the inventory
  lift SSSS [OOOO ...]   historical: drafts Pascal from src/units, as was done to find the source (lift.py)
  scenarios [match] [season] [champions] [save]   play both programs in step, compare memory     (private input)
  play      run the original and the rebuilt program in DOSBox and compare the screens           (private input)
"""
from concurrent.futures import ThreadPoolExecutor
import json
import sys

from . import curated, dis, emit, emu, exe, library, pascal, play, progress, scenarios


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


def do_compile():
    compiled = pascal.sources_sha256()
    data, game = pascal.compile_game()
    exe.BUILD.mkdir(exist_ok=True)
    (exe.BUILD / "COMPILED.EXE").write_bytes(data)
    want = json.loads((progress.INVENTORY / "reference.json").read_text())
    image = exe.load_original()[1].image if exe.ORIGINAL.exists() else None
    names = {int(r["address"][:4], 16) * 16 + int(r["address"][5:], 16): f"{r['address']} {r['name']}" for r in progress.read_routines()}
    for p in pascal.pieces(game):
        print(f"{p.name:13s} {len(p.code):6d} bytes  {'matches' if p.matches else 'DIFFERS'}")
        if not p.matches and image:
            at = next((i for i, x in enumerate(p.code) if x != image[p.start + i]), len(p.code))
            routine = names[max(n for n in names if n <= p.start + at)] if not p.name.endswith("data") else f"2581:{at:04X}"
            print(f"    first difference at +{at:#x} ({routine}): compiled {p.code[at:at + 8].hex(' ')}, "
                  f"original {image[p.start + at:p.start + at + 8].hex(' ')}")
    same = exe.sha256(game.image) == want["load_image"]["sha256"]
    fixed = pascal.relocations_sha256(game.relocated) == want["load_image"]["relocations_sha256"]
    print(f"build/COMPILED.EXE, as TPC wrote it: load image of {len(game.image)} bytes {'identical' if same else 'DIFFERS'}, "
          f"{len(game.relocated)} relocations {'identical' if fixed else 'DIFFER'} (by their recorded hashes)")
    if not (same and fixed):
        raise SystemExit("compile: the program does not match the original")
    routines = [r["address"] for r in progress.read_routines() if r["unit"] == "game"]
    (progress.INVENTORY / "pascal.json").write_text(json.dumps({"sources_sha256": compiled, "routines": routines} | pascal.author_bytes(game), indent=1) + "\n")


def compare(path, p, routines):
    """One of our programs against the unpacked original: image, relocations, and how many routines are the same."""
    built = path.read_bytes()
    head = exe.header(built)
    image = built[head["header_paragraphs"] * 16:]
    entries = sorted(int.from_bytes(built[i + 2:i + 4], "little") * 16 + int.from_bytes(built[i:i + 2], "little")
                     for i in range(head["relocation_table"], head["relocation_table"] + 4 * head["relocations"], 4))
    match = sum(image[s:e] == p.image[s:e] for s, e, _, _ in routines)
    if image != p.image:
        at = next((i for i, (x, y) in enumerate(zip(image, p.image)) if x != y), min(len(image), len(p.image)))
        where = next((f"{g:04X}:{s - g * 16:04X}" for s, e, g, _ in routines if s <= at < e), "no routine")
        print(f"{path.name}: first difference at image offset {at:#x} (routine {where})")
    start = [(head[k], getattr(p, k)) for k in ("cs", "ip", "ss", "sp")]
    return {"byte_matching_routines": f"{match} of {len(routines)}", "load_image_identical": image == p.image,
            "relocations_identical": entries == p.relocations, "entry_and_stack_identical": all(x == y for x, y in start)}


def do_verify():
    data, p = exe.load_original()
    routines = dis.analyze(p).routine_ranges()
    out = {}
    for name in ("COMPILED.EXE", "GOAL.EXE"):
        path = exe.BUILD / name
        if path.exists():
            out[name] = compare(path, p, routines)
    if not out:
        raise SystemExit("nothing to verify: run `make compile` or `make build`")
    if "GOAL.EXE" in out:
        out["GOAL.EXE"]["unpacked_reference_exe_identical"] = (exe.BUILD / "GOAL.EXE").read_bytes() == exe.plain_exe(p)
    print(json.dumps(out | {"packed_original_identical": False}, indent=2))
    if not all(v for r in out.values() for v in r.values()):
        raise SystemExit("verify: FAILED")
    print("verify: OK (against the unpacked original; the LZEXE-packed file itself is not reproduced)")


def do_play(kind="rebuilt"):
    if kind == "shifted":
        target = do_build("-DSHIFT_SEGMENTS", name="GOALSHFT.EXE")
    else:
        target = exe.BUILD / ("COMPILED.EXE" if (exe.BUILD / "COMPILED.EXE").exists() else "GOAL.EXE")
    print(f"playing {target.name}")
    rows = play.compare(target)
    for r in rows:
        print(f"{r['step']:14s} {r['colours']:3d} colours, {r['different_pixels']} different pixels")
    if any(r["different_pixels"] or r["colours"] < 4 for r in rows):
        raise SystemExit("play: screens differ or are blank")
    print("play: OK, all screens identical")


def do_scenarios(*names):
    if not (exe.BUILD / "COMPILED.EXE").exists():
        raise SystemExit("build/COMPILED.EXE is missing: run `make compile`")
    chosen = names or tuple(scenarios.SCENARIOS)
    failed = []
    with ThreadPoolExecutor(len(chosen)) as pool:
        jobs = {n: pool.submit(scenarios.SCENARIOS[n], 100 + 2 * i) for i, n in enumerate(chosen)}
        for name, job in jobs.items():
            try:
                print(job.result(), flush=True)
            except (Exception, SystemExit) as e:
                failed.append(name)
                print(f"{name}: {e}", flush=True)
    if failed:
        raise SystemExit(f"scenarios: FAILED: {', '.join(failed)}")
    print("scenarios: OK")


COMMANDS = {"scenarios": do_scenarios, "unpack": do_unpack, "analyze": do_analyze, "build": do_build, "compile": do_compile, "verify": do_verify, "play": do_play,
            "progress": lambda: print((progress.INVENTORY / "progress.json").read_text(), end="")}
if __name__ == "__main__":
    if sys.argv[1:2] == ["lift"]:
        from . import lift
        lift.main(*sys.argv[2:])
        raise SystemExit
    if len(sys.argv) < 2 or sys.argv[1] not in COMMANDS:
        raise SystemExit(__doc__)
    COMMANDS[sys.argv[1]](*sys.argv[2:])
