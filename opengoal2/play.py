"""Run the original and the rebuilt GOAL.EXE in DOSBox under Xvfb with the same keys; compare the screens.

This is a smoke test of start-up, file access and the first screens, not behavioural verification.
"""
from __future__ import annotations

from concurrent.futures import ThreadPoolExecutor
import os
from pathlib import Path
import shutil
import subprocess
import tempfile
import time

from .exe import BUILD, ORIGINAL

# A new game: one manager, the third country offered, a typed name, then the bulletins and the main menu.
SHOTS = 4                           # of every step: a text cursor blinks, even between two runs of the original
STEPS = [("title", []), ("players", ["n"]), ("countries", ["Return"]), ("name", ["Down", "Down", "Return"]),
         ("typed", list("TEST")), ("bulletin", ["Return"]), ("bulletin2", ["Return"]), ("menu", ["Return"])]
CONFIG = """[sdl]
output=surface
[dosbox]
machine=svga_s3
memsize=16
[cpu]
core=normal
cycles=fixed 12000
[mixer]
nosound=true
[autoexec]
mount c "{folder}"
c:
GOAL.EXE
"""


def session(exe: Path, shots: Path, display: int) -> list[list[Path]]:
    from PIL import Image  # noqa: F401  (fail early when Pillow is missing)
    shots.mkdir(parents=True, exist_ok=True)
    env = dict(os.environ, DISPLAY=f":{display}", SDL_VIDEODRIVER="x11", SDL_AUDIODRIVER="dummy")
    with tempfile.TemporaryDirectory() as folder:
        for name in ("GOAL.DAT", "GOAL.HLP"):
            if (ORIGINAL.parent / name).exists():
                shutil.copy(ORIGINAL.parent / name, folder)
        shutil.copy(exe, Path(folder, "GOAL.EXE"))
        conf = Path(folder, "dosbox.conf")
        conf.write_text(CONFIG.format(folder=folder))
        quiet = dict(stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
        server = subprocess.Popen(["Xvfb", f":{display}", "-screen", "0", "800x600x24"], **quiet)
        box = None
        try:
            time.sleep(1)
            box = subprocess.Popen(["dosbox", "-conf", str(conf), "-noconsole"], env=env, **quiet)
            time.sleep(6)
            out = []
            for i, (label, keys) in enumerate(STEPS):
                for key in keys:
                    subprocess.run(["xdotool", "key", "--delay", "80", key], env=env, check=True, **quiet)
                    time.sleep(0.3)
                time.sleep(1.5)
                if box.poll() is not None:
                    raise RuntimeError(f"DOSBox ended before step {label}")
                taken = []
                for n in range(SHOTS):
                    path = shots / f"{i}-{label}{f'.{n}' if n else ''}.png"
                    subprocess.run(["import", "-window", "root", str(path)], env=env, check=True, **quiet)
                    taken.append(path)
                    time.sleep(0.13)
                out.append(taken)
            return out
        finally:
            for p in (box, server):
                if p:
                    p.terminate()
                    p.wait(timeout=10)


def compare(rebuilt: Path = BUILD / "GOAL.EXE") -> list[dict]:
    from PIL import Image, ImageChops
    with ThreadPoolExecutor(2) as pool:
        first = pool.submit(session, ORIGINAL, BUILD / "screens" / "original", 91)
        second = pool.submit(session, rebuilt, BUILD / "screens" / "rebuilt", 92)
        pairs = list(zip(first.result(), second.result()))
    rows = []
    for firsts, seconds in pairs:
        pictures = [[Image.open(f).convert("RGB") for f in taken] for taken in (firsts, seconds)]
        best = min((ImageChops.difference(x, y).convert("L").point(lambda v: 255 if v else 0) for x in pictures[0] for y in pictures[1]),
                   key=lambda delta: delta.histogram()[255])
        rows.append({"step": firsts[0].stem, "colours": len(pictures[0][0].getcolors(1 << 24)),
                     "different_pixels": best.histogram()[255], "box": best.getbbox()})
    return rows
