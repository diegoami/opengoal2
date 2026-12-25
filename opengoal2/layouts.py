"""Historical, like lift.py: what the lifter knows of the game's data and routines. Offsets are in the original.

Field names start from goal2-archaeology's annotations at 272639d4; src/pascal/globals.pas is the declaration that counts.
RECORDS: name -> [(offset, field, type, ((stride, low bound, count), ...))]
POINTERS: DS offset of a far pointer -> (name, dims, element type)
GLOBALS: (first offset, end, name, dims, type)
ROUTINES: "SSSS_OOOO" -> name; + ".params", ".result", ".names", ".types" for what one routine is given
"""
import re

from .exe import ROOT

word20 = ((2, 1, 20),)
RECORDS = {
    "country": [(0, "squad", "word", word20), (0x2A, "group_rank", "byte", ()), (0x2B, "world_rank", "byte", ()),
                (0x2C, "group", "byte", ()), (0x2D, "team_tactics", "byte", ()), (0x2E, "manager", "byte", ()),
                (0x2F, "points", "word", ()), (0xA7, "winning", "streak", ()), (0xAD, "losing", "streak", ()),
                (0xB3, "winless", "streak", ()), (0xB9, "unbeaten", "streak", ())],
    "streak": [(0, "longest", "byte", ((1, 0, 3),)), (3, "current", "byte", ((1, 0, 3),))],
    "streak.size": 6,
    "country.size": 191,
    "player": [(0, "country", "byte", ()), (1, "age", "byte", ()), (2, "peak_age", "byte", ()), (3, "rating", "byte", ()),
               (4, "ability", "byte", ()), (5, "profile", "byte", ()), (6, "position", "byte", ()),
               (7, "club_position", "byte", ()), (8, "caps", "word", ()), (0xA, "goals", "word", ()),
               (0xC, "morale", "byte", ()), (0xD, "fitness", "byte", ()), (0xE, "energy", "byte", ()),
               (0xF, "tactics", "byte", ()), (0x10, "status", "byte", ()), (0x11, "scored", "byte", ()),
               (0x12, "performance", "word", ())],
    "player.size": 20,
    "team": [(0, "country", "byte", ()), (1, "skill", "byte", ()), (2, "standing", "shortint", ())],
    "team.size": 3,
    "fixture": [(0, "score", "byte", ((1, 0, 2),)), (2, "kind", "byte", ()), (3, "winner", "shortint", ()),
                (4, "team", "word", ((2, 0, 2),))],
    "fixture.size": 8,
    "state": [(0, "managers", "byte", ()), (1, "turn", "byte", ()), (2, "group_of", "byte", ((1, 1, 6),)),
              (8, "place_of", "byte", ((6, 0, 2), (1, 1, 6))),
              (0x14, "advised", "boolean", ((1, 1, 6),)), (0x1A, "best_place", "byte", ((6, 0, 2), (1, 1, 6))),
              (0x26, "next_fixture", "word", ()), (0x28, "fixture_end", "word", ()), (0x2E, "host", "word", ((2, 1, 4),)), (0x36, "world_host", "word", ()), (0x38, "years", "word", ()),
              (0x3A, "year", "word", ()), (0x3C, "stage", "byte", ()), (0x3D, "option_3D", "byte", ()),
              (0x3E, "result_delay", "byte", ()), (0x3F, "pace", "byte", ()), (0x40, "world_cup", "shortint", ()),
              (0x41, "replays", "byte", ()), (0x42, "called_up", "boolean", ((1, 1, 6),)), (0x48, "gone", "boolean", ((1, 1, 6),)),
              (0x4E, "retired", "boolean", ((1, 1, 6),)), (0x6C, "goal_file", "string[80]", ()),
              (0xBD, "summary_file", "string[80]", ())],
    "state.size": 0x10E,
    "standing": [(0, "country", "word", ()), (2, "count", "byte", ((1, 1, 6),))],
    "standing.size": 8,
    "group_table": [(0, "place", "standing", ((8, 1, 4),)), (32, "fixture", "word", ((2, 1, 12),))],
    "group_table.size": 56,
    "scorer": [(0, "initial", "char", ()), (1, "name", "string[10]", ()), (12, "goals", "word", ()), (14, "player", "word", ())],
    "scorer.size": 16,
}
POINTERS = {
    0x9B68: ("country_names", ((16, 0, 129),), "string[15]"),
    0x9B6C: ("player_names", ((11, 0, 3061),), "string[10]"),
    0x9B70: ("initials", ((1, 0, 3061),), "char"),
    0xA917: ("countries", ((191, 0, 129),), "country"),
    0xA91B: ("players", ((20, 0, 3061),), "player"),
    0xA91F: ("team_table", ((3, 0, 135),), "team"),
    0xA923: ("game_state", (), "state"),
    0xA927: ("pool", ((2, 0, 481),), "word"),
    0xA92B: ("fixtures", ((8, 1, 2409),), "fixture"),
    0xA933: ("group_tables", ((3584, 0, 2), (1792, 0, 2), (448, 1, 4), (56, 1, 8)), "group_table"),
    0xA93F: ("scorers", ((96, 1, 5), (16, 1, 6)), "scorer"),
    0xA92F: ("country_fixtures", ((72, 0, 129), (2, 1, 36)), "word"),
}
GLOBALS = [(0x7B7E, 0x7B92, "match_stats", ((10, 0, 2), (1, 0, 10)), "byte"),
           (0x6D18, 0x6D26, "pool_base", ((2, 0, 7),), "word"), (0x6936, 0x693A, "class_first_fixture", ((2, 0, 2),), "word"),
           (0x9B43, 0x9B45, "managers_fixture", (), "word")]
