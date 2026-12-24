{ Goal (version 2): the main program. }
{$M 16384,0,305000}      { stack, heap; the heap's limit is inferred from the packed file (docs/toolchain.md) }
program goal;
uses crt, dos, u214b, u2139, u2138, u1771, u16d6, u0791, u000e, globals;
var
  manager_loop: word;
begin
  if not ask_load_saved_game then
  begin
    draw_title_screen;
    init_new_game;
    set_managed_countries;
    for manager_loop := 1 to game_state^.managers do
      welcome_new_manager(team_table^[128 + manager_loop].country);
    run_stage;
    for manager_loop := 1 to game_state^.managers do
      announce_stage(team_table^[128 + manager_loop].country);
  end;
  main_menu_loop;
end.
