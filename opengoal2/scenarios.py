"""Play the original and the compiled game in step, and compare their memory: the state of the game and the random seed.

Two DOSBoxes get the same keys. A key is sent only when both programs are at rest, and before each one the whole data segment and
every array of the heap are compared. This is a check on behaviour that the comparison of bytes does not include: the
program that runs, with its own header, memory allocation and library.

Turbo Pascal does not clear its variables. Until the game sets them they hold what was in memory, which differs: the original unpacks
itself there. A byte that differs at the start is left out while each program has in it what it had then.

What the tool writes, and always to both: the clock before the first seed is drawn from it, the length of the pauses, and the
seed after a celebration, which draws random colours until a key is pressed.
"""
from __future__ import annotations

import os
from pathlib import Path
import re
import shutil
import subprocess
import tempfile
import time

from .exe import BUILD, ORIGINAL
from .play import CONFIG

DATA_END = 0xAAA6                   # of the author's variables
MARK, MARK_AT = b"\x0bdemoralised", 0x6ED4
QUIET = dict(stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
# The seed of the crowd noise (0791) comes from the clock of the BIOS, and is copied with the state for replays; the length of a
# delay is measured at the start. Randomize takes the seed from the clock: hour and minute in the low word, the only one the
# author's generator uses (214B:0688), seconds and hundredths in the high word. These depend on the moment, not on the game.
STATE, SAVED_STATE = 0x7C3E, 0x8439  # match_state and saved_state (0791)
NOISE = [0x8336, 0x8337, SAVED_STATE + 0x8336 - STATE, SAVED_STATE + 0x8337 - STATE]
IGNORED = set(NOISE) | set(range(0xA9FF, 0xAA03)) | {0x7B64, 0x7B65}
# Pointer variable -> size: the blocks of a saved game that are on the heap (1771:027B).
HEAP = {"country_names": (0x9B68, 0x810), "player_names": (0x9B6C, 0x8387), "initials": (0x9B70, 0xBF5), "manager_names": (0x9B74, 0x6DB),
        "manager_initials": (0x9B78, 135), "countries": (0xA917, 0x603F), "players": (0xA91B, 0xEF24), "team_table": (0xA91F, 405),
        "game_state": (0xA923, 270), "pool": (0xA927, 962), "fixtures": (0xA92B, 0x4B48), "country_fixtures": (0xA92F, 0x2448),
        "group_tables": (0xA933, 0x1C00), "honours": (0xA937, 840), "records": (0xA93B, 840), "scorers": (0xA93F, 480),
        "back_screen": (0xA96E, 4000)}


class Game:
    """A program in its own DOSBox and display, with its memory open."""

    def __init__(self, exe: Path, display: int, files=()):
        self.folder = Path(tempfile.mkdtemp())
        for f in (ORIGINAL.parent / "GOAL.DAT", ORIGINAL.parent / "GOAL.HLP", *files):
            shutil.copy(f, self.folder)
        shutil.copy(exe, self.folder / "GOAL.EXE")
        conf = self.folder / "dosbox.conf"
        conf.write_text(CONFIG.format(folder=self.folder).replace("fixed 12000", "fixed 60000"))
        self.env = dict(os.environ, DISPLAY=f":{display}", SDL_VIDEODRIVER="x11", SDL_AUDIODRIVER="dummy")
        self.server = subprocess.Popen(["Xvfb", f":{display}", "-screen", "0", "800x600x24"], **QUIET)
        time.sleep(1)
        self.box = subprocess.Popen(["dosbox", "-conf", str(conf), "-noconsole"], env=self.env, **QUIET)

    def attach(self) -> bool:
        """Find the data segment by a text and a pointer in it."""
        self.memory = open(f"/proc/{self.box.pid}/mem", "r+b", 0)
        for line in Path(f"/proc/{self.box.pid}/maps").read_text().splitlines():
            low, high = (int(x, 16) for x in line.split()[0].split("-"))
            if " rw" not in line or not 16 << 20 <= high - low < 200 << 20:
                continue
            block = self.at(low, high - low)
            for m in re.finditer(re.escape(MARK), block):
                p = m.start() - MARK_AT
                seed, segment = (int.from_bytes(block[p + i:p + i + 2], "little") for i in (0xA978, 0xA97A))
                if p >= 0 and seed == 0x7B62 and p >= segment * 16:
                    self.data, self.zero = low + p, low + p - segment * 16
                    return True
        return False

    def at(self, address: int, size: int) -> bytes:
        self.memory.seek(address)
        return self.memory.read(size)

    def ds(self, offset: int, size: int) -> bytes:
        return self.at(self.data + offset, size)

    def heap(self, name: str) -> bytes:
        pointer, size = HEAP[name]
        p = self.ds(pointer, 4)
        return self.at(self.zero + int.from_bytes(p[2:], "little") * 16 + int.from_bytes(p[:2], "little"), size)

    def state(self) -> dict[str, bytes]:
        data = bytearray(self.ds(0, DATA_END))
        for i in IGNORED:
            data[i] = 0
        return {"data": bytes(data)} | {n: self.heap(n) for n in HEAP}

    def text(self) -> str:
        return self.heap("back_screen")[::2].decode("cp437")

    def key_waits(self) -> bool:
        """A key is in the buffer of the BIOS: the program is not reading the keyboard at the moment."""
        return self.at(self.zero + 0x41A, 2) != self.at(self.zero + 0x41C, 2)

    def key(self, name: str):
        subprocess.run(["xdotool", "key", "--delay", "50", name], env=self.env, check=True, **QUIET)

    def close(self):
        for p in (self.box, self.server):
            p.terminate()
            p.wait(timeout=10)
        shutil.rmtree(self.folder, ignore_errors=True)


def differences(a: dict, b: dict) -> list[str]:
    out = []
    for n in a:
        if a[n] != b[n]:
            where = [i for i, (x, y) in enumerate(zip(a[n], b[n])) if x != y]
            out.append(f"{n}: {len(where)} bytes, " + " ".join(f"{i:04X}:{a[n][i]:02X}/{b[n][i]:02X}" for i in where[:40]))
    return out


class Pair:
    """Both programs, in step. `log` counts the comparisons and keeps the seeds seen, in order."""

    def __init__(self, display: int, files=((), ()), clock=(20, 15)):
        self.clock = clock
        self.games = [Game(ORIGINAL, display, files[0]), Game(BUILD / "COMPILED.EXE", display + 1, files[1])]
        self.compared, self.seeds, self.keys = 0, [], 0
        self.parties = 0
        self.first, self.written, self.restored = None, set(), 0
        end = time.time() + 30
        for g in self.games:
            while not g.attach():
                if time.time() > end:
                    raise SystemExit("the game was not found in the memory of DOSBox")
                time.sleep(0.5)

    def write(self, address: str, offset: int, value: bytes):
        for g in self.games:
            g.memory.seek(getattr(g, address) + offset)
            g.memory.write(value)

    def hurry(self):
        """Shorten the pauses, in both alike. Only while the games wait for a key: a pause under way counts until it meets
        this number."""
        self.write("data", 0xA9FF, (40).to_bytes(4, "little"))

    def settle(self, limit: float = 120) -> dict:
        """Wait until neither program changes its memory and both are equal; the state then."""
        end, last, since, still, calm, party = time.time() + limit, None, time.time(), 0, (None, 0), False
        while time.time() < end:
            # The noise seed is part of this: it changes all the time while a match runs.
            now = [(g.ds(0, DATA_END), g.heap("game_state"), g.heap("back_screen")) for g in self.games]
            rest = [(d[:0x7B62] + d[0x7B64:0x8336] + d[0x8338:], g, b) for d, g, b in now]
            if rest != calm[0]:
                calm = rest, time.time()
            elif now != last and not party and time.time() - calm[1] > 3:
                # Only the seed changes: the crowd celebrates in random colours until a key is pressed (000E:045D).
                party = True
                for g in self.games:
                    g.key("Return")
                continue
            if now != last or any(g.key_waits() for g in self.games):
                last, since, still = now, time.time(), 0        # a difference counts only while both stand still
            elif time.time() - since > 0.3:
                if party:                       # how long it took has decided the seed: go on with the same one in both
                    self.write("data", 0x7B62, self.games[0].ds(0x7B62, 2))
                    self.parties, party = self.parties + 1, False
                a, b = (g.state() for g in self.games)
                self.leave_out_unset(a, b)
                found = differences(a, b)
                if not found:
                    self.compared += 1
                    if not self.seeds or self.seeds[-1] != self.seed:
                        self.seeds.append(self.seed)
                    return a
                still = still or time.time()
                if time.time() - still > 8:
                    raise SystemExit(f"the programs differ after {self.keys} keys: {'; '.join(found)}")
            time.sleep(0.05)
        a, b = (g.state() for g in self.games)
        self.leave_out_unset(a, b)
        time.sleep(1)
        moving = [[f"{i:04X}" for i, (x, y) in enumerate(zip(old["data"], g.ds(0, DATA_END))) if x != y and i not in IGNORED][:12]
                  for old, g in zip((a, b), self.games)]
        raise SystemExit(f"the programs did not come to rest after {self.keys} keys; keys waiting {[g.key_waits() for g in self.games]}, "
                         f"changing {moving}, differences {differences(a, b)}\n" + "\n".join(g.text() for g in self.games))

    def leave_out_unset(self, a: dict, b: dict):
        """A byte is left out only while both programs have in it exactly what each had at the start. A replay can bring such a byte
        back after it was set, as the state that it restores was kept before; those are counted."""
        x, y = bytearray(a["data"]), bytearray(b["data"])
        if self.first is None:
            self.first = {i: (x[i], y[i]) for i in range(0x7B2C, DATA_END) if x[i] != y[i]}      # variables, not constants
        now = {i for i, first in self.first.items() if (x[i], y[i]) == first}
        self.restored += bool(now & self.written)
        self.written |= set(self.first) - now
        for i in now:
            x[i] = y[i] = 0
        for i in range(SAVED_STATE, SAVED_STATE + 2043):        # a copy for replays, of unset bytes too
            if x[i] != y[i] and self.first.get(i - SAVED_STATE + STATE) == (x[i], y[i]):
                x[i] = y[i] = 0
        a["data"], b["data"] = bytes(x), bytes(y)

    @property
    def seed(self) -> int:
        return int.from_bytes(self.games[0].ds(0x7B62, 2), "little")

    def key(self, *names: str) -> dict:
        for n in names:
            for g in self.games:
                g.key(n)
            self.keys += 1
            state = self.settle()
        return state

    def word(self, state, name, offset) -> int:
        return int.from_bytes(state[name][offset:offset + 2], "little")

    def close(self):
        for g in self.games:
            g.close()

    # ---- what the scenarios have in common
    def new_game(self) -> dict:
        self.settle()
        self.key("n")
        self.hurry()
        self.key("Return", "Down", "Down", "Return", *"TEST")
        # The first seed is the hour and the minute (randomize), so the emulated clock is set: the same new game every time.
        hour, minute = self.clock
        self.write("zero", 0x46C, int((hour * 3600 + minute * 60 + 10) * 18.2065).to_bytes(4, "little"))
        return self.to_menu(self.key("Return"))

    def at_menu(self, state) -> bool:
        return "play next game" in state["back_screen"][::2].decode("cp437")

    def to_menu(self, state) -> dict:
        """Answer whatever is asked until the main menu is back."""
        before, turn = None, 0
        while not self.at_menu(state):
            turn = turn + 1 if state == before else 0
            before = state
            choices = ["Return", "Escape", "n"]
            if turn > 12:
                raise SystemExit("no key gets on from:\n" + state["back_screen"][::2].decode("cp437"))
            state = self.key(choices[turn % len(choices)])
        return state

    def play_next(self, state) -> dict:
        """The assistant's squad first (Insert), as injured players keep a match from beginning; then the next match."""
        state = self.key("space", "Insert")
        for name in ("Escape", "Escape", "Return") * 3:
            if self.at_menu(state):
                break
            state = self.key(name)
        while state["data"][0xB0] != 6:                                        # menu_line
            state = self.key("Down")
        return self.to_menu(self.key("Return"))

    def report(self) -> str:
        return (f"{self.compared} comparisons of all state equal, {len(self.seeds)} successive random seeds the same, "
                f"{len(set(self.first) - self.written)} bytes of variables never set"
                + (f", leftovers brought back by a replay in {self.restored}" if self.restored else "")
                + (f", {self.parties} celebrations, after which both got the same seed" if self.parties else ""))


def watched_match(display: int) -> str:
    pair = Pair(display)
    try:
        state = pair.new_game()
        state = pair.play_next(state)
        score = state["fixtures"][:8].hex()
        lines = sum(state["data"][0x7C3E + 6 * i] != 255 for i in range(200))
        stats = state["data"][0x7B7E:0x7B92].hex(" ")
        return f"watched match: {pair.report()}; {lines} lines of commentary, statistics {stats}, first fixture {score}"
    finally:
        pair.close()


def season(display: int, clock=(20, 15)) -> str:
    """From a new game until the count of years moves: a whole competition with its finals, ageing and the next draw."""
    pair = Pair(display, clock=clock)
    try:
        state = pair.new_game()
        start = pair.word(state, "game_state", 0x38)
        stages = [state["game_state"][0x3C]]
        for played in range(1, 1000):
            state = pair.play_next(state)
            if state["game_state"][0x3C] != stages[-1]:
                stages.append(state["game_state"][0x3C])
                print(f"season: round {played}, stage {stages[-1]}, {pair.compared} comparisons", flush=True)
            if pair.word(state, "game_state", 0x38) != start:
                break
        return f"season from {clock[0]}:{clock[1]:02d}: {played} rounds, stages {stages}; {pair.report()}"
    finally:
        pair.close()


def save_and_resume(display: int) -> str:
    """Save in both, compare the files, load each file in the other program, and play on."""
    pair = Pair(display)
    keep = Path(tempfile.mkdtemp())
    try:
        state = pair.play_next(pair.new_game())
        pair.key("F7")
        state = pair.to_menu(pair.key("Return"))
        files = [next(g.folder.glob("*.GL")) for g in pair.games]
        contents = [f.read_bytes() for f in files]
        if contents[0] != contents[1]:
            raise SystemExit("the saved games differ")
        crossed = []
        for i, f in enumerate(files):
            (keep / str(1 - i)).mkdir()
            crossed.insert(0, Path(shutil.copy(f, keep / str(1 - i) / f.name)))
    finally:
        pair.close()
    again = Pair(display, files=([crossed[0]], [crossed[1]]))
    try:
        again.settle()
        loaded = again.to_menu(again.key("y"))
        again.hurry()
        for name in set(HEAP) - {"back_screen"}:
            if loaded[name] != state[name]:
                raise SystemExit(f"{name} is not as it was saved")
        for _ in range(3):
            loaded = again.play_next(loaded)
        return (f"save and resume: files of {len(contents[0])} bytes equal, each loaded by the other program with the state as saved; "
                f"{pair.report()}; then {again.report()}")
    finally:
        again.close()
        shutil.rmtree(keep, ignore_errors=True)


SCENARIOS = {"match": watched_match, "season": season, "champions": lambda display: season(display, (22, 46)),
             "save": save_and_resume}
