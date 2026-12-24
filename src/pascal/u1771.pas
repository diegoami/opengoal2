{ Unit 1771: the state of the game: countries, squads, players, tactics, fixtures, the competitions, and saved games. }
{$V-}
unit u1771;
interface
uses crt, dos, u214b, globals;

function draw_initial: char;
procedure load_game_data;
function open_saved_game_file(p6: byte): boolean;
function ask_load_saved_game: boolean;
procedure save_game;
procedure ask_quit;
function format_manager_name(p6: word): string14;
procedure edit_manager_name(pA: word; p8: word; p6: word);
function manager_bonus(p6: word): word;
procedure draw_manager_skill_label(pA: word; p8: word; p6: word);
function is_managed(p6: word): boolean;
procedure compute_team_line_strengths(pA: word; p8: shortint; p6: byte);
function formation_label(p6: word): string10;
procedure draw_country_name(pA: word; p8: word; p6: word);
function country_rating(p6: word): integer;
function rank_within_continent(p6: word): integer;
procedure edit_team_tactics(p6: word);
procedure count_honours(player_index: word; manager_index: word; goals_book: byte);
procedure country_list_screen(p6: word);
procedure set_managed_countries;
function player_name_colour(p8: word; p6: word): byte;
function player_name(p6: word): string12;
procedure draw_player_name(pA: word; p8: word; p6: word);
procedure draw_squad_row(pA: word; p8: word; p6: word);
function player_height(p6: word): word;
function player_hardness(p6: word): byte;
function is_two_footed(p6: word): boolean;
function foot_index(p6: word): shortint;
function player_leadership(p6: word): word;
function out_of_place_flag(p6: word): boolean;
function player_unavailable(p6: word): boolean;
procedure compute_ability(p6: word);
procedure force_tactic4_off(p6: word);
procedure set_player_tactics(p6: word);
procedure reset_own_tactics(p6: word);
procedure roll_fitness_energy(p6: word);
procedure recover_fitness_energy(p8: word; p6: byte);
function player_strength(p6: word): word;
function derived_skill(p8: word; p6: word): word;
function squad_slot_of_player(p8: word; p6: word): word;
procedure set_marking_words;
procedure draw_player_screen(p6: word);
procedure edit_player_name(pA: word; p8: word; p6: word);
procedure edit_player_position(p6: word);
procedure edit_own_tactics(p8: word; p6: boolean);
function find_free_player: word;
procedure draw_squad_list(p6: word);
procedure draw_squad_screen(p8: word; p6: word);
procedure view_squad_screen(p8: word; p6: word);
procedure sort_squad_by_position(p6: word);
procedure sort_pool_by_position;
function find_next_managed_fixture: boolean;
function fixture_kind_title(p6: word): string12;
function stage_uses_finals_table: boolean;
function fixture_kind_in_result_set(var p6: fixture_record): boolean;
function friendly_continents_differ(pA: word; var p6: fixture_record): boolean;
function recovery_route_gradual(pA: word; var p6: fixture_record): boolean;
procedure draw_silent_results_header;
function fixture_absolute_margin(var p6: fixture_record): word;
function fixture_winner(var p6: fixture_record): word;
function fixture_loser(var p6: fixture_record): word;
procedure run_stage;
procedure draw_fixture_score(var pA: fixture_record; p8: word; p6: word);
procedure draw_silent_fixture_row(var pA: fixture_record; p8: word; p6: word);
procedure country_fixture_list(p6: word);
function retirement_test(p6: word): boolean;
procedure stage_end;
procedure update_group_tables;
procedure competition_table_view(pA: byte; p8: word; p6: word);
procedure make_player(pC: word; pA: word; p8: word; p6: byte);
procedure make_squad(p6: word);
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
    unpack_to(g_189C, back_screen);
    repeat
      unpack_to(g_1B0E, back_screen);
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
  unpack_to(g_0C56, screen);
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

{ 027B }
function save_or_load_game(p4: shortint): boolean;
var
  v2: boolean;
  unused: word;

  { 0232 }
  procedure transfer(var data; size: word);
  begin
    if p4 <> 0 then
      read_file(data, size)
    else if v2 then
      v2 := write_file(data, size);
  end;
begin
  v2 := true;
  draw_message_line(25, transfer_name[p4] + ' game...', screen);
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
  save_or_load_game := v2;
end;

{ 03FF }
procedure prompt_saved_game_name;
begin
  unpack_to(g_0CC4, back_screen);
  write_at_attr(5, '.GL', 25, 45, back_screen);
  move_bytes(back_screen^[25, 1], screen^[25, 1], 160);
  edit_string(saved_name, 80, 36, 45, 25);
end;

{ 0480 }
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
      unpack_to(g_28D4, back_screen);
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
    unpack_to(g_29D2, back_screen);
    unpack_to(g_26F2, back_screen);
    screen^ := back_screen^;
  end;
  prompt_saved_game_name;
end;

{ 0657 }
function open_saved_game_file(p6: byte): boolean;
var
  v2: boolean;
begin
  if (p6 = 0) or drive_not_c_or_d then
    prompt_saved_game_name
  else
    choose_saved_game_name;
  v2 := false;
  if last_key = #27 then
    dos_error := 255
  else if p6 <> 0 then
    v2 := open_file(saved_name + '.GL')
  else
    v2 := create_file(saved_name + '.GL');
  if v2 then
    v2 := save_or_load_game(p6);
  open_saved_game_file := v2;
end;

{ 07B4 }
procedure play_title_tune;

  { 06F3 }
  procedure play_melody;
  var
    w2: word;
  begin
    speaker_on;
    transpose := 4;
    repeat
      tempo := 125 - transpose * 2;
      for w2 := 1 to 24 do
      begin
        if key_waiting then
          exit
        else
        play_note(melody[w2].octave + 2, melody[w2].pitch, melody[w2].length);
      end;
      tempo := 25;
      for w2 := 2 to 14 do
      begin
        if key_waiting then
          exit
        else
        play_note(2, w2, 1);
      end;
      inc(transpose);
    until transpose = 13;
  end;
begin
  play_melody;
  speaker_off;
end;

{ 080C }
function ask_load_saved_game: boolean;
var
  v2: boolean;
