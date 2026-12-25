{ Unit 1771: the state of the game: countries, squads, players, tactics, fixtures, the competitions, and saved games. }
{$V-}
unit manage;
interface
uses crt, dos, utility, globals;

const
  game_changed: boolean = true;
  squad_line: word = 1;
const
  in_match: boolean = false;
  match_begun: boolean = false;
  tactics_locked: shortint = 0;
  viewing_file: boolean = false;               { a saved goal or match }
  transfer_name: array[0..1] of string[10] = ('Saving', 'Loading');
  initial_letters: string[21] = 'ABCDEFGHIJKLMNOPRSTVW';
  manager_count: word = 1;
  count_column: array[1..6] of byte = (43, 45, 47, 49, 51, 53);
  packed_0C56: array[0..27] of char = #129#7#1'P'#255#7'-'#0'"'#255#2' '#255#130'loading '#255#7'-'#0'#'#0;
  saved_name: string[80] = 'SAVED';
const
  packed_0CC4: array[0..61] of char = #129#7#1'P'#255#3'Please enter name of saved game :'#255#2' '#0#10#255 +
    #5'. '#0#2#255#2' '#0#3#255#3' '#254#0#26#0;
  file_line: word = 1;
  file_top: word = 1;
  melody: array[1..24] of tone = ((octave: 1; pitch: 2; length: 2), (octave: 1; pitch: 0; length: 1),
    (octave: 0; pitch: 11; length: 2), (octave: 0; pitch: 7; length: 1), (octave: 0; pitch: 11; length: 5),
    (octave: 1; pitch: 2; length: 1), (octave: 1; pitch: 4; length: 1), (octave: 1; pitch: 2; length: 1),
    (octave: 0; pitch: 11; length: 1), (octave: 0; pitch: 9; length: 2), (octave: 0; pitch: 2; length: 1),
    (octave: 0; pitch: 6; length: 5), (octave: 0; pitch: 9; length: 1), (octave: 0; pitch: 11; length: 1),
    (octave: 0; pitch: 9; length: 1), (octave: 0; pitch: 6; length: 1), (octave: 0; pitch: 9; length: 2),
    (octave: 0; pitch: 4; length: 1), (octave: 0; pitch: 9; length: 4), (octave: 0; pitch: 4; length: 1),
    (octave: 0; pitch: 6; length: 1), (octave: 0; pitch: 7; length: 2), (octave: 0; pitch: 1; length: 1),
    (octave: 0; pitch: 2; length: 7));
  line_of_position: array[0..13] of byte = (0, 1, 1, 4, 4, 2, 2, 2, 2, 5, 5, 5, 3, 3);
  class_of_position: array[0..13] of byte = (0, 1, 1, 1, 1, 2, 2, 2, 2, 2, 2, 2, 3, 3);
  dashes: string[15] = '---------------';
  dash_colour: array[boolean] of byte = (9, 7);
  role_of_position: array[0..13] of byte = (0, 1, 1, 4, 4, 2, 2, 2, 2, 5, 5, 5, 3, 3);
  strip_column: array[1..3] of byte = (29, 31, 33);
const
  tactic_line: word = 1;
  tactic_row: array[0..1] of byte = (8, 9);
  usable_colour: array[0..15] of boolean = (false, false, false, false, false, false, true, false, false, true,
    true, true, true, false, true, true);
  reached_row: array[0..1] of byte = (6, 4);
  reached_column: array[1..4] of byte = (66, 70, 74, 78);
  best_column: array[0..1] of byte = (42, 15);
  best_row: array[0..2] of byte = (22, 21, 23);
  run_shift: array[0..1] of byte = (0, 4);
  run_column: array[0..2] of byte = (50, 42, 58);
  cup_letter: array[0..1] of char = 'AE';
  list_top: word = 1;
  list_line: byte = 1;
  difficulty: array[0..12] of string[10] = ('IMPOSSIBLE', 'VERY HARD', 'A STRUGGLE', 'HARD TASK', 'DIFFICULT',
    'CHALLENGE', 'AVERAGE', 'POSSIBLE', 'QUITE EASY', 'EASY TASK', 'VERY EASY', 'SIMPLE', 'TOO EASY');
  base_height: array[0..13] of byte = (71, 68, 71, 67, 67, 67, 68, 67, 67, 67, 65, 65, 71, 67);
  extra_height: array[0..11] of byte = (2, 0, 4, 1, 5, 3, 2, 1, 3, 2, 1, 2);
  foot_table: array[0..1, 0..13] of byte = ((1, 1, 1, 0, 1, 1, 1, 0, 1, 1, 0, 1, 1, 1),
    (0, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 1, 0, 0));
  foot_row: array[0..2] of byte = (0, 1, 0);
