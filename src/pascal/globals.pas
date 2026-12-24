{ Types and global data shared by the units. The original declares the data in units not yet recovered; until then only names,
  types and sizes matter here: the build takes the addresses from src/include/names.inc, or from a name packed_XXXX itself. }
unit globals;
interface
uses u214b;
type
  string10 = string[10];
  string12 = string[12];
  string14 = string[14];
  string15 = string[15];
  string20 = string[20];
  tone = record
    octave, pitch, length: byte;
  end;
  note = record
    pitch, length: byte;
  end;
  streak = array[0..1, 0..2] of byte;          { the longest and the current one; away or neutral, at home, in all }
  season_record = record
    kind: byte;                                { the best match reached }
    won, drawn, lost, goals_for, goals_against: byte;
  end;
  fixture_record = record                      { 8 bytes }
    score: array[0..1] of byte;                { 254: to be played, watched if possible; 255: to be played as a result only }
    kind: byte;
    winner: shortint;                          { 0 or 1, 2 for a draw }
    team: array[0..1] of word;
  end;
  country_record = record                      { 191 bytes }
    squad: array[1..20] of word;               { player numbers }
    last_group_rank, last_world_rank: byte;
    group_rank: byte;                          { +2A: 1..32 on its continent }
    world_rank: byte;                          { +2B: 1..128 }
    group: byte;                               { +2C: the continent, 1..4 }
    team_tactics: byte;
    manager: byte;                             { +2E: 128 + the manager's number, or the country's own number }
    points: word;
    unknown_31: array[$31..$32] of byte;
    reached: array[0..1, 1..4] of byte;
    season: array[1..10] of season_record;     { the latest first }
    best: array[0..1, 0..2] of fixture_record; { the heaviest defeats and the highest wins }
    winning, losing, winless, unbeaten: streak;
  end;
  player_record = record                       { 20 bytes }
    country, age, peak_age, rating, ability, profile, position, club_position: byte;
    caps, goals: word;
    morale, fitness: shortint;
    energy: shortint;                          { 0: injured }
    tactics, status, scored: byte;
    performance: word;
  end;
  team_record = record                         { indexed by country_record.manager }
    country: byte;
    skill: byte;
    standing: shortint;
  end;
  standing_record = record                     { 8 bytes }
    country: word;
    won, drawn, lost, goals_for, goals_against, total: byte;
  end;
  group_table_record = record                        { 56 bytes }
    place: array[1..4] of standing_record;
    fixture: array[1..12] of word;
  end;
  scorer_record = record                       { 16 bytes }
    initial: char;
    name: string[10];
    goals: word;
    player: word;
  end;
  honour_record = record                       { 14 bytes }
    initial: char;
    name: string[10];
    count: word;
  end;
  state_record = record                        { 270 bytes }
    managers: byte;                            { 1..6 }
    turn: byte;                                { the manager who is playing now }
    group_of: array[1..6] of byte;               { by manager: the group of his country, 0 when it did not qualify }
    place_of: array[0..1, 1..6] of byte;
    advised: array[1..6] of boolean;
    best_place: array[0..1, 1..6] of byte;     { the highest kind of match reached }
    next_fixture, fixture_end: word;
    knockout, playoff: word;                   { the first fixtures of these rounds }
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
    pool_top, pool_line: array[1..6] of word;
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
  group_array = array[0..1, 0..1, 1..4, 1..8] of group_table_record;
  honour_table = array[1..6, 1..10] of honour_record;
  honour_table_ptr = ^honour_table;
  manager_names_array = array[0..134] of string[12];
  manager_initials_array = array[0..134] of char;
  order_array = array[0..128] of byte;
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
  manager_names: ^manager_names_array;
  manager_initials: ^manager_initials_array;
  countries: ^country_array;
  players: ^player_array;
  team_table: ^team_array;
  game_state: ^state_record;
  pool: ^pool_array;                           { 80 more players for each manager }
  fixtures: ^fixture_array;
  country_fixtures: ^country_fixture_array;
  group_tables: ^group_array;                  { World Cup or not, finals or not, continent, group }
  honours: honour_table_ptr;                      { by manager: the players with the most caps, and the most goals }
  records: honour_table_ptr;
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
  order: ^order_array;                         { the ranking shown or sorted: world_order or continent_order }
  gap_7: array[1..64] of byte;
  playing: array[0..1] of word;                { the countries of the match }
  substitutes: array[0..1] of byte;            { left in the match }
  gap_8: array[1..64] of byte;
  marking: array[0..1, 1..20] of word;         { by side and squad place: the opponent to mark, a player number }
  gap_4: array[1..64] of byte;
  start_tactics: array[0..128] of byte;
  world_order: array[0..128] of byte;
  continent_order: array[0..128] of byte;      { four continents of 32 }
  draw_order: array[0..128] of byte;
  gap_5: array[1..32] of byte;
  strip: array[0..128, 1..3] of byte;          { colours }
  gap_6: array[1..32] of byte;
  start_position: array[0..128, 1..20] of byte;
{ -- named -- }
  gap_0C1A: array[1..16] of byte;
  game_changed: boolean;
  gap_0C1B: array[1..16] of byte;
  squad_line: word;
  gap_0C1E: array[1..16] of byte;
  in_match: boolean;
  gap_0C1F: array[1..16] of byte;
  match_begun: boolean;
  gap_0C22: array[1..16] of byte;
  transfer_name: array[0..1] of string[10];
  gap_0C38: array[1..16] of byte;
  initial_letters: string[21];
  gap_0C4E: array[1..16] of byte;
  manager_count: word;
  gap_0C50: array[1..16] of byte;
  count_column: array[1..6] of byte;
  gap_0C72: array[1..16] of byte;
  saved_name: string[80];
  gap_0D02: array[1..16] of byte;
  file_line: word;
  gap_0D04: array[1..16] of byte;
  file_top: word;
  gap_0D06: array[1..16] of byte;
  melody: array[1..24] of tone;
  gap_0D4E: array[1..16] of byte;
  line_of_position: array[0..13] of byte;
  gap_0D5C: array[1..16] of byte;
  class_of_position: array[0..13] of byte;
  gap_0D6A: array[1..16] of byte;
  dashes: string[15];
  gap_0D7A: array[1..16] of byte;
  dash_colour: array[boolean] of byte;
  gap_0D7C: array[1..16] of byte;
  role_of_position: array[0..13] of byte;
  gap_0D8A: array[1..16] of byte;
  strip_column: array[1..3] of byte;
  gap_0D8E: array[1..16] of byte;
  tactic_line: word;
  gap_0D90: array[1..16] of byte;
  tactic_row: array[0..1] of byte;
  gap_0D92: array[1..16] of byte;
  usable_colour: array[0..15] of boolean;
  gap_0DA2: array[1..16] of byte;
  reached_row: array[0..1] of byte;
  gap_0DA4: array[1..16] of byte;
  reached_column: array[1..4] of byte;
  gap_0DA8: array[1..16] of byte;
  best_column: array[0..1] of byte;
  gap_0DAA: array[1..16] of byte;
  best_row: array[0..2] of byte;
  gap_0DAD: array[1..16] of byte;
  run_shift: array[0..1] of byte;
  gap_0DAF: array[1..16] of byte;
  run_column: array[0..2] of byte;
  gap_0DB2: array[1..16] of byte;
  cup_letter: array[0..1] of char;
  gap_0DB4: array[1..16] of byte;
  list_top: word;
  gap_0DB6: array[1..16] of byte;
  list_line: byte;
  gap_0DB7: array[1..16] of byte;
  difficulty: array[0..12] of string[10];
  gap_0E46: array[1..16] of byte;
  base_height: array[0..13] of byte;
  gap_0E54: array[1..16] of byte;
  extra_height: array[0..11] of byte;
  gap_0E60: array[1..16] of byte;
  foot_table: array[0..1, 0..13] of byte;
  gap_0E7C: array[1..16] of byte;
  foot_row: array[0..2] of byte;
  gap_0E80: array[1..16] of byte;
  peak_base: array[0..1] of byte;
  gap_0E82: array[1..16] of byte;
  fitness_base: array[0..1] of byte;
  gap_0E84: array[1..16] of byte;
  fitness_cap: array[0..1] of byte;
  gap_0E86: array[1..16] of byte;
  stars: string[9];
  gap_0E90: array[1..16] of byte;
  marking_name: array[0..1] of string[10];
  gap_0EA6: array[1..16] of byte;
  keeper_option_1: array[0..1] of string[15];
  gap_0EC6: array[1..16] of byte;
  keeper_option_2: array[0..1] of string[15];
  gap_0EE6: array[1..16] of byte;
  mark_table: array[0..4, 0..13] of char;
  gap_0F2C: array[1..16] of byte;
  foot_name: array[0..1] of string[5];
  gap_0F38: array[1..16] of byte;
  own_tactic_line: word;
  gap_0F3A: array[1..16] of byte;
  sort_from: array[0..1] of byte;
  gap_0F3C: array[1..16] of byte;
  sort_to: array[0..1] of byte;
  gap_0F3E: array[1..16] of byte;
  table_kinds: number_set;
  gap_0F5E: array[1..16] of byte;
  stage_name: array[0..1] of string[10];
  gap_0F74: array[1..16] of byte;
  stage_name_row: array[0..1] of byte;
  gap_0F76: array[1..16] of byte;
  draw_slots: array[1..4, 1..4] of byte;
  gap_0F86: array[1..64] of byte;
  round_pairs: array[2..12, 1..12, 1..2] of byte;
  gap_108E: array[1..16] of byte;
  friendly_group: array[1..8, 1..6] of byte;
  gap_10BE: array[1..16] of byte;
  single_round: array[1..6, 1..2] of byte;
  gap_10CA: array[1..16] of byte;
  finals_slots: array[1..4, 0..3] of byte;
  gap_10DA: array[1..16] of byte;
  finals_order: array[1..8, 1..4] of byte;
  gap_10FA: array[1..16] of byte;
  order_start: array[1..4] of byte;
  gap_10FE: array[1..16] of byte;
  final_places: array[1..4] of byte;
  gap_118A: array[1..16] of byte;
  player_age: array[0..1] of byte;
  gap_118C: array[1..16] of byte;
  pool_age: array[0..1] of byte;
  gap_118E: array[1..16] of byte;
  first_stage: array[0..1] of byte;
  gap_6AC0: array[1..32] of byte;
  tactic_name: array[1..8, 0..1] of string[15];
  gap_6EB4: array[1..16] of byte;
  descriptor: array[0..153] of string[15];
  gap_6BC0: array[1..16] of byte;
  tactic_order: array[1..8] of byte;
  gap_699A: array[1..16] of byte;
  name_colour: array[0..13] of byte;
  gap_69A8: array[1..16] of byte;
  position_glyph: array[0..13] of char;
  gap_7884: array[1..16] of byte;
  status_label: array[0..15] of byte;
  gap_7894: array[1..16] of byte;
  skill_label: array[0..15] of byte;
  gap_78A3: array[1..16] of byte;
  morale_label: array[0..32] of byte;
  gap_78C4: array[1..16] of byte;
  hardness_label: array[0..16] of byte;
  gap_78D5: array[1..16] of byte;
  fitness_label: array[0..32] of byte;
  gap_78F6: array[1..16] of byte;
  energy_label: array[0..32] of byte;
  gap_7917: array[1..16] of byte;
  leadership_label: array[0..7] of byte;
  gap_6DD9: array[1..16] of byte;
  skill_curve: array[1..16, 0..11] of byte;
  gap_6D26: array[1..16] of byte;
  skill_order: array[0..13, 1..12] of byte;
  gap_7920: array[1..16] of byte;
  step: array[0..1] of shortint;
  gap_1102: array[1..16] of byte;
  finals_groups: array[0..1] of byte;
  gap_1104: array[1..16] of byte;
  group_rounds: array[0..1] of byte;
  gap_1106: array[1..16] of byte;
  friendly_rounds: array[0..1] of byte;
  gap_1108: array[1..16] of byte;
  score_colour: array[0..1] of byte;
  gap_110A: array[1..16] of byte;
  kind_colour: array[0..1] of byte;
  gap_110C: array[1..16] of byte;
  reborn_age: array[0..1] of byte;
  gap_110E: array[1..16] of byte;
  retirement_age: array[0..1] of byte;
  gap_1110: array[1..16] of byte;
  table_continents: array[0..1] of byte;
  gap_1112: array[1..16] of byte;
  table_groups: array[0..1] of byte;
  gap_1114: array[1..16] of byte;
  view_column: array[1..3] of byte;
  gap_1117: array[1..16] of byte;
  view_width: array[1..3] of byte;
  gap_111A: array[1..16] of byte;
  continent_column: array[1..4] of byte;
  gap_111E: array[1..16] of byte;
  continent_row: array[1..4] of byte;
  gap_1122: array[1..16] of byte;
  continent_width: array[1..4] of byte;
  gap_1126: array[1..16] of byte;
  playoff_row: array[1..8] of byte;
  gap_112E: array[1..16] of byte;
  playoff_score_row: array[1..4] of byte;
  gap_1132: array[1..16] of byte;
  playoff_winner_row: array[1..4] of byte;
  gap_1136: array[1..16] of byte;
  finals_group_count: array[0..1] of byte;
  gap_1138: array[1..16] of byte;
  finals_row: array[1..10] of byte;
  gap_1142: array[1..16] of byte;
  finals_column: array[0..1] of byte;
  gap_1144: array[1..16] of byte;
  finals_score_row: array[7..10] of byte;
  gap_1148: array[1..16] of byte;
  finals_score_column: array[0..1] of byte;
  gap_114A: array[1..16] of byte;
  knockout_row: array[1..16] of byte;
  gap_115A: array[1..16] of byte;
  knockout_column: array[1..16] of byte;
  gap_116A: array[1..16] of byte;
  knockout_score_row: array[1..16] of byte;
  gap_117A: array[1..16] of byte;
  knockout_score_column: array[1..16] of byte;
  gap_9B45: array[1..16] of byte;
  line_strength: array[0..3, 0..1] of integer;
  gap_9B55: array[1..16] of byte;
  lineup_changed: byte;
  gap_9B5A: array[1..16] of byte;
  mean_morale: word;
  gap_9B5C: array[1..16] of byte;
  mean_fitness: word;
  gap_9B5E: array[1..16] of byte;
  mean_hardness: word;
  gap_9B60: array[1..16] of byte;
  mean_energy: word;
  gap_9B62: array[1..16] of byte;
  mean_age: word;
  gap_9B64: array[1..16] of byte;
  mean_caps: word;
  gap_9B66: array[1..16] of byte;
  chosen_country: word;
  gap_0C20: array[1..16] of byte;
  tactics_locked: byte;
  gap_1296: array[1..112] of byte;
  packed_continent: array[1..4] of string[100];
{ -- unnamed data -- }
  packed_0C56: byte;
  packed_0CC4: byte;
  packed_1190: byte;
  packed_1230: byte;
  packed_14F4: byte;
  packed_15A4: byte;
  packed_1704: byte;
  packed_1726: byte;
  packed_1766: byte;
  packed_17A8: byte;
  packed_189C: byte;
  packed_18E6: byte;
  packed_1ABC: byte;
  packed_1B0E: byte;
  packed_1D3A: byte;
  packed_1E0C: byte;
  packed_1FF2: byte;
  packed_2020: byte;
  packed_23CC: byte;
  packed_268A: byte;
  packed_269C: byte;
  packed_27FC: byte;
  packed_280E: byte;
  packed_28D4: byte;
  packed_29D2: byte;
  packed_2C02: byte;
  packed_2C68: byte;
  packed_2D3C: byte;
  packed_2D5A: byte;
  packed_2D7A: byte;
  packed_2DE4: byte;
  packed_2E0C: byte;
  packed_2E36: byte;
  packed_2EF4: byte;
  packed_3308: byte;
  packed_351E: byte;
  packed_36F2: byte;
  packed_386E: byte;
  packed_3BD8: byte;
  packed_46C6: byte;
  packed_47CC: byte;
  packed_486E: byte;
  packed_4BBE: byte;
  packed_57F0: byte;
  packed_5A1A: byte;
  packed_5F66: byte;
implementation
end.