begin
  unpack_to(g_29D2, back_screen);
  unpack_to(g_26F2, back_screen);
  draw_message_line(25, 'Do you want to load a saved game? (Y/N)', back_screen);
  screen^ := back_screen^;
  play_title_tune;
  read_key;
  v2 := upcase(key) in [#13, ' ', 'Y'];
  if v2 then
    repeat
    until open_saved_game_file(1) or not retry_file_error(true);
  if not v2 then
  begin
    load_game_data;
    manager_count_menu;
  end;
  ask_load_saved_game := v2;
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
function format_manager_name(p6: word): string14;
begin
  format_manager_name := manager_initials^[p6] + ' ' + manager_names^[p6];
end;

{ 09A0 }
procedure edit_manager_name(pA: word; p8: word; p6: word);
var
  v10: string[15];
begin
  if manager_names^[pA] = '' then
  begin
    manager_initials^[pA] := draw_initial;
    manager_names^[pA] := 'Player';
  end;
  v10 := format_manager_name(pA);
  edit_string(v10, 14, p6, p6 + 14, p8);
  if v10 = format_manager_name(pA) then
    exit;
  manager_initials^[pA] := v10[1];
  delete(v10, 1, byte(v10[2] = ' ') + 1);
  if v10 = '' then
    exit;
  v10[1] := upcase(v10[1]);
  manager_names^[pA] := v10;
  game_changed := true;
end;

{ 0AA7 }
function manager_bonus(p6: word): word;
begin
  with countries^[p6] do
    manager_bonus := team_table^[manager].skill div 8 + 16;
end;

{ 0AF8 }
procedure draw_manager_skill_label(pA: word; p8: word; p6: word);
begin
  with team_table^[pA] do
    if pA <> 0 then
      if skill = 0 then
        write_at('unknown', p8, p6, back_screen)
      else
        write_at(descriptor[skill_label[(skill - 1) div 8]], p8, p6, back_screen);
end;

{ 0B77 }
function is_managed(p6: word): boolean;
begin
  is_managed := countries^[p6].manager > 128;
end;

{ 0BC4 }
procedure compute_team_line_strengths(pA: word; p8: shortint; p6: byte);
var
  v2: word;
  v4: word;
  v6: word;
  v8: word;
  v9: boolean;
begin
  with countries^[pA] do
  begin
    v4 := manager_bonus(pA);
    for v2 := 0 to 3 do
      g_9B45[v2, p8] := 0;
    for v2 := 1 to 11 do
      if squad[v2] <> 0 then
      begin
        with players^[squad[v2]] do
        begin
          v6 := player_strength(squad[v2]);
          if v6 <> 0 then
            inc(v6, v4);
          if position <> 0 then
            for v8 := 1 to 6 do
              if v8 in [1, 5..6] then
              begin
                if (v8 < 5) and test_bit(v8 + 4, tactics) then
                  v9 := test_bit(v8, tactics)
                else
                  v9 := test_bit(v8, countries^[country].team_tactics);
                if v9 then
                  inc(g_9B51[p8], v4 div 8)
                else
                  inc(g_9B49[p8], v4 div 8);
              end;
          if line_of_position[position] < 4 then
            inc(g_9B45[line_of_position[position], p8], v6)
          else
          begin
            v6 := v6 div 2;
            inc(g_9B45[line_of_position[position] - 3, p8], v6);
            inc(g_9B45[line_of_position[position] - 2, p8], v6);
          end;
        end;
      end;
    if p6 <> 0 then
      for v2 := 0 to 3 do
        inc(g_9B45[v2, p8], g_9B45[v2, p8] div 8);
  end;
end;

{ 0E24 }
function country_colour(p4: word): byte;
begin
  with countries^[p4] do
    if is_managed(p4) then
      country_colour := 15
    else
      country_colour := continent_colour[group];
end;

{ 0E6C }
function formation_label(p6: word): string10;
var
  count: array[0..3] of byte;
  v6: word;
begin
  with countries^[p6] do
  begin
    longint(count) := 0;
    for v6 := 1 to 11 do
      if not player_unavailable(squad[v6]) then
      begin
        with players^[squad[v6]] do
          inc(count[class_of_position[position]]);
      end;
    formation_label := number_to_string(count[1]) + '-' + number_to_string(count[2]) + '-' + number_to_string(count[3]);
  end;
end;

{ 0F58 }
procedure draw_country_name(pA: word; p8: word; p6: word);
begin
  write_at_attr(dash_colour[monochrome], dashes, p8, p6, back_screen);
  if pA <> 0 then
    write_at_attr(country_colour(pA), country_names^[pA], p8, p6, back_screen);
end;

{ 0FB1 }
procedure draw_country_name_right(p8: word; p6: word; p4: word);
begin
  write_right_attr(dash_colour[monochrome], dashes, p6, p4, back_screen);
  if p8 <> 0 then
    write_right_attr(country_colour(p8), country_names^[p8], p6, p4, back_screen);
end;

{ 101A }
procedure edit_country_name(p4: word);
var
  v10: string[15];
  v12: word;
begin
  v10 := country_names^[p4];
  edit_string(v10, 15, 2, 17, 8);
  if v10 <> '' then
  begin
    for v12 := 1 to 128 do
      if (v12 <> p4) and (v10 = country_names^[v12]) then
      begin
        message_wait_key(country_names^[v12] + ' already exists');
        v12 := 128;
      end;
    country_names^[p4] := v10;
    game_changed := true;
  end;
end;

{ 10E7 }
function country_rating(p6: word): integer;
begin
  with countries^[p6] do
    country_rating := (129 - world_rank + (33 - group_rank) * (5 - group)) div 2;
end;

{ 114B }
function rank_within_continent(p6: word): integer;
var
  v4: word;
  v6: word;
begin
  with countries^[p6] do
  begin
    with game_state^ do
    begin
      v6 := 0;
      for v4 := 1 to 128 do
      begin
        with countries^[v4] do
          if (countries^[p6].group = group) and (countries^[p6].world_rank >= world_rank) then
            inc(v6);
      end;
      rank_within_continent := v6;
    end;
  end;
end;

{ 11E1 }
procedure draw_team_line_bars(p4: word);
var
  v2: word;
begin
  for v2 := 1 to 3 do
    g_9B47[v2, 0] := g_9B47[v2, 0] div 4;
  for v2 := 0 to 3 do
  begin
    if g_9B47[v2, 0] < 1 then
      g_9B47[v2, 0] := 1
    else if g_9B47[v2, 0] > 256 then
      g_9B47[v2, 0] := 256;
    highlight_back(p4 + v2, 10, g_9B47[v2, 0] * 25 div 256);
  end;
end;

{ 1289 }
procedure draw_team_performance_bars(p4: shortint);
var
  v2: word;
  v4: word;
  v6: integer;
begin
  fill_bytes(g_9B45, 16, 0);
  for v2 := 1 to 11 do
  begin
    with countries^[playing[p4]] do
    begin
      v4 := squad_slot_of_player(squad[v2], playing[p4]);
      v6 := players^[squad[v2]].performance - 55;
      if v6 > $1388 then
        dec(v6, $2710);
      inc(v6, 100);
      with players^[squad[v2]] do
        if role_of_position[position] < 4 then
          inc(g_9B47[role_of_position[position], 0], v6)
        else
        begin
          v6 := v6 div 2;
          inc(g_9B47[role_of_position[position] - 3, 0], v6);
          inc(g_9B47[role_of_position[position] - 2, 0], v6);
        end;
    end;
  end;
  draw_team_line_bars(20);
end;

{ 13D0 }
procedure team_panel_aggregate(p4: word);
var
  v2: word;
begin
  with countries^[p4] do
  begin
    g_9B5A := 6;
    g_9B5C := 6;
    g_9B5E := 6;
    g_9B60 := 6;
    g_9B62 := 6;
    g_9B64 := 6;
    for v2 := 1 to 11 do
      if not player_unavailable(squad[v2]) then
      begin
        with players^[squad[v2]] do
        begin
          inc(g_9B5A, min(morale, 32));
          if energy > 0 then
            inc(g_9B5C, fitness);
          inc(g_9B5E, player_hardness(squad[v2]));
          inc(g_9B60, energy);
          inc(g_9B62, age);
          inc(g_9B64, caps);
        end;
      end;
    g_9B5A := g_9B5A div 11;
    g_9B5C := g_9B5C div 11;
    g_9B5E := g_9B5E div 11;
    g_9B60 := g_9B60 div 11;
    g_9B62 := g_9B62 div 11;
    g_9B64 := g_9B64 div 11;
    if g_9B5A < 1 then
      g_9B5A := 1;
  end;
end;

{ 1527 }
procedure draw_country_status_label(p8: word; p6: word; p4: word);
begin
  with countries^[p8] do
    write_at(descriptor[status_label[(country_rating(p8) - 1) div 8]], p6, p4, back_screen);
end;

{ 157D }
procedure draw_team_panel(p4: word);
var
  v2: word;
begin
  with countries^[p4] do
  begin
    unpack_to(g_4BBE, back_screen);
    draw_country_name(p4, 8, 2);
    draw_country_status_label(p4, 8, 25);
    write_at(format_manager_name(manager), 10, 2, back_screen);
    draw_manager_skill_label(manager, 10, 24);
    write_right(number_to_string(world_rank), 12, 12, back_screen);
    write_right(number_to_string(last_world_rank), 12, 16, back_screen);
    write_right(number_to_string(group_rank), 13, 12, back_screen);
    write_right(number_to_string(last_group_rank), 13, 16, back_screen);
    write_right(formation_label(p4), 12, 33, back_screen);
    team_panel_aggregate(p4);
    write_at(descriptor[hardness_label[g_9B5E]], 20, 46, back_screen);
    write_at(descriptor[fitness_label[g_9B5C]], 21, 46, back_screen);
    write_at(descriptor[energy_label[g_9B60]], 22, 46, back_screen);
    write_at(descriptor[morale_label[g_9B5A]], 23, 46, back_screen);
    highlight_back(20, 46, g_9B5E * 16 div 16);
    highlight_back(21, 46, g_9B5C * 16 div 32);
    highlight_back(22, 46, g_9B60 * 16 div 32);
    highlight_back(23, 46, g_9B5A * 16 div 32);
    write_at(number_to_string(g_9B64), 19, 49, back_screen);
    write_at(number_to_string(g_9B62), 19, 59, back_screen);
    for v2 := 1 to 8 do
      write_right(tactic_name[tactic_order[v2], shortint(test_bit(tactic_order[v2], team_tactics))], v2 + 8
          + byte(v2 > 3), 61, back_screen);
    compute_team_line_strengths(p4, 1, 0);
    draw_team_line_bars(15);
    if in_match and match_begun then
      draw_team_performance_bars(shortint(playing[1] = p4));
    write_at_attr(continent_colour[group], continent_name[group], 13, 2, back_screen);
    if not monochrome then
      for v2 := 1 to 3 do
        write_at_attr(strip[p4, v2], #2, 13, strip_column[v2], back_screen);
  end;
end;

{ 1934 }
procedure draw_ranking(p4: word);
var
  v2: word;
begin
  unpack_to(g_17A8, back_screen);
  for v2 := 1 to 16 do
    draw_country_name(order^[v2 + p4 - 1], v2 + 7, 65);
end;

{ 1981 }
procedure edit_team_tactics(p6: word);
var
  v1: boolean;
begin
  with countries^[p6] do
  begin
    v1 := false or is_managed(p6) and (g_0C20 = 0);
    if v1 then
      unpack_to(g_1E0C, back_screen)
    else
      unpack_to(g_14A6, back_screen);
    repeat
      draw_team_panel(p6);
      if v1 then
        highlight_back(tactic_row[shortint(tactic_line > 3)] + tactic_line, 36, 26);
      show_and_move(tactic_line, 8);
      if not v1 then
        exit;
      if key = #13 then
        toggle_bit(tactic_order[tactic_line], team_tactics);
      if true and in_match and (tactic_order[tactic_line] = 8) then
        set_marking_words;
    until key = #27;
    game_changed := true;
  end;
end;

{ 1A7D }
procedure next_strip_colour(p6: word; p4: word);
begin
  key := #177;
  repeat
    repeat
      repeat
        repeat
          move_byte_wrap(strip[p6, p4], 15);
        until usable_colour[strip[p6, p4]];
      until strip[p6, 1] <> strip[p6, 2];
    until strip[p6, 1] <> strip[p6, 3];
  until strip[p6, 2] <> strip[p6, 3];
end;

{ 1B2E }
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

{ 1D5C }
procedure country_record_screen(p4: word);
var
  v2: word;
  v4: word;
  v6: word;
  v8: word;
  vA: word;
  vC: word;
  vD: shortint;
  vE: shortint;
  v9A: array[1..140] of byte;

  { 1C85 }
  function season_years: string10;
  var
    wB: string[10];
  begin
    with game_state^ do
    begin
      textattr := 3;
      vA := year + (-v4 + years + 1) * 2;
      str(vA mod 100: 2, wB);
      if wB[1] = ' ' then
        wB[1] := '0';
      season_years := number_to_string(vA - 1) + '/' + wB;
    end;
  end;
begin
  with countries^[p4] do
  begin
    unpack_to(g_3BD8, back_screen);
    unpack_to(g_26F2, back_screen);
    unpack_to(g_1AF6, back_screen);
    draw_country_name(p4, 20, 65);
    textattr := continent_colour[group];
    for vD := 0 to 1 do
      for v4 := 1 to 4 do
        write_right(number_to_string(reached[vD, v4]), reached_row[vD], reached_column[v4], back_screen);
    v2 := 0;
    for v4 := 1 to 10 do
      if season[v4].kind <> 0 then
        v2 := v4;
    v8 := 8;
    if v2 > 0 then
      for v4 := v2 downto 1 do
      begin
        with season[v4] do
        begin
          inc(v8);
          write_at(season_years, v8, 2, back_screen);
          if vA mod 4 = 2 then
            write_at_attr(7, 'WC', v8, 10, back_screen)
          else
            write_at_attr(continent_colour[group], cup_letter[shortint(group = 1)] + 'C', v8, 10, back_screen);
          textattr := continent_colour[group];
          write_right(number_to_string(won), v8, 14, back_screen);
          write_right(number_to_string(drawn), v8, 17, back_screen);
          write_right(number_to_string(lost), v8, 20, back_screen);
          write_right(number_to_string(goals_for), v8, 23, back_screen);
          write_right(number_to_string(goals_against), v8, 26, back_screen);
          write_right(fixture_kind_title(kind), v8, 38, back_screen);
        end;
      end;
    for vD := 0 to 1 do
      for v4 := 0 to 2 do
      begin
        with best[vD, v4] do
          if team[1] <> 0 then
          begin
            draw_fixture_score(best[vD, v4], best_row[v4], best_column[vD]);
            for vE := 0 to 1 do
              if team[vE] <> p4 then
                draw_country_name(team[vE], best_row[v4], best_column[vD] + 4);
          end;
      end;
    for vD := 0 to 1 do
      for v4 := 0 to 2 do
      begin
        v6 := run_column[v4] - run_shift[vD];
        write_right(number_to_string(winning[vD, v4]), 3, v6, back_screen);
        write_right(number_to_string(losing[vD, v4]), 4, v6, back_screen);
        write_right(number_to_string(winless[vD, v4]), 5, v6, back_screen);
        write_right(number_to_string(unbeaten[vD, v4]), 6, v6, back_screen);
      end;
    textattr := 7;
    if is_managed(p4) then
      vC := manager - 128
    else
      vC := 1;
    move_bytes(records^[vC, 1], v9A, 140);
    if not is_managed(p4) then
      fill_bytes(records^[vC, 1], 140, 0);
    for v4 := 1 to 20 do
      count_honours(squad[v4], vC, 1);
    if is_managed(p4) then
      for v4 := pool_base[vC] to pool_base[vC] + 79 do
        count_honours(pool^[v4], vC, 1);
    for v4 := 1 to 10 do
    begin
      with records^[vC, v4] do
        if count > 0 then
        begin
          write_at(initial + ' ' + name, v4 + 8, 41, back_screen);
          write_right(number_to_string(count), v4 + 8, 59, back_screen);
        end;
    end;
    textattr := 5;
    move_bytes(v9A, records^[vC, 1], 140);
    move_bytes(honours^[vC, 1], v9A, 140);
    if not is_managed(p4) then
      fill_bytes(honours^[vC, 1], 140, 0);
    for v4 := 1 to 20 do
      count_honours(squad[v4], vC, 0);
    if is_managed(p4) then
      for v4 := pool_base[vC] to pool_base[vC] + 79 do
        count_honours(pool^[v4], vC, 0);
    for v4 := 1 to 10 do
    begin
      with honours^[vC, v4] do
        if count > 0 then
        begin
          write_at(initial + ' ' + name, v4 + 8, 61, back_screen);
          write_right(number_to_string(count), v4 + 8, 79, back_screen);
        end;
    end;
    move_bytes(v9A, honours^[vC, 1], 140);
    screen^ := back_screen^;
    read_key;
  end;
end;

{ 26B9 }
procedure country_list_screen(p6: word);
var
  v1: byte;
  v2: boolean;
  v3: boolean;
  v5: word;
  v7: word;

  { 25EA }
  procedure show_country_in_list(q6: word);
  var
    w2: word;
    w4: word;
  begin
    if v3 then
      order := @world_order[0]
    else
      order := @continent_order[0];
    list_top := 1;
    list_line := 1;
    if q6 = 0 then
      exit;
    w4 := 0;
    for w2 := 1 to 128 do
      if order^[w2] = q6 then
        w4 := w2;
    if w4 = 0 then
      exit;
    list_top := (w4 - 1) div 16 * 16 + 1;
    list_line := (w4 - 1) mod 16 + 1;
  end;
begin
  v3 := boolean(game_state^.world_cup);
  v1 := 0;
  if true and not (p6 in [2, 4]) then
    show_country_in_list(team_table^[game_state^.turn + 128].country);
  if p6 = 3 then
    country_record_screen(order^[list_line + list_top - 1]);
  repeat
    if v3 then
      order := @world_order[0]
    else
      order := @continent_order[0];
    unpack_to(g_5F66, back_screen);
    unpack_to(g_26F2, back_screen);
    if v1 <> 0 then
      unpack_to(g_1ABC, back_screen)
    else if (p6 = 1) and true then
    begin
      unpack_to(g_18E6, back_screen);
      if is_managed(order^[list_line + list_top - 1]) then
        unpack_to(g_27FC, back_screen);
    end
    else if p6 = 3 then
      unpack_to(g_1D3A, back_screen)
    else if p6 = 4 then
      unpack_to(g_23CC, back_screen)
    else if p6 = 2 then
    begin
      unpack_to(g_14F4, back_screen);
      write_at_attr(112, number_to_string(game_state^.turn), 1, 26, back_screen);
    end;
    draw_ranking(list_top);
    if v3 then
      highlight_back(3, 67, 7)
    else
      highlight_back(4, 66, 13);
    highlight_back(list_line + 7, 65, 15);
    draw_team_panel(order^[list_line + list_top - 1]);
    if p6 = 2 then
      write_at_attr(112, difficulty[country_rating(order^[list_line + list_top - 1]) div 10], 5, 43, back_screen);
    screen^ := back_screen^;
    read_key;
    key := upcase(key);
    v2 := (key = #27) and true or (key = #168) and false;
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
        if (p6 = 1) and is_managed(order^[list_line + list_top - 1]) then
        begin
          unpack_to(g_280E, back_screen);
          edit_team_tactics(order^[list_line + list_top - 1]);
        end;
    end;
    if false and (v1 = 0) then
      case key of
        'M':
        begin
          v5 := list_line + list_top - 1;
          v1 := 1;
        end;
        'S':
        begin
          draw_ranking(list_top);
          edit_team_tactics(order^[list_line + list_top - 1]);
        end;
        '1'..'3':
          next_strip_colour(order^[list_line + list_top - 1], ord(key) - 48);
      end;
    if (v1 <> 0) and (key = #27) then
      v1 := 0
    else
      case key of
        ' ':
          view_squad_screen(order^[list_line + list_top - 1], 1);
        #182:
          v3 := not v3;
        #160:
          edit_country_name(order^[list_line + list_top - 1]);
        #161:
          edit_manager_name(countries^[order^[list_line + list_top - 1]].manager, 10, 2);
        #13:
          if v1 <> 0 then
          begin
            v7 := list_line + list_top - 1;
            if v3 then
              swap_bytes(countries^[order^[v7]].world_rank, countries^[order^[v5]].world_rank, 1)
            else
              swap_bytes(countries^[order^[v7]].group_rank, countries^[order^[v5]].group_rank, 1);
            swap_bytes(order^[v7], order^[v5], 1);
            make_squad(order^[v7]);
            make_squad(order^[v5]);
            v1 := 0;
            game_changed := true;
          end
          else if p6 = 2 then
          begin
            v7 := order^[list_line + list_top - 1];
            v2 := not message_if(is_managed(v7), 'post unavailable');
            if v2 then
              team_table^[game_state^.turn + 128].country := v7;
          end
          else if p6 = 4 then
          begin
            g_9B66 := order^[list_line + list_top - 1];
            v2 := true;
          end
          else if (p6 = 1) and true then
            country_fixture_list(order^[list_line + list_top - 1])
          else if p6 = 3 then
            country_record_screen(order^[list_line + list_top - 1]);
      end;
  until v2;
end;

{ 2D15 }
procedure set_managed_countries;
var
  v2: word;
begin
  with game_state^ do
  begin
    for v2 := 1 to managers do
    begin
      turn := v2;
      country_list_screen(2);
      if team_table^[v2 + 128].country = 0 then
        halt;
      with countries^[team_table^[v2 + 128].country] do
      begin
        manager := v2 + 128;
        place_of[1, turn] := rank_within_continent(team_table^[manager].country);
        place_of[0, turn] := group_rank;
        edit_manager_name(v2 + 128, 10, 2);
        make_managed_pool;
      end;
    end;
    turn := 1;
  end;
end;

{ 2E20 }
function player_name_colour(p8: word; p6: word): byte;
begin
  with players^[p8] do
    if energy = 0 then
      player_name_colour := 6
    else if test_bit(8, status) or test_bit(6, status) then
      player_name_colour := 5
    else
      player_name_colour := name_colour[p6];
end;

{ 2E93 }
function player_name(p6: word): string12;
begin
  player_name := initials^[p6] + ' ' + player_names^[p6];
end;

{ 2EE5 }
procedure draw_player_name(pA: word; p8: word; p6: word);
begin
  with players^[pA] do
    write_at_attr(player_name_colour(pA, position), player_name(pA), p8, p6, back_screen);
end;

{ 2F37 }
procedure draw_squad_row(pA: word; p8: word; p6: word);
begin
  with players^[pA] do
  begin
    if pA = 0 then
      exit;
    draw_player_name(pA, p8, p6);
    write_at_attr(name_colour[position], position_glyph[position], p8, p6 + 13, back_screen);
  end;
end;

{ 2FAD }
function player_height(p6: word): word;
begin
  with players^[p6] do
    player_height := base_height[club_position] + extra_height[p6 mod 12];
end;

{ 2FFB }
function player_hardness(p6: word): byte;
begin
  with players^[p6] do
    player_hardness := profile - byte(odd(rating));
end;

{ 3041 }
function is_two_footed(p6: word): boolean;
begin
  with players^[p6] do
    is_two_footed := peak_age + profile = 30;
end;

{ 3088 }
function foot_index(p6: word): shortint;
begin
  with players^[p6] do
    foot_index := foot_table[foot_row[p6 mod 3], club_position];
end;

{ 30D9 }
function player_leadership(p6: word): word;
var
  v4: word;
begin
  with players^[p6] do
  begin
    v4 := (rating - profile) mod 8;
    if age < 21 then
      v4 := v4 div 2;
    player_leadership := v4;
  end;
end;

{ 3179 }
function out_of_place_flag(p6: word): boolean;
var
  v2: byte;
begin
  with players^[p6] do
  begin
    v2 := foot_index(p6);
    out_of_place_flag := not is_two_footed(p6) and (v2 <> 0) and (position in [3, 7, 10]) or (v2 = 0)
        and (position in [4, 8, 11]) or (position = 0) and (club_position <> 0) or (club_position = 0)
        and (position <> 0);
  end;
end;

{ 3216 }
function player_unavailable(p6: word): boolean;
begin
  with players^[p6] do
    player_unavailable := (energy < 1) or test_bit(8, status) or test_bit(6, status) or test_bit(3, status);
end;

{ 3291 }
procedure roll_peak_age(p4: word);
begin
  with players^[p4] do
    peak_age := peak_base[shortint(club_position = 0)] + random_1_to_n(3) - random_1_to_n(3);
end;

{ 32EB }
procedure compute_ability(p6: word);
var
  v2: word;
  v4: word;
begin
  with players^[p6] do
    if (age >= peak_age) and (age <= peak_age + 3) then
      ability := rating
    else
    begin
      v4 := rating;
      if age > peak_age + 3 then
        v2 := 16 - (age - (peak_age + 3))
      else
        v2 := 16 - (peak_age - age) div 2;
      ability := v4 * v2 div 16;
    end;
end;

{ 33CD }
procedure force_tactic4_off(p6: word);
begin
  with players^[p6] do
  begin
    include_bit(8, tactics);
    exclude_bit(4, tactics);
  end;
end;

{ 3431 }
procedure set_player_tactics(p6: word);
begin
  with players^[p6] do
  begin
    if player_hardness(p6) < 4 then
      force_tactic4_off(p6);
    if position in [0..1, 3..4] then
    begin
      include_bit(5, tactics);
      include_bit(1, tactics);
    end
    else if position = 2 then
    begin
      if profile < 14 then
        include_bit(5, tactics);
      include_bit(6, tactics);
      include_bit(2, tactics);
    end;
  end;
end;

{ 34E7 }
procedure reset_own_tactics(p6: word);
var
  v2: word;
begin
  with countries^[p6] do
    for v2 := 1 to 20 do
      if squad[v2] <> 0 then
      begin
        players^[squad[v2]].tactics := 0;
        set_player_tactics(squad[v2]);
      end;
end;

{ 3558 }
procedure roll_fitness_energy(p6: word);
var
  v1: shortint;
begin
  with players^[p6] do
  begin
    v1 := shortint(age > peak_age + 4);
    if is_managed(country) then
      fitness := fitness_base[v1] + random_1_to_n(fitness_base[v1] * 3) - random_1_to_n(fitness_base[v1] + 1)
    else
      fitness := fitness_base[v1] + random_1_to_n(fitness_base[v1] * 2);
    if fitness > 32 then
      fitness := 32;
    energy := fitness;
    if fitness < 1 then
      fitness := 1;
  end;
end;

{ 3651 }
procedure recover_fitness_energy(p8: word; p6: byte);
var
  v2: integer;
begin
  with players^[p8] do
  begin
    v2 := fitness;
    if energy = 0 then
      inc(v2, -random_1_to_n(8) + random_1_to_n(2))
    else if p6 <> 0 then
      inc(v2, random_1_to_n(8) - random_1_to_n(2))
    else
    begin
      inc(v2, random_1_to_n(2) - random_1_to_n(3));
      if v2 < 16 then
        inc(v2);
    end;
    if v2 < 1 then
      v2 := 1
    else if fitness_cap[shortint(age > peak_age + 3)] < v2 then
      v2 := fitness_cap[shortint(age > peak_age + 3)];
    fitness := v2;
    if (energy > 0) or random_is_one(3) then
      energy := fitness;
  end;
end;

{ 377E }
function player_strength(p6: word): word;
var
  v4: integer;
begin
  with players^[p6] do
    if player_unavailable(p6) then
      player_strength := 0
    else
    begin
      v4 := ability + (-62) + energy;
      if morale >= 32 then
        dec(v4, v4 div 16)
      else
        inc(v4, morale);
      if v4 < 0 then
        v4 := 0
      else if v4 > 256 then
        v4 := 256;
      if out_of_place_flag(p6) then
        v4 := v4 div 2;
      player_strength := v4;
    end;
end;

{ 3827 }
procedure performance_text(p8: word; p6: word; p4: word);
var
  v2: word;
  v4: integer;
begin
  with players^[p8] do
  begin
    v4 := performance;
    if v4 <> $7FFF then
    begin
      if v4 > $1388 then
        dec(v4, $2710);
      dec(v4, 55);
      if v4 < -50 then
        v2 := 1
      else if v4 < 0 then
        v2 := 2
      else if v4 < 50 then
        v2 := 3
      else if v4 < 100 then
        v2 := 4
      else if v4 < 150 then
        v2 := 5
      else if v4 < 200 then
        v2 := 6
      else if v4 < 300 then
        v2 := 7
      else if v4 < 400 then
        v2 := 8
      else
        v2 := 9;
      stars[0] := chr(v2);
      if match_begun and ((squad_slot_of_player(p8, country) < 12) or test_bit(3, status)) then
        textattr := 15
      else
        textattr := player_name_colour(p8, position);
      write_right(stars, p6, p4, back_screen);
    end;
  end;
end;

{ 3947 }
procedure draw_skill_bars(p8: word; p6: word; p4: word);
var
  v2: word;
  v4: word;
  v6: word;
begin
  with players^[p8] do
  begin
    textattr := 112;
    v4 := ability;
    inc(v4);
    for v2 := 1 to 12 do
    begin
      v6 := skill_curve[profile, skill_order[club_position, v2]];
      v6 := v6 * v4 div 256;
      fill_attr_bytes(back_screen^[p6 + v2, p4], textattr, v6);
    end;
  end;
end;

{ 3A06 }
function derived_skill(p8: word; p6: word): word;
var
  v4: word;
  v6: word;
begin
  with players^[p8] do
  begin
    v6 := ability;
    inc(v6);
    v4 := skill_curve[profile, skill_order[club_position, p6]];
    derived_skill := v4 * v6 div 32;
  end;
end;

{ 3A82 }
function squad_slot_of_player(p8: word; p6: word): word;
var
  v4: word;
begin
  with countries^[p6] do
  begin
    squad_slot_of_player := 0;
    for v4 := 1 to 20 do
      if squad[v4] = p8 then
      begin
        squad_slot_of_player := v4;
        exit;
      end;
  end;
end;

{ 3BD3 }
procedure draw_tactics_panel(p4: word);
var
  v2: word;
  v4: word;
  v6: word;
  v8: word;
  unused_106: array[1..254] of byte;
  v108: word;
  v109: shortint;

  { 3B3F }
  procedure draw_mark_row;

    { 3AE2 }
    procedure draw_mark_text(r6: shortint);
    begin
      if in_match and (r6 <> 0) then
        write_right('Protect zone', 16, 61, back_screen)
      else
        write_right(marking_name[r6], 16, 61, back_screen);
    end;
  begin
    with players^[p4] do
    begin
      if position < 2 then
        exit;
      if test_bit(7, status) then
        write_right('Protect zone P', 16, 61, back_screen)
      else
      begin
        with countries^[country] do
          draw_mark_text(shortint(test_bit(8, team_tactics)));
      end;
    end;
  end;
begin
  with players^[p4] do
  begin
    if position = 0 then
    begin
      move_bytes(tactic_name[1, 0], v108, 256);
      move_bytes(keeper_option_1[0], tactic_name[1, 0], 32);
      move_bytes(keeper_option_2[0], tactic_name[3, 0], 32);
    end;
    for v2 := 1 to 4 do
      if test_bit(v2 + 4, tactics) then
        write_right(tactic_name[v2, shortint(test_bit(v2, tactics))] + ' P', v2 + 11, 61, back_screen)
      else
      begin
        with countries^[country] do
          write_right(tactic_name[v2, shortint(test_bit(v2, team_tactics))], v2 + 11, 61, back_screen);
      end;
    v6 := 0;
    if not in_match then
      draw_mark_row
    else
    begin
      v6 := squad_slot_of_player(p4, country);
      v109 := shortint(country = playing[1]);
      if (v6 = 0) or (marking[v109, v6] = 0) then
        draw_mark_row
      else
      begin
        v4 := textattr;
        v8 := marking[v109, v6];
        draw_player_name(v8, 16, 43);
        write_at(position_name[players^[v8].position], 17, 43, back_screen);
        if test_bit(7, status) then
          write_at_attr(v4, 'P', 16, 61, back_screen);
      end;
    end;
    if position = 0 then
      move_bytes(v108, tactic_name[1, 0], 256);
  end;
end;

{ 3EF8 }
procedure set_marking_words;
var
  v2: word;
  v4: word;
  v5: shortint;
  own: array[1..11] of byte;
  theirs: array[1..11] of byte;
  marker: array[1..11] of byte;
  own_text: string[10] absolute own;            { the first slot, the keeper, is the length }

  { 3E2F }
  procedure pick_mark_target(q8: word; q6: word);
  var
    w2: word;
    w4: word;
    w6: word;
  begin
    for w4 := 1 to 4 do
      for w2 := 11 downto 2 do
        if (theirs[w2] >= q8) and (theirs[w2] <= q6) then
        begin
          w6 := pos(mark_table[w4, theirs[w2]], own_text) + 1;
          if w6 > 1 then
          begin
            own[w6] := 0;
            theirs[w2] := 0;
            marker[w6] := w2;
          end;
        end;
  end;
begin
  for v5 := 0 to 1 do
  begin
    with countries^[playing[v5]] do
    begin
      marking[v5, 1] := 0;
      if players^[squad[2]].position = 1 then
        marking[v5, 2] := 0;
      own[1] := 10;
      theirs[1] := 10;
      for v2 := 2 to 11 do
      begin
        with players^[squad[v2]] do
          if (position = 1) or test_bit(7, status) or player_unavailable(squad[v2]) then
            own[v2] := 0
          else
            own[v2] := position;
        with countries^[playing[shortint(v5 = 0)]] do
        begin
          with players^[squad[v2]] do
            if player_unavailable(squad[v2]) then
              theirs[v2] := 0
            else
              theirs[v2] := position;
        end;
      end;
      for v2 := 2 to 11 do
      begin
        with players^[squad[v2]] do
          if test_bit(7, status) then
            for v4 := 2 to 11 do
              if countries^[playing[shortint(v5 = 0)]].squad[v4] = marking[v5, v2] then
                theirs[v4] := 0;
      end;
      fill_bytes(marker[1], 11, 0);
      pick_mark_target(12, 13);
      pick_mark_target(9, 11);
      pick_mark_target(5, 8);
      pick_mark_target(1, 1);
      pick_mark_target(2, 4);
      for v2 := 2 to 11 do
      begin
        with players^[squad[v2]] do
        begin
          if not test_bit(7, status) then
            marking[v5, v2] := 0;
          if not test_bit(7, status) and test_bit(8, team_tactics) then
            if marker[v2] > 0 then
              marking[v5, v2] := countries^[playing[shortint(v5 = 0)]].squad[marker[v2]]
            else
              marking[v5, v2] := 0;
        end;
      end;
    end;
  end;
end;

{ 42BC }
procedure draw_player_screen(p6: word);
var
  unused_4: array[1..4] of byte;
begin
  unpack_to(g_486E, back_screen);
  if p6 <> 0 then
  begin
    with players^[p6] do
    begin
      draw_player_name(p6, 8, 2);
      write_right(number_to_string(age), 8, 19, back_screen);
      write_right(number_to_string(caps), 8, 24, back_screen);
      write_right(number_to_string(goals), 8, 30, back_screen);
      write_at(number_to_string(player_height(p6) div 12), 8, 33, back_screen);
      write_right(number_to_string(player_height(p6) mod 12), 8, 36, back_screen);
      if is_two_footed(p6) then
        write_at('two footed', 8, 40, back_screen)
      else
        write_at(foot_name[foot_index(p6)], 8, 40, back_screen);
      write_at(position_name[position], 10, 2, back_screen);
      write_at(position_name[club_position], 10, 21, back_screen);
      write_at(descriptor[hardness_label[player_hardness(p6)]], 19, 48, back_screen);
      if energy = 0 then
        write_at(descriptor[fitness_label[energy]], 20, 48, back_screen)
      else
        write_at(descriptor[fitness_label[fitness]], 20, 48, back_screen);
      write_at(descriptor[energy_label[energy]], 21, 48, back_screen);
      write_at(descriptor[morale_label[min(morale, 32)]], 22, 48, back_screen);
      write_at(descriptor[leadership_label[player_leadership(p6)]], 23, 48, back_screen);
      if morale < 32 then
        highlight_back(22, 48, morale * 14 div 32);
      if energy <> 0 then
        highlight_back(20, 48, fitness * 14 div 32);
      highlight_back(21, 48, energy * 14 div 32);
      highlight_back(19, 48, player_hardness(p6) * 14 div 16);
      highlight_back(23, 48, player_leadership(p6) * 14 div 7);
      draw_tactics_panel(p6);
      draw_skill_bars(p6, 11, 11);
      if test_bit(4, status) then
        write_at_attr(14, #254, 10, 40, back_screen);
      if test_bit(5, status) then
        write_at_attr(14, #254, 10, 42, back_screen);
      if test_bit(6, status) then
        write_at_attr(4, #254, 10, 44, back_screen);
      if test_bit(8, status) then
        write_right_attr(4, 'suspended', 10, 61, back_screen)
      else if energy = 0 then
        write_right_attr(6, 'injured', 10, 61, back_screen)
      else if test_bit(5, status) then
        write_right_attr(5, 'booked', 10, 61, back_screen)
      else if test_bit(6, status) then
        write_right_attr(4, 'sent off', 10, 61, back_screen)
      else if test_bit(3, status) then
        write_right_attr(15, 'substituted', 10, 61, back_screen)
      else
      begin
        textattr := 15;
        if squad_slot_of_player(p6, country) <> 0 then
          if not in_match then
            write_right('ready to play', 10, 61, back_screen)
          else if squad_slot_of_player(p6, country) < 12 then
            write_right('selected', 10, 61, back_screen)
          else
            write_right('on the bench', 10, 61, back_screen);
      end;
      performance_text(p6, 8, 60);
    end;
  end;
end;

{ 4859 }
procedure edit_player_name(pA: word; p8: word; p6: word);
var
  vD: string[12];
begin
  if pA <> 0 then
  begin
    vD := player_name(pA);
    edit_string(vD, 12, p6, p6 + 12, p8);
    if vD = player_name(pA) then
      exit;
    initials^[pA] := vD[1];
    delete(vD, 1, byte(vD[2] = ' ') + 1);
    if vD = '' then
      exit;
    vD[1] := upcase(vD[1]);
    player_names^[pA] := vD;
    game_changed := true;
  end;
end;

{ 4925 }
procedure advance_player_position_code(var p4: byte);
begin
  key := #177;
  inc(p4);
  move_byte_wrap(p4, 14);
  dec(p4);
  key := #0;
end;

{ 4952 }
procedure edit_player_position(p6: word);
begin
  with players^[p6] do
    if p6 <> 0 then
    begin
      if upcase(key) = 'C' then
        position := club_position
      else
        advance_player_position_code(position);
      if match_begun then
        g_9B55 := 1;
      if in_match then
        set_marking_words;
    end;
end;

{ 4B61 }
procedure edit_own_tactics(p8: word; p6: boolean);
var
  v1: boolean;

  { 49B8 }
  procedure cycle_player_marking;
  var
    w1: shortint;
    w3: word;
    w5: word;
    w7: word;
  begin
    with players^[p8] do
    begin
      if country = playing[1] then
        w1 := 1
      else
        w1 := 0;
      w7 := squad_slot_of_player(p8, country);
      w5 := playing[shortint(w1 = 0)];
      if position < 2 then
        exclude_bit(7, status)
      else
      begin
        if test_bit(7, status) then
        begin
          w3 := 12;
          repeat
            dec(w3);
          until (w3 = 1) or (marking[w1, w7] = countries^[w5].squad[w3]);
        end
        else
          w3 := 0;
        repeat
          inc(w3);
          if w3 > 11 then
            w3 := 0;
        until (w3 < 2) or not player_unavailable(countries^[w5].squad[w3]);
        if w3 = 0 then
          exclude_bit(7, status)
        else
          include_bit(7, status);
        if w3 > 1 then
          marking[w1, w7] := countries^[w5].squad[w3]
        else
          marking[w1, w7] := 0;
      end;
      set_marking_words;
    end;
  end;
begin
  with players^[p8] do
    if p8 <> 0 then
    begin
      unpack_to(g_46C6, back_screen);
      v1 := in_match and (players^[p8].position > 1) and p6 and not player_unavailable(p8);
      if (own_tactic_line = 5) and not v1 then
        own_tactic_line := 1;
      repeat
        draw_player_screen(p8);
        highlight_back(own_tactic_line + 11, 38, 24);
        show_and_move(own_tactic_line, byte(v1) + 4);
        if key = #13 then
        begin
          if match_begun then
            g_9B55 := 1;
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

{ 4CF7 }
function find_free_player: word;
var
  v4: word;
  v6: word;
begin
  v4 := random_1_to_n(499) + $A00;
  v6 := v4 + 1;
  while (players^[v6].country <> 0) and (v6 <> v4) do
    if v6 >= $BF4 then
      v6 := $A01
    else
      inc(v6);
  if v6 = v4 then
  begin
    v6 := random_1_to_n($BF3);
    while players^[v6].country <> 0 do
      if v6 >= $BF4 then
        v6 := 1
      else
        inc(v6);
  end;
  find_free_player := v6;
end;

{ 4D8A }
procedure draw_squad_list(p6: word);
var
  v2: word;
begin
  with countries^[p6] do
  begin
    unpack_to(g_15A4, back_screen);
    draw_country_name(p6, 1, 65);
    for v2 := 1 to 11 do
      draw_squad_row(squad[v2], v2 + 2, 65);
    for v2 := 12 to 20 do
      draw_squad_row(squad[v2], v2 + 3, 65);
  end;
end;

{ 4E22 }
procedure draw_squad_screen(p8: word; p6: word);
var
  unused_2: array[1..2] of byte;
begin
  with countries^[p8] do
  begin
    draw_squad_list(p8);
    unpack_to(g_26F2, back_screen);
    if false or (p6 = 2) then
      unpack_to(g_269C, back_screen);
    unpack_to(g_268A, back_screen);
    if p6 = 1 then
      unpack_to(g_1AF6, back_screen);
    if not match_begun then
    begin
      if (p6 = 1) or not is_managed(p8) then
        unpack_to(g_5A1A, back_screen)
      else
        unpack_to(g_57F0, back_screen);
    end
    else
    begin
      unpack_to(g_5A1A, back_screen);
      unpack_to(g_1704, back_screen);
      unpack_to(g_47CC, back_screen);
      write_at_attr(15, number_to_string(substitutes[shortint(p8 = playing[1])]), 5, 60, back_screen);
    end;
    draw_player_screen(squad[squad_line]);
    highlight_back(squad_line + 2 + byte(squad_line > 11), 65, 12);
  end;
end;

{ 50F1 }
procedure view_squad_screen(p8: word; p6: word);
var
  v1: boolean;
  unused_3: array[1..2] of byte;

  { 4FAA }
  function first_team_legal: boolean;
  var
    wF: array[0..13] of byte;
    w11: word;
    w12: boolean;
  begin
    with countries^[p8] do
    begin
      w12 := true;
      fill_bytes(wF, 14, 0);
      for w11 := 1 to 11 do
      begin
        with players^[squad[w11]] do
          inc(wF[club_position]);
      end;
      for w11 := 0 to 13 do
        if (wF[w11] > 1) and (w11 = 0) or (wF[w11] > 3) then
          w12 := not message_if(true, country_names^[p8] + ' has too many ' + position_name[w11] + 's in 1st team');
      if wF[0] = 0 then
        w12 := not message_if(true, country_names^[p8] + ' has no keeper in 1st team');
      first_team_legal := w12;
    end;
  end;
begin
  with countries^[p8] do
    repeat
      repeat
        draw_squad_screen(p8, p6);
        show_and_move(squad_line, 20);
        v1 := key = #27;
        case upcase(key) of
          #160:
            edit_player_name(squad[squad_line], 8, 2);
          'R': begin end;
        end;
      until v1;
    until true or first_team_legal;
end;

{ 52CC }
procedure sort_squad_by_position(p6: word);
var
  v14: array[1..20] of byte;
  v16: word;
  v18: word;
  v1A: word;
  v1B: boolean;
  v1C: shortint;

  { 517A }
  procedure quicksort_words(q8: word; q6: word);
  var
    w2: word;
    w4: word;
    w6: word;
    w8: word;
  begin
    with countries^[p6] do
    begin
      w2 := q8;
      w4 := q6;
      w8 := players^[squad[(q8 + q6) div 2]].position;
      repeat
        while players^[squad[w2]].position < w8 do
          inc(w2);
        while players^[squad[w4]].position > w8 do
          dec(w4);
        if w2 <= w4 then
        begin
          w6 := squad[w2];
          squad[w2] := squad[w4];
          squad[w4] := w6;
          swap_bytes(v14[w2], v14[w4], 1);
          inc(w2);
          dec(w4);
        end;
      until w2 > w4;
      if q8 < w4 then
        quicksort_words(q8, w4);
      if w2 < q6 then
        quicksort_words(w2, q6);
    end;
  end;
begin
  with countries^[p6] do
  begin
    v1B := is_managed(p6);
    for v1C := 0 to 1 do
    begin
      v18 := sort_from[v1C];
      v1A := sort_to[v1C];
      for v16 := v18 to v1A do
      begin
        with players^[squad[v16]] do
        begin
          v14[v16] := position;
          if v1B and player_unavailable(squad[v16]) then
            position := 14;
        end;
      end;
      quicksort_words(v18, v1A);
      for v16 := v18 to v1A do
      begin
        with players^[squad[v16]] do
          position := v14[v16];
      end;
    end;
  end;
end;

{ 5532 }
procedure sort_pool_by_position;
var
  v50: array[1..80] of byte;
  v52: word;
  v54: word;

  { 53E8 }
  procedure pool_quicksort(q8: word; q6: word);
  var
    w2: word;
    w4: word;
    w6: word;
    w8: word;
  begin
    w2 := q8;
    w4 := q6;
    w8 := players^[pool^[(q8 + q6) div 2]].position;
    repeat
      while players^[pool^[w2]].position < w8 do
        inc(w2);
      while players^[pool^[w4]].position > w8 do
        dec(w4);
      if w2 <= w4 then
      begin
        w6 := pool^[w2];
        pool^[w2] := pool^[w4];
        pool^[w4] := w6;
        swap_bytes(v50[w2 - v54 + 1], v50[w4 - v54 + 1], 1);
        inc(w2);
        dec(w4);
      end;
    until w2 > w4;
    if q8 < w4 then
      pool_quicksort(q8, w4);
    if w2 < q6 then
      pool_quicksort(w2, q6);
  end;
begin
  v54 := pool_base[game_state^.turn];
  for v52 := 1 to 80 do
  begin
    with players^[pool^[v52 + v54 - 1]] do
    begin
      v50[v52] := position;
      if pool^[v52 + v54 - 1] = 0 then
        position := 14;
    end;
  end;
  pool_quicksort(v54, v54 + 79);
  for v52 := 1 to 80 do
  begin
    with players^[pool^[v52 + v54 - 1]] do
      position := v50[v52];
  end;
end;

{ 55FC }
function find_next_managed_fixture: boolean;
var
  v3: word;
  v5: word;
begin
  if game_state^.gone[game_state^.turn] then
    find_next_managed_fixture := false
  else
  begin
    v5 := team_table^[game_state^.turn + 128].country;
    v3 := 36;
    while (v3 > 0) and (fixtures^[country_fixtures^[v5, v3]].score[0] >= 254) and (country_fixtures^[v5,
        v3] >= game_state^.next_fixture) do
      dec(v3);
    if v3 = 36 then
      managers_fixture := 0
    else
      managers_fixture := country_fixtures^[v5, v3 + 1];
    find_next_managed_fixture := managers_fixture > 0;
  end;
end;

{ 56E4 }
function continent_order_offset(p4: word): word;
begin
  continent_order_offset := (p4 - 1) * 32;
end;

{ 56FF }
procedure build_draw_order;
var
  v2: word;
  v4: word;
  v6: word;
begin
  if game_state^.world_cup = 0 then
    move_bytes(continent_order[0], draw_order[0], 129)
  else
  begin
    v4 := 0;
    for v6 := 1 to 4 do
      for v2 := 1 to 128 do
        if countries^[world_order[v2]].group = v6 then
        begin
          inc(v4);
          draw_order[v4] := world_order[v2];
        end;
  end;
end;

{ 580B }
function fixture_kind_title(p6: word): string12;
begin
  case p6 of
    0:
      fixture_kind_title := 'CANCELLED';
    1:
      fixture_kind_title := 'friendly';
    2, 5:
      fixture_kind_title := 'qualifying';
    6:
      fixture_kind_title := 'play-off';
    3, 7:
      fixture_kind_title := 'group stage';
    200:
      fixture_kind_title := 'qtr-final';
    101, 201:
      fixture_kind_title := 'semi-final';
    103, 203:
      fixture_kind_title := 'final';
    102, 202:
      fixture_kind_title := '3rd place';
    8:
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
  stage_uses_finals_table := game_state^.stage in [3..4, 7..8];
end;

{ 5A03 }
function fixture_kind_in_result_set(var p6: fixture_record): boolean;
begin
  with p6 do
    fixture_kind_in_result_set := kind in table_kinds;
end;

{ 5A38 }
function friendly_continents_differ(pA: word; var p6: fixture_record): boolean;
begin
  with p6 do
    friendly_continents_differ := (kind = 1) and (countries^[team[1]].group <> countries^[pA].group);
end;

{ 5A8F }
function recovery_route_gradual(pA: word; var p6: fixture_record): boolean;
begin
  recovery_route_gradual := friendly_continents_differ(pA, p6) or fixture_kind_in_result_set(p6);
end;

{ 5AC4 }
procedure draw_competition_stage_header(p8: shortint; p6: shortint; p4: word);
var
  v2: word;
begin
  with game_state^ do
  begin
    unpack_to(g_1726, back_screen);
    if p6 <> 0 then
      unpack_to(g_1190, back_screen)
    else
    begin
      unpack_to(g_1231[p4], back_screen);
      unpack_to(g_1230, back_screen);
    end;
    write_at_attr(14, stage_name[p8], stage_name_row[p6], 30, back_screen);
    write_at_attr(15, number_to_string(years * 2 + year - byte(world_cup <> p6) * 2), 2 - byte(p6),
        49 - byte(p6) * 2, back_screen);
    if p6 <> 0 then
      v2 := 5
    else
      v2 := p4;
    if host[v2] > 0 then
      draw_country_name(host[v2], 1, 19);
  end;
end;

{ 5BF6 }
procedure draw_silent_results_header;
begin
  with game_state^ do
  begin
    unpack_to(g_26F2, back_screen);
    draw_competition_stage_header(shortint(stage_uses_finals_table), shortint(stage >= 5),
        countries^[team_table^[turn + 128].country].group);
  end;
end;

{ 5C60 }
function fixture_absolute_margin(var p6: fixture_record): word;
begin
  with p6 do
    fixture_absolute_margin := abs(shortint(score[1]) - shortint(score[0]));
end;

{ 5C94 }
function fixture_winner(var p6: fixture_record): word;
begin
  with p6 do
    fixture_winner := team[shortint(winner = 1)];
end;

{ 5CCB }
function fixture_loser(var p6: fixture_record): word;
begin
  with p6 do
    fixture_loser := team[shortint(winner = 0)];
end;

{ 5D94 }
procedure add_fixture(pA: word; p8: word; p6: word; p4: word);
var
  unused_2: array[1..2] of byte;

  { 5D02 }
  procedure append_country_fixture(q6: word);
  begin
    with countries^[q6] do
    begin
      move_bytes(country_fixtures^[q6, 2], country_fixtures^[q6, 1], 70);
      country_fixtures^[q6, 36] := game_state^.fixture_end;
      with season[1] do
        if kind < p6 then
          kind := p6;
    end;
  end;
begin
  with fixtures^[game_state^.fixture_end] do
  begin
    team[1] := pA;
    append_country_fixture(pA);
    team[0] := p8;
    append_country_fixture(p8);
    score[0] := 255;
    score[1] := p4;
    if (countries^[team[0]].manager > 128) or (countries^[team[1]].manager > 128) then
      score[0] := 254;
    kind := p6;
    inc(game_state^.fixture_end);
  end;
end;

{ 5E3A }
procedure add_fixture_with_bonus(pC: word; pA: word; p8: word; p6: word; p4: word);
begin
  if pA = p4 then
    add_fixture(pA, pC, p8, p6)
  else
    add_fixture(pC, pA, p8, p6);
  if p8 <> 1 then
  begin
    inc(countries^[pA].points, 200);
    inc(countries^[pC].points, 200);
  end;
end;

{ 5E99 }
procedure set_manager_groups(p4: word);
var
  v2: word;
begin
  with game_state^ do
    for v2 := 1 to managers do
      group_of[v2] := p4;
end;

{ 63A4 }
procedure recompute_country_ranks;
var
  v2: word;
  v4: integer;

  { 5EE1 }
  procedure sort_countries_by_points(q8: word; q6: word);
  var
    w2: word;
    w4: word;
    w6: word;
  begin
    w2 := q8;
    w4 := q6;
    w6 := countries^[order^[(q8 + q6) div 2]].points;
    repeat
      while countries^[order^[w2]].points > w6 do
        inc(w2);
      while countries^[order^[w4]].points < w6 do
        dec(w4);
      if w2 <= w4 then
      begin
        swap_bytes(order^[w2], order^[w4], 1);
        inc(w2);
        dec(w4);
      end;
    until w2 > w4;
    if q8 < w4 then
      sort_countries_by_points(q8, w4);
    if w2 < q6 then
      sort_countries_by_points(w2, q6);
  end;

  { 5FD1 }
  procedure add_placement_bonus(qC: word; qA: word; q8: word; q6: shortint);
  begin
    with countries^[qC] do
    begin
      with season[2] do
      begin
        kind := final_places[q8];
        inc(points, qA);
        inc(reached[q6, q8]);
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
    w2: word;
  begin
    with game_state^ do
      for w2 := 1 to 4 do
      begin
        with group_tables^[0, 1, w2, 1] do
        begin
          add_placement_bonus(fixture_winner(fixtures^[fixture[10]]), 800, 1, 0);
          add_placement_bonus(fixture_loser(fixtures^[fixture[10]]), 600, 2, 0);
          add_placement_bonus(fixture_winner(fixtures^[fixture[9]]), 400, 3, 0);
          add_placement_bonus(fixture_loser(fixtures^[fixture[9]]), 200, 4, 0);
        end;
      end;
  end;

  { 61F8 }
  procedure add_group_points;
  var
    w2: word;
    w4: word;
    w6: word;
  begin
    with game_state^ do
    begin
      for w2 := 1 to 4 do
        for w4 := 1 to 8 do
          for w6 := 1 to 4 do
          begin
            with group_tables^[shortint(world_cup = 0), 0, w2, w4].place[w6] do
              inc(countries^[country].points, total * (5 - w2));
          end;
      for w2 := 1 to byte(world_cup) * 3 + 1 do
        for w4 := 1 to g_1102[shortint(stage = 2)] do
          for w6 := 1 to 4 do
          begin
            with group_tables^[shortint(world_cup = 0), 1, w2, w4].place[w6] do
              inc(countries^[country].points, total * (5 - w2));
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
      for v2 := 1 to 4 do
        sort_countries_by_points(order_start[v2], order_start[v2] + 31);
    for v2 := 1 to 128 do
    begin
      with countries^[order^[v2]] do
      begin
        if is_managed(order^[v2]) then
        begin
          if place_of[0, manager - 128] > group_rank then
            place_of[0, manager - 128] := group_rank;
          if place_of[1, manager - 128] > rank_within_continent(order^[v2]) then
            place_of[1, manager - 128] := rank_within_continent(order^[v2]);
        end;
        if world_cup <> 0 then
          group_rank := (v2 - 1) mod 32 + 1
        else
          world_rank := v2;
        if world_rank < last_world_rank then
          last_world_rank := world_rank
        else if group_rank < last_group_rank then
          last_group_rank := group_rank;
        v4 := team_table^[manager].standing + country_rating(order^[v2]);
        if v4 < 1 then
          v4 := 1
        else if v4 > 128 then
          v4 := 128;
        team_table^[manager].skill := v4;
        team_table^[manager].standing := 0;
        points := 5 - group;
      end;
    end;
  end;
end;

{ 6617 }
procedure mark_group_fixtures_managed(p4: shortint);
var
  v2: word;
  v4: word;
  v6: word;
begin
  with game_state^ do
    for v4 := 1 to managers do
      if group_of[v4] <> 0 then
      begin
        if (p4 <> 0) and (world_cup <> 0) then
          v6 := 1
        else
          v6 := countries^[team_table^[v4 + 128].country].group;
        for v2 := 1 to g_1104[p4] do
          fixtures^[group_tables^[world_cup, p4, v6, group_of[v4]].fixture[v2]].score[0] := 254;
      end;
end;

{ 6730 }
procedure stage_qualifying;
var
  v2: word;
  v4: word;
  v6: word;
  v8: word;
  vA: word;
  vC: word;
begin
  with game_state^ do
  begin
    fill_bytes(advised[1], 6, 0);
    build_draw_order;
    if years > 0 then
      recompute_country_ranks
    else
    begin
      for v6 := 1 to 128 do
      begin
        with countries^[v6] do
          points := 5 - group;
      end;
      randomize;
    end;
    fixture_end := class_first_fixture[world_cup];
    next_fixture := fixture_end;
    fill_bytes(group_tables^[world_cup, 0, 1, 1], $E00, 0);
    set_manager_groups(1);
    vC := 0;
    repeat
      for v2 := 1 to 4 do
        swap_bytes(draw_order[vC + random_1_to_n(8)], draw_order[vC + random_1_to_n(8)], 1);
      inc(vC, 8);
    until vC = 128;
    if world_cup <> 0 then
      world_host := 0
    else
      for v2 := 1 to 4 do
        host[v2] := 0;
    if world_cup <> 0 then
      fill_bytes(scorers^[5, 1], 96, 0)
    else
      fill_bytes(scorers^, 384, 0);
    for v2 := 1 to 4 do
      for v6 := 1 to 8 do
      begin
        vA := random_1_to_n(4);
        for v8 := 1 to 4 do
        begin
          with group_tables^[world_cup, 0, v2, v6].place[draw_slots[vA, v8]] do
          begin
            country := draw_order[(v8 - 1) * 8 + continent_order_offset(v2) + v6];
            with countries^[country] do
              if manager > 128 then
                group_of[manager - 128] := v6;
          end;
        end;
      end;
    for v6 := 1 to 12 do
      for v2 := 1 to 4 do
        for v4 := 1 to 8 do
        begin
          with group_tables^[world_cup, 0, v2, v4] do
          begin
            if (g_1106[shortint(world_cup = 0)] > v6) and (friendly_group[v4, v6] > 0) then
              for v8 := 1 to 4 do
                add_fixture(place[v8].country, group_tables^[world_cup, 0, v2, friendly_group[v4,
                    v6]].place[v8].country, 1, 0);
            fixture[v6] := fixture_end;
            add_fixture(place[round_pairs[v4 + v2, v6, 2]].country, place[round_pairs[v4 + v2, v6, 1]].country,
                stage, v4);
          end;
        end;
    mark_group_fixtures_managed(0);
  end;
end;

{ 6B55 }
procedure stage_continental_finals;
var
  v2: word;
  v4: word;
  v6: word;
  v8: integer;
  vA: word;
  vC: word;
  unused_E: array[1..2] of byte;
begin
  with game_state^ do
  begin
    set_manager_groups(0);
    for v2 := 1 to 4 do
    begin
      host[v2] := group_tables^[0, 0, v2, random_1_to_n(8)].place[1].country;
      for v6 := 1 to 8 do
      begin
        vA := random_1_to_n(4);
        for v8 := 1 to 4 do
        begin
          with group_tables^[0, 1, v2, v6].place[draw_slots[vA, v8]] do
          begin
            country := group_tables^[0, 0, v2, v8 * 2 - shortint(odd(v6))].place[(v6 + 1) div 2].country;
            with countries^[country] do
              if (manager > 128) and (v6 < 3) then
                group_of[manager - 128] := v6;
          end;
        end;
      end;
    end;
    for vC := 1 to 12 do
      for v2 := 1 to 4 do
        for v4 := 1 to 8 do
        begin
          with group_tables^[0, 1, v2, v4] do
          begin
            if (vC < 7) and (friendly_group[v4, vC] > 0) then
              for v8 := 1 to 4 do
                add_fixture(place[v8].country, group_tables^[0, 1, v2, friendly_group[v4, vC]].place[v8].country, 1, 0);
            if vC > 6 then
              if v4 < 3 then
              begin
                fixture[vC - 6] := fixture_end;
                add_fixture_with_bonus(place[single_round[vC - 6, 2]].country, place[single_round[vC - 6,
                    1]].country, 3, v4, host[v2]);
              end
              else
                add_fixture(place[single_round[vC - 6, 2]].country, place[single_round[vC - 6, 1]].country, 1, 0);
          end;
        end;
    mark_group_fixtures_managed(1);
  end;
end;

{ 6E59 }
procedure stage_continental_knockout;
var
  v2: word;
begin
  with game_state^ do
    for v2 := 1 to 4 do
    begin
      with group_tables^[0, 1, v2, 1] do
        case option_3D of
          2:
          begin
            fixture[7] := fixture_end;
            add_fixture_with_bonus(place[1].country, group_tables^[0, 1, v2, 2].place[2].country, 101, 0, host[v2]);
            fixture[8] := fixture_end;
            add_fixture_with_bonus(group_tables^[0, 1, v2, 2].place[1].country, place[2].country, 101, 0, host[v2]);
          end;
          1:
          begin
            fixture[9] := fixture_end;
            add_fixture_with_bonus(fixture_loser(fixtures^[fixture[7]]), fixture_loser(fixtures^[fixture[8]]), 102,
                0, host[v2]);
            fixture[10] := fixture_end;
            add_fixture_with_bonus(fixture_winner(fixtures^[fixture[7]]), fixture_winner(fixtures^[fixture[8]]), 103,
                0, host[v2]);
          end;
        end;
    end;
end;

{ 7090 }
procedure stage_playoffs;
var
  v2: word;
  v4: word;

  { 6FEB }
  procedure mark_playoff_fixture_managed;
  var
    w2: word;
  begin
    with game_state^ do
      for w2 := 1 to managers do
      begin
        with countries^[team_table^[w2 + 128].country] do
          if countries^[fixtures^[fixture_end - 1].team[1]].group = group then
            fixtures^[fixture_end - 1].score[0] := 254;
      end;
  end;
begin
  with game_state^ do
  begin
    playoff := fixture_end;
    for v2 := 3 to 4 do
      for v4 := 1 to 4 do
      begin
        with group_tables^[1, 0, v2, v4] do
        begin
          add_fixture(place[1].country, group_tables^[1, 0, v2, 9 - v4].place[1].country, 6, 0);
          mark_playoff_fixture_managed;
          fixtures^[(fixture_end - playoff - 1) div 2 + $961] := fixtures^[fixture_end - 1];
          add_fixture(group_tables^[1, 0, v2, 9 - v4].place[1].country, place[1].country, 6, 0);
          mark_playoff_fixture_managed;
        end;
      end;
  end;
end;

{ 71B2 }
procedure stage_world_cup_groups;
var
  v2: word;
  unused_4: array[1..2] of byte;
  v6: word;
  v8: word;
  vA: word;
  vC: word;
  vE: word;
begin
  with game_state^ do
  begin
    set_manager_groups(0);
    world_host := group_tables^[1, 0, random_1_to_n(2), random_1_to_n(8)].place[1].country;
    for vA := 1 to 8 do
    begin
      vE := random_1_to_n(4);
      with group_tables^[1, 1, 1, vA] do
      begin
        place[draw_slots[vE, 1]].country := group_tables^[1, 0, 1, vA].place[1].country;
        place[draw_slots[vE, 2]].country := group_tables^[1, 0, 1, 9 - vA].place[2].country;
        place[draw_slots[vE, 3]].country := group_tables^[1, 0, 2, vA].place[1].country;
        place[draw_slots[vE, 4]].country := fixture_winner(fixtures^[vA + $961 - 1]);
        for vC := 1 to 4 do
        begin
          with countries^[place[vC].country] do
            if manager > 128 then
              group_of[manager - 128] := vA;
        end;
      end;
    end;
    for v2 := 1 to 4 do
      for v6 := 1 to 4 do
        for vA := 1 to 16 do
          add_fixture(draw_order[(finals_slots[v6, vA mod 4] - 1) * 32 + finals_order[(vA + 1) div 2, v2]],
              draw_order[(v6 - 1) * 32 + vA * 2 - 1], 1, 0);
    for vA := 1 to 64 do
      add_fixture(draw_order[vA * 2 - 1], draw_order[vA * 2], 1, 0);
    for v2 := 1 to 6 do
      for v8 := 1 to 8 do
      begin
        with group_tables^[1, 1, 1, v8] do
        begin
          fixture[v2] := fixture_end;
          add_fixture_with_bonus(place[single_round[v2, 2]].country, place[single_round[v2, 1]].country, 7, v8,
              world_host);
        end;
      end;
    mark_group_fixtures_managed(1);
  end;
end;

{ 74BE }
procedure stage_world_cup_knockout;
var
  v2: word;
  v4: word;
begin
  with game_state^ do
  begin
    v4 := world_host;
    case option_3D of
      4:
      begin
        knockout := fixture_end;
        for v2 := 1 to 8 do
          add_fixture_with_bonus(group_tables^[1, 1, 1, v2].place[1].country, group_tables^[1, 1, 1,
              9 - v2].place[2].country, 8, 0, v4);
      end;
      3:
        for v2 := 1 to 4 do
          add_fixture_with_bonus(fixture_winner(fixtures^[v2 * 2 + knockout - 2]), fixture_winner(fixtures^[v2 * 2
              + knockout - 1]), 200, 0, v4);
      2:
        for v2 := 1 to 2 do
          add_fixture_with_bonus(fixture_winner(fixtures^[v2 * 2 + knockout + 6]), fixture_winner(fixtures^[v2 * 2
              + knockout + 7]), 201, 0, v4);
      1:
      begin
        add_fixture_with_bonus(fixture_loser(fixtures^[knockout + 12]), fixture_loser(fixtures^[knockout + 13]), 202,
            0, v4);
        add_fixture_with_bonus(fixture_winner(fixtures^[knockout + 12]), fixture_winner(fixtures^[knockout + 13]),
            203, 0, v4);
      end;
    end;
  end;
end;

{ 76B1 }
procedure run_stage;
begin
  case game_state^.stage of
    2, 5:
      stage_qualifying;
    3:
      stage_continental_finals;
    4:
      stage_continental_knockout;
    6:
      stage_playoffs;
    7:
      stage_world_cup_groups;
    8:
      stage_world_cup_knockout;
  end;
end;

{ 76FA }
procedure draw_fixture_score(var pA: fixture_record; p8: word; p6: word);
begin
  with pA do
  begin
    write_at_attr(5, 'v', p8, p6, back_screen);
    if (kind <> 0) and (score[0] < 254) then
    begin
      if winner = 2 then
        textattr := 6
      else
        textattr := g_1108[shortint(winner = 1)];
      write_right(number_to_string(score[1]), p8, p6 - 1, back_screen);
      write_at(number_to_string(score[0]), p8, p6 + 1, back_screen);
    end;
  end;
end;

{ 77C3 }
procedure draw_fixture_row(var p8: fixture_record; p6: word; p4: word);
begin
  with p8 do
  begin
    draw_country_name_right(team[1], p6, p4 - 4);
    draw_country_name(team[0], p6, p4 + 4);
    draw_fixture_score(p8, p6, p4);
  end;
end;

{ 7812 }
procedure draw_silent_fixture_row(var pA: fixture_record; p8: word; p6: word);
begin
  with pA do
  begin
    if kind = 0 then
      textattr := 6
    else
      textattr := g_110A[shortint(kind = 1)];
    write_at(fixture_kind_title(kind), p8, p6 + 22, back_screen);
    draw_fixture_row(pA, p8, p6);
    if (score[0] = 254) and (kind <> 0) then
      write_at_attr(14, #251, p8, p6 + 35, back_screen);
  end;
end;

{ 7BA2 }
procedure country_fixture_list(p6: word);
var
  v2: word;
  v4: word;
  v6: word;
  v8: word;
  vA: word;
  vB: boolean;
  vC: boolean;

  { 78BA }
  procedure remove_from_fixture_list(q6: word);
  var
    w2: word;
  begin
    for w2 := 1 to 36 do
      if country_fixtures^[q6, w2] = vA then
      begin
        move_bytes(country_fixtures^[q6, 1], country_fixtures^[q6, 2], (w2 - 1) * 2);
        country_fixtures^[q6, 1] := 0;
        exit;
      end;
  end;

  { 793F }
  procedure append_to_fixture_list;
  var
    w2: word;
    unused_4: array[1..2] of byte;
  begin
    move_bytes(country_fixtures^[g_9B66, 2], country_fixtures^[g_9B66, 1], 71);
    country_fixtures^[g_9B66, 36] := vA;
    w2 := 36;
    while (w2 > 1) and (country_fixtures^[g_9B66, w2] < country_fixtures^[g_9B66, w2 - 1])
        and ((country_fixtures^[g_9B66, w2] >= class_first_fixture[1]) = (country_fixtures^[g_9B66,
        w2 - 1] >= class_first_fixture[1])) do
    begin
      swap_bytes(country_fixtures^[g_9B66, w2], country_fixtures^[g_9B66, w2 - 1], 2);
      dec(w2);
    end;
  end;

  { 7A9A }
  procedure rearrange_friendly;
  begin
    g_9B66 := 0;
    country_list_screen(4);
    if (g_9B66 = 0) or (g_9B66 = p6) or message_if(fixtures^[country_fixtures^[g_9B66, 1]].score[0] >= 254,
        country_names^[g_9B66] + ' have too many games arranged') then
      exit;
    with fixtures^[vA] do
    begin
      kind := 1;
      if team[1] = p6 then
        remove_from_fixture_list(team[0])
      else
        remove_from_fixture_list(team[1]);
      append_to_fixture_list;
      if team[1] <> p6 then
        team[1] := g_9B66
      else
        team[0] := g_9B66;
      score[0] := 254;
    end;
  end;
begin
  with game_state^ do
  begin
    with countries^[p6] do
    begin
      v8 := 1;
      v6 := 21;
      repeat
        while country_fixtures^[p6, v6] = 0 do
          inc(v6);
        vA := country_fixtures^[p6, v6 + v8 - 1];
        v2 := 8;
        unpack_to(g_20AC, back_screen);
        unpack_to(g_5796, back_screen);
        unpack_to(g_1AF6, back_screen);
        with fixtures^[vA] do
        begin
          vB := is_managed(team[1]) or is_managed(team[0]);
          if is_managed(p6) then
          begin
            if score[0] >= 254 then
              if kind = 1 then
                unpack_to(g_1FF2, back_screen)
              else if kind = 0 then
                unpack_to(g_2020, back_screen);
          end
          else if not vB then
            if score[0] = 254 then
              unpack_to(g_207E, back_screen)
            else if score[0] = 255 then
              unpack_to(g_2050, back_screen);
        end;
        for v4 := v6 to min(36, v6 + 15) do
        begin
          draw_silent_fixture_row(fixtures^[country_fixtures^[p6, v4]], v2, 33);
          inc(v2);
        end;
        highlight_back(v8 + 7, 14, 53);
        screen^ := back_screen^;
        read_key;
        vC := key = #27;
        scroll_list(v8, v6, 16, 36);
        with fixtures^[vA] do
          if (key = #13) and (score[0] >= 254) then
            if not vB then
            begin
              if score[0] = 254 then
                score[0] := 255
              else
                score[0] := 254;
            end
            else if is_managed(p6) then
              if kind = 1 then
                kind := 0
              else if kind = 0 then
                rearrange_friendly;
      until vC;
    end;
  end;
end;

{ 7E4A }
procedure advance_player_age(p4: word);
begin
  with players^[p4] do
  begin
    if p4 = 0 then
      exit;
    inc(age);
    compute_ability(p4);
  end;
end;

{ 7E80 }
procedure recreate_retired_player(p4: word);
var
  v2: word;
begin
  with players^[p4] do
  begin
    v2 := position;
    make_player(p4, country, club_position, 1);
    age := g_110C[shortint(club_position = 0)] + random_1_to_n(6) - random_1_to_n(6);
    compute_ability(p4);
    caps := 0;
    goals := 0;
    status := 0;
    initials^[p4] := draw_initial;
    position := v2;
  end;
end;

{ 7F40 }
function retirement_test(p6: word): boolean;
begin
  with players^[p6] do
    retirement_test := (g_110E[shortint(club_position = 0)] < age) and (caps = 0) or (age > peak_age + 5);
end;

{ 7FDF }
procedure age_country_squad(p4: word);
var
  v2: word;

  { 7FB1 }
  procedure age_one_player(q6: word);
  begin
    with players^[q6] do
    begin
      advance_player_age(q6);
      scored := 0;
    end;
  end;
begin
  with countries^[p4] do
  begin
    for v2 := 1 to 20 do
      age_one_player(squad[v2]);
    if is_managed(p4) then
    begin
      for v2 := pool_base[manager - 128] to pool_base[manager - 128] + 79 do
        age_one_player(pool^[v2]);
    end
    else
      for v2 := 1 to 20 do
        if retirement_test(squad[v2]) then
          recreate_retired_player(squad[v2]);
  end;
end;

{ 80DA }
procedure yearly_ageing;
var
  v2: word;
  unused_4: array[1..2] of byte;
begin
  with game_state^ do
  begin
    for v2 := 1 to 128 do
      age_country_squad(v2);
    if stage in [2, 5] then
    begin
      inc(years);
      for v2 := 1 to 128 do
      begin
        with countries^[v2] do
        begin
          if is_managed(v2) and (best_place[world_cup, manager - 128] < season[1].kind) then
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
    dec(option_3D);
    if option_3D > 0 then
      exit;
    if false and (stage = 8) then
      exit;
    add_wrapped_byte(stage, 2, 8, 1);
    if stage in [2..3, 5, 7] then
      yearly_ageing;
    world_cup := shortint(stage >= 5);
    option_3D := byte(stage = 4) + 1 + byte(stage = 8) * 3;
  end;
end;

{ 82BD }
procedure sort_group_table(var p4: group_table_record);
var
  v2: word;
  v4: word;
  v6: word;
  v7: shortint;
begin
  with game_state^ do
  begin
    with p4 do
    begin
      for v2 := 1 to 4 do
      begin
        with place[v2] do
        begin
          with countries^[country] do
          begin
            fill_bytes(won, 6, 0);
            for v4 := 25 to 36 do
              if country_fixtures^[country, v4] > 0 then
              begin
                with fixtures^[country_fixtures^[country, v4]] do
                  if (kind = stage) and (score[0] < 254) then
                  begin
                    v7 := shortint(team[1] = country);
                    v6 := byte(score[v7] > score[shortint(v7 = 0)]) * 2 + byte(score[1] = score[0]);
                    if v6 = 2 then
                      inc(won)
                    else if v6 = 1 then
                      inc(drawn)
                    else
                      inc(lost);
                    inc(goals_for, score[v7]);
                    inc(goals_against, score[shortint(v7 = 0)]);
                    inc(total, v6);
                  end;
              end;
          end;
        end;
      end;
      for v4 := 1 to 3 do
        for v2 := v4 + 1 to 4 do
          if (place[v2].total > place[v4].total) or (place[v2].total = place[v4].total)
              and ((place[v2].goals_for - place[v2].goals_against > place[v4].goals_for - place[v4].goals_against)
              or (place[v2].goals_for - place[v2].goals_against = place[v4].goals_for - place[v4].goals_against)
              and (place[v2].goals_for > place[v4].goals_for)) then
            swap_bytes(place[v2], place[v4], 8);
    end;
  end;
end;

{ 85F7 }
procedure decide_playoff_aggregates;
var
  v2: word;
  v4: word;
  v6: word;
begin
  with game_state^ do
  begin
    v2 := 0;
    while (playoff + v2 + 1 <= next_fixture) and (fixtures^[playoff + v2 + 1].score[0] < 254) do
    begin
      with fixtures^[v2 div 2 + $961] do
      begin
        v4 := fixtures^[playoff + v2 + 1].score[0];
        score[1] := fixtures^[playoff + v2].score[1] + v4;
        v6 := fixtures^[playoff + v2].score[0];
        score[0] := fixtures^[playoff + v2 + 1].score[1] + v6;
        winner := shortint((score[1] > score[0]) or (score[1] = score[0]) and ((v4 >= v6) or (v4 = v6)
            and (odd(team[1]))));
        inc(v2, 2);
      end;
    end;
  end;
end;

{ 8757 }
procedure update_group_tables;
var
  v2: word;
  v4: word;
begin
  with game_state^ do
  begin
    if stage in [2..3, 5, 7] then
      for v2 := 1 to g_1110[shortint(stage = 7)] do
        for v4 := 1 to g_1112[shortint(stage = 3)] do
          sort_group_table(group_tables^[world_cup, shortint(stage_uses_finals_table), v2, v4]);
    if stage = 6 then
      decide_playoff_aggregates;
  end;
end;

{ 958D }
procedure competition_table_view(pA: byte; p8: word; p6: word);
var
  v2: word;
  v4: word;
  v6: word;
  v8: word;
  v9: shortint;

  { 883F }
  procedure draw_competition_leaderboard;
  var
    w2: word;
    w4: word;
  begin
    unpack_to(g_1766, back_screen);
    if v9 <> 0 then
      w4 := 5
    else
      w4 := countries^[v8].group;
    textattr := 7;
    for w2 := 1 to 3 do
    begin
      with scorers^[w4, w2] do
        if player <> 0 then
        begin
          write_at(initial, w2 + 2, 62, back_screen);
          write_at(name, w2 + 2, 64, back_screen);
          write_right(number_to_string(goals), w2 + 2, 77, back_screen);
        end;
    end;
  end;

  { 8939 }
  procedure draw_competition_view_frame;
  begin
    with game_state^ do
    begin
      blank_back_screen;
      unpack_to(g_26F2, back_screen);
      if pA = 0 then
        unpack_to(g_14A6, back_screen)
      else
      begin
        unpack_to(g_2E36, back_screen);
        if years > 0 then
          if v9 <> 0 then
            unpack_to(g_2E0C, back_screen)
          else
            unpack_to(g_2DE4, back_screen);
      end;
    end;
  end;

  { 89C1 }
  procedure highlight_competition_view_selector;
  begin
    unpack_to(g_2D7A, back_screen);
    highlight_back(23, g_1113[v2], g_1116[v2]);
  end;

  { 89FE }
  procedure highlight_competition_continent_selector;
  begin
    with countries^[v8] do
      highlight_back(g_111D[group], g_1119[group], g_1121[group]);
  end;

  { 8A5D }
  procedure draw_competition_selectors(q6: boolean);
  begin
    unpack_to(g_2C68, back_screen);
    highlight_competition_view_selector;
    if q6 then
      highlight_competition_continent_selector;
  end;

  { 8A87 }
  procedure draw_competition_group_table(q6: shortint);
  var
    w2: word;
  begin
    with countries^[v8] do
    begin
      write_at_attr(7, chr(v4 + 64), 9, 11, back_screen);
      for w2 := 1 to 4 do
      begin
        with group_tables^[v9, q6, group, v4].place[w2] do
        begin
          draw_country_name(country, w2 + 10, 4);
          write_at(chr(won + drawn + lost + 48), w2 + 10, 20, back_screen);
          write_at(chr(won + 48), w2 + 10, 22, back_screen);
          write_at(chr(drawn + 48), w2 + 10, 24, back_screen);
          write_at(chr(lost + 48), w2 + 10, 26, back_screen);
          write_right(number_to_string(goals_for), w2 + 10, 29, back_screen);
          write_right(number_to_string(goals_against), w2 + 10, 32, back_screen);
          write_right(number_to_string(total), w2 + 10, 35, back_screen);
        end;
      end;
    end;
  end;

  { 8CA2 }
  procedure draw_competition_fixture_reference(qA: word; q8: word; q6: word);
  begin
    if qA > 0 then
      draw_fixture_row(fixtures^[qA], q8, q6);
  end;

  { 8CCF }
  procedure draw_competition_bracket_fixture(qE: word; qC: word; qA: word; q8: word; q6: word);
  begin
    if qE > 0 then
    begin
      with fixtures^[qE] do
      begin
        draw_country_name_right(team[1], qC, qA + 14);
        draw_country_name_right(team[0], qC + 1, qA + 14);
        draw_fixture_score(fixtures^[qE], q8, q6);
        if (score[0] < 254) and (kind <> 6) then
          write_at_attr(6, '<', byte(winner = 0) + qC, qA + 15, back_screen);
      end;
    end;
  end;

  { 8D84 }
  procedure draw_competition_extra_group_fixtures;
  var
    w2: word;
    w4: word;
  begin
    with game_state^ do
      if stage <> 5 then
        for w2 := 1 to 8 do
        begin
          w4 := (countries^[v8].group - 3) * 8 + w2 - 1;
          draw_competition_fixture_reference(playoff + w4, g_1125[w2], 61);
          if odd(w2) then
          begin
            draw_competition_bracket_fixture(w4 div 2 + $961, w2 + 8, 4, g_112D[(w2 + 1) div 2], 23);
            with fixtures^[w4 div 2 + $961] do
              if score[0] < 254 then
                draw_country_name(team[winner], g_1131[(w2 + 1) div 2], 24);
          end;
        end;
  end;

  { 8E9A }
  procedure draw_competition_group_view;
  var
    w2: word;
  begin
    with countries^[v8] do
    begin
      if (v4 > 8) and ((group < 3) or (v9 = 0)) then
        v4 := 1;
      if v4 = 9 then
      begin
        unpack_to(g_36F2, back_screen);
        if pA <> 0 then
          unpack_to(g_2D3C, back_screen);
      end
      else
      begin
        unpack_to(g_351E, back_screen);
        if pA <> 0 then
          unpack_to(g_2D5A, back_screen);
      end;
      if pA <> 0 then
        draw_competition_selectors(true);
      draw_competition_stage_header(0, v9, group);
      unpack_to(g_142A, back_screen);
      if v4 = 9 then
        draw_competition_extra_group_fixtures
      else
      begin
        draw_competition_group_table(0);
        for w2 := 1 to 12 do
          draw_competition_fixture_reference(group_tables^[v9, 0, group, v4].fixture[w2], w2 + 7, 58);
      end;
      show_and_move(v4, byte((v9 <> 0) and (group > 2)) + 8);
    end;
  end;

  { 9028 }
  procedure draw_competition_finals_group_view;
  var
    w2: word;
    w4: word;
    w6: word;
  begin
    with game_state^ do
    begin
      w6 := v8;
      if v9 <> 0 then
        v8 := 1;
      w4 := g_1136[v9];
      draw_competition_stage_header(1, v9, countries^[v8].group);
      draw_competition_leaderboard;
      if v4 > w4 then
        v4 := 1;
      unpack_to(g_386E, back_screen);
      if pA <> 0 then
      begin
        unpack_to(g_2D5A, back_screen);
        draw_competition_selectors(v9 = 0);
      end;
      if (v9 = world_cup) and not stage_uses_finals_table then
        write_at_attr(7, chr(v4 + 64), 9, 11, back_screen)
      else
      begin
        draw_competition_group_table(1);
        for w2 := 1 to 6 do
          draw_competition_fixture_reference(group_tables^[v9, 1, countries^[v8].group, v4].fixture[w2], g_1137[w2],
              58);
      end;
      show_and_move(v4, w4);
      v8 := w6;
    end;
  end;

  { 9509 }
  procedure draw_competition_bracket_view;

    { 91CE }
    procedure draw_competition_finals_bracket;
    var
      x2: word;
    begin
      with group_tables^[v9, 1, countries^[v8].group, 1] do
      begin
        unpack_to(g_3308, back_screen);
        if pA <> 0 then
          draw_competition_selectors(true);
        if game_state^.stage >= 4 then
        begin
          for x2 := 7 to 10 do
            draw_competition_bracket_fixture(fixture[x2], g_1137[x2], g_1142[shortint(x2 > 8)], g_113D[x2],
                g_1148[shortint(x2 > 8)]);
          if (fixture[10] = 0) or (fixtures^[fixture[10]].score[0] >= 254) then
            exit;
          draw_country_name(fixture_winner(fixtures^[fixture[10]]), 10, 60);
          draw_country_name(fixture_loser(fixtures^[fixture[10]]), 12, 60);
          draw_country_name(fixture_winner(fixtures^[fixture[9]]), 14, 60);
        end;
      end;
    end;

    { 937C }
    procedure draw_competition_knockout_bracket;
    var
      x2: word;
    begin
      with game_state^ do
      begin
        unpack_to(g_2EF4, back_screen);
        if pA <> 0 then
          highlight_competition_view_selector;
        if not (stage in [5..7]) then
        begin
          for x2 := 1 to 16 do
            if (world_cup = 0) or (knockout + x2 <= fixture_end) then
              draw_competition_bracket_fixture(knockout + x2 - 1, g_1149[x2], g_1159[x2], g_1169[x2], g_1179[x2]);
          if ((world_cup = 0) or (fixture_end - knockout = 16)) and (fixtures^[knockout + 15].score[0] < 254) then
          begin
            unpack_to(g_2C02, back_screen);
            draw_country_name(fixture_winner(fixtures^[knockout + 15]), 2, 65);
            draw_country_name(fixture_loser(fixtures^[knockout + 15]), 4, 65);
            draw_country_name(fixture_winner(fixtures^[knockout + 14]), 6, 65);
          end;
        end;
      end;
    end;
  begin
    draw_competition_stage_header(1, v9, countries^[v8].group);
    draw_competition_leaderboard;
    if v9 <> 0 then
      draw_competition_knockout_bracket
    else
      draw_competition_finals_bracket;
    screen^ := back_screen^;
    read_key;
  end;
begin
  with game_state^ do
  begin
    v8 := p6;
    if stage >= 7 then
      v8 := 1;
    if (stage = 6) and (countries^[p6].group > 2) then
      v4 := 9
    else if p8 = 0 then
      v4 := 1
    else
      v4 := p8;
    v6 := p6;
    v2 := byte(stage_uses_finals_table) + 1 + byte(stage in [4, 8]);
    v9 := world_cup;
    repeat
      draw_competition_view_frame;
      case v2 of
        1:
          draw_competition_group_view;
        2:
          draw_competition_finals_group_view;
        3:
          draw_competition_bracket_view;
      end;
      case key of
        ' ':
          add_wrapped(v8, 1, 128, 32);
        #174, #175:
          add_wrapped(v2, 1, 3, step[shortint(key = #175)]);
        #182, #183:
          if years > 0 then
            v9 := shortint(v9 = 0);
      end;
    until (pA = 0) or (key = #27);
  end;
end;

{ 96D3 }
procedure make_player(pC: word; pA: word; p8: word; p6: byte);
begin
  with players^[pC] do
  begin
    country := pA;
    club_position := p8;
    position := club_position;
    profile := random_1_to_n(16);
    age := player_age[shortint(club_position = 0)] - random_1_to_n(7) + random_1_to_n(7);
    roll_peak_age(pC);
    if p6 <> 0 then
      rating := country_rating(pA) + 127
    else
      rating := country_rating(pA) + 127 - 10 - random_1_to_n(10);
    compute_ability(pC);
    morale := random_1_to_n(32);
    set_player_tactics(pC);
    roll_fitness_energy(pC);
    performance := $7FFF;
  end;
end;

{ 97CC }
procedure make_squad(p6: word);
var
  v2: word;
begin
  with countries^[p6] do
  begin
    rng_word_ptr^ := p6;
    last_world_rank := world_rank;
    last_group_rank := group_rank;
    team_table^[manager].skill := country_rating(p6);
    for v2 := 1 to 20 do
      make_player(squad[v2], p6, start_position[p6, v2], 1);
  end;
end;

{ 98C4 }
procedure make_managed_pool;
var
  v2: word;
  v4: word;
  v6: word;
  v8: word;

  { 9873 }
  procedure make_pool_player(q6: word);
  begin
    inc(v2);
    pool^[v2] := v2 + $A00;
    make_player(pool^[v2], v8, q6, 0);
  end;
begin
  with game_state^ do
  begin
    pool_line[turn] := 1;
    pool_top[turn] := 1;
    v2 := pool_base[turn] - 1;
    v8 := team_table^[turn + 128].country;
    for v4 := 0 to 13 do
      for v6 := 1 to 4 do
        make_pool_player(v4);
    with countries^[v8] do
    begin
      for v4 := 1 to 20 do
      begin
        make_pool_player(players^[squad[v4]].club_position);
        with players^[pool^[v2]] do
        begin
          age := pool_age[shortint(club_position = 0)] + random_1_to_n(3);
          compute_ability(pool^[v2]);
        end;
      end;
      for v4 := 6 to 9 do
        make_pool_player(players^[squad[v4]].club_position);
      sort_pool_by_position;
    end;
  end;
end;

{ 9A40 }
procedure load_countries;
var
  v2: word;
  v4: word;
  v6: word;
begin
  v6 := 0;
  for v4 := 1 to 128 do
  begin
    with countries^[world_order[v4]] do
      world_rank := v4;
  end;
  for v4 := 1 to 128 do
  begin
    with countries^[continent_order[v4]] do
    begin
      group_rank := (v4 - 1) mod 32 + 1;
      group := (v4 - 1) div 32 + 1;
    end;
  end;
  for v4 := 1 to 128 do
  begin
    with countries^[v4] do
    begin
      manager := v4;
      team_table^[v4].country := v4;
    end;
  end;
  for v4 := 1 to 128 do
  begin
    with countries^[v4] do
    begin
      team_tactics := start_tactics[v4];
      for v2 := 1 to 20 do
        squad[v2] := v6 + v2;
      make_squad(v4);
      inc(v6, 20);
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
    option_3D := 1;
    result_delay := 2;
    pace := 1;
    replays := 1;
    goal_file := 'G-0';
    summary_file := 'S-0';
    with fixtures^[$969] do
    begin
      score[0] := 255;
      score[1] := 0;
      kind := 0;
    end;
  end;
end;

end.
