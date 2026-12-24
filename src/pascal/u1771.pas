{ Unit 1771, in part: the state of the game. }
{$V-}
unit u1771;
interface
uses crt, dos, u214b, globals;
function draw_initial: char;
procedure view_match_summary;
procedure ask_quit;
function format_manager_name(p6: word): string14;
procedure edit_manager_name(pA: word; p8: word; p6: word);
procedure draw_manager_skill_label(pA: word; p8: word; p6: word);
function is_managed(p6: word): boolean;
procedure draw_country_name(pA: word; p8: word; p6: word);
function country_rating(country: word): integer;
procedure edit_team_tactics(p6: word);
procedure forget_player(pA: word; p8: word; p6: byte);
procedure country_list_screen(p6: word);
function player_name(p6: word): string12;
function player_unavailable(p6: word): boolean;
procedure compute_ability(p6: word);
function player_strength(p6: word): word;
function squad_slot_of_player(p8: word; p6: word): word;
function find_free_player: word;
procedure draw_squad_list(p6: word);
function find_next_managed_fixture: boolean;
function fixture_kind_title(p6: word): string;
function stage_uses_finals_table: boolean;
procedure draw_silent_results_header;
function fixture_absolute_margin(var p6: fixture_record): word;
function fixture_winner(var p6: fixture_record): word;
function fixture_loser(var p6: fixture_record): word;
procedure run_stage;
procedure draw_silent_fixture_row(var pA: fixture_record; p8: word; p6: word);
function retirement_test(p6: word): boolean;
procedure stage_end;
procedure update_group_tables;
procedure competition_table_view(pA: byte; p8: word; p6: word);
procedure make_player(pC: word; pA: word; p8: word; p6: byte);
function ask_load_saved_game: boolean;
procedure init_new_game;
procedure set_managed_countries;

implementation

{ A better rank gives a higher rating. All arithmetic is 16-bit and wraps.
  The compiler evaluates right operands first, so the operand order below is the original's. }
function country_rating(country: word): integer;
begin
  with countries^[country] do
    country_rating := ((129 - world_rank) + (33 - group_rank) * (5 - group)) div 2;
end;

{ @stub: not recovered; only the interfaces are used }
function draw_initial: char; begin end;
procedure view_match_summary; begin end;
procedure ask_quit; begin end;
function format_manager_name(p6: word): string14; begin end;
procedure edit_manager_name(pA: word; p8: word; p6: word); begin end;
procedure draw_manager_skill_label(pA: word; p8: word; p6: word); begin end;
function is_managed(p6: word): boolean; begin end;
procedure draw_country_name(pA: word; p8: word; p6: word); begin end;
procedure edit_team_tactics(p6: word); begin end;
procedure forget_player(pA: word; p8: word; p6: byte); begin end;
procedure country_list_screen(p6: word); begin end;
function player_name(p6: word): string12; begin end;
function player_unavailable(p6: word): boolean; begin end;
procedure compute_ability(p6: word); begin end;
function player_strength(p6: word): word; begin end;
function squad_slot_of_player(p8: word; p6: word): word; begin end;
function find_free_player: word; begin end;
procedure draw_squad_list(p6: word); begin end;
function find_next_managed_fixture: boolean; begin end;
function fixture_kind_title(p6: word): string; begin end;
function stage_uses_finals_table: boolean; begin end;
procedure draw_silent_results_header; begin end;
function fixture_absolute_margin(var p6: fixture_record): word; begin end;
function fixture_winner(var p6: fixture_record): word; begin end;
function fixture_loser(var p6: fixture_record): word; begin end;
procedure run_stage; begin end;
procedure draw_silent_fixture_row(var pA: fixture_record; p8: word; p6: word); begin end;
function retirement_test(p6: word): boolean; begin end;
procedure stage_end; begin end;
procedure update_group_tables; begin end;
procedure competition_table_view(pA: byte; p8: word; p6: word); begin end;
procedure make_player(pC: word; pA: word; p8: word; p6: byte); begin end;
function ask_load_saved_game: boolean; begin end;
procedure init_new_game; begin end;
procedure set_managed_countries; begin end;
end.
