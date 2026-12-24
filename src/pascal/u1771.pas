{ Unit 1771, in part. }
unit u1771;
interface
function country_rating(country: word): integer;
function ask_load_saved_game: boolean;
procedure init_new_game;
procedure set_managed_countries;
procedure run_stage;
implementation
uses globals;

{ A better rank gives a higher rating. All arithmetic is 16-bit and wraps.
  The compiler evaluates right operands first, so the operand order below is the original's. }
function country_rating(country: word): integer;
begin
  with countries^[country] do
    country_rating := ((129 - world_rank) + (33 - group_rank) * (5 - group)) div 2;
end;

{ @stub: not recovered; only the interface is used }
function ask_load_saved_game: boolean; begin end;
procedure init_new_game; begin end;
procedure set_managed_countries; begin end;
procedure run_stage; begin end;
end.
