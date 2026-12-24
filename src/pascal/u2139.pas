{ Unit 2139: allocates the heap arrays. The first five hold the first five blocks of GOAL.DAT. }
unit u2139;
interface
implementation
uses globals, u214b;
begin
  get_mem_zeroed(dat_block_1, $810);
  get_mem_zeroed(dat_block_2, $8387);
  get_mem_zeroed(dat_block_3, $BF5);
  get_mem_zeroed(dat_block_4, $6DB);
  get_mem_zeroed(dat_block_5, $87);
  get_mem_zeroed(countries, sizeof(country_table));      { 129 * 191 }
  get_mem_zeroed(players, $EF24);                        { 3061 * 20 }
  get_mem_zeroed(team_table, sizeof(team_table_type));   { 135 * 3 }
  get_mem_zeroed(game_state, sizeof(game_state_type));
  get_mem_zeroed(game_block_A927, $3C2);
  get_mem_zeroed(game_block_A92B, $4B48);
  get_mem_zeroed(game_block_A92F, $2448);
  get_mem_zeroed(game_block_A933, $1C00);
  get_mem_zeroed(game_block_A937, $348);
  get_mem_zeroed(game_block_A93B, $348);
  get_mem_zeroed(game_block_A93F, $1E0);
  set_union_A943 := set_const_695A + set_const_697A;
end.
