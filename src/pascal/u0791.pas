{ Unit 0791: the match and its screens. Not recovered yet. }
unit u0791;
interface
uses crt, dos, u214b, globals;
procedure draw_score(var p6: screen_ptr);
procedure view_saved_goal;
procedure credit_silent_match_scorers(var p6: fixture_record);
procedure add_manager_delta(p8: word; p6: word);
function fixture_confidence_delta(var p8: fixture_record; p6: byte): integer;
procedure update_fixture_player_state(var p6: fixture_record);
procedure prepare_unplayed_match(var p6: fixture_record);
procedure reset_team_tactics(p6: word);
procedure update_country_match_records(var p6: fixture_record);
procedure quick_result_silent(var p6: fixture_record);
function next_fixture_is_tour(p6: word): boolean;
function on_tour(p6: word): boolean;
procedure select_team_screen(p6: word);
function ask_watch_match(var p6: fixture_record): boolean;
procedure show_updated_group_tables(p8: word; p6: byte);
procedure run_match(var p6: fixture_record);

implementation

{ @stub: not recovered; only the interfaces are used }
procedure draw_score(var p6: screen_ptr); begin end;
procedure view_saved_goal; begin end;
procedure credit_silent_match_scorers(var p6: fixture_record); begin end;
procedure add_manager_delta(p8: word; p6: word); begin end;
function fixture_confidence_delta(var p8: fixture_record; p6: byte): integer; begin end;
procedure update_fixture_player_state(var p6: fixture_record); begin end;
procedure prepare_unplayed_match(var p6: fixture_record); begin end;
procedure reset_team_tactics(p6: word); begin end;
procedure update_country_match_records(var p6: fixture_record); begin end;
procedure quick_result_silent(var p6: fixture_record); begin end;
function next_fixture_is_tour(p6: word): boolean; begin end;
function on_tour(p6: word): boolean; begin end;
procedure select_team_screen(p6: word); begin end;
function ask_watch_match(var p6: fixture_record): boolean; begin end;
procedure show_updated_group_tables(p8: word; p6: byte); begin end;
procedure run_match(var p6: fixture_record); begin end;
begin
end.
