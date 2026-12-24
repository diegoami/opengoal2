{ Types and global data shared by the units. The original declares the data in units not yet recovered; until then only names,
  types and sizes matter here: the build takes the addresses from src/include/names.inc, or from a name packed_XXXX itself. }
unit globals;
interface
uses u214b;
type
  string12 = string[12];
  string14 = string[14];
  string15 = string[15];
  string20 = string[20];
  note = record
    pitch, length: byte;
  end;
  streak_record = record                       { matches in a row: away or neutral, at home, in all }
    longest, current: array[0..2] of byte;
  end;
  country_record = record                      { 191 bytes }
    squad: array[1..20] of word;               { player numbers }
    unknown_28: array[$28..$29] of byte;
    group_rank: byte;                          { +2A: 1..32 on its continent }
    world_rank: byte;                          { +2B: 1..128 }
    group: byte;                               { +2C: the continent, 1..4 }
    tactics: byte;
    manager: byte;                             { +2E: 128 + the manager's number, or the country's own number }
    points: word;
    unknown_31: array[$31..$A6] of byte;
    winning, losing: streak_record;            { +A7 }
    winless, unbeaten: streak_record;
  end;
  player_record = record                       { 20 bytes }
    country, age, peak_age, rating, ability, profile, position, club_position: byte;
    caps, goals: word;
    morale, fitness, energy, tactics, status, scored: byte;
    performance: word;
  end;
  team_record = record                         { indexed by country_record.manager }
    country: byte;
    skill: byte;
    standing: shortint;
  end;
  fixture_record = record                      { 8 bytes }
    score: array[0..1] of byte;                { 254: to be played, watched if possible; 255: to be played as a result only }
    kind: byte;
    winner: shortint;                          { 0 or 1, 2 for a draw }
    team: array[0..1] of word;
  end;
  standing_record = record                     { 8 bytes }
    country: word;
    count: array[1..6] of byte;
  end;
  group_record = record                        { 56 bytes }
    place: array[1..4] of standing_record;
    fixture: array[1..12] of word;
  end;
  scorer_record = record                       { 16 bytes }
    initial: char;
    name: string[10];
    goals: word;
    player: word;
  end;
  state_record = record                        { 270 bytes }
    managers: byte;                            { 1..6 }
    turn: byte;                                { the manager who is playing now }
    group_of: array[1..6] of byte;               { by manager: the group of his country, 0 when it did not qualify }
    place_of: array[0..1, 1..6] of byte;
    advised: array[1..6] of boolean;
    best_place: array[0..1, 1..6] of byte;     { the highest kind of match reached }
    next_fixture, fixture_end: word;
    unknown_2A: array[$2A..$2D] of byte;
    host: array[1..4] of word;                 { of the continental finals }
    world_host: word;
    years, year: word;
    stage: byte;
    option_3D: byte;
    result_delay: byte;                        { 0..5, times 50 ms after a result }
    pace: byte;
    world_cup: shortint;                       { 1 in a World Cup year, 0 in one of the continental championships }
    replays: byte;
    called_up: array[1..6] of boolean;
    gone: array[1..6] of boolean;
    retired: array[1..6] of boolean;
    unknown_54: array[$54..$6B] of byte;
    goal_file, summary_file: string[80];
  end;
  number_set = set of byte;
  names_array = array[0..128] of string[15];
  player_names_array = array[0..3060] of string[10];
  initials_array = array[0..3060] of char;
  country_array = array[0..128] of country_record;
  player_array = array[0..3060] of player_record;
  team_array = array[0..134] of team_record;
  pool_array = array[0..480] of word;
  fixture_array = array[1..2409] of fixture_record;
  country_fixture_array = array[0..128, 1..36] of word;
  group_array = array[0..1, 0..1, 1..4, 1..8] of group_record;
  scorer_array = array[1..5, 1..6] of scorer_record;
const
{$IFDEF PAD}
  pad: string[201] = '';    { moves all data: the build tool finds data references by comparing two compilations }
{$ENDIF}
  set_const_695A: number_set = [];
  set_const_697A: number_set = [];
var
  manager_loop: word;
  country_names: ^names_array;
  player_names: ^player_names_array;
  initials: ^initials_array;
  manager_names: pointer;
  manager_initials: pointer;
  countries: ^country_array;
  players: ^player_array;
  team_table: ^team_array;
  game_state: ^state_record;
  pool: ^pool_array;                           { 80 more players for each manager }
  fixtures: ^fixture_array;
  country_fixtures: ^country_fixture_array;
  group_tables: ^group_array;                  { World Cup or not, finals or not, continent, group }
  game_block_A937, game_block_A93B: pointer;
  scorers: ^scorer_array;                      { by continent, 5 for the World Cup }
  set_union_A943: number_set;
  managers_fixture: word;
  match_stats: array[0..1, 0..9] of byte;
  match_scorers: array[0..1, 0..10] of record player: word; minute: byte; end;
  pool_base: array[0..6] of word;
  class_first_fixture: array[0..1] of word;
  gap_1: array[1..32] of byte;                 { gap_N: see Names.data in opengoal2/pascal.py }
  continent_colour: array[1..4] of byte;
  gap_2: array[1..32] of byte;
  continent_adjective: array[1..4] of string[10];
  position_name: array[0..13] of string[18];
  gap_3: array[1..32] of byte;
  continent_name: array[1..4] of string[7];
  home_or_away: array[0..1] of string[4];
  { packed screens (see u214b) }
  packed_142A, packed_14A6, packed_19D6, packed_1AF6, packed_2050, packed_207E, packed_20AC, packed_25CC: byte;
  packed_26F2, packed_4ED8, packed_5788, packed_5796, packed_591E, packed_5ABA, packed_5B94, packed_5C0C: byte;
  packed_5F32, packed_649A: byte;
implementation
end.