const
  peak_base: array[0..1] of byte = (27, 30);
  fitness_base: array[0..1] of byte = (16, 13);
  fitness_cap: array[0..1] of byte = (32, 25);
  stars: string[9] = '*********';
  marking_name: array[0..1] of string[10] = ('zonal', 'man to man');
  keeper_option_1: array[0..1] of string[15] = ('stay in box', 'leave box');
  keeper_option_2: array[0..1] of string[15] = ('throw the ball', 'kick from hand');
  position_letter: array[0..13] of char = 'GSCbBD'#128'mMFwW'#155'$';
  mark_order: array[1..4, 0..13] of char = (#13#9#12#11#10#6#5#4#3#2#4#3#2#2, #13#13#13#8#7#9#6#8#7#5#2#2#3#4,
    #13#12#9#13#13#7#8#11#10#4#5#5#4#3, #13#11#10#9#9#8#7#5#5#3#8#7#5#5);
  foot_name: array[0..1] of string[5] = ('left', 'right');
  own_tactic_line: word = 1;
  sort_from: array[0..1] of byte = (1, 12);
  sort_to: array[0..1] of byte = (11, 20);
  table_kinds: number_set = [continental_groups..continental_knockout, world_groups..world_final];
  stage_name: array[0..1] of string[10] = ('QUALIFYING', 'FINALS');
  stage_name_row: array[0..1] of byte = (4, 6);
  draw_slots: array[1..4, 1..4] of byte = ((1, 2, 3, 4), (2, 3, 4, 1), (3, 4, 2, 1), (4, 1, 2, 3));
  round_pairs: array[2..12, 1..12, 1..2] of byte = (((1, 4), (2, 3), (3, 1), (4, 2), (2, 1), (3, 4), (1, 2),
    (4, 3), (1, 3), (2, 4), (4, 1), (3, 2)), ((2, 3), (3, 1), (4, 2), (2, 1), (3, 4), (1, 4), (1, 2), (4, 3),
    (1, 3), (2, 4), (3, 2), (4, 1)), ((1, 2), (4, 3), (1, 3), (2, 4), (4, 1), (3, 2), (1, 4), (2, 3), (3, 1),
    (4, 2), (2, 1), (3, 4)), ((1, 4), (2, 3), (3, 4), (1, 2), (3, 1), (4, 2), (3, 2), (2, 1), (4, 3), (1, 3),
    (2, 4), (4, 1)), ((2, 1), (1, 4), (3, 1), (2, 3), (4, 2), (3, 4), (1, 2), (3, 2), (4, 3), (2, 4), (4, 1),
    (1, 3)), ((1, 2), (4, 3), (3, 2), (1, 4), (2, 3), (3, 1), (4, 2), (2, 1), (1, 3), (2, 4), (4, 1), (3, 4)),
    ((3, 4), (1, 2), (3, 1), (4, 2), (1, 4), (2, 3), (3, 2), (2, 1), (4, 3), (1, 3), (2, 4), (4, 1)), ((1, 4),
    (3, 1), (2, 3), (4, 2), (2, 1), (3, 4), (1, 2), (2, 4), (4, 1), (3, 2), (4, 3), (1, 3)), ((4, 2), (2, 1),
    (3, 4), (4, 3), (1, 4), (1, 2), (2, 3), (3, 1), (1, 3), (2, 4), (4, 1), (3, 2)), ((1, 2), (4, 3), (1, 3),
    (2, 4), (4, 1), (3, 2), (1, 4), (2, 3), (3, 1), (4, 2), (2, 1), (3, 4)), ((3, 1), (4, 2), (3, 2), (2, 1),
    (4, 3), (1, 4), (2, 3), (3, 4), (1, 2), (1, 3), (2, 4), (4, 1)));
  friendly_group: array[1..8, 1..6] of byte = ((3, 0, 5, 0, 7, 0), (4, 0, 6, 0, 8, 0), (0, 2, 0, 8, 0, 6),
    (0, 1, 0, 7, 0, 5), (8, 0, 0, 2, 3, 0), (7, 0, 0, 1, 4, 0), (0, 5, 3, 0, 0, 2), (0, 6, 4, 0, 0, 1));
  single_round: array[1..6, 1..2] of byte = ((1, 2), (3, 4), (1, 3), (2, 4), (1, 4), (2, 3));
  finals_slots: array[1..4, 0..3] of byte = ((4, 2, 3, 2), (3, 1, 4, 1), (4, 1, 4, 2), (3, 2, 3, 1));
  finals_order: array[1..8, 1..4] of byte = ((2, 4, 8, 6), (4, 10, 8, 2), (6, 10, 14, 12), (12, 20, 16, 18),
    (18, 20, 22, 14), (16, 22, 30, 24), (26, 24, 32, 28), (32, 28, 30, 26));
  order_start: array[1..4] of byte = (1, 33, 65, 97);
  final_places: array[1..4] of byte = (255, 254, 253, 252);
  finals_groups: array[0..1] of byte = (2, 8);
  group_rounds: array[0..1] of byte = (12, 6);
  friendly_rounds: array[0..1] of byte = (5, 7);
  score_colour: array[0..1] of byte = (13, 15);
  kind_colour: array[0..1] of byte = (7, 5);
  reborn_age: array[0..1] of byte = (25, 28);
  retirement_age: array[0..1] of byte = (30, 33);
  table_continents: array[0..1] of byte = (4, 1);
  table_groups: array[0..1] of byte = (8, 2);
  view_column: array[1..3] of byte = (40, 55, 66);
  view_width: array[1..3] of byte = (12, 8, 14);
  continent_column: array[1..4] of byte = (4, 4, 15, 17);
  continent_row: array[1..4] of byte = (19, 22, 19, 22);
  continent_width: array[1..4] of byte = (8, 10, 8, 6);
  playoff_row: array[1..8] of byte = (8, 9, 11, 12, 14, 15, 17, 18);
  playoff_score_row: array[1..4] of byte = (9, 12, 13, 16);
  playoff_winner_row: array[1..4] of byte = (10, 11, 14, 15);
  finals_group_count: array[0..1] of byte = (2, 8);
  finals_row: array[1..10] of byte = (9, 11, 13, 15, 17, 19, 8, 14, 16, 11);
  finals_column: array[0..1] of byte = (6, 27);
  finals_score_row: array[7..10] of byte = (9, 14, 17, 12);
  finals_score_column: array[0..1] of byte = (26, 46);
  knockout_row: array[1..16] of byte = (7, 9, 11, 13, 15, 17, 19, 21, 8, 12, 16, 20, 10, 18, 19, 14);
  knockout_column: array[1..16] of byte = (4, 4, 4, 4, 4, 4, 4, 4, 24, 24, 24, 24, 44, 44, 64, 64);
  knockout_score_row: array[1..16] of byte = (7, 10, 11, 14, 15, 18, 19, 22, 8, 13, 16, 21, 11, 18, 21, 16);
  knockout_score_column: array[1..16] of byte = (23, 23, 23, 23, 23, 23, 23, 23, 43, 43, 43, 43, 63, 63, 78, 78);
  player_age: array[0..1] of byte = (28, 31);
  pool_age: array[0..1] of byte = (17, 20);
  first_stage: array[0..1] of byte = (2, 5);
var
  saved_competitive: byte;
  competitive: shortint;
  quick: byte;
  result_only: byte;
  marking: marking_table;                        { by side and squad place: the opponent to mark, a player number }
  saved_marking: marking_table;
  saved_morale: morale_table;
  morale_before: morale_table;
  saved_playing: country_pair;
  playing: country_pair;                         { the countries of the match }
  saved_substitutes: side_bytes;
  substitutes: side_bytes;                       { left in the match }
  goals_scored: side_bytes;
  saved_goals: side_bytes;
  may_substitute: byte;
  must_answer: byte;
  saved_answer: byte;
  managers_fixture: word;
  line_strength: array[0..3, 0..1] of integer;
  lineup_changed: byte;
  order: ^order_array;                           { the ranking shown or sorted: world_order or continent_order }
  mean_morale: word;
  mean_fitness: word;
  mean_hardness: word;
  mean_energy: word;
  mean_age: word;
  mean_caps: word;
  chosen_country: word;

function draw_initial: char;
procedure load_game_data;
function open_saved_game_file(loading: byte): boolean;
function ask_load_saved_game: boolean;
procedure save_game;
procedure ask_quit;
function format_manager_name(manager_index: word): string14;
procedure edit_manager_name(manager_index: word; row: word; column: word);
function manager_bonus(country_index: word): word;
procedure draw_manager_skill_label(manager_index: word; row: word; column: word);
function is_managed(country_index: word): boolean;
procedure compute_team_line_strengths(country_index: word; side: shortint; at_home: byte);
function formation_label(country_index: word): string10;
procedure draw_country_name(country_index: word; row: word; column: word);
function country_rating(country_index: word): integer;
function rank_within_continent(country_index: word): integer;
procedure edit_team_tactics(country_index: word);
procedure count_honours(player_index: word; manager_index: word; goals_book: byte);
procedure country_list_screen(purpose: word);
procedure set_managed_countries;
function player_name_colour(player_index: word; place: word): byte;
function player_name(player_index: word): string12;
procedure draw_player_name(player_index: word; row: word; column: word);
procedure draw_squad_row(player_index: word; row: word; column: word);
function player_height(player_index: word): word;
function player_hardness(player_index: word): byte;
function is_two_footed(player_index: word): boolean;
function foot_index(player_index: word): shortint;
function player_leadership(player_index: word): word;
function out_of_place_flag(player_index: word): boolean;
function player_unavailable(player_index: word): boolean;
procedure compute_ability(player_index: word);
procedure force_tactic4_off(player_index: word);
procedure set_player_tactics(player_index: word);
procedure reset_own_tactics(country_index: word);
procedure roll_fitness_energy(player_index: word);
procedure recover_fitness_energy(player_index: word; rested: byte);
function player_strength(player_index: word): word;
function derived_skill(player_index: word; skill: word): word;
function squad_slot_of_player(player_index: word; country_index: word): word;
procedure set_marking_words;
procedure draw_player_screen(player_index: word);
procedure edit_player_name(player_index: word; row: word; column: word);
procedure edit_player_position(player_index: word);
procedure edit_own_tactics(player_index: word; may_mark: boolean);
function find_free_player: word;
procedure draw_squad_list(country_index: word);
procedure draw_squad_screen(country_index: word; purpose: word);
procedure view_squad_screen(country_index: word; purpose: word);
procedure sort_squad_by_position(country_index: word);
procedure sort_pool_by_position;
function find_next_managed_fixture: boolean;
function fixture_kind_title(kind: word): string12;
function stage_uses_finals_table: boolean;
function fixture_kind_in_result_set(var match: fixture_record): boolean;
function friendly_continents_differ(country_index: word; var match: fixture_record): boolean;
function recovery_route_gradual(country_index: word; var match: fixture_record): boolean;
procedure draw_silent_results_header;
function fixture_absolute_margin(var match: fixture_record): word;
function fixture_winner(var match: fixture_record): word;
function fixture_loser(var match: fixture_record): word;
procedure run_stage;
procedure draw_fixture_score(var match: fixture_record; row: word; column: word);
procedure draw_silent_fixture_row(var match: fixture_record; row: word; column: word);
procedure country_fixture_list(country_index: word);
function retirement_test(player_index: word): boolean;
procedure stage_end;
procedure update_group_tables;
procedure competition_table_view(browsing: byte; group_wanted: word; country_wanted: word);
procedure make_player(player_index: word; country_index: word; place: word; full_strength: byte);
procedure make_squad(country_index: word);
procedure make_managed_pool;
procedure init_new_game;

implementation

{ 0000 }
function draw_initial: char;
begin
  draw_initial := initial_letters[random_1_to_n(length(initial_letters))];
end;

{ 0021 }
procedure manager_count_menu;
begin
  with game_state^ do
  begin
    unpack_to(packed_189C, back_screen);
    repeat
      unpack_to(packed_1B0E, back_screen);
      highlight_back(14, count_column[manager_count], 1);
      screen^ := back_screen^;
      read_key;
      if key = #174 then
        key := #172
      else if key = #175 then
        key := #177;
      move_word_wrap(manager_count, 6);
      case key of
        '1'..'6':
          managers := ord(key) - 48;
        #13:
          managers := manager_count;
        #27:
          halt;
      end;
    until managers <> 0;
  end;
end;

{ 011B }
procedure open_or_halt(p4: string20);
begin
  unpack_to(packed_0C56, screen);
  if not open_file(p4) then
    fatal_message('Cannot load file "' + p4 + '" - program terminated - ');
end;

{ 018A }
procedure load_game_data;
var
  unused_2: array[1..2] of byte;
begin
  open_or_halt('goal.dat');
  read_file(country_names^[0], $810);
  read_file(player_names^[0], $8387);
  read_file(initials^[0], $BF5);
  read_file(manager_names^[0], $6DB);
  read_file(manager_initials^[0], 135);
  read_file(strip[0, 1], 387);
  read_file(start_tactics[0], 129);
  read_file(world_order[0], 129);
  read_file(continent_order[0], 129);
  read_file(start_position[0, 1], $A14);
  close_file;
end;

{ 027B. One list of blocks serves saving and loading; it is the whole format of a saved game }
function save_or_load_game(loading: shortint): boolean;
var
  fine: boolean;
  unused: word;

  { 0232. The same list serves both directions; after a failed write the rest is skipped }
  procedure transfer(var data; size: word);
  begin
    if loading <> 0 then
      read_file(data, size)
    else if fine then
      fine := write_file(data, size);
  end;
begin
  fine := true;
  draw_message_line(25, transfer_name[loading] + ' game...', screen);
  transfer(country_names^[0], $810);
  transfer(player_names^[0], $8387);
  transfer(initials^[0], $BF5);
  transfer(manager_names^[0], $6DB);
  transfer(manager_initials^[0], 135);
  transfer(strip[0, 1], 387);
  transfer(start_tactics[0], 129);
  transfer(world_order[0], 129);
  transfer(continent_order[0], 129);
  transfer(start_position[0, 1], $A14);
  transfer(countries^[0].squad[1], $603F);
  transfer(players^[0].country, $EF24);
  transfer(game_state^, 270);
  transfer(pool^[0], 962);
  transfer(team_table^[0].country, 405);
  transfer(fixtures^[1].score[0], $4B48);
  transfer(country_fixtures^, $2448);
  transfer(draw_order[0], 129);
  transfer(group_tables^[0, 0, 1, 1].place[1], $1C00);
  transfer(honours^, 840);
  transfer(records^, 840);
  transfer(scorers^, 480);
  close_file;
  save_or_load_game := fine;
end;

{ 03FF }
procedure prompt_saved_game_name;
begin
  unpack_to(packed_0CC4, back_screen);
  write_at_attr(5, '.GL', 25, 45, back_screen);
  move_bytes(back_screen^[25, 1], screen^[25, 1], 160);
  edit_string(saved_name, 80, 36, 45, 25);
end;

{ 0480. With more than one saved game the user chooses from a list of at most 20; otherwise, or after Escape, he types
  the name, and a single one is proposed }
procedure choose_saved_game_name;
var
  count: word;
  i: word;
  row: word;
  found: searchrec;
  name: array[1..20] of string[8];
begin
  draw_message_line(25, 'Finding saved games...', screen);
  count := 0;
  findfirst('*.GL', 32, found);
  while (doserror = 0) and (count < 20) do
  begin
    inc(count);
    name[count] := copy(found.name, 1, pos('.GL', found.name) - 1);
    findnext(found);
  end;
  if count = 1 then
    saved_name := name[1]
  else if count <> 0 then
  begin
    clear_row(25);
    repeat
      unpack_to(packed_28D4, back_screen);
      row := 1;
      for i := file_top to file_top + 9 do
        if i <= count then
        begin
          inc(row);
          write_at_attr(2, name[i], row, 28, back_screen);
        end;
      highlight_back(file_line + 1, 27, 10);
      screen^ := back_screen^;
      read_key;
      scroll_list(file_line, file_top, 10, count);
      if key = #13 then
      begin
        saved_name := name[file_line + file_top - 1];
        exit;
      end;
    until key = #27;
    unpack_to(packed_29D2, back_screen);
    unpack_to(packed_26F2, back_screen);
    screen^ := back_screen^;
  end;
  prompt_saved_game_name;
end;

{ 0657 }
function open_saved_game_file(loading: byte): boolean;
var
  ok: boolean;
begin
  if (loading = 0) or drive_not_c_or_d then
    prompt_saved_game_name
  else
    choose_saved_game_name;
  ok := false;
  if last_key = #27 then
    dos_error := 255
  else if loading <> 0 then
    ok := open_file(saved_name + '.GL')
  else
    ok := create_file(saved_name + '.GL');
  if ok then
    ok := save_or_load_game(loading);
  open_saved_game_file := ok;
end;

{ 07B4 }
procedure play_title_tune;

  { 06F3. The melody, played again and again a semitone higher, with a run of notes between }
  procedure play_melody;
  var
    note: word;
  begin
    speaker_on;
    transpose := 4;
    repeat
      tempo := 125 - transpose * 2;
      for note := 1 to 24 do
      begin
        if key_waiting then
          exit
        else
        play_note(melody[note].octave + 2, melody[note].pitch, melody[note].length);
      end;
      tempo := 25;
      for note := 2 to 14 do
      begin
        if key_waiting then
          exit
        else
        play_note(2, note, 1);
      end;
      inc(transpose);
    until transpose = 13;
  end;
begin
  play_melody;
  speaker_off;
end;

{ 080C. Also starts the title tune; without a saved game the starting data are read }
function ask_load_saved_game: boolean;
var
  load: boolean;
begin
  unpack_to(packed_29D2, back_screen);
  unpack_to(packed_26F2, back_screen);
  draw_message_line(25, 'Do you want to load a saved game? (Y/N)', back_screen);
  screen^ := back_screen^;
  play_title_tune;
  read_key;
  load := upcase(key) in [#13, ' ', 'Y'];
  if load then
    repeat
    until open_saved_game_file(1) or not retry_file_error(true);
  if not load then
  begin
    load_game_data;
    manager_count_menu;
  end;
  ask_load_saved_game := load;
end;

{ 08B5 }
procedure save_game;
begin
  repeat
  until open_saved_game_file(0) or not retry_file_error(false);
end;

{ 090F }
procedure ask_quit;
begin
  if not ask_yes_no('Are you sure you want to quit') then
    exit;
  if true and ask_yes_no('Do you want to save this game') then
    save_game;
  halt;
end;

{ 0947 }
function format_manager_name(manager_index: word): string14;
begin
  format_manager_name := manager_initials^[manager_index] + ' ' + manager_names^[manager_index];
end;

{ 09A0. An initial, a space if wanted, and the name }
procedure edit_manager_name(manager_index: word; row: word; column: word);
var
  text: string[15];
begin
  if manager_names^[manager_index] = '' then
  begin
    manager_initials^[manager_index] := draw_initial;
    manager_names^[manager_index] := 'Player';
  end;
  text := format_manager_name(manager_index);
  edit_string(text, 14, column, column + 14, row);
  if text = format_manager_name(manager_index) then
    exit;
  manager_initials^[manager_index] := text[1];
  delete(text, 1, byte(text[2] = ' ') + 1);
  if text = '' then
    exit;
  text[1] := upcase(text[1]);
  manager_names^[manager_index] := text;
  game_changed := true;
end;

{ 0AA7 }
function manager_bonus(country_index: word): word;
begin
  with countries^[country_index] do
    manager_bonus := team_table^[manager].skill div 8 + 16;
end;

{ 0AF8 }
procedure draw_manager_skill_label(manager_index: word; row: word; column: word);
begin
  with team_table^[manager_index] do
    if manager_index <> 0 then
      if skill = 0 then
        write_at('unknown', row, column, back_screen)
      else
        write_at(descriptor[skill_label[(skill - 1) div 8]], row, column, back_screen);
end;

{ 0B77 }
function is_managed(country_index: word): boolean;
begin
  is_managed := countries^[country_index].manager > 128;
end;

{ 0BC4. Line strengths: keeper, defence, midfield, attack. A position between two lines counts half for each.
  Tactics 1, 5 and 6 move strength between defence and attack; a player's own tactics (bits 5..8) go before the team's. }
procedure compute_team_line_strengths(country_index: word; side: shortint; at_home: byte);
var
  i: word;
  bonus: word;
  strength: word;
  tactic: word;
  on: boolean;
begin
  with countries^[country_index] do
  begin
    bonus := manager_bonus(country_index);
    for i := 0 to 3 do
      line_strength[i, side] := 0;
    for i := 1 to 11 do
      if squad[i] <> 0 then
      begin
        with players^[squad[i]] do
        begin
          strength := player_strength(squad[i]);
          if strength <> 0 then
            inc(strength, bonus);
          if position <> goalkeeper then
            for tactic := 1 to 6 do
              if tactic in [1, 5..6] then
              begin
                if (tactic < 5) and test_bit(tactic + 4, tactics) then
                  on := test_bit(tactic, tactics)
                else
                  on := test_bit(tactic, countries^[country].team_tactics);
                if on then
                  inc(line_strength[3, side], bonus div 8)
                else
                  inc(line_strength[1, side], bonus div 8);
              end;
          if line_of_position[position] < 4 then
            inc(line_strength[line_of_position[position], side], strength)
          else
          begin
            strength := strength div 2;
            inc(line_strength[line_of_position[position] - 3, side], strength);
            inc(line_strength[line_of_position[position] - 2, side], strength);
          end;
        end;
      end;
    if at_home <> 0 then
      for i := 0 to 3 do
        inc(line_strength[i, side], line_strength[i, side] div 8);
  end;
end;

{ 0E24 }
function country_colour(country_index: word): byte;
begin
  with countries^[country_index] do
    if is_managed(country_index) then
      country_colour := 15
    else
      country_colour := continent_colour[group];
end;

{ 0E6C. Such as 4-4-2: the fit players by class of position }
function formation_label(country_index: word): string10;
var
  count: array[0..3] of byte;
  slot: word;
begin
  with countries^[country_index] do
  begin
    longint(count) := 0;
    for slot := 1 to 11 do
      if not player_unavailable(squad[slot]) then
      begin
        with players^[squad[slot]] do
          inc(count[class_of_position[position]]);
      end;
    formation_label := number_to_string(count[1]) + '-' + number_to_string(count[2]) + '-' + number_to_string(count[3]);
  end;
end;

{ 0F58 }
procedure draw_country_name(country_index: word; row: word; column: word);
begin
  write_at_attr(dash_colour[monochrome], dashes, row, column, back_screen);
  if country_index <> 0 then
    write_at_attr(country_colour(country_index), country_names^[country_index], row, column, back_screen);
end;

{ 0FB1 }
procedure draw_country_name_right(country_index: word; row: word; column: word);
begin
  write_right_attr(dash_colour[monochrome], dashes, row, column, back_screen);
  if country_index <> 0 then
    write_right_attr(country_colour(country_index), country_names^[country_index], row, column, back_screen);
end;

{ 101A }
procedure edit_country_name(country_index: word);
var
  text: string[15];
  other: word;
begin
  text := country_names^[country_index];
  edit_string(text, 15, 2, 17, 8);
  if text <> '' then
  begin
    for other := 1 to 128 do
      if (other <> country_index) and (text = country_names^[other]) then
      begin
        message_wait_key(country_names^[other] + ' already exists');
        other := 128;
      end;
    country_names^[country_index] := text;
    game_changed := true;
  end;
end;

{ 10E7. 1..128, from the places in the world and on the continent }
function country_rating(country_index: word): integer;
begin
  with countries^[country_index] do
    country_rating := (129 - world_rank + (33 - group_rank) * (5 - group)) div 2;
end;

{ 114B }
function rank_within_continent(country_index: word): integer;
var
  i: word;
  place: word;
begin
  with countries^[country_index] do
  begin
    with game_state^ do
    begin
      place := 0;
      for i := 1 to 128 do
      begin
        with countries^[i] do
          if (countries^[country_index].group = group) and (countries^[country_index].world_rank >= world_rank) then
            inc(place);
      end;
      rank_within_continent := place;
    end;
  end;
end;

{ 11E1 }
procedure draw_team_line_bars(top: word);
var
  line: word;
begin
  for line := 1 to 3 do
    line_strength[line, 1] := line_strength[line, 1] div 4;
  for line := 0 to 3 do
  begin
    if line_strength[line, 1] < 1 then
      line_strength[line, 1] := 1
    else if line_strength[line, 1] > 256 then
      line_strength[line, 1] := 256;
    highlight_back(top + line, 10, line_strength[line, 1] * 25 div 256);
  end;
end;

{ 1289. As 11E1, from what the players did in the match }
procedure draw_team_performance_bars(side: shortint);
var
  slot: word;
  squad_slot: word;
  score: integer;
begin
  fill_bytes(line_strength[0, 0], 16, 0);
  for slot := 1 to 11 do
  begin
    with countries^[playing[side]] do
    begin
      squad_slot := squad_slot_of_player(squad[slot], playing[side]);
      score := players^[squad[slot]].performance - 55;
      if score > $1388 then
        dec(score, $2710);
      inc(score, 100);
      with players^[squad[slot]] do
        if role_of_position[position] < 4 then
          inc(line_strength[role_of_position[position], 1], score)
        else
        begin
          score := score div 2;
          inc(line_strength[role_of_position[position] - 3, 1], score);
          inc(line_strength[role_of_position[position] - 2, 1], score);
        end;
    end;
  end;
  draw_team_line_bars(20);
end;

{ 13D0. Means of the first team, for the bars of the panel. Each sum starts with 6 and is divided by 11, also if a
  player is missing }
procedure team_panel_aggregate(country_index: word);
var
  slot: word;
begin
  with countries^[country_index] do
  begin
    mean_morale := 6;
    mean_fitness := 6;
    mean_hardness := 6;
    mean_energy := 6;
    mean_age := 6;
    mean_caps := 6;
    for slot := 1 to 11 do
      if not player_unavailable(squad[slot]) then
      begin
        with players^[squad[slot]] do
        begin
          inc(mean_morale, min(morale, 32));
          if energy > 0 then
            inc(mean_fitness, fitness);
          inc(mean_hardness, player_hardness(squad[slot]));
          inc(mean_energy, energy);
          inc(mean_age, age);
          inc(mean_caps, caps);
        end;
      end;
    mean_morale := mean_morale div 11;
    mean_fitness := mean_fitness div 11;
    mean_hardness := mean_hardness div 11;
    mean_energy := mean_energy div 11;
    mean_age := mean_age div 11;
    mean_caps := mean_caps div 11;
    if mean_morale < 1 then
      mean_morale := 1;
  end;
end;

{ 1527 }
procedure draw_country_status_label(country_index: word; row: word; column: word);
begin
  with countries^[country_index] do
    write_at(descriptor[status_label[(country_rating(country_index) - 1) div 8]], row, column, back_screen);
end;

{ 157D }
procedure draw_team_panel(country_index: word);
var
  i: word;
begin
  with countries^[country_index] do
  begin
    unpack_to(packed_4BBE, back_screen);
    draw_country_name(country_index, 8, 2);
    draw_country_status_label(country_index, 8, 25);
    write_at(format_manager_name(manager), 10, 2, back_screen);
    draw_manager_skill_label(manager, 10, 24);
    write_right(number_to_string(world_rank), 12, 12, back_screen);
    write_right(number_to_string(best_world_rank), 12, 16, back_screen);
    write_right(number_to_string(group_rank), 13, 12, back_screen);
    write_right(number_to_string(best_group_rank), 13, 16, back_screen);
    write_right(formation_label(country_index), 12, 33, back_screen);
    team_panel_aggregate(country_index);
    write_at(descriptor[hardness_label[mean_hardness]], 20, 46, back_screen);
    write_at(descriptor[fitness_label[mean_fitness]], 21, 46, back_screen);
    write_at(descriptor[energy_label[mean_energy]], 22, 46, back_screen);
    write_at(descriptor[morale_label[mean_morale]], 23, 46, back_screen);
    highlight_back(20, 46, mean_hardness * 16 div 16);
    highlight_back(21, 46, mean_fitness * 16 div 32);
    highlight_back(22, 46, mean_energy * 16 div 32);
    highlight_back(23, 46, mean_morale * 16 div 32);
    write_at(number_to_string(mean_caps), 19, 49, back_screen);
    write_at(number_to_string(mean_age), 19, 59, back_screen);
    for i := 1 to 8 do
      write_right(tactic_name[tactic_order[i], shortint(test_bit(tactic_order[i], team_tactics))], i + 8
          + byte(i > 3), 61, back_screen);
    compute_team_line_strengths(country_index, 1, 0);
    draw_team_line_bars(15);
    if in_match and match_begun then
      draw_team_performance_bars(shortint(playing[1] = country_index));
    write_at_attr(continent_colour[group], continent_name[group], 13, 2, back_screen);
    if not monochrome then
      for i := 1 to 3 do
        write_at_attr(strip[country_index, i], #2, 13, strip_column[i], back_screen);
  end;
end;

{ 1934 }
procedure draw_ranking(first: word);
var
  i: word;
begin
  unpack_to(packed_17A8, back_screen);
  for i := 1 to 16 do
    draw_country_name(order^[i + first - 1], i + 7, 65);
end;

{ 1981 }
procedure edit_team_tactics(country_index: word);
var
  may_change: boolean;
begin
  with countries^[country_index] do
  begin
    may_change := false or is_managed(country_index) and (tactics_locked = 0);
    if may_change then
      unpack_to(packed_1E0C, back_screen)
    else
      unpack_to(packed_14A6, back_screen);
    repeat
      draw_team_panel(country_index);
      if may_change then
        highlight_back(tactic_row[shortint(tactic_line > 3)] + tactic_line, 36, 26);
      show_and_move(tactic_line, 8);
      if not may_change then
        exit;
      if key = #13 then
        toggle_bit(tactic_order[tactic_line], team_tactics);
      if true and in_match and (tactic_order[tactic_line] = 8) then
        set_marking_words;
    until key = #27;
    game_changed := true;
  end;
end;

{ 1A7D. The next colour that can be seen and is not yet one of the other two }
procedure next_strip_colour(country_index: word; part: word);
begin
  key := #177;
  repeat
    repeat
      repeat
        repeat
          move_byte_wrap(strip[country_index, part], 15);
        until usable_colour[strip[country_index, part]];
      until strip[country_index, 1] <> strip[country_index, 2];
    until strip[country_index, 1] <> strip[country_index, 3];
  until strip[country_index, 2] <> strip[country_index, 3];
end;

{ 1B2E. Puts a player in the list of ten if the number is enough }
procedure count_honours(player_index: word; manager_index: word; goals_book: byte);
var
  i: word;
  total: word;
  book: honour_table_ptr;
begin
  with players^[player_index] do
  begin
    if goals_book <> 0 then
      total := goals
    else
      total := caps;
    if goals_book <> 0 then
      book := @records^
    else
      book := @honours^;
    for i := 1 to 10 do
      if book^[manager_index, i].count <= total then
      begin
        if i < 10 then
          move_bytes(book^[manager_index, i], book^[manager_index, i + 1], (10 - i) * 14);
        with book^[manager_index, i] do
        begin
          name := player_names^[player_index];
          initial := initials^[player_index];
          count := total;
          i := 10;
        end;
      end;
  end;
end;

{ 1D5C. The present squad is entered in the list for the screen only; the list is restored afterwards }
procedure country_record_screen(country_index: word);
var
  seasons: word;
  i: word;
  column: word;
  row: word;
  season_year: word;
  book: word;
  home: shortint;
  side: shortint;
  saved: array[1..140] of byte;

  { 1C85. Such as 1993/94; the competitions of one year cycle take two years }
  function season_years: string10;
  var
    short_year: string[10];
  begin
    with game_state^ do
    begin
      textattr := 3;
      season_year := year + (-i + years + 1) * 2;
      str(season_year mod 100: 2, short_year);
      if short_year[1] = ' ' then
        short_year[1] := '0';
      season_years := number_to_string(season_year - 1) + '/' + short_year;
    end;
  end;
begin
  with countries^[country_index] do
  begin
    unpack_to(packed_3BD8, back_screen);
    unpack_to(packed_26F2, back_screen);
    unpack_to(packed_1AF6, back_screen);
    draw_country_name(country_index, 20, 65);
    textattr := continent_colour[group];
    for home := 0 to 1 do
      for i := 1 to 4 do
        write_right(number_to_string(reached[home, i]), reached_row[home], reached_column[i], back_screen);
    seasons := 0;
    for i := 1 to 10 do
      if season[i].kind <> 0 then
        seasons := i;
    row := 8;
    if seasons > 0 then
      for i := seasons downto 1 do
      begin
        with season[i] do
        begin
          inc(row);
          write_at(season_years, row, 2, back_screen);
          if season_year mod 4 = 2 then
            write_at_attr(7, 'WC', row, 10, back_screen)
          else
            write_at_attr(continent_colour[group], cup_letter[shortint(group = 1)] + 'C', row, 10, back_screen);
          textattr := continent_colour[group];
          write_right(number_to_string(won), row, 14, back_screen);
          write_right(number_to_string(drawn), row, 17, back_screen);
          write_right(number_to_string(lost), row, 20, back_screen);
          write_right(number_to_string(goals_for), row, 23, back_screen);
          write_right(number_to_string(goals_against), row, 26, back_screen);
          write_right(fixture_kind_title(kind), row, 38, back_screen);
        end;
      end;
    for home := 0 to 1 do
      for i := 0 to 2 do
      begin
        with best[home, i] do
          if team[1] <> 0 then
          begin
            draw_fixture_score(best[home, i], best_row[i], best_column[home]);
            for side := 0 to 1 do
              if team[side] <> country_index then
                draw_country_name(team[side], best_row[i], best_column[home] + 4);
          end;
      end;
    for home := 0 to 1 do
      for i := 0 to 2 do
      begin
        column := run_column[i] - run_shift[home];
        write_right(number_to_string(winning[home, i]), 3, column, back_screen);
        write_right(number_to_string(losing[home, i]), 4, column, back_screen);
        write_right(number_to_string(winless[home, i]), 5, column, back_screen);
        write_right(number_to_string(unbeaten[home, i]), 6, column, back_screen);
      end;
    textattr := 7;
    if is_managed(country_index) then
      book := manager - 128
    else
      book := 1;
    move_bytes(records^[book, 1], saved, 140);
    if not is_managed(country_index) then
      fill_bytes(records^[book, 1], 140, 0);
    for i := 1 to 20 do
      count_honours(squad[i], book, 1);
    if is_managed(country_index) then
      for i := pool_base[book] to pool_base[book] + 79 do
        count_honours(pool^[i], book, 1);
    for i := 1 to 10 do
    begin
      with records^[book, i] do
        if count > 0 then
        begin
          write_at(initial + ' ' + name, i + 8, 41, back_screen);
          write_right(number_to_string(count), i + 8, 59, back_screen);
        end;
    end;
    textattr := 5;
    move_bytes(saved, records^[book, 1], 140);
    move_bytes(honours^[book, 1], saved, 140);
    if not is_managed(country_index) then
      fill_bytes(honours^[book, 1], 140, 0);
    for i := 1 to 20 do
      count_honours(squad[i], book, 0);
    if is_managed(country_index) then
      for i := pool_base[book] to pool_base[book] + 79 do
        count_honours(pool^[i], book, 0);
    for i := 1 to 10 do
    begin
      with honours^[book, i] do
        if count > 0 then
        begin
          write_at(initial + ' ' + name, i + 8, 61, back_screen);
          write_right(number_to_string(count), i + 8, 79, back_screen);
        end;
    end;
    move_bytes(saved, honours^[book, 1], 140);
    screen^ := back_screen^;
    read_key;
  end;
end;

{ 26B9. Purposes: 1 look and arrange, 2 choose a team to manage, 3 records, 4 choose an opponent for a friendly.
  Parts of the author's editor remain behind constant conditions. }
procedure country_list_screen(purpose: word);
var
  swapping: byte;
  done: boolean;
  by_world_rank: boolean;
  first_place: word;
  chosen: word;

  { 25EA. Puts the bar on this country, on its page of 16 }
  procedure show_country_in_list(country_index: word);
  var
    i: word;
    place: word;
  begin
    if by_world_rank then
      order := @world_order[0]
    else
      order := @continent_order[0];
    list_top := 1;
    list_line := 1;
    if country_index = 0 then
      exit;
    place := 0;
    for i := 1 to 128 do
      if order^[i] = country_index then
        place := i;
    if place = 0 then
      exit;
    list_top := (place - 1) div 16 * 16 + 1;
    list_line := (place - 1) mod 16 + 1;
  end;
begin
  by_world_rank := boolean(game_state^.world_cup);
  swapping := 0;
  if true and not (purpose in [2, 4]) then
    show_country_in_list(team_table^[game_state^.turn + 128].country);
  if purpose = 3 then
    country_record_screen(order^[list_line + list_top - 1]);
  repeat
    if by_world_rank then
      order := @world_order[0]
    else
      order := @continent_order[0];
    unpack_to(packed_5F66, back_screen);
    unpack_to(packed_26F2, back_screen);
    if swapping <> 0 then
      unpack_to(packed_1ABC, back_screen)
    else if (purpose = 1) and true then
    begin
      unpack_to(packed_18E6, back_screen);
      if is_managed(order^[list_line + list_top - 1]) then
        unpack_to(packed_27FC, back_screen);
    end
    else if purpose = 3 then
      unpack_to(packed_1D3A, back_screen)
    else if purpose = 4 then
      unpack_to(packed_23CC, back_screen)
    else if purpose = 2 then
    begin
      unpack_to(packed_14F4, back_screen);
      write_at_attr(112, number_to_string(game_state^.turn), 1, 26, back_screen);
    end;
    draw_ranking(list_top);
    if by_world_rank then
      highlight_back(3, 67, 7)
    else
      highlight_back(4, 66, 13);
    highlight_back(list_line + 7, 65, 15);
    draw_team_panel(order^[list_line + list_top - 1]);
    if purpose = 2 then
      write_at_attr(112, difficulty[country_rating(order^[list_line + list_top - 1]) div 10], 5, 43, back_screen);
    screen^ := back_screen^;
    read_key;
    key := upcase(key);
    done := (key = #27) and true or (key = #168) and false;
    case key of
      #172:
        if list_line > 1 then
          dec(list_line)
        else if list_top > 16 then
        begin
          dec(list_top, 16);
          list_line := 16;
        end;
      #177:
        if list_line < 16 then
          inc(list_line)
        else if list_top < 113 then
        begin
          inc(list_top, 16);
          list_line := 1;
        end;
      #173, #174:
        if list_top > 16 then
          dec(list_top, 16);
      #178, #175:
        if list_top < 113 then
          inc(list_top, 16);
      #171:
      begin
        list_top := 1;
        list_line := 1;
      end;
      #176:
      begin
        list_top := 113;
        list_line := 16;
      end;
      'T':
        if (purpose = 1) and is_managed(order^[list_line + list_top - 1]) then
        begin
          unpack_to(packed_280E, back_screen);
          edit_team_tactics(order^[list_line + list_top - 1]);
        end;
    end;
    if false and (swapping = 0) then
      case key of
        'M':
        begin
          first_place := list_line + list_top - 1;
          swapping := 1;
        end;
        'S':
        begin
          draw_ranking(list_top);
          edit_team_tactics(order^[list_line + list_top - 1]);
        end;
        '1'..'3':
          next_strip_colour(order^[list_line + list_top - 1], ord(key) - 48);
      end;
    if (swapping <> 0) and (key = #27) then
      swapping := 0
    else
      case key of
        ' ':
          view_squad_screen(order^[list_line + list_top - 1], 1);
        #182:
          by_world_rank := not by_world_rank;
        #160:
          edit_country_name(order^[list_line + list_top - 1]);
        #161:
          edit_manager_name(countries^[order^[list_line + list_top - 1]].manager, 10, 2);
        #13:
          if swapping <> 0 then
          begin
            chosen := list_line + list_top - 1;
            if by_world_rank then
              swap_bytes(countries^[order^[chosen]].world_rank, countries^[order^[first_place]].world_rank, 1)
            else
              swap_bytes(countries^[order^[chosen]].group_rank, countries^[order^[first_place]].group_rank, 1);
            swap_bytes(order^[chosen], order^[first_place], 1);
            make_squad(order^[chosen]);
            make_squad(order^[first_place]);
            swapping := 0;
            game_changed := true;
          end
          else if purpose = 2 then
          begin
            chosen := order^[list_line + list_top - 1];
            done := not message_if(is_managed(chosen), 'post unavailable');
            if done then
              team_table^[game_state^.turn + 128].country := chosen;
          end
          else if purpose = 4 then
          begin
            chosen_country := order^[list_line + list_top - 1];
            done := true;
          end
          else if (purpose = 1) and true then
            country_fixture_list(order^[list_line + list_top - 1])
          else if purpose = 3 then
            country_record_screen(order^[list_line + list_top - 1]);
      end;
  until done;
end;

{ 2D15 }
procedure set_managed_countries;
var
  manager_index: word;
begin
  with game_state^ do
  begin
    for manager_index := 1 to managers do
    begin
      turn := manager_index;
      country_list_screen(2);
      if team_table^[manager_index + 128].country = 0 then
        halt;
      with countries^[team_table^[manager_index + 128].country] do
      begin
        manager := manager_index + 128;
        place_of[1, turn] := rank_within_continent(team_table^[manager].country);
        place_of[0, turn] := group_rank;
        edit_manager_name(manager_index + 128, 10, 2);
        make_managed_pool;
      end;
    end;
    turn := 1;
  end;
end;

{ 2E20 }
function player_name_colour(player_index: word; place: word): byte;
begin
  with players^[player_index] do
    if energy = 0 then
      player_name_colour := 6
    else if test_bit(suspended, status) or test_bit(sent_off, status) then
      player_name_colour := 5
    else
      player_name_colour := name_colour[place];
end;

{ 2E93 }
function player_name(player_index: word): string12;
begin
  player_name := initials^[player_index] + ' ' + player_names^[player_index];
end;

{ 2EE5 }
procedure draw_player_name(player_index: word; row: word; column: word);
begin
  with players^[player_index] do
    write_at_attr(player_name_colour(player_index, position), player_name(player_index), row, column, back_screen);
end;

{ 2F37 }
procedure draw_squad_row(player_index: word; row: word; column: word);
begin
  with players^[player_index] do
  begin
    if player_index = 0 then
      exit;
    draw_player_name(player_index, row, column);
    write_at_attr(name_colour[position], position_glyph[position], row, column + 13, back_screen);
  end;
end;

{ 2FAD }
function player_height(player_index: word): word;
begin
  with players^[player_index] do
    player_height := base_height[club_position] + extra_height[player_index mod 12];
end;

{ 2FFB. Fixed traits are not stored: they follow from the number of the player and other traits }
function player_hardness(player_index: word): byte;
begin
  with players^[player_index] do
    player_hardness := profile - byte(odd(rating));
end;

{ 3041 }
function is_two_footed(player_index: word): boolean;
begin
  with players^[player_index] do
    is_two_footed := peak_age + profile = 30;
end;

{ 3088 }
function foot_index(player_index: word): shortint;
begin
  with players^[player_index] do
    foot_index := foot_table[foot_row[player_index mod 3], club_position];
end;

{ 30D9 }
function player_leadership(player_index: word): word;
var
  value: word;
begin
  with players^[player_index] do
  begin
    value := (rating - profile) mod 8;
    if age < 21 then
      value := value div 2;
    player_leadership := value;
  end;
end;

{ 3179 }
function out_of_place_flag(player_index: word): boolean;
var
  foot: byte;
begin
  with players^[player_index] do
  begin
    foot := foot_index(player_index);
    out_of_place_flag := not is_two_footed(player_index) and (foot <> 0)
        and (position in [left_back, left_midfield, left_winger]) or (foot = 0)
        and (position in [right_back, right_midfield, right_winger]) or (position = goalkeeper)
        and (club_position <> goalkeeper) or (club_position = goalkeeper)
        and (position <> goalkeeper);
  end;
end;

{ 3216. Injured, suspended, sent off or substituted }
function player_unavailable(player_index: word): boolean;
begin
  with players^[player_index] do
    player_unavailable := (energy < 1) or test_bit(suspended, status) or test_bit(sent_off, status)
        or test_bit(substituted, status);
end;

{ 3291 }
procedure roll_peak_age(player_index: word);
begin
  with players^[player_index] do
    peak_age := peak_base[shortint(club_position = goalkeeper)] + random_1_to_n(3) - random_1_to_n(3);
end;

{ 32EB. Full ability in the four years from the peak age; a sixteenth less for each year after, and for two years before }
procedure compute_ability(player_index: word);
var
  sixteenths: word;
  full: word;
begin
  with players^[player_index] do
    if (age >= peak_age) and (age <= peak_age + 3) then
      ability := rating
    else
    begin
      full := rating;
      if age > peak_age + 3 then
        sixteenths := 16 - (age - (peak_age + 3))
      else
        sixteenths := 16 - (peak_age - age) div 2;
      ability := full * sixteenths div 16;
    end;
end;

{ 33CD }
procedure force_tactic4_off(player_index: word);
begin
  with players^[player_index] do
  begin
    include_bit(go_in_hard + 4, tactics);
    exclude_bit(go_in_hard, tactics);
  end;
end;

{ 3431. The tactics a new player starts with, by position and character }
procedure set_player_tactics(player_index: word);
begin
  with players^[player_index] do
  begin
    if player_hardness(player_index) < 4 then
      force_tactic4_off(player_index);
    if position in [goalkeeper..sweeper, left_back..right_back] then
    begin
      include_bit(push_forward + 4, tactics);
      include_bit(push_forward, tactics);
    end
    else if position = centre_back then
    begin
      if profile < 14 then
        include_bit(push_forward + 4, tactics);
      include_bit(quick_pass + 4, tactics);
      include_bit(quick_pass, tactics);
    end;
  end;
end;

{ 34E7 }
procedure reset_own_tactics(country_index: word);
var
  slot: word;
begin
  with countries^[country_index] do
    for slot := 1 to 20 do
      if squad[slot] <> 0 then
      begin
        players^[squad[slot]].tactics := 0;
        set_player_tactics(squad[slot]);
      end;
end;

{ 3558 }
procedure roll_fitness_energy(player_index: word);
var
  old: shortint;
begin
  with players^[player_index] do
  begin
    old := shortint(age > peak_age + 4);
    if is_managed(country) then
      fitness := fitness_base[old] + random_1_to_n(fitness_base[old] * 3) - random_1_to_n(fitness_base[old] + 1)
    else
      fitness := fitness_base[old] + random_1_to_n(fitness_base[old] * 2);
    if fitness > 32 then
      fitness := 32;
    energy := fitness;
    if fitness < 1 then
      fitness := 1;
  end;
end;

{ 3651 }
procedure recover_fitness_energy(player_index: word; rested: byte);
var
  value: integer;
begin
  with players^[player_index] do
  begin
    value := fitness;
    if energy = 0 then
      inc(value, -random_1_to_n(8) + random_1_to_n(2))
    else if rested <> 0 then
      inc(value, random_1_to_n(8) - random_1_to_n(2))
    else
    begin
      inc(value, random_1_to_n(2) - random_1_to_n(3));
      if value < 16 then
        inc(value);
    end;
    if value < 1 then
      value := 1
    else if fitness_cap[shortint(age > peak_age + 3)] < value then
      value := fitness_cap[shortint(age > peak_age + 3)];
    fitness := value;
    if (energy > 0) or random_is_one(3) then
      energy := fitness;
  end;
end;

{ 377E }
function player_strength(player_index: word): word;
var
  value: integer;
begin
  with players^[player_index] do
    if player_unavailable(player_index) then
      player_strength := 0
    else
    begin
      value := ability + (-62) + energy;
      if morale >= 32 then
        dec(value, value div 16)
      else
        inc(value, morale);
      if value < 0 then
        value := 0
      else if value > 256 then
        value := 256;
      if out_of_place_flag(player_index) then
        value := value div 2;
      player_strength := value;
    end;
end;

{ 3827. Stars for the performance; numbers over 5000 carry 10000 that is taken off first }
procedure performance_text(player_index: word; row: word; column: word);
var
  count: word;
  score: integer;
begin
  with players^[player_index] do
  begin
    score := performance;
    if score <> $7FFF then
    begin
      if score > $1388 then
        dec(score, $2710);
      dec(score, 55);
      if score < -50 then
        count := 1
      else if score < 0 then
        count := 2
      else if score < 50 then
        count := 3
      else if score < 100 then
        count := 4
      else if score < 150 then
        count := 5
      else if score < 200 then
        count := 6
      else if score < 300 then
        count := 7
      else if score < 400 then
        count := 8
      else
        count := 9;
      stars[0] := chr(count);
      if match_begun and ((squad_slot_of_player(player_index, country) < 12) or test_bit(substituted, status)) then
        textattr := 15
      else
        textattr := player_name_colour(player_index, position);
      write_right(stars, row, column, back_screen);
    end;
  end;
end;

{ 3947. Twelve skills, from ability and the curve of the character }
procedure draw_skill_bars(player_index: word; row: word; column: word);
var
  skill: word;
  level: word;
  length: word;
begin
  with players^[player_index] do
  begin
    textattr := 112;
    level := ability;
    inc(level);
    for skill := 1 to 12 do
    begin
      length := skill_curve[profile, skill_order[club_position, skill]];
      length := length * level div 256;
      fill_attr_bytes(back_screen^[row + skill, column], textattr, length);
    end;
  end;
end;

{ 3A06 }
function derived_skill(player_index: word; skill: word): word;
var
  share: word;
  level: word;
begin
  with players^[player_index] do
  begin
    level := ability;
    inc(level);
    share := skill_curve[profile, skill_order[club_position, skill]];
    derived_skill := share * level div 32;
  end;
end;

{ 3A82 }
function squad_slot_of_player(player_index: word; country_index: word): word;
var
  slot: word;
begin
  with countries^[country_index] do
  begin
    squad_slot_of_player := 0;
    for slot := 1 to 20 do
      if squad[slot] = player_index then
      begin
        squad_slot_of_player := slot;
        exit;
      end;
  end;
end;

{ 3BD3. For a goalkeeper the names of two tactics are exchanged while the panel is drawn }
procedure draw_tactics_panel(player_index: word);
var
  tactic: word;
  colour: word;
  slot: word;
  opponent: word;
  unused_106: array[1..254] of byte;
  saved_names: word;
  side: shortint;

  { 3B3F }
  procedure draw_mark_row;

    { 3AE2 }
    procedure draw_mark_text(own_man: shortint);
    begin
      if in_match and (own_man <> 0) then
        write_right('Protect zone', 16, 61, back_screen)
      else
        write_right(marking_name[own_man], 16, 61, back_screen);
    end;
  begin
    with players^[player_index] do
    begin
      if position < centre_back then
        exit;
      if test_bit(has_own_mark, status) then
        write_right('Protect zone P', 16, 61, back_screen)
      else
      begin
        with countries^[country] do
          draw_mark_text(shortint(test_bit(man_to_man, team_tactics)));
      end;
    end;
  end;
begin
  with players^[player_index] do
  begin
    if position = goalkeeper then
    begin
      move_bytes(tactic_name[1, 0], saved_names, 256);
      move_bytes(keeper_option_1[0], tactic_name[1, 0], 32);
      move_bytes(keeper_option_2[0], tactic_name[3, 0], 32);
    end;
    for tactic := 1 to 4 do
      if test_bit(tactic + 4, tactics) then
        write_right(tactic_name[tactic, shortint(test_bit(tactic, tactics))] + ' P', tactic + 11, 61, back_screen)
      else
      begin
        with countries^[country] do
          write_right(tactic_name[tactic, shortint(test_bit(tactic, team_tactics))], tactic + 11, 61, back_screen);
      end;
    slot := 0;
    if not in_match then
      draw_mark_row
    else
    begin
      slot := squad_slot_of_player(player_index, country);
      side := shortint(country = playing[1]);
      if (slot = 0) or (marking[side, slot] = 0) then
        draw_mark_row
      else
      begin
        colour := textattr;
        opponent := marking[side, slot];
        draw_player_name(opponent, 16, 43);
        write_at(position_name[players^[opponent].position], 17, 43, back_screen);
        if test_bit(has_own_mark, status) then
          write_at_attr(colour, 'P', 16, 61, back_screen);
      end;
    end;
    if position = goalkeeper then
      move_bytes(saved_names, tactic_name[1, 0], 256);
  end;
end;

{ 3EF8. Whom each player marks: chosen by hand (status bit 7), or worked out if the team marks man to man }
procedure set_marking_words;
var
  i: word;
  j: word;
  side: shortint;
  own: array[1..11] of byte;
  theirs: array[1..11] of byte;
  marker: array[1..11] of byte;
  own_text: string[10] absolute own;            { the first slot, the keeper, is the length }

  { 3E2F. Gives each defender the last opponent whose position suits; the strings are searched for the position }
  procedure pick_mark_target(lowest: word; highest: word);
  var
    opponent: word;
    choice: word;
    slot: word;
  begin
    for choice := 1 to 4 do
      for opponent := 11 downto 2 do
        if (theirs[opponent] >= lowest) and (theirs[opponent] <= highest) then
        begin
          slot := pos(mark_order[choice, theirs[opponent]], own_text) + 1;
          if slot > 1 then
          begin
            own[slot] := 0;
            theirs[opponent] := 0;
            marker[slot] := opponent;
          end;
        end;
  end;
begin
  for side := 0 to 1 do
  begin
    with countries^[playing[side]] do
    begin
      marking[side, 1] := 0;
      if players^[squad[2]].position = sweeper then
        marking[side, 2] := 0;
      own[1] := 10;
      theirs[1] := 10;
      for i := 2 to 11 do
      begin
        with players^[squad[i]] do
          if (position = sweeper) or test_bit(has_own_mark, status) or player_unavailable(squad[i]) then
            own[i] := 0
          else
            own[i] := position;
        with countries^[playing[shortint(side = 0)]] do
        begin
          with players^[squad[i]] do
            if player_unavailable(squad[i]) then
              theirs[i] := 0
            else
              theirs[i] := position;
        end;
      end;
      for i := 2 to 11 do
      begin
        with players^[squad[i]] do
          if test_bit(has_own_mark, status) then
            for j := 2 to 11 do
              if countries^[playing[shortint(side = 0)]].squad[j] = marking[side, i] then
                theirs[j] := 0;
      end;
      fill_bytes(marker[1], 11, 0);
      pick_mark_target(12, 13);
      pick_mark_target(9, 11);
      pick_mark_target(5, 8);
      pick_mark_target(1, 1);
      pick_mark_target(2, 4);
      for i := 2 to 11 do
      begin
        with players^[squad[i]] do
        begin
          if not test_bit(has_own_mark, status) then
            marking[side, i] := 0;
          if not test_bit(has_own_mark, status) and test_bit(man_to_man, team_tactics) then
            if marker[i] > 0 then
              marking[side, i] := countries^[playing[shortint(side = 0)]].squad[marker[i]]
            else
              marking[side, i] := 0;
        end;
      end;
    end;
  end;
end;

{ 42BC }
procedure draw_player_screen(player_index: word);
var
  unused_4: array[1..4] of byte;
begin
  unpack_to(packed_486E, back_screen);
  if player_index <> 0 then
  begin
    with players^[player_index] do
    begin
      draw_player_name(player_index, 8, 2);
      write_right(number_to_string(age), 8, 19, back_screen);
      write_right(number_to_string(caps), 8, 24, back_screen);
      write_right(number_to_string(goals), 8, 30, back_screen);
      write_at(number_to_string(player_height(player_index) div 12), 8, 33, back_screen);
      write_right(number_to_string(player_height(player_index) mod 12), 8, 36, back_screen);
      if is_two_footed(player_index) then
        write_at('two footed', 8, 40, back_screen)
      else
        write_at(foot_name[foot_index(player_index)], 8, 40, back_screen);
      write_at(position_name[position], 10, 2, back_screen);
      write_at(position_name[club_position], 10, 21, back_screen);
      write_at(descriptor[hardness_label[player_hardness(player_index)]], 19, 48, back_screen);
      if energy = 0 then
        write_at(descriptor[fitness_label[energy]], 20, 48, back_screen)
      else
        write_at(descriptor[fitness_label[fitness]], 20, 48, back_screen);
      write_at(descriptor[energy_label[energy]], 21, 48, back_screen);
      write_at(descriptor[morale_label[min(morale, 32)]], 22, 48, back_screen);
      write_at(descriptor[leadership_label[player_leadership(player_index)]], 23, 48, back_screen);
      if morale < 32 then
        highlight_back(22, 48, morale * 14 div 32);
      if energy <> 0 then
        highlight_back(20, 48, fitness * 14 div 32);
      highlight_back(21, 48, energy * 14 div 32);
      highlight_back(19, 48, player_hardness(player_index) * 14 div 16);
      highlight_back(23, 48, player_leadership(player_index) * 14 div 7);
      draw_tactics_panel(player_index);
      draw_skill_bars(player_index, 11, 11);
      if test_bit(booked_before, status) then
        write_at_attr(14, #254, 10, 40, back_screen);
      if test_bit(booked, status) then
        write_at_attr(14, #254, 10, 42, back_screen);
      if test_bit(sent_off, status) then
        write_at_attr(4, #254, 10, 44, back_screen);
      if test_bit(suspended, status) then
        write_right_attr(4, 'suspended', 10, 61, back_screen)
      else if energy = 0 then
        write_right_attr(6, 'injured', 10, 61, back_screen)
      else if test_bit(booked, status) then
        write_right_attr(5, 'booked', 10, 61, back_screen)
      else if test_bit(sent_off, status) then
        write_right_attr(4, 'sent off', 10, 61, back_screen)
      else if test_bit(substituted, status) then
        write_right_attr(15, 'substituted', 10, 61, back_screen)
      else
      begin
        textattr := 15;
        if squad_slot_of_player(player_index, country) <> 0 then
          if not in_match then
            write_right('ready to play', 10, 61, back_screen)
          else if squad_slot_of_player(player_index, country) < 12 then
            write_right('selected', 10, 61, back_screen)
          else
            write_right('on the bench', 10, 61, back_screen);
      end;
      performance_text(player_index, 8, 60);
    end;
  end;
end;

{ 4859 }
procedure edit_player_name(player_index: word; row: word; column: word);
var
  text: string[12];
begin
  if player_index <> 0 then
  begin
    text := player_name(player_index);
    edit_string(text, 12, column, column + 12, row);
    if text = player_name(player_index) then
      exit;
    initials^[player_index] := text[1];
    delete(text, 1, byte(text[2] = ' ') + 1);
    if text = '' then
      exit;
    text[1] := upcase(text[1]);
    player_names^[player_index] := text;
    game_changed := true;
  end;
end;

{ 4925 }
procedure advance_player_position_code(var code: byte);
begin
  key := #177;
  inc(code);
  move_byte_wrap(code, 14);
  dec(code);
  key := #0;
end;

{ 4952 }
procedure edit_player_position(player_index: word);
begin
  with players^[player_index] do
    if player_index <> 0 then
    begin
      if upcase(key) = 'C' then
        position := club_position
      else
        advance_player_position_code(position);
      if match_begun then
        lineup_changed := 1;
      if in_match then
        set_marking_words;
    end;
end;

{ 4B61 }
procedure edit_own_tactics(player_index: word; may_mark: boolean);
var
  marks: boolean;

  { 49B8. The next opponent who can play; after the last one no mark. Goalkeeper and sweeper cannot have one. Slot 1,
    the other goalkeeper, stands for "marks nobody", which is not the same as having no order }
  procedure cycle_player_marking;
  var
    side: shortint;
    opponent: word;
    other_country: word;
    slot: word;
  begin
    with players^[player_index] do
    begin
      if country = playing[1] then
        side := 1
      else
        side := 0;
      slot := squad_slot_of_player(player_index, country);
      other_country := playing[shortint(side = 0)];
      if position < centre_back then
        exclude_bit(has_own_mark, status)
      else
      begin
        if test_bit(has_own_mark, status) then
        begin
          opponent := 12;
          repeat
            dec(opponent);
          until (opponent = 1) or (marking[side, slot] = countries^[other_country].squad[opponent]);
        end
        else
          opponent := 0;
        repeat
          inc(opponent);
          if opponent > 11 then
            opponent := 0;
        until (opponent < 2) or not player_unavailable(countries^[other_country].squad[opponent]);
        if opponent = 0 then
          exclude_bit(has_own_mark, status)
        else
          include_bit(has_own_mark, status);
        if opponent > 1 then
          marking[side, slot] := countries^[other_country].squad[opponent]
        else
          marking[side, slot] := 0;
      end;
      set_marking_words;
    end;
  end;
begin
  with players^[player_index] do
    if player_index <> 0 then
    begin
      unpack_to(packed_46C6, back_screen);
      marks := in_match and (players^[player_index].position > sweeper) and may_mark
          and not player_unavailable(player_index);
      if (own_tactic_line = 5) and not marks then
        own_tactic_line := 1;
      repeat
        draw_player_screen(player_index);
        highlight_back(own_tactic_line + 11, 38, 24);
        show_and_move(own_tactic_line, byte(marks) + 4);
        if key = #13 then
        begin
          if match_begun then
            lineup_changed := 1;
          if own_tactic_line = 5 then
            cycle_player_marking
          else if not test_bit(own_tactic_line + 4, tactics) then
          begin
            include_bit(own_tactic_line + 4, tactics);
            exclude_bit(own_tactic_line, tactics);
          end
          else if not test_bit(own_tactic_line, tactics) then
            include_bit(own_tactic_line, tactics)
          else
          begin
            exclude_bit(own_tactic_line + 4, tactics);
            assign_bit(own_tactic_line, tactics, test_bit(own_tactic_line, countries^[country].team_tactics));
          end;
        end;
      until key = #27;
    end;
end;

{ 4CF7. Looks at the reserve numbers first, then at all }
function find_free_player: word;
var
  start: word;
  i: word;
begin
  start := random_1_to_n(499) + $A00;
  i := start + 1;
  while (players^[i].country <> 0) and (i <> start) do
    if i >= $BF4 then
      i := $A01
    else
      inc(i);
  if i = start then
  begin
    i := random_1_to_n($BF3);
    while players^[i].country <> 0 do
      if i >= $BF4 then
        i := 1
      else
        inc(i);
  end;
  find_free_player := i;
end;

{ 4D8A }
procedure draw_squad_list(country_index: word);
var
  slot: word;
begin
  with countries^[country_index] do
  begin
    unpack_to(packed_15A4, back_screen);
    draw_country_name(country_index, 1, 65);
    for slot := 1 to 11 do
      draw_squad_row(squad[slot], slot + 2, 65);
    for slot := 12 to 20 do
      draw_squad_row(squad[slot], slot + 3, 65);
  end;
end;

{ 4E22 }
procedure draw_squad_screen(country_index: word; purpose: word);
var
  unused_2: array[1..2] of byte;
begin
  with countries^[country_index] do
  begin
    draw_squad_list(country_index);
    unpack_to(packed_26F2, back_screen);
    if false or (purpose = 2) then
      unpack_to(packed_269C, back_screen);
    unpack_to(packed_268A, back_screen);
    if purpose = 1 then
      unpack_to(packed_1AF6, back_screen);
    if not match_begun then
    begin
      if (purpose = 1) or not is_managed(country_index) then
        unpack_to(packed_5A1A, back_screen)
      else
        unpack_to(packed_57F0, back_screen);
    end
    else
    begin
      unpack_to(packed_5A1A, back_screen);
      unpack_to(packed_1704, back_screen);
      unpack_to(packed_47CC, back_screen);
      write_at_attr(15, number_to_string(substitutes[shortint(country_index = playing[1])]), 5, 60, back_screen);
    end;
    draw_player_screen(squad[squad_line]);
    highlight_back(squad_line + 2 + byte(squad_line > 11), 65, 12);
  end;
end;

{ 50F1. The last line stands for a check that was switched off }
procedure view_squad_screen(country_index: word; purpose: word);
var
  done: boolean;
  unused_3: array[1..2] of byte;

  { 4FAA. Never reached: the loop that would use it ends with "until true or" }
  function first_team_legal: boolean;
  var
    count: array[0..13] of byte;
    i: word;
    legal: boolean;
  begin
    with countries^[country_index] do
    begin
      legal := true;
      fill_bytes(count, 14, 0);
      for i := 1 to 11 do
      begin
        with players^[squad[i]] do
          inc(count[club_position]);
      end;
      for i := 0 to 13 do
        if (count[i] > 1) and (i = 0) or (count[i] > 3) then
          legal := not message_if(true, country_names^[country_index] + ' has too many ' + position_name[i]
              + 's in 1st team');
      if count[0] = 0 then
        legal := not message_if(true, country_names^[country_index] + ' has no keeper in 1st team');
      first_team_legal := legal;
    end;
  end;
begin
  with countries^[country_index] do
    repeat
      repeat
        draw_squad_screen(country_index, purpose);
        show_and_move(squad_line, 20);
        done := key = #27;
        case upcase(key) of
          #160:
            edit_player_name(squad[squad_line], 8, 2);
          'R': begin end;
        end;
      until done;
    until true or first_team_legal;
end;

{ 52CC. First team and bench separately; unavailable players of managed teams go last }
procedure sort_squad_by_position(country_index: word);
var
  saved: array[1..20] of byte;
  i: word;
  first: word;
  last: word;
  managed: boolean;
  part: shortint;

  { 517A }
  procedure quicksort_words(low: word; high: word);
  var
    i: word;
    j: word;
    held: word;
    middle: word;
  begin
    with countries^[country_index] do
    begin
      i := low;
      j := high;
      middle := players^[squad[(low + high) div 2]].position;
      repeat
        while players^[squad[i]].position < middle do
          inc(i);
        while players^[squad[j]].position > middle do
          dec(j);
        if i <= j then
        begin
          held := squad[i];
          squad[i] := squad[j];
          squad[j] := held;
          swap_bytes(saved[i], saved[j], 1);
          inc(i);
          dec(j);
        end;
      until i > j;
      if low < j then
        quicksort_words(low, j);
      if i < high then
        quicksort_words(i, high);
    end;
  end;
begin
  with countries^[country_index] do
  begin
    managed := is_managed(country_index);
    for part := 0 to 1 do
    begin
      first := sort_from[part];
      last := sort_to[part];
      for i := first to last do
      begin
        with players^[squad[i]] do
        begin
          saved[i] := position;
          if managed and player_unavailable(squad[i]) then
            position := 14;
        end;
      end;
      quicksort_words(first, last);
      for i := first to last do
      begin
        with players^[squad[i]] do
          position := saved[i];
      end;
    end;
  end;
end;

{ 5532 }
procedure sort_pool_by_position;
var
  saved: array[1..80] of byte;
  i: word;
  base: word;

  { 53E8. Quicksort. The saved positions move along, as the empty places have been given position 14 to sort last }
  procedure pool_quicksort(low: word; high: word);
  var
    i: word;
    j: word;
    held: word;
    middle: word;
  begin
    i := low;
    j := high;
    middle := players^[pool^[(low + high) div 2]].position;
    repeat
      while players^[pool^[i]].position < middle do
        inc(i);
      while players^[pool^[j]].position > middle do
        dec(j);
      if i <= j then
      begin
        held := pool^[i];
        pool^[i] := pool^[j];
        pool^[j] := held;
        swap_bytes(saved[i - base + 1], saved[j - base + 1], 1);
        inc(i);
        dec(j);
      end;
    until i > j;
    if low < j then
      pool_quicksort(low, j);
    if i < high then
      pool_quicksort(i, high);
  end;
begin
  base := pool_base[game_state^.turn];
  for i := 1 to 80 do
  begin
    with players^[pool^[i + base - 1]] do
    begin
      saved[i] := position;
      if pool^[i + base - 1] = 0 then
        position := 14;
    end;
  end;
  pool_quicksort(base, base + 79);
  for i := 1 to 80 do
  begin
    with players^[pool^[i + base - 1]] do
      position := saved[i];
  end;
end;

{ 55FC }
function find_next_managed_fixture: boolean;
var
  i: word;
  country_index: word;
begin
  if game_state^.gone[game_state^.turn] then
    find_next_managed_fixture := false
  else
  begin
    country_index := team_table^[game_state^.turn + 128].country;
    i := 36;
    while (i > 0) and (fixtures^[country_fixtures^[country_index, i]].score[0] >= to_watch)
        and (country_fixtures^[country_index, i] >= game_state^.next_fixture) do
      dec(i);
    if i = 36 then
      managers_fixture := 0
    else
      managers_fixture := country_fixtures^[country_index, i + 1];
    find_next_managed_fixture := managers_fixture > 0;
  end;
end;

{ 56E4 }
function continent_order_offset(continent: word): word;
begin
  continent_order_offset := (continent - 1) * 32;
end;

{ 56FF. For the World Cup by world rank within each continent, else by continental rank }
procedure build_draw_order;
var
  i: word;
  count: word;
  continent: word;
begin
  if game_state^.world_cup = 0 then
    move_bytes(continent_order[0], draw_order[0], 129)
  else
  begin
    count := 0;
    for continent := 1 to 4 do
      for i := 1 to 128 do
        if countries^[world_order[i]].group = continent then
        begin
          inc(count);
          draw_order[count] := world_order[i];
        end;
  end;
end;

{ 580B }
function fixture_kind_title(kind: word): string12;
begin
  case kind of
    cancelled:
      fixture_kind_title := 'CANCELLED';
    friendly:
      fixture_kind_title := 'friendly';
    continental_qualifying, world_qualifying:
      fixture_kind_title := 'qualifying';
    play_off:
      fixture_kind_title := 'play-off';
    continental_groups, world_groups:
      fixture_kind_title := 'group stage';
    quarter_final:
      fixture_kind_title := 'qtr-final';
    continental_semi, world_semi:
      fixture_kind_title := 'semi-final';
    continental_final, world_final:
      fixture_kind_title := 'final';
    continental_third, world_third:
      fixture_kind_title := '3rd place';
    last_16:
      fixture_kind_title := 'last 16';
    252:
      fixture_kind_title := 'fourth';
    253:
      fixture_kind_title := 'third';
    254:
      fixture_kind_title := 'runners-up';
    255:
      fixture_kind_title := 'winners';
  else
    fixture_kind_title := 'final round';
  end;
end;

{ 59D8 }
function stage_uses_finals_table: boolean;
begin
  stage_uses_finals_table := game_state^.stage in [continental_groups..continental_knockout, world_groups..last_16];
end;

{ 5A03 }
function fixture_kind_in_result_set(var match: fixture_record): boolean;
begin
  with match do
    fixture_kind_in_result_set := kind in table_kinds;
end;

{ 5A38 }
function friendly_continents_differ(country_index: word; var match: fixture_record): boolean;
begin
  with match do
    friendly_continents_differ := (kind = friendly)
        and (countries^[team[1]].group <> countries^[country_index].group);
end;

{ 5A8F }
function recovery_route_gradual(country_index: word; var match: fixture_record): boolean;
begin
  recovery_route_gradual := friendly_continents_differ(country_index, match) or fixture_kind_in_result_set(match);
end;

{ 5AC4 }
procedure draw_competition_stage_header(finals: shortint; world: shortint; continent: word);
var
  index: word;
begin
  with game_state^ do
  begin
    unpack_to(packed_1726, back_screen);
    if world <> 0 then
      unpack_to(packed_1190, back_screen)
    else
    begin
      unpack_to(packed_continent[continent], back_screen);
      unpack_to(packed_1230, back_screen);
    end;
    write_at_attr(14, stage_name[finals], stage_name_row[world], 30, back_screen);
    write_at_attr(15, number_to_string(years * 2 + year - byte(world_cup <> world) * 2), 2 - byte(world),
        49 - byte(world) * 2, back_screen);
    if world <> 0 then
      index := 5
    else
      index := continent;
    if host[index] > 0 then
      draw_country_name(host[index], 1, 19);
  end;
end;

{ 5BF6 }
procedure draw_silent_results_header;
begin
  with game_state^ do
  begin
    unpack_to(packed_26F2, back_screen);
    draw_competition_stage_header(shortint(stage_uses_finals_table), shortint(stage >= world_qualifying),
        countries^[team_table^[turn + 128].country].group);
  end;
end;

{ 5C60 }
function fixture_absolute_margin(var match: fixture_record): word;
begin
  with match do
    fixture_absolute_margin := abs(shortint(score[1]) - shortint(score[0]));
end;

{ 5C94 }
function fixture_winner(var match: fixture_record): word;
begin
  with match do
    fixture_winner := team[shortint(winner = 1)];
end;

{ 5CCB }
function fixture_loser(var match: fixture_record): word;
begin
  with match do
    fixture_loser := team[shortint(winner = 0)];
end;

{ 5D94 }
procedure add_fixture(home: word; away: word; match_kind: word; group_number: word);
var
  unused_2: array[1..2] of byte;

  { 5D02. A country keeps its last 36 fixtures; the best match of the season is noted too }
  procedure append_country_fixture(country_index: word);
  begin
    with countries^[country_index] do
    begin
      move_bytes(country_fixtures^[country_index, 2], country_fixtures^[country_index, 1], 70);
      country_fixtures^[country_index, 36] := game_state^.fixture_end;
      with season[1] do
        if kind < match_kind then
          kind := match_kind;
    end;
  end;
begin
  with fixtures^[game_state^.fixture_end] do
  begin
    team[1] := home;
    append_country_fixture(home);
    team[0] := away;
    append_country_fixture(away);
    score[0] := to_calculate;
    score[1] := group_number;
    if (countries^[team[0]].manager > 128) or (countries^[team[1]].manager > 128) then
      score[0] := to_watch;
    kind := match_kind;
    inc(game_state^.fixture_end);
  end;
end;

{ 5E3A. The host plays at home }
procedure add_fixture_with_bonus(home: word; away: word; match_kind: word; group_number: word; host_country: word);
begin
  if away = host_country then
    add_fixture(away, home, match_kind, group_number)
  else
    add_fixture(home, away, match_kind, group_number);
  if match_kind <> friendly then
  begin
    inc(countries^[away].points, 200);
    inc(countries^[home].points, 200);
  end;
end;

{ 5E99 }
procedure set_manager_groups(value: word);
var
  i: word;
begin
  with game_state^ do
    for i := 1 to managers do
      group_of[i] := value;
end;

{ 63A4. After a competition: points for places and for groups, then all countries are sorted again.
  The points are used up; next time every country starts with those of its continent. }
procedure recompute_country_ranks;
var
  i: word;
  skill_now: integer;

  { 5EE1 }
  procedure sort_countries_by_points(low: word; high: word);
  var
    i: word;
    j: word;
    middle: word;
  begin
    i := low;
    j := high;
    middle := countries^[order^[(low + high) div 2]].points;
    repeat
      while countries^[order^[i]].points > middle do
        inc(i);
      while countries^[order^[j]].points < middle do
        dec(j);
      if i <= j then
      begin
        swap_bytes(order^[i], order^[j], 1);
        inc(i);
        dec(j);
      end;
    until i > j;
    if low < j then
      sort_countries_by_points(low, j);
    if i < high then
      sort_countries_by_points(i, high);
  end;

  { 5FD1 }
  procedure add_placement_bonus(country_index: word; bonus: word; place: word; world: shortint);
  begin
    with countries^[country_index] do
    begin
      with season[2] do
      begin
        kind := final_places[place];
        inc(points, bonus);
        inc(reached[world, place]);
      end;
    end;
  end;

  { 602D }
  procedure world_placement_bonuses;
  begin
    with game_state^ do
    begin
      add_placement_bonus(fixture_winner(fixtures^[knockout + 15]), 800, 1, 1);
      add_placement_bonus(fixture_loser(fixtures^[knockout + 15]), 600, 2, 1);
      add_placement_bonus(fixture_winner(fixtures^[knockout + 14]), 400, 3, 1);
      add_placement_bonus(fixture_loser(fixtures^[knockout + 14]), 200, 4, 1);
    end;
  end;

  { 6103 }
  procedure continent_placement_bonuses;
  var
    continent: word;
  begin
    with game_state^ do
      for continent := 1 to 4 do
      begin
        with group_tables^[0, 1, continent, 1] do
        begin
          add_placement_bonus(fixture_winner(fixtures^[fixture[10]]), 800, 1, 0);
          add_placement_bonus(fixture_loser(fixtures^[fixture[10]]), 600, 2, 0);
          add_placement_bonus(fixture_winner(fixtures^[fixture[9]]), 400, 3, 0);
          add_placement_bonus(fixture_loser(fixtures^[fixture[9]]), 200, 4, 0);
        end;
      end;
  end;

  { 61F8. The points of the groups, more for the continents with the lower numbers: 4, 3, 2, 1 times }
  procedure add_group_points;
  var
    continent: word;
    group_number: word;
    i: word;
  begin
    with game_state^ do
    begin
      for continent := 1 to 4 do
        for group_number := 1 to 8 do
          for i := 1 to 4 do
          begin
            with group_tables^[shortint(world_cup = 0), 0, continent, group_number].place[i] do
              inc(countries^[country].points, total * (5 - continent));
          end;
      for continent := 1 to byte(world_cup) * 3 + 1 do
        for group_number := 1 to finals_groups[shortint(stage = continental_qualifying)] do
          for i := 1 to 4 do
          begin
            with group_tables^[shortint(world_cup = 0), 1, continent, group_number].place[i] do
              inc(countries^[country].points, total * (5 - continent));
          end;
    end;
  end;
begin
  with game_state^ do
  begin
    if world_cup <> 0 then
      continent_placement_bonuses
    else
      world_placement_bonuses;
    add_group_points;
    if world_cup <> 0 then
      order := @continent_order[0]
    else
      order := @world_order[0];
    if world_cup = 0 then
      sort_countries_by_points(1, 128)
    else
      for i := 1 to 4 do
        sort_countries_by_points(order_start[i], order_start[i] + 31);
    for i := 1 to 128 do
    begin
      with countries^[order^[i]] do
      begin
        if is_managed(order^[i]) then
        begin
          if place_of[0, manager - 128] > group_rank then
            place_of[0, manager - 128] := group_rank;
          if place_of[1, manager - 128] > rank_within_continent(order^[i]) then
            place_of[1, manager - 128] := rank_within_continent(order^[i]);
        end;
        if world_cup <> 0 then
          group_rank := (i - 1) mod 32 + 1
        else
          world_rank := i;
        if world_rank < best_world_rank then
          best_world_rank := world_rank
        else if group_rank < best_group_rank then
          best_group_rank := group_rank;
        skill_now := team_table^[manager].standing + country_rating(order^[i]);
        if skill_now < 1 then
          skill_now := 1
        else if skill_now > 128 then
          skill_now := 128;
        team_table^[manager].skill := skill_now;
        team_table^[manager].standing := 0;
        points := 5 - group;
      end;
    end;
  end;
end;

{ 6617. 254 in the first score: to be played, and watched if wanted }
procedure mark_group_fixtures_managed(finals: shortint);
var
  i: word;
  manager_index: word;
  continent: word;
begin
  with game_state^ do
    for manager_index := 1 to managers do
      if group_of[manager_index] <> 0 then
      begin
        if (finals <> 0) and (world_cup <> 0) then
          continent := 1
        else
          continent := countries^[team_table^[manager_index + 128].country].group;
        for i := 1 to group_rounds[finals] do
          fixtures^[group_tables^[world_cup, finals, continent, group_of[manager_index]].fixture[i]].score[0] := to_watch;
      end;
end;

{ 6730. The draw: neighbours in the order are exchanged at random within eights }
procedure stage_qualifying;
var
  continent: word;
  group_number: word;
  i: word;
  place_number: word;
  draw: word;
  first: word;
begin
  with game_state^ do
  begin
    fill_bytes(advised[1], 6, 0);
    build_draw_order;
    if years > 0 then
      recompute_country_ranks
    else
    begin
      for i := 1 to 128 do
      begin
        with countries^[i] do
          points := 5 - group;
      end;
      randomize;
    end;
    fixture_end := class_first_fixture[world_cup];
    next_fixture := fixture_end;
    fill_bytes(group_tables^[world_cup, 0, 1, 1], $E00, 0);
    set_manager_groups(1);
    first := 0;
    repeat
      for continent := 1 to 4 do
        swap_bytes(draw_order[first + random_1_to_n(8)], draw_order[first + random_1_to_n(8)], 1);
      inc(first, 8);
    until first = 128;
    if world_cup <> 0 then
      world_host := 0
    else
      for continent := 1 to 4 do
        host[continent] := 0;
    if world_cup <> 0 then
      fill_bytes(scorers^[5, 1], 96, 0)
    else
      fill_bytes(scorers^, 384, 0);
    for continent := 1 to 4 do
      for i := 1 to 8 do
      begin
        draw := random_1_to_n(4);
        for place_number := 1 to 4 do
        begin
          with group_tables^[world_cup, 0, continent, i].place[draw_slots[draw, place_number]] do
          begin
            country := draw_order[(place_number - 1) * 8 + continent_order_offset(continent) + i];
            with countries^[country] do
              if manager > 128 then
                group_of[manager - 128] := i;
          end;
        end;
      end;
    for i := 1 to 12 do
      for continent := 1 to 4 do
        for group_number := 1 to 8 do
        begin
          with group_tables^[world_cup, 0, continent, group_number] do
          begin
            if (friendly_rounds[shortint(world_cup = 0)] > i) and (friendly_group[group_number, i] > 0) then
              for place_number := 1 to 4 do
                add_fixture(place[place_number].country, group_tables^[world_cup, 0, continent,
                    friendly_group[group_number, i]].place[place_number].country, friendly, 0);
            fixture[i] := fixture_end;
            add_fixture(place[round_pairs[group_number + continent, i, 2]].country, place[round_pairs[group_number
                + continent, i, 1]].country, stage, group_number);
          end;
        end;
    mark_group_fixtures_managed(0);
  end;
end;

{ 6B55. The 32 countries of each continent are put into eight groups by their places in the qualifying groups. Groups
  1 and 2 have the group winners and are the finals; all other matches, and the first six rounds, are friendlies. The
  host is a group winner drawn at random }
procedure stage_continental_finals;
var
  continent: word;
  group_number: word;
  i: word;
  place_number: integer;
  draw: word;
  round: word;
  unused_E: array[1..2] of byte;
begin
  with game_state^ do
  begin
    set_manager_groups(0);
    for continent := 1 to 4 do
    begin
      host[continent] := group_tables^[0, 0, continent, random_1_to_n(8)].place[1].country;
      for i := 1 to 8 do
      begin
        draw := random_1_to_n(4);
        for place_number := 1 to 4 do
        begin
          with group_tables^[0, 1, continent, i].place[draw_slots[draw, place_number]] do
          begin
            country := group_tables^[0, 0, continent, place_number * 2 - shortint(odd(i))].place[(i + 1) div 2].country;
            with countries^[country] do
              if (manager > 128) and (i < 3) then
                group_of[manager - 128] := i;
          end;
        end;
      end;
    end;
    for round := 1 to 12 do
      for continent := 1 to 4 do
        for group_number := 1 to 8 do
        begin
          with group_tables^[0, 1, continent, group_number] do
          begin
            if (round < 7) and (friendly_group[group_number, round] > 0) then
              for place_number := 1 to 4 do
                add_fixture(place[place_number].country, group_tables^[0, 1, continent, friendly_group[group_number,
                    round]].place[place_number].country, friendly, 0);
            if round > 6 then
              if group_number < 3 then
              begin
                fixture[round - 6] := fixture_end;
                add_fixture_with_bonus(place[single_round[round - 6, 2]].country, place[single_round[round - 6,
                    1]].country, continental_groups, group_number, host[continent]);
              end
              else
                add_fixture(place[single_round[round - 6, 2]].country, place[single_round[round - 6, 1]].country,
                    friendly, 0);
          end;
        end;
    mark_group_fixtures_managed(1);
  end;
end;

{ 6E59. Called twice, as rounds_left counts down: the semi-finals, then the match for the third place and the final }
procedure stage_continental_knockout;
var
  continent: word;
begin
  with game_state^ do
    for continent := 1 to 4 do
    begin
      with group_tables^[0, 1, continent, 1] do
        case rounds_left of
          2:
          begin
            fixture[7] := fixture_end;
            add_fixture_with_bonus(place[1].country, group_tables^[0, 1, continent, 2].place[2].country,
                continental_semi, 0,
                host[continent]);
            fixture[8] := fixture_end;
            add_fixture_with_bonus(group_tables^[0, 1, continent, 2].place[1].country, place[2].country,
                continental_semi, 0,
                host[continent]);
          end;
          1:
          begin
            fixture[9] := fixture_end;
            add_fixture_with_bonus(fixture_loser(fixtures^[fixture[7]]), fixture_loser(fixtures^[fixture[8]]),
                continental_third,
                0, host[continent]);
            fixture[10] := fixture_end;
            add_fixture_with_bonus(fixture_winner(fixtures^[fixture[7]]), fixture_winner(fixtures^[fixture[8]]),
                continental_final,
                0, host[continent]);
          end;
        end;
    end;
end;

{ 7090. Two matches each between the group winners of continents 3 and 4; the sum is kept as a fixture from $961 on }
procedure stage_playoffs;
var
  continent: word;
  group_number: word;

  { 6FEB }
  procedure mark_playoff_fixture_managed;
  var
    manager_index: word;
  begin
    with game_state^ do
      for manager_index := 1 to managers do
      begin
        with countries^[team_table^[manager_index + 128].country] do
          if countries^[fixtures^[fixture_end - 1].team[1]].group = group then
            fixtures^[fixture_end - 1].score[0] := to_watch;
      end;
  end;
begin
  with game_state^ do
  begin
    playoff := fixture_end;
    for continent := 3 to 4 do
      for group_number := 1 to 4 do
      begin
        with group_tables^[1, 0, continent, group_number] do
        begin
          add_fixture(place[1].country, group_tables^[1, 0, continent, 9 - group_number].place[1].country, play_off,
              0);
          mark_playoff_fixture_managed;
          fixtures^[(fixture_end - playoff - 1) div 2 + $961] := fixtures^[fixture_end - 1];
          add_fixture(group_tables^[1, 0, continent, 9 - group_number].place[1].country, place[1].country, play_off,
              0);
          mark_playoff_fixture_managed;
        end;
      end;
  end;
end;

{ 71B2. Eight groups: a winner and a runner-up from continent 1, a winner from continent 2, and the winner of a play-
  off. Friendlies for all 128 countries come first }
procedure stage_world_cup_groups;
var
  round: word;
  unused_4: array[1..2] of byte;
  pot: word;
  group_number: word;
  i: word;
  place_number: word;
  draw: word;
begin
  with game_state^ do
  begin
    set_manager_groups(0);
    world_host := group_tables^[1, 0, random_1_to_n(2), random_1_to_n(8)].place[1].country;
    for i := 1 to 8 do
    begin
      draw := random_1_to_n(4);
      with group_tables^[1, 1, 1, i] do
      begin
        place[draw_slots[draw, 1]].country := group_tables^[1, 0, 1, i].place[1].country;
        place[draw_slots[draw, 2]].country := group_tables^[1, 0, 1, 9 - i].place[2].country;
        place[draw_slots[draw, 3]].country := group_tables^[1, 0, 2, i].place[1].country;
        place[draw_slots[draw, 4]].country := fixture_winner(fixtures^[i + $961 - 1]);
        for place_number := 1 to 4 do
        begin
          with countries^[place[place_number].country] do
            if manager > 128 then
              group_of[manager - 128] := i;
        end;
      end;
    end;
    for round := 1 to 4 do
      for pot := 1 to 4 do
        for i := 1 to 16 do
          add_fixture(draw_order[(finals_slots[pot, i mod 4] - 1) * 32 + finals_order[(i + 1) div 2, round]],
              draw_order[(pot - 1) * 32 + i * 2 - 1], friendly, 0);
    for i := 1 to 64 do
      add_fixture(draw_order[i * 2 - 1], draw_order[i * 2], friendly, 0);
    for round := 1 to 6 do
      for group_number := 1 to 8 do
      begin
        with group_tables^[1, 1, 1, group_number] do
        begin
          fixture[round] := fixture_end;
          add_fixture_with_bonus(place[single_round[round, 2]].country, place[single_round[round, 1]].country,
              world_groups,
              group_number, world_host);
        end;
      end;
    mark_group_fixtures_managed(1);
  end;
end;

{ 74BE. The last sixteen, quarter-finals, semi-finals, final and third place, as the stage counts down }
procedure stage_world_cup_knockout;
var
  i: word;
  host_country: word;
begin
  with game_state^ do
  begin
    host_country := world_host;
    case rounds_left of
      4:
      begin
        knockout := fixture_end;
        for i := 1 to 8 do
          add_fixture_with_bonus(group_tables^[1, 1, 1, i].place[1].country, group_tables^[1, 1, 1,
              9 - i].place[2].country, last_16, 0, host_country);
      end;
      3:
        for i := 1 to 4 do
          add_fixture_with_bonus(fixture_winner(fixtures^[i * 2 + knockout - 2]), fixture_winner(fixtures^[i * 2
              + knockout - 1]), quarter_final, 0, host_country);
      2:
        for i := 1 to 2 do
          add_fixture_with_bonus(fixture_winner(fixtures^[i * 2 + knockout + 6]), fixture_winner(fixtures^[i * 2
              + knockout + 7]), world_semi, 0, host_country);
      1:
      begin
        add_fixture_with_bonus(fixture_loser(fixtures^[knockout + 12]), fixture_loser(fixtures^[knockout + 13]),
            world_third,
            0, host_country);
        add_fixture_with_bonus(fixture_winner(fixtures^[knockout + 12]), fixture_winner(fixtures^[knockout + 13]),
            world_final, 0, host_country);
      end;
    end;
  end;
end;

{ 76B1 }
procedure run_stage;
begin
  case game_state^.stage of
    continental_qualifying, world_qualifying:
      stage_qualifying;
    continental_groups:
      stage_continental_finals;
    continental_knockout:
      stage_continental_knockout;
    play_off:
      stage_playoffs;
    world_groups:
      stage_world_cup_groups;
    last_16:
      stage_world_cup_knockout;
  end;
end;

{ 76FA }
procedure draw_fixture_score(var match: fixture_record; row: word; column: word);
begin
  with match do
  begin
    write_at_attr(5, 'v', row, column, back_screen);
    if (kind <> cancelled) and (score[0] < to_watch) then
    begin
      if winner = no_winner then
        textattr := 6
      else
        textattr := score_colour[shortint(winner = 1)];
      write_right(number_to_string(score[1]), row, column - 1, back_screen);
      write_at(number_to_string(score[0]), row, column + 1, back_screen);
    end;
  end;
end;

{ 77C3 }
procedure draw_fixture_row(var match: fixture_record; row: word; column: word);
begin
  with match do
  begin
    draw_country_name_right(team[1], row, column - 4);
    draw_country_name(team[0], row, column + 4);
    draw_fixture_score(match, row, column);
  end;
end;

{ 7812 }
procedure draw_silent_fixture_row(var match: fixture_record; row: word; column: word);
begin
  with match do
  begin
    if kind = cancelled then
      textattr := 6
    else
      textattr := kind_colour[shortint(kind = friendly)];
    write_at(fixture_kind_title(kind), row, column + 22, back_screen);
    draw_fixture_row(match, row, column);
    if (score[0] = to_watch) and (kind <> cancelled) then
      write_at_attr(14, #251, row, column + 35, back_screen);
  end;
end;

{ 7BA2 }
procedure country_fixture_list(country_index: word);
var
  row: word;
  i: word;
  top: word;
  line: word;
  match: word;
  managed: boolean;
  done: boolean;

  { 78BA }
  procedure remove_from_fixture_list(opponent: word);
  var
    i: word;
  begin
    for i := 1 to 36 do
      if country_fixtures^[opponent, i] = match then
      begin
        move_bytes(country_fixtures^[opponent, 1], country_fixtures^[opponent, 2], (i - 1) * 2);
        country_fixtures^[opponent, 1] := 0;
        exit;
      end;
  end;

  { 793F }
  procedure append_to_fixture_list;
  var
    i: word;
    unused_4: array[1..2] of byte;
  begin
    move_bytes(country_fixtures^[chosen_country, 2], country_fixtures^[chosen_country, 1], 71);
    country_fixtures^[chosen_country, 36] := match;
    i := 36;
    while (i > 1) and (country_fixtures^[chosen_country, i] < country_fixtures^[chosen_country, i - 1])
        and ((country_fixtures^[chosen_country, i] >= class_first_fixture[1]) = (country_fixtures^[chosen_country,
        i - 1] >= class_first_fixture[1])) do
    begin
      swap_bytes(country_fixtures^[chosen_country, i], country_fixtures^[chosen_country, i - 1], 2);
      dec(i);
    end;
  end;

  { 7A9A. Needs an opponent who still has a place free for a friendly }
  procedure rearrange_friendly;
  begin
    chosen_country := 0;
    country_list_screen(4);
    if (chosen_country = 0) or (chosen_country = country_index) or
        message_if(fixtures^[country_fixtures^[chosen_country, 1]].score[0] >= to_watch,
            country_names^[chosen_country]
        + ' have too many games arranged') then
      exit;
    with fixtures^[match] do
    begin
      kind := friendly;
      if team[1] = country_index then
        remove_from_fixture_list(team[0])
      else
        remove_from_fixture_list(team[1]);
      append_to_fixture_list;
      if team[1] <> country_index then
        team[1] := chosen_country
      else
        team[0] := chosen_country;
      score[0] := to_watch;
    end;
  end;
begin
  with game_state^ do
  begin
    with countries^[country_index] do
    begin
      line := 1;
      top := 21;
      repeat
        while country_fixtures^[country_index, top] = 0 do
          inc(top);
        match := country_fixtures^[country_index, top + line - 1];
        row := 8;
        unpack_to(packed_20AC, back_screen);
        unpack_to(packed_5796, back_screen);
        unpack_to(packed_1AF6, back_screen);
        with fixtures^[match] do
        begin
          managed := is_managed(team[1]) or is_managed(team[0]);
          if is_managed(country_index) then
          begin
            if score[0] >= to_watch then
              if kind = friendly then
                unpack_to(packed_1FF2, back_screen)
              else if kind = cancelled then
                unpack_to(packed_2020, back_screen);
          end
          else if not managed then
            if score[0] = to_watch then
              unpack_to(packed_207E, back_screen)
            else if score[0] = to_calculate then
              unpack_to(packed_2050, back_screen);
        end;
        for i := top to min(36, top + 15) do
        begin
          draw_silent_fixture_row(fixtures^[country_fixtures^[country_index, i]], row, 33);
          inc(row);
        end;
        highlight_back(line + 7, 14, 53);
        screen^ := back_screen^;
        read_key;
        done := key = #27;
        scroll_list(line, top, 16, 36);
        with fixtures^[match] do
          if (key = #13) and (score[0] >= to_watch) then
            if not managed then
            begin
              if score[0] = to_watch then
                score[0] := to_calculate
              else
                score[0] := to_watch;
            end
            else if is_managed(country_index) then
              if kind = friendly then
                kind := cancelled
              else if kind = cancelled then
                rearrange_friendly;
      until done;
    end;
  end;
end;

{ 7E4A }
procedure advance_player_age(player_index: word);
begin
  with players^[player_index] do
  begin
    if player_index = 0 then
      exit;
    inc(age);
    compute_ability(player_index);
  end;
end;

{ 7E80 }
procedure recreate_retired_player(player_index: word);
var
  old_position: word;
begin
  with players^[player_index] do
  begin
    old_position := position;
    make_player(player_index, country, club_position, 1);
    age := reborn_age[shortint(club_position = goalkeeper)] + random_1_to_n(6) - random_1_to_n(6);
    compute_ability(player_index);
    caps := 0;
    goals := 0;
    status := 0;
    initials^[player_index] := draw_initial;
    position := old_position;
  end;
end;

{ 7F40 }
function retirement_test(player_index: word): boolean;
begin
  with players^[player_index] do
    retirement_test := (retirement_age[shortint(club_position = goalkeeper)] < age) and (caps = 0) or (age
        > peak_age + 5);
end;

{ 7FDF. Retired players of managed teams are replaced elsewhere, with a report }
procedure age_country_squad(country_index: word);
var
  i: word;

  { 7FB1 }
  procedure age_one_player(player_index: word);
  begin
    with players^[player_index] do
    begin
      advance_player_age(player_index);
      scored := 0;
    end;
  end;
begin
  with countries^[country_index] do
  begin
    for i := 1 to 20 do
      age_one_player(squad[i]);
    if is_managed(country_index) then
    begin
      for i := pool_base[manager - 128] to pool_base[manager - 128] + 79 do
        age_one_player(pool^[i]);
    end
    else
      for i := 1 to 20 do
        if retirement_test(squad[i]) then
          recreate_retired_player(squad[i]);
  end;
end;

{ 80DA. Called when stages 2, 3, 5 and 7 begin; a year cycle passes at 2 and 5 }
procedure yearly_ageing;
var
  i: word;
  unused_4: array[1..2] of byte;
begin
  with game_state^ do
  begin
    for i := 1 to 128 do
      age_country_squad(i);
    if stage in [continental_qualifying, world_qualifying] then
    begin
      inc(years);
      for i := 1 to 128 do
      begin
        with countries^[i] do
        begin
          if is_managed(i) and (best_place[world_cup, manager - 128] < season[1].kind) then
            best_place[world_cup, manager - 128] := season[1].kind;
          move_bytes(season[1], season[2], 54);
          fill_bytes(season[1], 6, 0);
        end;
      end;
    end;
  end;
end;

{ 8208 }
procedure stage_end;
begin
  with game_state^ do
  begin
    dec(rounds_left);
    if rounds_left > 0 then
      exit;
    if false and (stage = last_16) then
      exit;
    add_wrapped_byte(stage, 2, 8, 1);
    if stage in [continental_qualifying..continental_groups, world_qualifying, world_groups] then
      yearly_ageing;
    world_cup := shortint(stage >= world_qualifying);
    rounds_left := byte(stage = continental_knockout) + 1 + byte(stage = last_16) * 3;
  end;
end;

{ 82BD. Two points for a win; then goal difference, then goals }
procedure sort_group_table(var table: group_table_record);
var
  i: word;
  j: word;
  earned: word;
  side: shortint;
begin
  with game_state^ do
  begin
    with table do
    begin
      for i := 1 to 4 do
      begin
        with place[i] do
        begin
          with countries^[country] do
          begin
            fill_bytes(won, 6, 0);
            for j := 25 to 36 do
              if country_fixtures^[country, j] > 0 then
              begin
                with fixtures^[country_fixtures^[country, j]] do
                  if (kind = stage) and (score[0] < to_watch) then
                  begin
                    side := shortint(team[1] = country);
                    earned := byte(score[side] > score[shortint(side = 0)]) * 2 + byte(score[1] = score[0]);
                    if earned = 2 then
                      inc(won)
                    else if earned = 1 then
                      inc(drawn)
                    else
                      inc(lost);
                    inc(goals_for, score[side]);
                    inc(goals_against, score[shortint(side = 0)]);
                    inc(total, earned);
                  end;
              end;
          end;
        end;
      end;
      for j := 1 to 3 do
        for i := j + 1 to 4 do
          if (place[i].total > place[j].total) or (place[i].total = place[j].total)
              and ((place[i].goals_for - place[i].goals_against > place[j].goals_for - place[j].goals_against)
              or (place[i].goals_for - place[i].goals_against = place[j].goals_for - place[j].goals_against)
              and (place[i].goals_for > place[j].goals_for)) then
            swap_bytes(place[i], place[j], 8);
    end;
  end;
end;

{ 85F7. On equal sums away goals decide. Equal away goals already satisfy the >= for team 1,
  so the rule of the odd country number never has an effect }
procedure decide_playoff_aggregates;
var
  i: word;
  away_first: word;
  away_second: word;
begin
  with game_state^ do
  begin
    i := 0;
    while (playoff + i + 1 <= next_fixture) and (fixtures^[playoff + i + 1].score[0] < to_watch) do
    begin
      with fixtures^[i div 2 + $961] do
      begin
        away_first := fixtures^[playoff + i + 1].score[0];
        score[1] := fixtures^[playoff + i].score[1] + away_first;
        away_second := fixtures^[playoff + i].score[0];
        score[0] := fixtures^[playoff + i + 1].score[1] + away_second;
        winner := shortint((score[1] > score[0]) or (score[1] = score[0]) and ((away_first >= away_second)
            or (away_first = away_second) and (odd(team[1]))));
        inc(i, 2);
      end;
    end;
  end;
end;

{ 8757 }
procedure update_group_tables;
var
  continent: word;
  group_number: word;
begin
  with game_state^ do
  begin
    if stage in [continental_qualifying..continental_groups, world_qualifying, world_groups] then
      for continent := 1 to table_continents[shortint(stage = world_groups)] do
        for group_number := 1 to table_groups[shortint(stage = continental_groups)] do
          sort_group_table(group_tables^[world_cup, shortint(stage_uses_finals_table), continent, group_number]);
    if stage = play_off then
      decide_playoff_aggregates;
  end;
end;

{ 958D }
procedure competition_table_view(browsing: byte; group_wanted: word; country_wanted: word);
var
  view: word;
  group_number: word;
  old_country: word;
  country_index: word;
  world: shortint;

  { 883F }
  procedure draw_competition_leaderboard;
  var
    i: word;
    table: word;
  begin
    unpack_to(packed_1766, back_screen);
    if world <> 0 then
      table := 5
    else
      table := countries^[country_index].group;
    textattr := 7;
    for i := 1 to 3 do
    begin
      with scorers^[table, i] do
        if player <> 0 then
        begin
          write_at(initial, i + 2, 62, back_screen);
          write_at(name, i + 2, 64, back_screen);
          write_right(number_to_string(goals), i + 2, 77, back_screen);
        end;
    end;
  end;

  { 8939 }
  procedure draw_competition_view_frame;
  begin
    with game_state^ do
    begin
      blank_back_screen;
      unpack_to(packed_26F2, back_screen);
      if browsing = 0 then
        unpack_to(packed_14A6, back_screen)
      else
      begin
        unpack_to(packed_2E36, back_screen);
        if years > 0 then
          if world <> 0 then
            unpack_to(packed_2E0C, back_screen)
          else
            unpack_to(packed_2DE4, back_screen);
      end;
    end;
  end;

  { 89C1 }
  procedure highlight_competition_view_selector;
  begin
    unpack_to(packed_2D7A, back_screen);
    highlight_back(23, view_column[view], view_width[view]);
  end;

  { 89FE }
  procedure highlight_competition_continent_selector;
  begin
    with countries^[country_index] do
      highlight_back(continent_row[group], continent_column[group], continent_width[group]);
  end;

  { 8A5D }
  procedure draw_competition_selectors(with_continents: boolean);
  begin
    unpack_to(packed_2C68, back_screen);
    highlight_competition_view_selector;
    if with_continents then
      highlight_competition_continent_selector;
  end;

  { 8A87 }
  procedure draw_competition_group_table(finals: shortint);
  var
    i: word;
  begin
    with countries^[country_index] do
    begin
      write_at_attr(7, chr(group_number + 64), 9, 11, back_screen);
      for i := 1 to 4 do
      begin
        with group_tables^[world, finals, group, group_number].place[i] do
        begin
          draw_country_name(country, i + 10, 4);
          write_at(chr(won + drawn + lost + 48), i + 10, 20, back_screen);
          write_at(chr(won + 48), i + 10, 22, back_screen);
          write_at(chr(drawn + 48), i + 10, 24, back_screen);
          write_at(chr(lost + 48), i + 10, 26, back_screen);
          write_right(number_to_string(goals_for), i + 10, 29, back_screen);
          write_right(number_to_string(goals_against), i + 10, 32, back_screen);
          write_right(number_to_string(total), i + 10, 35, back_screen);
        end;
      end;
    end;
  end;

  { 8CA2 }
  procedure draw_competition_fixture_reference(match: word; row: word; column: word);
  begin
    if match > 0 then
      draw_fixture_row(fixtures^[match], row, column);
  end;

  { 8CCF }
  procedure draw_competition_bracket_fixture(match: word; row: word; column: word; score_row: word; score_column: word);
  begin
    if match > 0 then
    begin
      with fixtures^[match] do
      begin
        draw_country_name_right(team[1], row, column + 14);
        draw_country_name_right(team[0], row + 1, column + 14);
        draw_fixture_score(fixtures^[match], score_row, score_column);
        if (score[0] < to_watch) and (kind <> play_off) then
          write_at_attr(6, '<', byte(winner = 0) + row, column + 15, back_screen);
      end;
    end;
  end;

  { 8D84 }
  procedure draw_competition_extra_group_fixtures;
  var
    i: word;
    leg: word;
  begin
    with game_state^ do
      if stage <> world_qualifying then
        for i := 1 to 8 do
        begin
          leg := (countries^[country_index].group - 3) * 8 + i - 1;
          draw_competition_fixture_reference(playoff + leg, playoff_row[i], 61);
          if odd(i) then
          begin
            draw_competition_bracket_fixture(leg div 2 + $961, i + 8, 4, playoff_score_row[(i + 1) div 2], 23);
            with fixtures^[leg div 2 + $961] do
              if score[0] < to_watch then
                draw_country_name(team[winner], playoff_winner_row[(i + 1) div 2], 24);
          end;
        end;
  end;

  { 8E9A }
  procedure draw_competition_group_view;
  var
    i: word;
  begin
    with countries^[country_index] do
    begin
      if (group_number > 8) and ((group < 3) or (world = 0)) then
        group_number := 1;
      if group_number = 9 then
      begin
        unpack_to(packed_36F2, back_screen);
        if browsing <> 0 then
          unpack_to(packed_2D3C, back_screen);
      end
      else
      begin
        unpack_to(packed_351E, back_screen);
        if browsing <> 0 then
          unpack_to(packed_2D5A, back_screen);
      end;
      if browsing <> 0 then
        draw_competition_selectors(true);
      draw_competition_stage_header(0, world, group);
      unpack_to(packed_142A, back_screen);
      if group_number = 9 then
        draw_competition_extra_group_fixtures
      else
      begin
        draw_competition_group_table(0);
        for i := 1 to 12 do
          draw_competition_fixture_reference(group_tables^[world, 0, group, group_number].fixture[i], i + 7, 58);
      end;
      show_and_move(group_number, byte((world <> 0) and (group > 2)) + 8);
    end;
  end;

  { 9028 }
  procedure draw_competition_finals_group_view;
  var
    i: word;
    groups: word;
    kept_country: word;
  begin
    with game_state^ do
    begin
      kept_country := country_index;
      if world <> 0 then
        country_index := 1;
      groups := finals_group_count[world];
      draw_competition_stage_header(1, world, countries^[country_index].group);
      draw_competition_leaderboard;
      if group_number > groups then
        group_number := 1;
      unpack_to(packed_386E, back_screen);
      if browsing <> 0 then
      begin
        unpack_to(packed_2D5A, back_screen);
        draw_competition_selectors(world = 0);
      end;
      if (world = world_cup) and not stage_uses_finals_table then
        write_at_attr(7, chr(group_number + 64), 9, 11, back_screen)
      else
      begin
        draw_competition_group_table(1);
        for i := 1 to 6 do
          draw_competition_fixture_reference(group_tables^[world, 1, countries^[country_index].group,
              group_number].fixture[i], finals_row[i], 58);
      end;
      show_and_move(group_number, groups);
      country_index := kept_country;
    end;
  end;

  { 9509 }
  procedure draw_competition_bracket_view;

    { 91CE }
    procedure draw_competition_finals_bracket;
    var
      i: word;
    begin
      with group_tables^[world, 1, countries^[country_index].group, 1] do
      begin
        unpack_to(packed_3308, back_screen);
        if browsing <> 0 then
          draw_competition_selectors(true);
        if game_state^.stage >= continental_knockout then
        begin
          for i := 7 to 10 do
            draw_competition_bracket_fixture(fixture[i], finals_row[i], finals_column[shortint(i > 8)],
                finals_score_row[i], finals_score_column[shortint(i > 8)]);
          if (fixture[10] = 0) or (fixtures^[fixture[10]].score[0] >= to_watch) then
            exit;
          draw_country_name(fixture_winner(fixtures^[fixture[10]]), 10, 60);
          draw_country_name(fixture_loser(fixtures^[fixture[10]]), 12, 60);
          draw_country_name(fixture_winner(fixtures^[fixture[9]]), 14, 60);
        end;
      end;
    end;

    { 937C. In the World Cup only the fixtures drawn up so far; the places when the last match has been played }
    procedure draw_competition_knockout_bracket;
    var
      i: word;
    begin
      with game_state^ do
      begin
        unpack_to(packed_2EF4, back_screen);
        if browsing <> 0 then
          highlight_competition_view_selector;
        if not (stage in [world_qualifying..world_groups]) then
        begin
          for i := 1 to 16 do
            if (world_cup = 0) or (knockout + i <= fixture_end) then
              draw_competition_bracket_fixture(knockout + i - 1, knockout_row[i], knockout_column[i],
                  knockout_score_row[i], knockout_score_column[i]);
          if ((world_cup = 0) or (fixture_end - knockout = 16)) and (fixtures^[knockout + 15].score[0]
              < to_watch) then
          begin
            unpack_to(packed_2C02, back_screen);
            draw_country_name(fixture_winner(fixtures^[knockout + 15]), 2, 65);
            draw_country_name(fixture_loser(fixtures^[knockout + 15]), 4, 65);
            draw_country_name(fixture_winner(fixtures^[knockout + 14]), 6, 65);
          end;
        end;
      end;
    end;
  begin
    draw_competition_stage_header(1, world, countries^[country_index].group);
    draw_competition_leaderboard;
    if world <> 0 then
      draw_competition_knockout_bracket
    else
      draw_competition_finals_bracket;
    screen^ := back_screen^;
    read_key;
  end;
begin
  with game_state^ do
  begin
    country_index := country_wanted;
    if stage >= world_groups then
      country_index := 1;
    if (stage = play_off) and (countries^[country_wanted].group > 2) then
      group_number := 9
    else if group_wanted = 0 then
      group_number := 1
    else
      group_number := group_wanted;
    old_country := country_wanted;
    view := byte(stage_uses_finals_table) + 1 + byte(stage in [continental_knockout, last_16]);
    world := world_cup;
    repeat
      draw_competition_view_frame;
      case view of
        1:
          draw_competition_group_view;
        2:
          draw_competition_finals_group_view;
        3:
          draw_competition_bracket_view;
      end;
      case key of
        ' ':
          add_wrapped(country_index, 1, 128, 32);
        #174, #175:
          add_wrapped(view, 1, 3, step[shortint(key = #175)]);
        #182, #183:
          if years > 0 then
            world := shortint(world = 0);
      end;
    until (browsing = 0) or (key = #27);
  end;
end;

{ 96D3 }
procedure make_player(player_index: word; country_index: word; place: word; full_strength: byte);
begin
  with players^[player_index] do
  begin
    country := country_index;
    club_position := place;
    position := club_position;
    profile := random_1_to_n(16);
    age := player_age[shortint(club_position = goalkeeper)] - random_1_to_n(7) + random_1_to_n(7);
    roll_peak_age(player_index);
    if full_strength <> 0 then
      rating := country_rating(country_index) + 127
    else
      rating := country_rating(country_index) + 127 - 10 - random_1_to_n(10);
    compute_ability(player_index);
    morale := random_1_to_n(32);
    set_player_tactics(player_index);
    roll_fitness_energy(player_index);
    performance := $7FFF;
  end;
end;

{ 97CC. The country number is the seed for its squad }
procedure make_squad(country_index: word);
var
  slot: word;
begin
  with countries^[country_index] do
  begin
    rng_word_ptr^ := country_index;
    best_world_rank := world_rank;
    best_group_rank := group_rank;
    team_table^[manager].skill := country_rating(country_index);
    for slot := 1 to 20 do
      make_player(squad[slot], country_index, start_position[country_index, slot], 1);
  end;
end;

{ 98C4. Eighty players: four for each position, then a younger one for each of the squad, then four more }
procedure make_managed_pool;
var
  i: word;
  place: word;
  j: word;
  country_index: word;

  { 9873. His number is his place in the pool + $A00 }
  procedure make_pool_player(place: word);
  begin
    inc(i);
    pool^[i] := i + $A00;
    make_player(pool^[i], country_index, place, 0);
  end;
begin
  with game_state^ do
  begin
    pool_line[turn] := 1;
    pool_top[turn] := 1;
    i := pool_base[turn] - 1;
    country_index := team_table^[turn + 128].country;
    for place := 0 to 13 do
      for j := 1 to 4 do
        make_pool_player(place);
    with countries^[country_index] do
    begin
      for place := 1 to 20 do
      begin
        make_pool_player(players^[squad[place]].club_position);
        with players^[pool^[i]] do
        begin
          age := pool_age[shortint(club_position = goalkeeper)] + random_1_to_n(3);
          compute_ability(pool^[i]);
        end;
      end;
      for place := 6 to 9 do
        make_pool_player(players^[squad[place]].club_position);
      sort_pool_by_position;
    end;
  end;
end;

{ 9A40. Ranks are not stored in GOAL.DAT; they are the places in the two orders }
procedure load_countries;
var
  slot: word;
  i: word;
  first_player: word;
begin
  first_player := 0;
  for i := 1 to 128 do
  begin
    with countries^[world_order[i]] do
      world_rank := i;
  end;
  for i := 1 to 128 do
  begin
    with countries^[continent_order[i]] do
    begin
      group_rank := (i - 1) mod 32 + 1;
      group := (i - 1) div 32 + 1;
    end;
  end;
  for i := 1 to 128 do
  begin
    with countries^[i] do
    begin
      manager := i;
      team_table^[i].country := i;
    end;
  end;
  for i := 1 to 128 do
  begin
    with countries^[i] do
    begin
      team_tactics := start_tactics[i];
      for slot := 1 to 20 do
        squad[slot] := first_player + slot;
      make_squad(i);
      inc(first_player, 20);
    end;
  end;
end;

{ 9B85 }
procedure init_new_game;
begin
  with game_state^ do
  begin
    load_countries;
    year := this_year + 1;
    if odd(year) then
      inc(year);
    years := 0;
    world_cup := shortint(year mod 4 = 2);
    stage := first_stage[world_cup];
    rounds_left := 1;
    result_delay := 2;
    pace := 1;
    replays := 1;
    goal_file := 'G-0';
    summary_file := 'S-0';
    with fixtures^[$969] do
    begin
      score[0] := to_calculate;
      score[1] := 0;
      kind := cancelled;
    end;
  end;
end;

end.
