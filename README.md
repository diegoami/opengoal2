# Goal version 2 executable reference

Recover compilable routines from the owner-supplied DOS executable, then compare their effects with the same build. This repository is independent of [goal2](https://github.com/diegoami/goal2) and [goal2-archaeology](https://github.com/diegoami/goal2-archaeology).

## First run

With Python 3.10+ and a private copy of GOAL.EXE, run from the root

    python3 -m unittest -v
    mkdir -p .cache
    python3 unpack.py /private/GOAL.EXE .cache/image.bin

Omit the output argument for verification only. Output creation refuses to overwrite a file. Use rclone copyto from a configured private Drive path if needed. Keep both inputs and generated images out of Git.

## R0 observations

The MZ file has an LZ91 marker. The decoder produced 185,216 bytes before relocation. See target.json for both hashes and register pairs. The first three direct far calls at the recovered entry point target 23E4:0000, 2382:0000, 214B:206A relative to the load module. These are investigation leads. The image is neither a runnable EXE nor a relocated memory snapshot.

Use artifacts/known.json in goal2-archaeology. Both recorded sets match this executable. Compare one deterministic country or team table lookup against the original.

See [the roadmap](PLAN.md) and [first session](CLAUDE.md).
