{ Unit 000E: the news screens, the retirement and replacement of players, playing the fixtures, and the main menu.
  Complete: every routine of the original unit, in its order; the comment before each is its offset. The names are
      ours, many of
  them after goal2-archaeology's. }
{$V-}
unit news;
interface
uses crt, dos, utility, globals;
const
  { the tune that greets a success }
  tune: array[1..16] of note = (
    (pitch: 10; length: 2), (pitch: 7; length: 1), (pitch: 3; length: 2), (pitch: 7; length: 2),
    (pitch: 5; length: 2), (pitch: 8; length: 2), (pitch: 10; length: 3), (pitch: 7; length: 1),
    (pitch: 3; length: 2), (pitch: 7; length: 2), (pitch: 3; length: 1), (pitch: 0; length: 2),
    (pitch: 8; length: 4), (pitch: 5; length: 2), (pitch: 2; length: 1), (pitch: 3; length: 4));
const
  wanted_position: byte = 0;
const
  advice: array[1..5] of string[15] = ('TRY OUT', 'WE RECOMMEND', 'WE WANT', 'HAVE A LOOK AT', 'CONSIDER');
  expected_place: array[0..1] of byte = (2, 5);
  young_age: array[0..1] of byte = (17, 20);                { by position: outfield players, goalkeepers }
  replacement_age: array[0..1] of byte = (25, 28);
  congratulation: array[1..3] of string[15] = ('HAPPY', 'CONGRATULATIONS', 'VICTORIOUS');
  speed_bar: string[5] = #175#175#175#175#175;
  menu_line: word = 1;
  menu_row: array[1..6] of byte = (8, 11, 14, 17, 20, 23);
  menu_width: array[1..6] of byte = (9, 12, 10, 7, 12, 11);

procedure announce_stage(country_index: word);
procedure welcome_new_manager(country_index: word);
procedure main_menu_loop;

implementation
uses helpview, manage, matchday;
{ 0000. The fixtures still to come, 16 at a time. Return changes a match between two computer teams from "may be
  watched" to "result only" and back }
procedure choose_matches_to_watch;
var
  row: word;
  i: word;
  top: word;
  line: word;
begin
  with game_state^ do
  begin
    line := 1;
    top := next_fixture;
    repeat
      if (world_cup <> 0) and (years = 0) and (top < class_first_fixture[1]) then
      begin
        line := 1;
        top := class_first_fixture[1];
      end;
      row := 8;
      unpack_to(packed_20AC, back_screen);
      unpack_to(packed_26F2, back_screen);
      unpack_to(packed_1AF6, back_screen);
      with fixtures^[top + line - 1] do
        if not is_managed(team[1]) and not is_managed(team[0]) then
          if score[0] = to_watch then
            unpack_to(packed_207E, back_screen)
          else if score[0] = to_calculate then
            unpack_to(packed_2050, back_screen);
      for i := top to min(fixture_end - 1, top + 15) do
      begin
        draw_silent_fixture_row(fixtures^[i], row, 33);
        inc(row);
      end;
      highlight_back(line + 7, 14, 53);
      screen^ := back_screen^;
      read_key;
      scroll_list(line, top, 16, fixture_end - 1);
      with fixtures^[top + line - 1] do
        if (key = #13) and (score[0] >= to_watch) and not is_managed(team[1]) and not is_managed(team[0]) then
          if score[0] = to_watch then
            score[0] := to_calculate
          else
            score[0] := to_watch;
    until key = #27;
  end;
end;

{ 01FA. The manager is gone: the computer takes the country back, his pool is freed, and his matches will only be
  calculated }
procedure unmanage_country(manager: word);
var
  first: word;
  i: word;
begin
  with game_state^ do
  begin
    with team_table^[manager + 128] do
    begin
      gone[manager] := true;
      skill := 1;
      reset_team_tactics(country);
      for i := 12 to 20 do
      begin
        with countries^[country] do
        begin
          with players^[squad[i]] do
            position := club_position;
        end;
      end;
      for i := pool_base[manager] to pool_base[manager] + 79 do
        players^[pool^[i]].country := 0;
      countries^[country].manager := country;
      first := 21;
      while country_fixtures^[country, first] = 0 do
        inc(first);
      for i := first to 36 do
      begin
        with fixtures^[country_fixtures^[country, i]] do
          if score[0] = to_watch then
            score[0] := to_calculate;
      end;
    end;
  end;
end;

{ 038E. The page without its texts: a paper on the left, the bulletin in the middle, a paper on the right }
procedure news_background;
begin
  unpack_to(packed_4ED8, back_screen);
  unpack_to(packed_5796, back_screen);
  unpack_to(packed_14A6, back_screen);
end;

{ 03C4. Spaces on both sides, the left one first }
function centered(s: string80; width: word): string80;
begin
  while length(s) < width do
  begin
    s := ' ' + s;
    if length(s) < width then
      s := s + ' ';
  end;
  centered := s;
end;

{ 05F6. Shows the finished page until a key is pressed, with a celebration when there is something to celebrate }
procedure show_news(announcement: boolean; best_yet: boolean; won_final: boolean);

  { 0572. The best place yet gets a line of text, anything else the tune; after a won final it is played again,
    higher, and a third time for the World Cup. Then the crowd flickers until a key is pressed, and each change draws
    random numbers: how long the user waits decides the seed of what follows }
  procedure celebrate;

    { 045D. The characters below #7 in the first five rows are the crowd }
    procedure flicker_crowd(ms: word);
    var
      i: word;
      j: word;
      row: word;
      col: word;
    begin
      for i := 1 to 50 do
      begin
        for j := 1 to 10 do
        begin
          row := random_1_to_n(5);
          col := random_1_to_n(80);
          if screen^[row, col].ch < #7 then
            screen^[row, col].attr := random_1_to_n(15);
        end;
        delay_ms(ms * 2);
      end;
    end;

    { 04F5. A key ends it }
    procedure play_tune(key_up: word);
    var
      i: word;
    begin
      transpose := key_up;
      speaker_on;
      for i := 1 to 16 do
      begin
        if key_waiting then
          exit;
        play_note(3, tune[i].pitch, tune[i].length);
        flicker_crowd(tune[i].length);
      end;
      speaker_off;
    end;
  begin
    unpack_to(packed_5B94, screen);
    if best_yet then
      write_at_attr(15, 'BEST PLACE YET  !!', 3, 32, screen)
    else
    begin
      tempo := 1;
      play_tune(0);
      if won_final then
      begin
        play_tune(4);
        if game_state^.world_cup <> 0 then
          play_tune(8);
      end;
      speaker_off;
    end;
    repeat
      flicker_crowd(2);
    until key_waiting;
  end;
begin
  screen^ := back_screen^;
  if announcement or best_yet or won_final then
    celebrate;
  read_key;
end;

{ 062F. The left paper, up to three lines }
procedure left_paper(line_1: string20; line_2: string20; line_3: string20);
begin
  write_at_attr(112, upcase_string(centered(line_1, 18)), 11, 5, back_screen);
  if line_2 <> '' then
    write_at(upcase_string(centered(line_2, 18)), 12, 5, back_screen);
  if line_3 <> '' then
    write_at(upcase_string(centered(line_3, 18)), 13, 5, back_screen);
end;

{ 070B. One line of the bulletin }
procedure bulletin(line: word; s: string20);
begin
  write_at_attr(23, upcase_string(centered(s, 20)), line + 8, 31, back_screen);
end;

{ 075F. The right paper, up to three lines }
procedure right_paper(line_1: string20; line_2: string20; line_3: string20);
begin
  write_at_attr(32, upcase_string(centered(line_1, 18)), 11, 59, back_screen);
  if line_2 <> '' then
    write_at(upcase_string(centered(line_2, 18)), 12, 59, back_screen);
  if line_3 <> '' then
    write_at(upcase_string(centered(line_3, 18)), 13, 59, back_screen);
end;

{ 0868. The assistant, the physio or the coach is quoted }
procedure quote_staff(line: word; line_1: string20; line_2: string20);
begin
  case random_1_to_n(3) of
    1:
      bulletin(line, 'Assistant says:');
    2:
      bulletin(line, 'Physio says:');
    3:
      bulletin(line, 'Coach comments:');
  end;
  bulletin(line + 1, line_1);
  if line_2 <> '' then
    bulletin(line + 2, line_2);
end;

{ 4E0E. The news after a match of a managed team. The texts depend on the result, the statistics, the streaks and the
  standing of the manager with the board, and are drawn at random. If the headline is that he is sacked, he is gone
  when the page has been read }
procedure report_match(country: word; var match: fixture_record);
var
  side: shortint;
  sacked: boolean;
  i: word;
  top_scorer: word;
  goals_of: array[0..20] of byte;

  { 08F9 }
  function top_scorer_name: string15;
  begin
    with countries^[country] do
      top_scorer_name := player_names^[squad[top_scorer]];
  end;

  { 094A }
  function sent_off_name: string15;
  var
    i: word;
  begin
    with countries^[country] do
    begin
      sent_off_name := '';
      for i := 1 to 20 do
        if test_bit(sent_off, players^[squad[i]].status) then
          sent_off_name := player_names^[squad[i]];
    end;
  end;

  { 09DB. The rating is more than 2 higher than that of the opponent, or more than 1 for side 1 }
  function opponent_is_weaker: boolean;
  begin
    opponent_is_weaker := country_rating(match.team[side]) > country_rating(match.team[shortint(side = 0)])
        + 2 - byte(side = 1);
  end;

  { 0A53. The rating is at most 1 lower than that of the opponent, or 2 for side 1 }
  function side_is_equal: boolean;
  begin
    side_is_equal := byte(side = 1) + (country_rating(match.team[side])
        + 2) > country_rating(match.team[shortint(side = 0)]);
  end;

  { 0ACB }
  function manager_name: string15;
  begin
    manager_name := format_manager_name(countries^[country].manager);
  end;

  { 0B0A }
  function opponent_name: string15;
  begin
    opponent_name := country_names^[match.team[shortint(side = 0)]];
  end;

  { 0B4D }
  function own_name: string15;
  begin
    own_name := country_names^[country];
  end;

  { 0B77. What the board thinks; -11 or less is the sack. It counts as 0, so that nobody is sacked, in the first two
    years, after a friendly, for a team that is in the finals, and when the last match was not lost }
  function manager_standing: integer;
  begin
    with countries^[country] do
      if (game_state^.years < 2) or (match.kind = friendly) or stage_uses_finals_table
          and (game_state^.group_of[manager - 128] <> 0) or (unbeaten[1, 2] > 0) then
        manager_standing := 0
      else
        manager_standing := team_table^[manager].standing;
  end;

  { 11D9. The left paper: the result }
  procedure report_result;

    { 0C3A }
    procedure report_sending_off;
    begin
      case random_1_to_n(3) of
        1:
          left_paper('HACKER', sent_off_name, 'SENT OFF');
        2:
          left_paper('MARCHING ORDERS', 'FOR ' + sent_off_name, '');
        3:
          left_paper('RED CARD FOR', sent_off_name, '');
      end;
    end;
  begin
    with match do
    begin
      with countries^[country] do
        if winner = side then
          case kind of
            world_final:
              left_paper('WORLD CHAMPIONS!', manager_name + ' is', 'a national hero');
            continental_final:
              left_paper('WE ARE THE', 'CHAMPIONS!', '');
            world_semi:
              left_paper('HERE WE GO ', 'HERE WE GO ', 'HERE WE GO!');
            continental_semi:
              left_paper(own_name + '! ', own_name + '!', '');
            quarter_final:
              left_paper('UTTER MAGIC!', '', '');
            last_16:
              left_paper(own_name, 'CAN DO IT!', '');
          else
            if (fixture_absolute_margin(match) < 3) and (match_stats[side, red_cards] > 0) then
              report_sending_off
            else if fixture_absolute_margin(match) = 0 then
            begin
              if opponent_is_weaker then
                left_paper(opponent_name, ' TOO CLOSE', 'FOR COMFORT')
              else
                left_paper(own_name, 'TRIUMPH IN', 'PENALTY SHOOTOUT');
            end
            else
              case fixture_confidence_delta(match, side) of
                -255..-5:
                  case random_1_to_n(2) of
                    1:
                      left_paper(manager_name, 'IS USELESS', '');
                    2:
                      left_paper(own_name, 'SCRAPE A WIN', '');
                  end;
                -4..-2:
                  case random_1_to_n(3) of
                    1:
                      left_paper(own_name, 'LOOK RAGGED', '');
                    2:
                      left_paper(own_name, 'FAIL TO', 'CONVINCE');
                    3:
                      left_paper(own_name, 'LOOK ORDINARY', '');
                  end;
                -1:
                  case random_1_to_n(3) of
                    1:
                      left_paper('BELOW PAR', 'PERFORMANCE', 'BY ' + own_name);
                    2:
                      left_paper(own_name, 'STRUGGLE', '');
                    3:
                      left_paper(own_name, 'MUST IMPROVE', '');
                  end;
                0:
                  if fixture_absolute_margin(match) = 1 then
                    case random_1_to_n(4) of
                      1:
                        left_paper(own_name, 'DO THE JOB', 'JUST');
                      2:
                        left_paper(own_name + ' IN', 'NERVE TINGLER', '');
                      3:
                        left_paper('A REAL NAIL-BITER', 'FROM ' + own_name, '');
                      4:
                        left_paper('A CRACKER', 'OF A MATCH', '');
                    end
                  else
                    case random_1_to_n(4) of
                      1:
                        left_paper('SHOULD HAVE', 'BEEN MORE', manager_name);
                      2:
                        left_paper(own_name, 'IN TRAINING', 'EXCERCISE');
                      3:
                        left_paper(own_name, 'WIN AS', 'EXPECTED');
                      4:
                        left_paper(own_name, 'NEED TO PLAY', 'BETTER');
                    end;
                1:
                  case random_1_to_n(5) of
                    1:
                      left_paper(own_name, 'LOOKING GOOD', '');
                    2:
                      left_paper(manager_name, 'DOING FINE', '');
                    3:
                      left_paper('A GRITTY', 'PERFORMANCE', 'BY ' + own_name);
                    4:
                      left_paper(own_name, 'WIN COMFORTABLY', '');
                    5:
                      left_paper('CONFIDENCE', 'BOOST FOR', own_name);
                  end;
                2:
                  case random_1_to_n(4) of
                    1:
                      left_paper(own_name, 'IN IMPRESSIVE', 'FORM');
                    2:
                      left_paper(own_name, 'DO THEIR STUFF', '');
                    3:
                      left_paper(own_name, 'SHOW THEM', '');
                    4:
                      left_paper(own_name, 'DO IT IN STYLE', '');
                  end;
                3:
                  case random_1_to_n(5) of
                    1:
                      left_paper(own_name, 'WIN IN STYLE', '');
                    2:
                      left_paper('A GOOD RESULT', 'FOR ' + own_name, '');
                    3:
                      left_paper('THIS IS WHAT', 'WE WANT ,', manager_name);
                    4:
                      left_paper(own_name, 'TRIUMPH!', '');
                    5:
                      left_paper(own_name, 'HIT THE BIG TIME', '');
                  end;
                4..6:
                  case random_1_to_n(5) of
                    1:
                      left_paper(own_name, 'DESTROY', opponent_name);
                    2:
                      left_paper(own_name, 'STORM TO VICTORY', '');
                    3:
                      left_paper(own_name, 'IMPRESS', '');
                    4:
                      left_paper('SIMPLY STUNNING!', '', '');
                    5:
                      left_paper('STANDING OVATION', 'FOR OUR LADS', '');
                  end;
                7..255:
                  if score[side] > 5 then
                  begin
                    if random_coin_flip then
                      left_paper(number_to_string(score[side]) + ' GOAL BONANZA', 'FROM ' + own_name, '')
                    else
                      left_paper('GOALS GALORE', '', '');
                  end
                  else if random_coin_flip then
                    left_paper(own_name, 'ROMP HOME', '')
                  else
                    left_paper(manager_name, 'WALKS ON WATER', '');
              end;
          end
        else
          case kind of
            world_final:
              left_paper('SO NEAR', 'AND YET', 'SO FAR!');
            continental_final:
              left_paper('BETTER LUCK', 'NEXT TIME', manager_name + '!');
            world_semi, quarter_final, last_16:
              left_paper('WORLD CUP', 'HOPES DASHED!', '');
            continental_semi:
              left_paper(own_name, 'TRIP UP!', '');
          else
            if fixture_absolute_margin(match) = 0 then
            begin
              if opponent_is_weaker then
                case random_1_to_n(2) of
                  1:
                    left_paper(own_name, 'FAIL TO', 'CONVINCE');
                  2:
                    left_paper('DISAPPOINTING', own_name, '');
                end
              else if side_is_equal then
                case random_1_to_n(2) of
                  1:
                    left_paper(own_name, 'STRUGGLE', '');
                  2:
                    left_paper(own_name, 'LACKING', '');
                end
              else
                case random_1_to_n(2) of
                  1:
                    left_paper(own_name, 'HOLD ON', '');
                  2:
                    left_paper(own_name, 'FORCE A DRAW', '');
                end;
            end
            else if (fixture_absolute_margin(match) < 3) and (match_stats[side, red_cards] > 0) then
              report_sending_off
            else
              case manager_standing of
                -6:
                  if winless[1, 2] > 3 then
                    left_paper(number_to_string(winless[1, 2]), 'GAMES', 'WITHOUT A WIN')
                  else
                    left_paper(manager_name, 'IS LUCKY TO', 'KEEP HIS JOB');
                -7:
                  left_paper(manager_name, 'IS OUT OF', 'HIS DEPTH');
                -10..-8:
                  left_paper('THIS MUST BE', 'THE END FOR', manager_name);
                -255..-11:
                  left_paper('GOODBYE', manager_name + ',AND', 'GOOD RIDDANCE!');
              else
                if fixture_absolute_margin(match) < 3 then
                begin
                  if opponent_is_weaker then
                    case random_1_to_n(4) of
                      1:
                        left_paper('DISGRACEFUL', 'SHOWING BY', own_name);
                      2:
                        left_paper('FANS WALK OUT', '', '');
                      3:
                        left_paper(manager_name, 'MUST DO BETTER', '');
                      4:
                        left_paper('BLACK DAY FOR', own_name, '');
                    end
                  else if side_is_equal then
                    case random_1_to_n(4) of
                      1:
                        left_paper('SCRAPPY', 'PERFORMANCE BY', own_name);
                      2:
                        left_paper(own_name, 'FALL APART', '');
                      3:
                        left_paper('DISMAL EFFORT BY', own_name, '');
                      4:
                        left_paper(own_name, 'FAIL MISERABLY', '');
                    end
                  else
                    case random_1_to_n(3) of
                      1:
                        left_paper('GUTSY', own_name, 'UNLUCKY TO LOSE');
                      2:
                        left_paper(own_name, 'FIGHT HARD', '');
                      3:
                        left_paper(own_name, 'LOSE TOUGH', 'BATTLE');
                    end;
                end
                else if opponent_is_weaker then
                  case random_1_to_n(2) of
                    1:
                      left_paper(own_name, 'UNHAPPY WITH', manager_name);
                    2:
                      left_paper('WHAT A LOAD', 'OF RUBBISH', '');
                  end
                else if side_is_equal then
                  case random_1_to_n(2) of
                    1:
                      left_paper(own_name, 'SLAUGHTERED', 'by ' + opponent_name);
                    2:
                      left_paper('NOT GOOD ENOUGH', manager_name, '');
                  end
                else
                  case random_1_to_n(2) of
                    1:
                      left_paper(own_name, 'THRASHED', 'BY ' + opponent_name);
                    2:
                      left_paper(own_name, 'DESTROYED', 'BY ' + opponent_name);
                  end;
              end;
          end;
    end;
  end;

  { 1F4D. Own corners and shots on target, and the saves of the other goalkeeper, against the same of the opponent }
  function had_more_of_the_game: boolean;
  begin
    had_more_of_the_game := match_stats[side, corners] + match_stats[side, on_target]
        + match_stats[shortint(side = 0), saves] > match_stats[shortint(side = 0), corners]
        + match_stats[shortint(side = 0), on_target] + match_stats[side, saves];
  end;

  { 26F2. The right paper: praise by the length of the winning streak, or what was wrong with a defeat; often advice
    instead }
  procedure report_background;

    { 2071. Draws a position. If the best player of the pool there is stronger than the weakest one in the squad, the
      paper asks for him. Not once the group matches of the finals have begun }
    function recommend_from_pool: boolean;
    var
      strength: word;
      i: word;
      weakest: word;
      candidate: word;
    begin
      with countries^[country] do
      begin
        wanted_position := random_1_to_n(14) - 1;
        recommend_from_pool := false;
        if not game_state^.advised[manager - 128] then
        begin
          strength := $FFFF;
          for i := 1 to 20 do
          begin
            with players^[squad[i]] do
              if (position = wanted_position) and not player_unavailable(squad[i])
                  and (player_strength(squad[i]) < strength) then
              begin
                strength := player_strength(squad[i]);
                weakest := squad[i];
              end;
          end;
          if strength < $FFFF then
          begin
            for i := pool_base[manager - 128] to pool_base[manager - 128] + 79 do
            begin
              with players^[pool^[i]] do
                if (club_position = wanted_position) and (player_strength(pool^[i]) > strength) then
                begin
                  strength := player_strength(pool^[i]);
                  candidate := pool^[i];
                end;
            end;
            with players^[weakest] do
              if player_strength(weakest) < strength then
              begin
                strength := random_1_to_n(10);
                case strength of
                  1..5:
                    right_paper(advice[strength], player_name(candidate) + ' AS', position_name[wanted_position]);
                  6:
                    right_paper('GET RID OF', player_name(weakest) + ' AND', 'TRY ' + player_name(candidate));
                  7:
                    right_paper(player_name(candidate) + ' IS', 'MUCH BETTER THAN', player_name(weakest));
                  8:
                    right_paper(position_name[wanted_position], player_name(weakest), 'MUST GO !');
                  9:
                    right_paper(player_name(candidate), 'DESERVES', 'A GAME');
                  10:
                    right_paper(player_name(candidate), 'MUST GET', 'IN THE TEAM');
                end;
                recommend_from_pool := true;
              end;
          end;
        end;
      end;
    end;
  begin
    with match do
    begin
      with countries^[country] do
        if winner = side then
          case kind of
            world_final:
              right_paper('WORLD CUP VICTORS', own_name, 'AND ' + manager_name);
            continental_final:
              right_paper(own_name, 'ARE READY TO TAKE', 'ON THE WORLD');
            world_semi, continental_semi:
              right_paper(manager_name + ' TAKES', own_name, 'TO THE FINAL');
          else
            if not recommend_from_pool then
              case winning[1, 2] of
                1:
                  case random_1_to_n(4) of
                    1:
                      right_paper('WE REMAIN TO BE', 'CONVINCED', manager_name);
                    2:
                      right_paper('A VICTORY FOR', manager_name + '!', '');
                    3:
                      right_paper('DO IT AGAIN', manager_name + '!', '');
                    4:
                      right_paper(manager_name, 'IS ON THE', 'WINNING TRACK');
                  end;
                2:
                  if random_coin_flip then
                    right_paper('NOT BAD', manager_name, '')
                  else
                    right_paper('TWO IN A ROW!', '', '');
                3:
                  right_paper('KEEP IT UP', manager_name, '');
                4:
                  right_paper('THINGS ARE LOOKING', 'UP FOR', own_name);
                5:
                  right_paper(manager_name, 'IS PERFORMING', 'WELL, WE SAY');
                6:
                  right_paper(own_name, 'ARE LOOKING GOOD', '');
                7:
                  right_paper(manager_name, 'IS ON THE RIGHT', 'TRACK');
              else
                case random_1_to_n(16) of
                  1:
                    right_paper(manager_name, 'MAKES IT LOOK', 'SO EASY');
                  2:
                    right_paper('GENIUS OF', manager_name, 'CONTINUES TO SHOW');
                  3:
                    right_paper(manager_name, 'IS OUR MAN', '');
                  4:
                    right_paper('KEEP IT UP', manager_name, '');
                  5:
                    right_paper(manager_name, 'IS THE BEST', 'WE''VE SEEN');
                  6:
                    right_paper('WE LOVE YOU', manager_name, '');
                  7..9:
                    right_paper(number_to_string(winning[1, 2]) + ' WINS', 'IT JUST GOES ON!', '');
                  10..13:
                    right_paper(number_to_string(winning[1, 2]) + ' CONSECUTIVE', 'WINS CANNOT', 'BE BAD');
                else
                  right_paper(number_to_string(winning[1, 2]) + ' GLORIOUS WINS!', 'THANK YOU ' + manager_name,
                      '');
                end;
              end;
          end
        else if manager_standing < -10 then
          right_paper('WHO WILL REPLACE', manager_name + '?', '')
        else if not recommend_from_pool then
          if fixture_absolute_margin(match) > 1 then
            case random_1_to_n(6) of
              1:
                right_paper(manager_name, 'WHAT ARE YOU', 'DOING?');
              2:
                right_paper(manager_name, 'BETTER GET YOUR', 'TACTICS WORKED OUT');
              3:
                right_paper('WE COULD DO MUCH', 'BETTER', manager_name);
              4:
                right_paper(own_name, 'NEED A DEFENCE', manager_name);
              5:
                right_paper('WHERE WAS THE', 'DEFENCE, WE ASK?', '');
              6:
                right_paper(own_name, 'COULD DO WITH A', 'FOOTBALL TEAM');
            end
          else if match_stats[side, shots] + match_stats[side, corners] < 8 then
            case random_1_to_n(3) of
              1:
                right_paper(own_name, 'NEED TO', 'CREATE CHANCES');
              2:
                right_paper(own_name, 'LOOK WEAK', 'IN ATTACK');
              3:
                right_paper(own_name, 'NEED A STRIKE', 'FORCE');
            end
          else if score[shortint(side = 0)] > match_stats[side, saves] then
            case random_1_to_n(3) of
              1:
                right_paper(own_name, 'NEED A GOALKEEPER', '');
              2:
                right_paper('GET A NEW KEEPER', manager_name, '');
              3:
                right_paper('SHILTON WOULD BE', 'BETTER IN GOALS', manager_name);
            end
          else
            case random_1_to_n(6) of
              1:
                right_paper('TRY A BIT HARDER', manager_name, '');
              2:
                right_paper('WE ARE WATCHING YOU', manager_name, '');
              3:
                right_paper('WE ARE NOT', 'CONVINCED', manager_name);
              4:
                right_paper(own_name, 'DESERVE BETTER', manager_name);
              5:
                right_paper('NOTHING BUT A WIN', 'WILL DO', manager_name);
              6:
                right_paper('DO BETTER ', 'OR GIVE UP', manager_name);
            end;
    end;
  end;

  { 4DB7. The bulletin: the headline, then the fans or the staff, and the board }
  procedure quote_reactions;

    { 319B. A lost match with a standing of -11 or less costs the manager his job }
    procedure headline_and_sacking;

      { 2E1F }
      procedure headline(line_1: string20; line_2: string20; line_3: string20);
      begin
        bulletin(1, line_1);
        if line_2 <> '' then
          bulletin(2, line_2);
        if line_3 <> '' then
          bulletin(3, line_3);
      end;
    begin
      with match do
      begin
        with countries^[country] do
          if winner = side then
            case kind of
              world_final:
                headline(own_name, 'WIN THE WORLD CUP', '');
              continental_final:
                headline(own_name + ' ARE', 'CHAMPIONS OF', continent_name[group]);
              world_semi:
                headline(own_name, 'REACH THE WORLD', 'CUP FINAL');
              continental_semi:
                headline(own_name + ' IN', continent_adjective[group], 'FINAL');
              quarter_final:
                headline(own_name, 'REACH THE', 'SEMI FINALS');
            else
              if fixture_absolute_margin(match) = 0 then
                headline(own_name, 'BEAT ' + opponent_name, 'ON PENALTIES')
              else
                case goals_of[top_scorer] of
                  1:
                    if had_more_of_the_game then
                      case random_1_to_n(4) of
                        1:
                          headline('DESERVED VICTORY', 'FOR RAMPANT', own_name);
                        2:
                          headline(own_name, 'BATTLE HARD', '');
                        3:
                          headline(own_name, 'SHOW TRUE', 'SUPERIORITY');
                        4:
                          headline(manager_name, 'HAS GOT IT RIGHT', '');
                      end
                    else
                      case random_1_to_n(4) of
                        1:
                          headline(own_name, 'LUCKY TO WIN', '');
                        2:
                          headline(own_name, 'WIN AGAINST THE', 'RUN OF PLAY');
                        3:
                          headline('LACKLUSTRE', own_name, 'TAKE THE DAY');
                        4:
                          headline(own_name, 'HAVE ALL', 'THE LUCK!');
                      end;
                  2:
                    case random_1_to_n(4) of
                      1:
                        headline(top_scorer_name, 'WINS THE DAY', 'FOR ' + own_name);
                      2:
                        headline(top_scorer_name, 'SHOOTS', opponent_name + ' DEAD');
                      3:
                        headline('GLORY DAY FOR', top_scorer_name, 'AND ' + own_name);
                      4:
                        headline(top_scorer_name, 'CERTAINLY KNOWS', 'WHERE THE NET IS');
                    end;
                  3:
                    headline('HAT TRICK FROM', top_scorer_name, '');
                else
                  headline(top_scorer_name, 'HITS THE JACKPOT', 'WITH ' + number_to_string(goals_of[top_scorer])
                      + ' GOALS');
                end;
            end
          else if winner = no_winner then
          begin
            if had_more_of_the_game then
              case random_1_to_n(2) of
                1:
                  headline(own_name, 'SHOULD HAVE WON', '');
                2:
                  headline(own_name, 'WERE THE BETTER', 'TEAM');
              end
            else
              case random_1_to_n(2) of
                1:
                  headline(own_name, 'SCRAPE A DRAW', '');
                2:
                  headline(own_name, 'LET OFF THE HOOK', '');
              end;
          end
          else if score[1] = score[0] then
            headline('PENALTY SHOOT OUT', 'DRAMA', '')
          else
            case manager_standing of
              -6, -7:
                headline('THINGS LOOK GRIM', 'FOR ' + manager_name, '');
              -10..-8:
                headline(manager_name, 'YOUR JOB IS', 'ON THE LINE!');
              -255..-11:
              begin
                headline(manager_name, 'IS SACKED!!!!', '');
                sacked := true;
              end;
            else
              if had_more_of_the_game then
                case random_1_to_n(4) of
                  1:
                    headline(own_name, 'UNLUCKY TO LOSE', '');
                  2:
                    headline(own_name, 'DESERVED BETTER', '');
                  3:
                    headline('POOR FINISHING', 'LETS DOWN', own_name);
                  4:
                    headline('UNFORTUNATE', own_name, '');
                end
              else if opponent_is_weaker then
                case random_1_to_n(3) of
                  1:
                    headline(manager_name, 'MUST SORT THINGS', 'OUT');
                  2:
                    headline(own_name, 'SHOULD HAVE WON', 'THIS ONE');
                  3:
                    headline(manager_name, 'MUST GO', '');
                end
              else if side_is_equal then
                case random_1_to_n(3) of
                  1:
                    headline('MISERABLE DAY', 'FOR', own_name);
                  2:
                    headline(manager_name, 'FAILS TO IMPRESS', '');
                  3:
                    headline(own_name, 'FAIL TO IMPRESS', '');
                end
              else
                case random_1_to_n(4) of
                  1:
                    headline(own_name, 'OUTCLASSED', 'BY ' + opponent_name);
                  2:
                    headline(own_name, 'WERE NEVER IN IT', '');
                  3:
                    headline(manager_name, 'HAS PROBLEMS', '');
                  4:
                    headline(own_name, 'LOOK DOWN AND OUT', '');
                end;
            end;
      end;
    end;

    { 3CC8. False when the fans have nothing to say }
    function quote_fans: boolean;

      { 3A5E }
      procedure say_fans(s: string20);
      begin
        case random_1_to_n(2) of
          1:
            bulletin(6, 'Fans say:');
          2:
            bulletin(6, 'Supporters say:');
          3:
            bulletin(6, 'Spectators say:');
        end;
        bulletin(7, '"' + s + '"');
        quote_fans := true;
      end;
    begin
      with match do
      begin
        with countries^[country] do
        begin
          quote_fans := false;
          if winner = side then
            case kind of
              world_final:
                say_fans('we rule the world!');
              continental_final:
                say_fans('this is heaven!');
              world_semi:
                say_fans('we can do it!');
              continental_semi:
                say_fans('no problem!');
            else
              if fixture_absolute_margin(match) > 2 then
                case random_1_to_n(6) of
                  1:
                    say_fans(manager_name + ' is ace');
                  2:
                    say_fans('we gubbed them!');
                  3:
                    say_fans('demolition job!');
                  4:
                    say_fans('brilliant!');
                  5:
                    say_fans('incredible!');
                end
              else if kind in knockout_kinds then
                case random_1_to_n(6) of
                  1:
                    say_fans('glad we''re through');
                  2:
                    say_fans('just what we want');
                  3:
                    say_fans('we are the boys');
                end
              else
                case random_1_to_n(6) of
                  1:
                    say_fans('enjoyable');
                  2:
                    say_fans('entertaining');
                  3:
                    say_fans('good stuff');
                end;
            end
          else if (winner = no_winner) and (score[1] = 0) then
            case random_1_to_n(3) of
              1:
                say_fans('give us some goals');
              2:
                say_fans('we want a refund');
              3:
                say_fans('boring!');
            end
          else
            case manager_standing of
              -6:
                say_fans('sack ' + manager_name);
              -7:
                say_fans(manager_name + ' must go');
              -10..-8:
                say_fans('this is a nightmare');
              -255..-11:
                say_fans('we''re delighted');
            else
              if opponent_is_weaker then
                case random_1_to_n(6) of
                  1:
                    say_fans('total crap');
                  2:
                    say_fans('a load of bollocks');
                  3:
                    say_fans('chronic');
                  4:
                    say_fans('sickening');
                  5:
                    say_fans('humiliating');
                end
              else if side_is_equal then
                case random_1_to_n(6) of
                  1:
                    say_fans('disappointing');
                  2:
                    say_fans('we were robbed');
                  3:
                    say_fans('it''s no joke');
                  4:
                    say_fans('no use');
                end
              else
                case random_1_to_n(6) of
                  1:
                    say_fans('next time we win');
                  2:
                    say_fans('could''ve been worse');
                  3:
                    say_fans('should''ve had them');
                end;
            end;
        end;
      end;
    end;

    { 4440 }
    procedure quote_own_staff(line: word);

      { 4045 }
      procedure say_staff(line_1: string20; line_2: string20);
      begin
        quote_staff(line, line_1, line_2);
      end;
    begin
      with match do
        if winner = side then
          case random_1_to_n(18) of
            1:
              say_staff('"the boys', 'done great"');
            2:
              say_staff('"I''m proud of all', 'the lads"');
            3:
              say_staff('"different class!"', '');
            4:
              say_staff('"a close game"', '');
            5:
              say_staff('"200 percent', 'for effort"');
            6:
              say_staff('"a grand display', 'by the lads"');
            7:
              say_staff('"the lads done well"', '');
            8:
              say_staff('"We''re all quietly', 'confident"');
            9:
              say_staff('"I''m glad', 'for the fans"');
            10:
              say_staff('"it was a good game"', '');
            11:
              say_staff('"yes, we were', 'the better team"');
            12:
              say_staff('"we scored', 'the more goals"');
            13:
              say_staff('"I''m happy with', 'our performance"');
            14:
              say_staff('"I''m happy', 'for the lads"');
            15:
              say_staff('"it was a fair', 'result"');
            16:
              say_staff('"we got the result"', '');
            17:
              say_staff('"we showed more', 'commitment"');
            18:
              say_staff('"we got to the', 'loose ball first"');
          end
        else
          case random_1_to_n(18) of
            1:
              say_staff('"it was a game', 'of two halves"');
            2:
              say_staff('"we were robbed"', '');
            3:
              say_staff('"at the end of the', 'day, a fair result"');
            4:
              say_staff('"tomorrow is', 'another day"');
            5:
              say_staff('"they gave us', 'a hard game"');
            6:
              say_staff('"it''s only a game"', '');
            7:
              say_staff('"the boys', 'gave 110 percent"');
            8:
              say_staff('"winning', 'is never easy"');
            9:
              say_staff('"the fans', 'were marvellous"');
            10:
              say_staff('"we tried"', '');
            11:
              say_staff('"you win some', 'you lose some"');
            12:
              say_staff('"you have to be', 'philosophical"');
            13:
              say_staff('"you have to', 'score goals to win"');
            14:
              say_staff('"we could have', 'done better"');
            15:
              say_staff('"you''re only as good', 'as your last result"');
            16:
              say_staff('"' + opponent_name + ' got', 'the better result"');
            17:
              say_staff('"they showed', 'more commitment"');
            18:
              say_staff('"there were some', 'good performances"');
          end;
    end;

    { 4A87. The warnings of the board come from -6 on; otherwise it speaks of fouls, a win, a new best place or an
      exit. False when it says nothing }
    function quote_board: boolean;

      { 47E6 }
      procedure say_board(line_1: string20; line_2: string20);
      begin
        case random_coin_flip of
          false:
            bulletin(10, 'President of FA says');
          true:
            bulletin(10, 'Football Assoc. say:');
        end;
        bulletin(11, line_1);
        if line_2 <> '' then
          bulletin(12, line_2);
        quote_board := true;
      end;

      { 4865 }
      function too_many_fouls: boolean;
      begin
        too_many_fouls := (match_stats[side, fouls] > 10) or (match_stats[side, red_cards] > 1)
            or (match_stats[side, bookings] > 2);
      end;
    begin
      with match do
      begin
        with countries^[country] do
        begin
          quote_board := false;
          case manager_standing of
            -6:
              say_board('"' + manager_name + ' is not', 'up to scratch"');
            -7:
              say_board('"' + own_name + ' must', 'win some games');
            -10..-8:
              say_board('"we are considering', 'a new manager"');
            -255..-11:
              say_board('"' + manager_name, 'simply had to go"');
          else
            if too_many_fouls then
            begin
              if kind = friendly then
                case random_coin_flip of
                  false:
                    say_board('"this dirty play', 'destroys the game"');
                  true:
                    say_board('"friendly matches', 'should be friendly"');
                end
              else
                case random_1_to_n(4) of
                  1:
                    say_board('"a disgraceful lack', 'of sportsmanship"');
                  2:
                    say_board('"it would be nice', 'to see fair play"');
                  3:
                    say_board('"football came', 'second best"');
                end;
            end
            else if winner = side then
              case random_1_to_n(16) of
                1:
                  say_board('"keep up the good', 'work ' + manager_name + '"');
                2:
                  say_board('"a satisfactory', 'result"');
                3:
                  say_board('"' + manager_name, 'is doing the job"');
                4:
                  say_board('"an enjoyable match"', '');
              end
            else if (game_state^.best_place[game_state^.world_cup, manager - 128] < kind)
                and (expected_place[game_state^.world_cup] < kind) then
              say_board('"' + manager_name, 'has done very well"')
            else if kind in knockout_kinds then
              say_board('"a disappointing', 'exit"')
            else if opponent_is_weaker and random_coin_flip then
              say_board('"this is', 'not good enough"');
          end;
        end;
      end;
    end;
  begin
    headline_and_sacking;
    if quote_fans then
    begin
      if not quote_board then
        quote_own_staff(10);
    end
    else
    begin
      quote_own_staff(6);
      if not quote_board then;
    end;
  end;
begin
  with match do
  begin
    sacked := false;
    side := shortint(team[1] = country);
    top_scorer := byte(score[side] > 0);
    fill_bytes(goals_of[0], 21, 0);
    for i := 1 to score[side] do
      inc(goals_of[squad_slot_of_player(match_scorers[side, i].player, country)]);
    if top_scorer > 0 then
      for i := 1 to 20 do
        if goals_of[i] > goals_of[top_scorer] then
          top_scorer := i;
    news_background;
    report_result;
    quote_reactions;
    report_background;
    show_news(false, (game_state^.best_place[game_state^.world_cup, countries^[country].manager - 128] < kind)
        and (kind in knockout_kinds), (winner = side) and (kind in [continental_final, world_final]));
    if sacked then
      unmanage_country(countries^[country].manager - 128);
  end;
end;

{ 57E5. At most one player retires at each call: first of the squad, unless the finals have begun or it is on tour,
  then of the pool, from a place drawn at random. True when the user has been shown something }
function retire_players(country_index: word): boolean;
var
  i: word;
  unused_5: array[1..2] of byte;
  manager_index: word;
  replacement: word;
  start: word;
  promising: boolean;
  in_pool: boolean;

  { 50D4 }
  procedure report_retirement(player_index: word);
  begin
    with players^[player_index] do
    begin
      news_background;
      bulletin(1, country_names^[country_index]);
      bulletin(2, position_name[position]);
      bulletin(3, player_name(player_index));
      case random_1_to_n(3) of
        1:
        begin
          bulletin(4, 'retires from the');
          bulletin(5, 'international scene');
        end;
        2:
        begin
          bulletin(4, 'is to retire');
          bulletin(5, 'at the age of ' + number_to_string(age));
        end;
        3:
        begin
          bulletin(4, 'quits international');
          bulletin(5, 'football');
        end;
      end;
      if caps > 1 then
        bulletin(6, 'with ' + number_to_string(caps) + ' caps');
      if goals > 1 then
        bulletin(7, 'and ' + number_to_string(goals) + ' goals');
      case random_1_to_n(4) of
        1:
          quote_staff(10, '"he will be missed"', '');
        2:
          quote_staff(10, '"he distinguished', 'himself"');
        3:
          quote_staff(10, '"a great player"', '');
        4:
          quote_staff(10, '"one of the best"', '');
      end;
      case random_1_to_n(3) of
        1:
          left_paper(player_names^[player_index], 'HAS GONE !', '');
        2:
          left_paper(player_names^[player_index], 'GIVES UP !', '');
        3:
          left_paper(player_names^[player_index], 'HAS HAD ENOUGH !', '');
      end;
      promising := rating + (-127) < country_rating(country_index);
      if not promising then
        if caps = 0 then
          right_paper(player_names^[player_index], 'SHOULD HAVE BEEN', 'CAPPED')
        else if caps < 8 then
          right_paper(player_names^[player_index], 'SHOULD HAVE HAD', 'MORE CAPS')
        else if random_coin_flip then
          right_paper(country_names^[country_index], 'WILL MISS', player_names^[player_index])
        else
          right_paper('SAD TO SEE', player_names^[player_index] + ' GO', '');
    end;
  end;

  { 544D. Only a replacement for a player who was no better than his team is worth a line }
  procedure report_replacement;
  begin
    if promising then
      case random_1_to_n(3) of
        1:
          right_paper(player_names^[replacement], 'SHOWS PROMISE', '');
        2:
          right_paper(player_names^[replacement], 'DESERVES A CAP', '');
        3:
          right_paper(country_names^[country_index], 'NEEDS', player_names^[replacement]);
      end;
  end;

  { 54F0. He takes the position of the player who left. While fewer than 20 in squad and pool are young, he is made
    young as well }
  procedure make_replacement(retired_player: word);
  var
    young: word;
    i: word;
  begin
    with players^[replacement] do
    begin
      make_player(replacement, country_index, players^[retired_player].club_position, 1);
      age := replacement_age[shortint(club_position = goalkeeper)] + random_1_to_n(6) - random_1_to_n(6);
      compute_ability(replacement);
      caps := 0;
      goals := 0;
      status := 0;
      initials^[replacement] := draw_initial;
      young := 0;
      for i := 1 to 20 do
      begin
        with countries^[country_index] do
        begin
          with players^[squad[i]] do
            if age < young_age[shortint(club_position = goalkeeper)] + 4 then
              inc(young);
        end;
      end;
      for i := pool_base[manager_index] to pool_base[manager_index] + 79 do
      begin
        with players^[pool^[i]] do
          if age < young_age[shortint(club_position = goalkeeper)] + 4 then
            inc(young);
      end;
      if young >= 20 then
        exit;
      age := young_age[shortint(club_position = goalkeeper)] + random_1_to_n(3);
      compute_ability(replacement);
    end;
  end;

  { 56F3. A player of the pool without a cap leaves without news }
  procedure replace_player(retired_player: word; announce: boolean);
  begin
    retire_players := announce;
    game_state^.retired[manager_index] := true;
    if announce then
      report_retirement(retired_player);
    count_honours(retired_player, manager_index, 1);
    count_honours(retired_player, manager_index, 0);
    replacement := find_free_player;
    if in_pool then
      pool^[i] := replacement
    else
      countries^[country_index].squad[i] := replacement;
    make_replacement(retired_player);
    fill_bytes(players^[retired_player], 20, 0);
    if not announce then
      exit;
    report_replacement;
    show_news(false, false, false);
  end;
begin
  with countries^[country_index] do
  begin
    with game_state^ do
      if (years = 0) or retired[manager - 128] then
        retire_players := false
      else
      begin
        manager_index := manager - 128;
        retire_players := true;
        in_pool := false;
        if not advised[manager_index] and not on_tour(country_index) then
          for i := 1 to 20 do
            if retirement_test(squad[i]) then
            begin
              replace_player(squad[i], true);
              exit;
            end;
        in_pool := true;
        start := pool_base[manager_index] - 1 + random_1_to_n(80);
        i := start;
        repeat
          if retirement_test(pool^[i]) then
          begin
            replace_player(pool^[i], players^[pool^[i]].caps > 0);
            exit;
          end;
          inc(i);
          if pool_base[manager_index] + 79 < i then
            i := pool_base[manager_index];
        until i = start;
        retire_players := false;
      end;
  end;
end;

{ 5978. The World Cup, or the championship of the continent with its year }
procedure name_championship(line: word; country_index: word);
begin
  with game_state^ do
    if world_cup <> 0 then
      bulletin(line, 'THE WORLD CUP')
    else
    begin
      bulletin(line, 'THE ' + number_to_string(years * 2 + year) + ' ' +
          continent_adjective[countries^[country_index].group]);
      bulletin(line + 1, 'CHAMPIONSHIPS');
    end;
end;

{ 5CF4. Once before the first match in the groups of the finals the manager is told to choose his squad. True when he
  was }
function call_up_squad(country_index: word): boolean;
var
  saved_manager: word;

  { 5AC5 }
  procedure report_call_up;
  var
    line: word;
    host_country: word;
    verb: string[20];
  begin
    with game_state^ do
    begin
      with countries^[country_index] do
      begin
        called_up[turn] := true;
        if world_cup <> 0 then
          host_country := world_host
        else
          host_country := host[group];
        news_background;
        bulletin(1, country_names^[country_index]);
        case random_1_to_n(3) of
          1:
            bulletin(2, 'PREPARE TO');
          2:
            bulletin(2, 'GET READY TO');
          3:
            bulletin(2, 'GET ORGANISED TO');
        end;
        if host_country = country_index then
        begin
          bulletin(3, 'HOST');
          line := 4;
        end
        else
        begin
          case random_1_to_n(3) of
            1:
              bulletin(3, 'LEAVE FOR');
            2:
              bulletin(3, 'SET OFF TO');
            3:
              bulletin(3, 'TRAVEL TO');
          end;
          bulletin(4, country_names^[host_country] + ' FOR');
          line := 5;
        end;
        bulletin(line, 'THE FINALS OF');
        name_championship(line + 1, country_index);
        left_paper('SQUAD FOR', country_names^[host_country], 'TO BE ANNOUNCED');
        case random_1_to_n(2) of
          1:
            verb := 'THOUGHT ABOUT THE';
          2:
            verb := 'FOUND THE BEST';
        end;
        right_paper('HAS ' + format_manager_name(manager), verb, 'SQUAD ?');
        show_news(false, false, false);
      end;
    end;
  end;
begin
  with countries^[country_index] do
  begin
    with game_state^ do
    begin
      saved_manager := turn;
      turn := manager - 128;
      call_up_squad := false;
      if not advised[turn] and not called_up[turn] and find_next_managed_fixture
          and (fixtures^[managers_fixture].kind in [continental_groups, world_groups]) then
      begin
        report_call_up;
        call_up_squad := true;
      end;
      turn := saved_manager;
    end;
  end;
end;

{ 60CB. At the beginning of a stage: qualified or not, the group and its opponents, and the chances by the sum of
  their ratings. The place of the country in its own group is left out }
procedure announce_stage(country_index: word);
var
  phrase: string[20];
  saved_manager: word;
  n: word;
  table: word;
  i: word;
  host_country: word;
  rank: word;
  opponent: array[1..3] of word;

  { 5DAF. A tour has the right paper for itself }
  function announce_tour: boolean;
  var
    unused_4: array[1..3] of byte;
  begin
    announce_tour := false;
    if next_fixture_is_tour(country_index) then
    begin
      right_paper(country_names^[country_index], 'TO TOUR',
          continent_name[countries^[fixtures^[managers_fixture].team[1]].group]);
      announce_tour := true;
    end;
  end;

  { 5E6C. The ranks 17 to 24 and 25 to 32 are treated more kindly }
  procedure report_failure;
  begin
    with countries^[country_index] do
    begin
      with game_state^ do
      begin
        bulletin(2, 'FAIL TO QUALIFY FOR');
        name_championship(3, country_index);
        case random_1_to_n(3) of
          1:
            phrase := 'BOO HISS';
          2:
            phrase := 'SACK';
          3:
            phrase := 'GET RID OF';
        end;
        left_paper(phrase, format_manager_name(manager), '');
        case rank of
          25..32:
            phrase := 'TRIED HARD FOR';
          17..24:
            phrase := 'LETS DOWN';
        else
          phrase := 'FAILS';
        end;
        if not announce_tour then
          right_paper(format_manager_name(manager), phrase, country_names^[country_index]);
      end;
    end;
  end;
begin
  with game_state^ do
  begin
    with countries^[country_index] do
    begin
      saved_manager := turn;
      turn := manager - 128;
      news_background;
      if world_cup <> 0 then
        host_country := world_host
      else
        host_country := host[group];
      rank := place_of[world_cup, turn];
      bulletin(1, country_names^[country_index]);
      if group_of[turn] = 0 then
        report_failure
      else
      begin
        if (world_cup <> 0) and stage_uses_finals_table then
          table := 1
        else
          table := group;
        n := 1;
        with group_tables^[world_cup, shortint(stage_uses_finals_table), table, group_of[turn]] do
          for i := 1 to 3 do
          begin
            if place[n].country = country_index then
              inc(n);
            opponent[i] := place[n].country;
            inc(n);
          end;
        if stage_uses_finals_table and (host_country = country_index) then
        begin
          bulletin(2, 'IS TO HOST');
          name_championship(3, country_index);
          bulletin(8, 'GROUPS ARE ANNOUNCED');
        end
        else
        begin
          if stage_uses_finals_table then
          begin
            bulletin(2, 'QUALIFIES FOR');
            bulletin(3, 'THE FINALS OF');
            n := 4;
          end
          else
          begin
            bulletin(1, 'GROUPS ARE ANNOUNCED');
            bulletin(2, 'FOR QUALIFYING FOR');
            n := 3;
          end;
          name_championship(n, country_index);
          if stage_uses_finals_table then
            bulletin(n + 2 - byte(world_cup), 'IN ' + country_names^[host_country]);
        end;
        if random_coin_flip then
          phrase := 'play'
        else
          phrase := 'face';
        bulletin(9, country_names^[country_index] + ' ' + phrase);
        bulletin(10, country_names^[opponent[1]] + ',');
        bulletin(11, country_names^[opponent[2]] + ',');
        bulletin(12, 'and ' + country_names^[opponent[3]]);
        if stage_uses_finals_table and (host_country = country_index) then
        begin
          left_paper('BIG CHANCE FOR', country_names^[country_index], '');
          if not announce_tour then
            right_paper(country_names^[country_index], 'GETS THE HOME', 'ADVANTAGE');
        end
        else
        begin
          n := 0;
          for i := 1 to 3 do
            inc(n, country_rating(opponent[i]));
          if n < country_rating(country_index) * 2 then
            left_paper(country_names^[country_index], 'HAS AN EASY RIDE', '')
          else if n < country_rating(country_index) * 3 then
            left_paper(country_names^[country_index], 'HAS A FAIR CHANCE', '')
          else
            left_paper('TOUGH TASK FOR', country_names^[country_index], '');
          n := country_index;
          for i := 1 to 3 do
            if country_rating(opponent[i]) > country_rating(n) then
              n := opponent[i];
          if random_coin_flip then
            phrase := 'FAVOURITE TO WIN'
          else
            phrase := 'THE BEST TEAM IN';
          if not announce_tour then
            right_paper(country_names^[n] + ' IS', phrase, 'GROUP ' + chr(group_of[turn] + 64));
        end;
      end;
      show_news(stage_uses_finals_table and (group_of[turn] > 0), false, false);
      turn := saved_manager;
    end;
  end;
end;

{ 6685. After a final: the winner, and who scored most, if he has more than one goal }
procedure report_final(var match: fixture_record);
var
  winner_name: string[15];
  loser_name: string[15];
  table: word;
begin
  with game_state^ do
  begin
    with match do
    begin
      news_background;
      if world_cup <> 0 then
        table := 5
      else
        table := countries^[team[1]].group;
      with scorers^[table, 1] do
      begin
        if (player <> 0) and (goals > 1) then
        begin
          bulletin(4, initial + ' ' + name + ' IS');
          bulletin(5, 'TOP SCORER WITH');
          bulletin(6, number_to_string(goals) + ' GOALS');
        end;
        winner_name := country_names^[fixture_winner(match)];
        loser_name := country_names^[fixture_loser(match)];
      end;
      bulletin(1, winner_name + ' WINS');
      name_championship(2, fixture_winner(match));
      left_paper(congratulation[random_1_to_n(3)], winner_name, '');
      case random_1_to_n(3) of
        1:
          right_paper(loser_name, 'PIPPED AT', 'THE POST');
        2:
          right_paper(loser_name, 'LOSE OUT TO', winner_name);
        3:
          right_paper(winner_name, 'TRIUMPH OVER', loser_name);
      end;
      show_news(false, false, false);
    end;
  end;
end;

{ 68A4 }
procedure welcome_new_manager(country_index: word);
var
  name: string[20];
begin
  news_background;
  bulletin(1, country_names^[country_index]);
  bulletin(2, 'APPOINT A NEW');
  bulletin(3, 'MANAGER');
  name := format_manager_name(countries^[country_index].manager);
  left_paper('WELCOME', 'ABOARD', name + ' !');
  right_paper('CAN ' + name, 'DO THE JOB ?', '');
  show_news(false, false, false);
end;

{ 6CA7. Plays the fixtures from next_fixture on, and stops after a match of a managed team. Played on the screen are
  the matches marked for it, and the knock-out matches of the World Cup and of the continents with a manager; the user
  is asked first, except in a marked match of a managed team. All others are calculated. The first group match in the
  finals ends the changes to the squad }
procedure play_fixtures;
var
  unused_1: array[1..1] of byte;
  simulated: boolean;
  side: shortint;
  managed: boolean;
  first: word;
  i: word;
  continent_managed: array[1..4] of boolean;

  { 6970. Calculates one fixture. The result is shown by itself if the match could have been watched, otherwise in a
    running list, whose speed the arrow keys change }
  procedure simulate_fixture;
  var
    side: shortint;
    watched: boolean;
    i: word;
    row: word;
  begin
    with fixtures^[game_state^.next_fixture] do
    begin
      with game_state^ do
      begin
        watched := score[0] = to_watch;
        quick_result_silent(fixtures^[next_fixture]);
        update_fixture_player_state(fixtures^[next_fixture]);
        credit_silent_match_scorers(fixtures^[next_fixture]);
        update_country_match_records(fixtures^[next_fixture]);
        for side := 0 to 1 do
          reset_team_tactics(team[side]);
        if watched then
        begin
          draw_score(screen_holder(back_screen));
          unpack_to(packed_25CC, back_screen);
          unpack_to(packed_14A6, back_screen);
          screen^ := back_screen^;
          read_key;
          show_updated_group_tables(team[1], 0);
          inc(next_fixture);
          simulated := false;
        end
        else
        begin
          unpack_to(packed_5C0C, back_screen);
          unpack_to(packed_26F2, back_screen);
          draw_silent_results_header;
          unpack_to(packed_142A, back_screen);
          row := 7;
          for i := max(first, next_fixture + (-15)) to next_fixture do
          begin
            inc(row);
            draw_silent_fixture_row(fixtures^[i], row, 33);
          end;
          speed_bar[0] := chr(5 - game_state^.result_delay);
          write_at_attr(14, speed_bar, 25, 52, back_screen);
          screen^ := back_screen^;
          if key_waiting then
          begin
            read_key;
            case key of
              #174:
                if game_state^.result_delay < 5 then
                  inc(game_state^.result_delay);
              #175:
                if game_state^.result_delay > 0 then
                  dec(game_state^.result_delay);
              ' ':
                message_wait_key('PAUSE');
            end;
          end;
          for i := 1 to game_state^.result_delay do
            if not key_waiting then
              delay_ms(50);
          simulated := true;
          inc(next_fixture);
        end;
      end;
    end;
  end;

  { 6C21. Waits for a key first if the list of results is still on the screen }
  function wants_to_watch(ask: boolean): boolean;
  begin
    with game_state^ do
    begin
      if simulated then
      begin
        unpack_to(packed_14A6, screen);
        read_key;
      end;
      wants_to_watch := not ask or ask_watch_match(fixtures^[next_fixture]);
    end;
  end;
begin
  with game_state^ do
  begin
    first := next_fixture;
    simulated := false;
    fill_bytes(retired[1], 6, 0);
    fill_bytes(continent_managed[1], 4, 0);
    for i := 1 to managers do
    begin
      with countries^[team_table^[i + 128].country] do
        continent_managed[group] := true;
    end;
    while next_fixture < fixture_end do
    begin
      with fixtures^[next_fixture] do
      begin
        managed := false;
        if (score[0] = to_watch) and wants_to_watch(not is_managed(team[1]) and not is_managed(team[0]))
            or (kind in world_knockout) and wants_to_watch(true) or continent_managed[countries^[team[1]].group]
            and (kind in continental_cup) and wants_to_watch(true) then
        begin
          if kind in [continental_groups, world_groups] then
            for side := 0 to 1 do
              if is_managed(team[side]) then
              begin
                advised[countries^[team[side]].manager - 128] := true;
                called_up[countries^[team[side]].manager - 128] := false;
              end;
          for side := 0 to 1 do
            if is_managed(team[side]) then
              managed := true;
          if kind = cancelled then
            prepare_unplayed_match(fixtures^[next_fixture])
          else
          begin
            run_match(fixtures^[next_fixture]);
            if managed and (fixtures^[next_fixture].kind <> friendly) then
              for side := 0 to 1 do
                add_manager_delta(countries^[team[side]].manager, fixture_confidence_delta(fixtures^[next_fixture],
                    side));
            for side := 0 to 1 do
              if is_managed(team[side]) then
                report_match(team[side], fixtures^[next_fixture]);
            update_fixture_player_state(fixtures^[next_fixture]);
          end;
          inc(next_fixture);
          update_group_tables;
          if managed then
            exit;
        end
        else
          simulate_fixture;
        if (kind = world_final) or (kind = continental_final) and continent_managed[countries^[team[1]].group] then
          report_final(fixtures^[next_fixture - 1]);
      end;
    end;
    update_group_tables;
  end;
end;

{ 7072. A limit of two years, switched off by the author; presumably for a trial version }
function trial_is_over: boolean;
begin
  trial_is_over := false and (game_state^.years >= 2);
end;

{ 70B9. All managers are done: plays on, and when no fixture is left ends the stage, draws up the next one and tells
  every manager about it }
procedure play_round;
var
  i: word;
begin
  with game_state^ do
  begin
    turn := 1;
    play_fixtures;
    if next_fixture <> fixture_end then
      exit;
    stage_end;
    if trial_is_over then
      exit;
    run_stage;
    if stage in [continental_qualifying..continental_groups, world_qualifying, world_groups] then
      for i := 1 to managers do
        if not gone[i] then
          announce_stage(team_table^[i + 128].country);
  end;
end;

{ 724A. The left side of the main menu: the manager, his country, and the next opponent }
procedure draw_manager;
var
  country_index: word;
  opponent: word;
  title: string[20];

  { 715E. The rank in the world, then the continent and the rank there }
  procedure draw_ranks(country_index: word; row: word);
  var
    attr: word;
  begin
    with countries^[country_index] do
      if country_index <> 0 then
      begin
        attr := textattr;
        write_at_attr(continent_colour[group], continent_name[group], row + 1, 3, back_screen);
        write_right_attr(attr, number_to_string(world_rank), row, 13, back_screen);
        write_right(number_to_string(group_rank), row + 1, 13, back_screen);
      end;
  end;

  { 721E }
  function overlay_if(flag: boolean; var packed_screen): boolean;
  begin
    overlay_if := flag;
    if flag then
      unpack_to(packed_screen, back_screen);
  end;
begin
  with game_state^ do
  begin
    country_index := team_table^[turn + 128].country;
    if gone[turn] then
      textattr := 15
    else
      draw_country_name(country_index, 11, 3);
    write_at(format_manager_name(turn + 128), 8, 4, back_screen);
    draw_manager_skill_label(turn + 128, 8, 19);
    if overlay_if(trial_is_over, packed_19D6) or overlay_if(gone[turn], packed_591E) then
      exit;
    draw_ranks(country_index, 13);
    if find_next_managed_fixture then
    begin
      with fixtures^[managers_fixture] do
      begin
        opponent := team[shortint(team[1] <> country_index)];
        draw_country_name(opponent, 17, 3);
        draw_ranks(opponent, 19);
        title := fixture_kind_title(fixtures^[managers_fixture].kind);
        if (kind <> cancelled) and ((kind = friendly) or not stage_uses_finals_table) then
          title := title + ' ' + home_or_away[shortint(team[1] = country_index)];
        write_at_attr(7, title, 22, 3, back_screen);
      end;
    end;
  end;
end;

{ 7439. Every manager has his turn. "Play next game" goes to the next one, and after the last one to the matches;
  before that a retirement or the call for the squad may keep him in the menu }
procedure main_menu_loop;
var
  i: word;
begin
  with game_state^ do
  begin
    repeat
      blank_back_screen;
      draw_silent_results_header;
      unpack_to(packed_649A, back_screen);
      unpack_to(packed_5ABA, back_screen);
      unpack_to(packed_5788, back_screen);
      if turn < managers then
        unpack_to(packed_5F32, back_screen);
      draw_squad_list(team_table^[turn + 128].country);
      draw_manager;
      for i := 1 to managers do
        if team_table^[i + 128].country <> 0 then
        begin
          if turn = i then
            textattr := 15
          else
            textattr := continent_colour[countries^[team_table^[i + 128].country].group];
          write_at(format_manager_name(i + 128), i + 10, 26, back_screen);
        end;
      highlight_back(menu_row[menu_line], 47, menu_width[menu_line]);
      if (menu_line = 6) and (turn = managers) then
        highlight_back(menu_row[6], 47, 14);
      screen^ := back_screen^;
      read_key;
      move_word_wrap(menu_line, 6);
      case key of
        ' ', #174, #175:
          if not gone[turn] then
            select_team_screen(team_table^[turn + 128].country);
        't', 'T':
          if not gone[turn] then
            edit_team_tactics(team_table^[turn + 128].country);
        #13:
          case menu_line of
            1:
              country_list_screen(1);
            2:
              choose_matches_to_watch;
            3:
              competition_table_view(1, group_of[turn], team_table^[turn + 128].country);
            4:
              country_list_screen(3);
            5:
              if not gone[turn] then
                select_team_screen(team_table^[turn + 128].country);
            6:
              if trial_is_over then
              begin
                if turn < managers then
                  inc(turn)
                else
                  turn := 1;
              end
              else if gone[turn] or not retire_players(team_table^[turn + 128].country)
                  and not call_up_squad(team_table^[turn + 128].country) then
                if turn = managers then
                  play_round
                else
                  inc(turn);
          end;
        #159:
          show_help;
        #160:
          edit_manager_name(turn + 128, 8, 4);
        #161, #162:
          view_saved_goal;
        #165:
          save_game;
        #168:
          ask_quit;
      end;
    until false;
  end;
end;

end.
