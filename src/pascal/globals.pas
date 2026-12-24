{ Global data shared by the recovered units. DS offsets of the original are in src/include/names.inc.
  The original declares these in units not yet recovered; only names, types and sizes matter here. }
unit globals;
interface
type
  country_record = record                      { 191 bytes }
    squad: array[1..20] of word;               { player numbers }
    unknown_28: array[$28..$29] of byte;
    group_rank: byte;                          { +2A: 1..32 inside its group of 32 }
    world_rank: byte;                          { +2B: 1..128 }
    group: byte;                               { +2C: 1..4 }
    unknown_2D: array[$2D..$BE] of byte;
  end;
  country_table = array[0..128] of country_record;
  team_record = record
    country: byte;
    unknown_1: array[1..2] of byte;
  end;
  team_table_type = array[0..134] of team_record;
  game_state_type = record
    managers: byte;
    unknown_01: array[1..$10D] of byte;
  end;
  block_ptr = ^byte;
  word_ptr = ^word;
  char_set = set of char;
const
{$IFDEF PAD}
  pad: string[201] = '';    { moves all data: the build tool finds data references by comparing two compilations }
{$ENDIF}
  set_const_695A: char_set = [];
  set_const_697A: char_set = [];
var
  manager_loop: word;
  rng_word_ptr: word_ptr;
  dat_block_1, dat_block_2, dat_block_3, dat_block_4, dat_block_5: block_ptr;
  countries: ^country_table;
  players: block_ptr;
  team_table: ^team_table_type;
  game_state: ^game_state_type;
  game_block_A927, game_block_A92B, game_block_A92F, game_block_A933,
  game_block_A937, game_block_A93B, game_block_A93F: block_ptr;
  set_union_A943: char_set;
implementation
end.
