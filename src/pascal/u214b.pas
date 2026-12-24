{ Unit 214B, in part: the random generator. }
unit u214b;
interface
function random_step(var seed: word; n: word): word;
function random_1_to_n(n: word): word;
function random_is_one(n: word): boolean;
function random_coin_flip: boolean;
procedure get_mem_zeroed(var p; size: word);
procedure draw_title_screen;
implementation
uses globals;

{ seed := seed * 31421 + 6927 (mod 65536); the result is seed * n div 65536 + 1.
  The original body is machine code, as the direct use of DS shows. }
function random_step(var seed: word; n: word): word;
begin
  inline(
    $1E/              { push ds           }
    $C5/$76/$08/      { lds  si,[bp+8]    seed }
    $1E/              { push ds           }
    $56/              { push si           }
    $AD/              { lodsw             }
    $BB/31421/        { mov  bx,31421     }
    $F7/$E3/          { mul  bx           }
    $05/6927/         { add  ax,6927      }
    $5F/              { pop  di           }
    $07/              { pop  es           }
    $AB/              { stosw             }
    $F7/$66/$06/      { mul  word [bp+6]  n }
    $1F/              { pop  ds           }
    $42/              { inc  dx           }
    $89/$56/$FE);     { mov  [bp-2],dx    the result }
end;

function random_1_to_n(n: word): word;
begin
  random_1_to_n := random_step(rng_word_ptr^, n);
end;

function random_is_one(n: word): boolean;
begin
  random_is_one := random_step(rng_word_ptr^, n) = 1;
end;

function random_coin_flip: boolean;
begin
  random_coin_flip := random_step(rng_word_ptr^, 2) = 1;
end;

{ @stub: not recovered; only the interface is used }
procedure get_mem_zeroed(var p; size: word); begin end;
procedure draw_title_screen; begin end;
begin
end.
