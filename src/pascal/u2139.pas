{ Unit 2139: allocates the heap arrays. The first five hold the first five blocks of GOAL.DAT. }
unit u2139;
interface
implementation
uses globals, u214b;
begin
  get_mem_zeroed(country_names, $810);
  get_mem_zeroed(player_names, $8387);
  get_mem_zeroed(initials, $BF5);
  get_mem_zeroed(manager_names, $6DB);
  get_mem_zeroed(manager_initials, $87);
  get_mem_zeroed(countries, sizeof(country_array));      { 129 * 191 }
  get_mem_zeroed(players, $EF24);                        { 3061 * 20 }
  get_mem_zeroed(team_table, sizeof(team_array));   { 135 * 3 }
  get_mem_zeroed(game_state, sizeof(state_record));
  get_mem_zeroed(pool, $3C2);
  get_mem_zeroed(fixtures, $4B48);
  get_mem_zeroed(country_fixtures, $2448);
  get_mem_zeroed(group_tables, $1C00);
  get_mem_zeroed(game_block_A937, $348);
  get_mem_zeroed(game_block_A93B, $348);
  get_mem_zeroed(scorers, $1E0);
  set_union_A943 := set_const_695A + set_const_697A;
end.