ROUTINES = {}
METHODS = {}        # "SSSS_OOOO" -> the object type a routine belongs to; Self is its last parameter


def _read_sources():
    """Names, parameter types and globals of the units already recovered."""
    names = (ROOT / "src/include/names.inc").read_text()
    offsets = {m[1].lower(): int(m[2], 16) for m in re.finditer(r"^(\w+)\s+equ 0x([0-9A-F]{4})\b", names, re.M)}
    for unit in ("utility", "helpview"):
        text = (ROOT / "src/pascal" / f"{unit}.pas").read_text()
        part = re.sub(r"\{[^}]*\}", "", text.split("\nimplementation")[0])
        for m in re.finditer(r"^  ([\w, ]+): (?:(array\[(\d+)\.\.(\d+)\] of )?(.+?))( = |;)", part, re.M):
            for name in m[1].split(", "):
                if name.lower() in offsets:
                    t = m[5]
                    t = t if t in ("byte", "char", "boolean", "shortint", "word", "integer", "longint") or t.startswith("string[") else "pointer" if "^" in t or t.endswith("ptr") else "byte"
                    low = offsets[name.lower()]
                    size = {"byte": 1, "char": 1, "boolean": 1, "shortint": 1, "word": 2, "integer": 2}.get(t, 4)
                    if m[2] and t == "byte":
                        GLOBALS.append((low, low + 1, name, (), "byte"))
                    elif not m[2]:
                        GLOBALS.append((low, low + size, name, (), t))
    for off, name in ((0xA96A, "screen"), (0xA96E, "back_screen"), (0xA972, "spare_screen")):
        POINTERS[off] = (name, ((160, 1, 25), (2, 1, 80)), "cell")
    RECORDS["point"], RECORDS["point.size"] = [(0, "x", "shortint", ()), (1, "y", "shortint", ())], 2
    RECORDS["cell"] = [(0, "ch", "char", ()), (1, "attr", "byte", ())]
    RECORDS["cell.size"] = 2
    GLOBALS.append((0xAAB2, 0xAAB3, "textattr", (), "byte"))


_read_sources()

# The complete units' public routines: address -> (name, parameter types, result type)
RECOVERED = {
    "000E_60CB": ('announce_stage', ['word'], None),
    "000E_68A4": ('welcome_new_manager', ['word'], None),
    "000E_7439": ('main_menu_loop', [], None),
    "16D6_00C3": ('scan_for', ['boolean', 'char', '', 'word'], 'word'),
    "16D6_055E": ('search', ['', '', '', '', '', 'boolean'], None),
    "16D6_0945": ('show_help', [], None),
    "214B_0000": ('fill_words', ['', 'word', 'word'], None),
    "214B_0018": ('fill_bytes', ['', 'word', 'word'], None),
    "214B_003C": ('move_bytes', ['', '', 'word'], None),
    "214B_007B": ('swap_bytes', ['', '', 'word'], None),
    "214B_009C": ('upcase_string', [''], 'string80'),
    "214B_00DB": ('fill_attr_bytes', ['', 'word', 'integer'], None),
    "214B_00FF": ('put_chars_forward', ['', '', 'word', 'word'], None),
    "214B_0147": ('unpack_screen', ['', ''], None),
    "214B_01A3": ('write_right', ['', 'byte', 'byte', ''], None),
    "214B_0205": ('write_right_attr', ['byte', '', 'byte', 'byte', ''], None),
    "214B_026D": ('write_at', ['', 'byte', 'byte', ''], None),
    "214B_02C8": ('write_at_attr', ['byte', '', 'byte', 'byte', ''], None),
    "214B_0329": ('unpack_to', ['', ''], None),
    "214B_0350": ('draw_message_line', ['byte', '', ''], None),
    "214B_04F8": ('message_wait_key', [''], None),
    "214B_0566": ('ask_yes_no', [''], 'boolean'),
    "214B_05DB": ('blank_back_screen', [], None),
    "214B_05F0": ('clear_row', ['word'], None),
    "214B_0625": ('save_bottom_line', [], None),
    "214B_0643": ('restore_bottom_line', [], None),
    "214B_0661": ('hide_cursor', [], None),
    "214B_0688": ('random_step', ['', 'word'], 'word'),
    "214B_06B1": ('random_1_to_n', ['word'], 'integer'),
    "214B_06D0": ('random_is_one', ['word'], 'boolean'),
    "214B_06FA": ('random_coin_flip', [], 'boolean'),
    "214B_0723": ('key_waiting', [], 'boolean'),
    "214B_08DD": ('read_key', [], None),
    "214B_0983": ('wait_key', [], None),
    "214B_0993": ('push_back_key', ['char'], None),
    "214B_09A7": ('wait_key_in_set', [''], None),
    "214B_09DA": ('number_to_string', [''], 'string20'),
    "214B_0A10": ('fatal_message', [''], None),
    "214B_0A62": ('get_mem_zeroed', ['', 'word'], None),
    "214B_0AB9": ('printer_ready', [], 'boolean'),
    "214B_0B4D": ('print_screen', [], None),
    "214B_0C57": ('test_bit', ['word', 'word'], 'boolean'),
    "214B_0C79": ('include_bit', ['word', ''], None),
    "214B_0CA1": ('exclude_bit', ['word', ''], None),
    "214B_0CCB": ('assign_bit', ['word', '', 'boolean'], None),
    "214B_0CF4": ('toggle_bit', ['word', ''], None),
    "214B_0D1C": ('min', ['', ''], 'longint'),
    "214B_0D56": ('max', ['', ''], 'longint'),
    "214B_1086": ('edit_string', ['', 'byte', 'byte', 'byte', 'byte'], None),
    "214B_136B": ('exit_restore_screen', [], None),
    "214B_13C5": ('highlight_back', ['word', 'word', 'integer'], None),
    "214B_13F6": ('move_byte', ['', 'word'], None),
    "214B_1452": ('move_byte_wrap', ['', 'word'], None),
    "214B_14AC": ('move_word', ['', 'word'], None),
    "214B_1507": ('move_word_wrap', ['', 'word'], None),
    "214B_1560": ('show_and_move', ['', 'word'], None),
    "214B_15B1": ('scroll_list', ['', '', 'word', 'word'], None),
    "214B_1765": ('message_if', ['boolean', ''], 'boolean'),
    "214B_179C": ('draw_title_screen', [], None),
    "214B_1869": ('retry_file_error', ['boolean'], 'boolean'),
    "214B_1A36": ('close_file', [], None),
    "214B_1AD1": ('write_file', ['', 'word'], 'boolean'),
    "214B_1B47": ('read_file', ['', 'word'], None),
    "214B_1BB7": ('create_file', [''], 'boolean'),
    "214B_1BF5": ('open_file', [''], 'boolean'),
    "214B_1C33": ('drive_not_c_or_d', [], 'boolean'),
    "214B_1C86": ('add_wrapped', ['', 'word', 'word', 'integer'], None),
    "214B_1D6F": ('add_wrapped_byte', ['', 'byte', 'byte', 'integer'], None),
    "214B_1E09": ('delay_ms', ['word'], None),
    "214B_1E5A": ('toggle_sound', [], None),
    "214B_1E75": ('speaker_on', [], None),
    "214B_1E8D": ('speaker_off', [], None),
    "214B_1EA1": ('beep', ['word', 'word'], None),
    "214B_1EBC": ('set_frequency', ['word'], None),
    "214B_1EF1": ('play_note', ['word', 'word', 'word'], None),
    "214B_1F87": ('play_jingle', ['word'], None),
    "214B_2000": ('clamp_integer', ['', 'integer', 'integer'], None),
    "214B_2031": ('clamp_shortint', ['', 'shortint', 'shortint'], None),
}
for _label, (_name, _params, _result) in RECOVERED.items():
    ROUTINES[_label] = _name
    ROUTINES[_label + ".params"] = _params
    if _result:
        ROUTINES[_label + ".result"] = _result
