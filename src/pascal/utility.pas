{ Unit 214B: text screens, prompts, keys, the DOS file interface, printing, sound and the random generator.
  Complete: every routine of the original unit, in its order. The names are ours, many
  of them after goal2-archaeology's.

  Screens are 80 x 25 text cells. A packed screen is a word (the first cell, from 1), a byte (rows), a byte (columns), then
  character codes; $FF n sets the attribute to n, 0 n repeats the last cell n times. }
unit utility;
interface
uses crt, dos;
type
  string80 = string[80];
  string20 = string[20];
  cell = record
    ch: char;
    attr: byte;
  end;
  screen_type = array[1..25, 1..80] of cell;
  screen_ptr = ^screen_type;
  key_set = set of char;
  word_ptr = ^word;
const
  message_attr: byte = 3;
  highlight_attr: byte = $87;       { the Y and N of a question }
  alert_attr: byte = 2;
const
  { the extended codes read_key returns for Home, Up, PgUp, Left, Right, End, Down, PgDn }
  cursor_keys: key_set = [#171..#178];      { not used; it stayed because the next one is }
  yes_no_keys: key_set = [#27, 'N', 'Y', 'n', 'y'];
const
  tempo: word = 50;                 { milliseconds per unit of note length }
  transpose: byte = 0;              { semitones added to every note }
const
  { an empty 80 x 25 screen, packed }
  blank_screen: array[0..57] of byte = (
    $01,$00,$19,$50,$FF,$03,$20,$00,$4F,$00,$50,$00,$50,$00,$50,$00, { ...P.. .O.P.P.P. }
    $50,$00,$50,$00,$50,$00,$50,$00,$50,$00,$50,$00,$50,$00,$50,$00, { P.P.P.P.P.P.P.P. }
    $50,$00,$50,$00,$50,$00,$50,$00,$50,$00,$50,$00,$50,$00,$50,$00, { P.P.P.P.P.P.P.P. }
    $50,$00,$50,$00,$50,$00,$50,$00,$50,$00);                         { P.P.P.P.P. }
const
  { one empty row; clear_row sets the first word }
  blank_row: array[0..9] of byte = (
    $01,$00,$01,$50,$FF,$02,$20,$00,$4F,$00);                         { ...P.. .O. }
const
  key_pushed: boolean = false;      { push_back_key left a key in key }
const
  printer_errors: array[1..2] of string[15] = ('not connected', 'off line');
  crlf: array[1..2] of char = #13#10;
const
  { the bottom line while a string is typed }
  edit_help: array[0..81] of byte = (
    $81,$07,$01,$50,$FF,$07,$2A,$00,$0C,$20,$FF,$0C,$54,$79,$70,$65, { ...P..*.. ..Type }
    $20,$69,$6E,$20,$63,$68,$61,$72,$61,$63,$74,$65,$72,$73,$20,$28, {  in characters ( }
    $6D,$61,$78,$69,$6D,$75,$6D,$20,$00,$02,$29,$2E,$20,$FF,$0E,$11, { maximum ..). ... }
    $D9,$FF,$07,$2D,$FF,$0C,$61,$63,$63,$65,$70,$74,$20,$FF,$0E,$45, { ...-..accept ..E }
    $73,$63,$FF,$07,$2D,$FF,$0C,$61,$62,$6F,$72,$74,$20,$FF,$07,$2A, { sc..-..abort ..* }
    $00,$0C);                                                         { .. }
const
  insert_mode: boolean = true;
const
  { shown when the program ends }
  goodbye_screen: array[0..197] of byte = (
    $A1,$00,$06,$1A,$FF,$07,$20,$28,$63,$29,$20,$4E,$45,$27,$39,$33, { ...... (c) NE'93 }
    $FF,$03,$B3,$FF,$07,$20,$FF,$08,$B3,$FF,$05,$20,$74,$68,$61,$6E, { ..... ..... than }
    $6B,$20,$79,$6F,$75,$20,$00,$02,$FF,$07,$20,$FF,$03,$DA,$C4,$BF, { k you .... ..... }
    $DA,$C4,$BF,$DA,$C4,$BF,$B3,$FF,$07,$20,$FF,$08,$B3,$FF,$05,$20, { ......... .....  }
    $66,$6F,$72,$20,$70,$6C,$61,$79,$69,$6E,$67,$20,$FF,$07,$20,$FF, { for playing .. . }
    $03,$B3,$FF,$07,$20,$FF,$03,$B3,$B3,$FF,$07,$20,$FF,$03,$B3,$B3, { .... ...... .... }
    $20,$B3,$B3,$FF,$07,$20,$FF,$08,$B3,$FF,$05,$20,$74,$68,$65,$20, {  .... ..... the  }
    $75,$6C,$74,$69,$6D,$61,$74,$65,$FF,$07,$20,$FF,$03,$C0,$C4,$B4, { ultimate.. ..... }
    $C0,$C4,$D9,$C0,$C4,$B4,$B3,$FF,$07,$20,$FF,$08,$B3,$FF,$05,$20, { ......... .....  }
    $57,$6F,$72,$6C,$64,$20,$43,$75,$70,$20,$00,$02,$FF,$03,$C4,$00, { World Cup ...... }
    $02,$D9,$FF,$07,$20,$76,$2E,$32,$20,$FF,$02,$20,$FF,$07,$20,$20, { .... v.2 .. ..   }
    $FF,$08,$B3,$FF,$05,$20,$67,$61,$6D,$65,$2E,$00,$07,$FF,$08,$C4, { ..... game...... }
    $00,$0B,$D9,$20,$00,$0C);                                         { ... .. }
const
  { "HANG ON A TICK" }
  wait_screen: array[0..63] of byte = (
    $3E,$03,$05,$15,$FF,$04,$DA,$C4,$00,$12,$BF,$B3,$FF,$8E,$20,$00, { >............. . }
    $12,$FF,$04,$B3,$B3,$FF,$8E,$20,$FF,$0E,$20,$FF,$8E,$48,$41,$4E, { ....... .. ..HAN }
    $47,$20,$4F,$4E,$20,$41,$20,$54,$49,$43,$4B,$20,$00,$02,$FF,$04, { G ON A TICK .... }
    $B3,$B3,$FF,$8E,$20,$00,$12,$FF,$04,$B3,$C0,$C4,$00,$12,$D9,$00); { .... ........... }
var
  monochrome: boolean;
  dos_error: word;                  { 0, a DOS error code, or 101 for a short write }
  bytes_read: word;
var
  screen: screen_ptr;               { the video memory }
  back_screen: screen_ptr;          { where screens are composed }
  spare_screen: screen_ptr;
  key: char;                        { the last key; extended keys are 100 above their scan code, see read_key }
  last_key: char;
  rng_word_ptr: word_ptr;
  unused_A97C: array[0..127] of byte;
  muted: boolean;
  this_year: word;
  delay_count: longint;             { turns of the counting loop in a millisecond }

procedure fill_words(var dest; count, value: word);
procedure fill_bytes(var dest; count, value: word);
procedure move_bytes(var source, dest; count: word);
procedure swap_bytes(var a, b; count: word);
function upcase_string(s: string80): string80;
procedure fill_attr_bytes(var dest; attr: word; count: integer);
procedure put_chars_forward(var dest, source; attr, count: word);
procedure unpack_screen(var dest, packed_screen);
procedure write_right(s: string; row, col: byte; var where: screen_ptr);
procedure write_right_attr(attr: byte; s: string; row, col: byte; var where: screen_ptr);
procedure write_at(s: string; row, col: byte; var where: screen_ptr);
procedure write_at_attr(attr: byte; s: string; row, col: byte; var where: screen_ptr);
procedure unpack_to(var packed_screen; var where: screen_ptr);
procedure draw_message_line(row: byte; s: string80; var where: screen_ptr);
procedure message_wait_key(s: string80);
function ask_yes_no(s: string80): boolean;
procedure blank_back_screen;
procedure clear_row(row: word);
procedure save_bottom_line;
procedure restore_bottom_line;
procedure hide_cursor;
function random_step(var seed: word; n: word): word;
function random_1_to_n(n: word): integer;
function random_is_one(n: word): boolean;
function random_coin_flip: boolean;
function key_waiting: boolean;
procedure read_key;
procedure wait_key;
procedure push_back_key(c: char);
procedure wait_key_in_set(keys: key_set);
function number_to_string(n: longint): string20;
procedure fatal_message(s: string80);
procedure get_mem_zeroed(var p; size: word);
function printer_ready: boolean;
procedure print_screen;
function test_bit(n, value: word): boolean;
procedure include_bit(n: word; var bits: byte);
procedure exclude_bit(n: word; var bits: byte);
procedure assign_bit(n: word; var bits: byte; on: boolean);
procedure toggle_bit(n: word; var bits: byte);
function min(a, b: longint): longint;
function max(a, b: longint): longint;
procedure edit_string(var s: string; max_len, col, width, row: byte);
procedure exit_restore_screen;
procedure highlight_back(row, col: word; count: integer);
procedure move_byte(var v: byte; count: word);
procedure move_byte_wrap(var v: byte; count: word);
procedure move_word(var v: word; count: word);
procedure move_word_wrap(var v: word; count: word);
procedure show_and_move(var v: word; count: word);
procedure scroll_list(var line, top: word; page, count: word);
function message_if(flag: boolean; s: string80): boolean;
procedure draw_title_screen;
function retry_file_error(stop: boolean): boolean;
procedure close_file;
function write_file(var data; count: word): boolean;
procedure read_file(var data; count: word);
function create_file(name: string80): boolean;
function open_file(name: string80): boolean;
function drive_not_c_or_d: boolean;
procedure add_wrapped(var v: word; low, high: word; delta: integer);
procedure add_wrapped_byte(var v: byte; low, high: byte; delta: integer);
procedure delay_ms(ms: word);
procedure toggle_sound;
procedure speaker_on;
procedure speaker_off;
procedure beep(frequency, ms: word);
procedure set_frequency(frequency: word);
procedure play_note(octave, note, length: word);
procedure play_jingle(times: word);
procedure clamp_integer(var v: integer; low, high: integer);
procedure clamp_shortint(var v: shortint; low, high: shortint);

implementation
type
  chars = array[1..255] of char;
  asciiz = array[0..80] of char;
const
  shell_key_enabled = false;        { compiled out: F8 would start a DOS shell }
  debugging = false;                { compiled out; what it did is not known, see the end of the unit }
  check_loader = false;             { compiled out: the program had to be started with the parameter BAMI }
var
  bios_video_mode: byte absolute $40:$49;
  bios_clock: word absolute 0:$46C;             { 18.2 ticks a second }
var
  saved_line: array[1..80] of cell;
  handle: word;

{ An identifier in an inline statement stands for its offset from BP, always as a word. }
procedure fill_words(var dest; count, value: word);
begin
  inline(
    $8B/$8E/count/          { mov  cx,count }
    $C4/$BE/dest/           { les  di,dest  }
    $FC/                    { cld           }
    $8B/$86/value/          { mov  ax,value }
    $F3/$AB);               { rep  stosw    }
end;

procedure fill_bytes(var dest; count, value: word);
begin
  inline(
    $8B/$8E/count/          { mov  cx,count }
    $51/                    { push cx       }
    $D1/$E9/                { shr  cx,1     }
    $FC/                    { cld           }
    $C4/$BE/dest/           { les  di,dest  }
    $8B/$86/value/          { mov  ax,value }
    $88/$C4/                { mov  ah,al    }
    $F3/$AB/                { rep  stosw    }
    $59/                    { pop  cx       }
    $81/$E1/$01/$00/        { and  cx,1     }
    $F3/$AA);               { rep  stosb    }
end;

{ Handles overlapping blocks. }
procedure move_bytes(var source, dest; count: word);
begin
  inline(
    $1E/                    { push ds        }
    $C5/$B6/source/         { lds  si,source }
    $C4/$BE/dest/           { les  di,dest   }
    $8B/$8E/count/          { mov  cx,count  }
    $8B/$D1/                { mov  dx,cx     }
    $81/$E2/$01/$00/        { and  dx,1      }
    $89/$C8/                { mov  ax,cx     }
    $D1/$E9/                { shr  cx,1      }
    $FC/                    { cld            }
    $3B/$F7/                { cmp  si,di     }
    $77/$11/                { ja   forward   }
    $FD/                    { std            }
    $03/$F0/$4E/            { add  si,ax; dec si }
    $03/$F8/$4F/            { add  di,ax; dec di }
    $80/$FA/$00/            { cmp  dl,0      }
    $74/$01/                { je   even      }
    $A4/                    { movsb          }
    $4E/$4F/                { even: dec si; dec di }
    $EB/$06/                { jmp  words     }
    $80/$FA/$00/            { forward: cmp dl,0 }
    $74/$01/                { je   words     }
    $A4/                    { movsb          }
    $F3/$A5/                { words: rep movsw }
    $1F);                   { pop  ds        }
end;

procedure swap_bytes(var a, b; count: word);
begin
  inline(
    $1E/                    { push ds       }
    $C5/$B6/a/              { lds  si,a     }
    $C4/$BE/b/              { les  di,b     }
    $8B/$8E/count/          { mov  cx,count }
    $FC/                    { cld           }
    $26/$8A/$05/            { next: mov al,es:[di] }
    $86/$04/                { xchg al,[si]  }
    $46/                    { inc  si       }
    $AA/                    { stosb         }
    $E2/$F7/                { loop next     }
    $1F);                   { pop  ds       }
end;

{ Reads the caller's string, not the copy the compiler makes of it. AL still holds the copy's length from the run-time
  library's string assignment, which the body relies on. }
function upcase_string(s: string80): string80;
begin
  inline(
    $1E/                    { push ds          }
    $C5/$B6/$06/$00/        { lds  si,[bp+6]   the argument }
    $C4/$BE/$0A/$00/        { les  di,[bp+10]  the result }
    $FC/                    { cld              }
    $A4/                    { movsb            }
    $32/$ED/                { xor  ch,ch       }
    $88/$C1/                { mov  cl,al       the copy's length, see above }
    $E3/$0E/                { jcxz done        }
    $AC/                    { next: lodsb      }
    $3C/$61/$72/$06/        { cmp  al,'a'; jb store }
    $3C/$7A/$77/$02/        { cmp  al,'z'; ja store }
    $2C/$20/                { sub  al,32       }
    $AA/                    { store: stosb     }
    $E2/$F2/                { loop next        }
    $1F);                   { done: pop ds     }
end;

procedure fill_attr_bytes(var dest; attr: word; count: integer);
begin
  if count > 0 then
    inline(
      $1E/                  { push ds       }
      $C4/$BE/dest/         { les  di,dest  }
      $8B/$86/attr/         { mov  ax,attr  }
      $8B/$8E/count/        { mov  cx,count }
      $FC/                  { cld           }
      $E3/$04/              { jcxz done     }
      $47/                  { next: inc di  }
      $AA/                  { stosb         }
      $E2/$FC/              { loop next     }
      $1F);                 { done: pop ds  }
end;

procedure put_chars_forward(var dest, source; attr, count: word);
begin
  inline(
    $1E/                    { push ds        }
    $C5/$B6/source/         { lds  si,source }
    $FC/                    { cld            }
    $8B/$8E/count/          { mov  cx,count  }
    $E3/$0E/                { jcxz done      }
    $C4/$BE/dest/           { les  di,dest   }
    $8B/$86/attr/           { mov  ax,attr   }
    $86/$E0/                { xchg ah,al     }
    $AC/                    { next: lodsb    }
    $AB/                    { stosw          }
    $E2/$FC/                { loop next      }
    $1F);                   { done: pop ds   }
end;

{ source and dest are the last character and its cell. }
procedure put_chars_backward(var dest, source; attr, count: word);
begin
  inline(
    $1E/                    { push ds        }
    $C5/$B6/source/         { lds  si,source }
    $FD/                    { std            }
    $8B/$8E/count/          { mov  cx,count  }
    $E3/$0E/                { jcxz done      }
    $C4/$BE/dest/           { les  di,dest   }
    $8B/$86/attr/           { mov  ax,attr   }
    $86/$E0/                { xchg ah,al     }
    $AC/                    { next: lodsb    }
    $AB/                    { stosw          }
    $E2/$FC/                { loop next      }
    $1F);                   { done: pop ds   }
end;

procedure unpack_screen(var dest, packed_screen);
begin
  inline(
    $1E/                    { push ds             }
    $FC/                    { cld                 }
    $C5/$76/$06/            { lds  si,[bp+6]      packed_screen }
    $C4/$7E/$0A/            { les  di,[bp+10]     dest }
    $AD/$48/$D1/$E0/        { lodsw; dec ax; shl ax,1 }
    $01/$C7/                { add  di,ax          the first cell }
    $33/$D2/$33/$C0/        { xor  dx,dx; xor ax,ax }
    $AC/$8B/$D8/            { lodsb; mov bx,ax    rows }
    $AC/$89/$C1/$D1/$E1/    { lodsb; mov cx,ax; shl cx,1   columns }
    $55/                    { push bp             }
    $8B/$EF/$03/$E9/        { row: mov bp,di; add bp,cx    end of the row }
    $39/$EF/$74/$0E/        { more: cmp di,bp; je row_end }
    $AC/                    { code: lodsb         }
    $3C/$FF/$74/$17/        { cmp  al,255; je attribute }
    $3C/$00/$74/$18/        { cmp  al,0; je repeat }
    $AB/$8B/$D0/            { stosw; mov dx,ax    }
    $EB/$EE/                { jmp  more           }
    $4B/                    { row_end: dec bx     }
    $83/$FB/$00/$74/$1A/    { cmp  bx,0; je done  }
    $29/$CF/$81/$C7/$A0/$00/{ sub  di,cx; add di,160 }
    $EB/$DC/                { jmp  row            }
    $AC/$88/$C4/            { attribute: lodsb; mov ah,al }
    $EB/$DF/                { jmp  code           }
    $51/                    { repeat: push cx     }
    $AC/$33/$C9/$88/$C1/    { lodsb; xor cx,cx; mov cl,al }
    $8B/$C2/$F3/$AB/        { mov  ax,dx; rep stosw }
    $59/                    { pop  cx             }
    $EB/$CE/                { jmp  more           }
    $5D/                    { done: pop bp        }
    $1F);                   { pop  ds             }
end;

{ The text ends at col. }
procedure write_right(s: string; row, col: byte; var where: screen_ptr);
begin
  put_chars_backward(where^[row, col], s[length(s)], textattr, length(s));
end;

procedure write_right_attr(attr: byte; s: string; row, col: byte; var where: screen_ptr);
begin
  textattr := attr;
  put_chars_backward(where^[row, col], s[length(s)], textattr, length(s));
end;

procedure write_at(s: string; row, col: byte; var where: screen_ptr);
begin
  put_chars_forward(where^[row, col], s[1], textattr, length(s));
end;

procedure write_at_attr(attr: byte; s: string; row, col: byte; var where: screen_ptr);
begin
  textattr := attr;
  put_chars_forward(where^[row, col], s[1], textattr, length(s));
end;

procedure unpack_to(var packed_screen; var where: screen_ptr);
begin
  unpack_screen(where^, packed_screen);
end;

{ Centres s in a full row of blocks. The Y and N of a "(Y/N)" are highlighted; a text with ".." blinks. }
procedure draw_message_line(row: byte; s: string80; var where: screen_ptr);
var
  len, start, question, unused: word;
begin
  if s[1] <> ' ' then
    s := ' ' + s;
  s := s + ' ';
  len := length(s);
  fill_bytes(s[len + 1], 80 - len, 254);
  start := (80 - len) div 2 + 1;
  move_bytes(s[1], s[start], len);
  fill_bytes(s[1], start - 1, 254);
  s[0] := #80;
  if pos('..', s) = 0 then
    write_at_attr(message_attr, s, row, 1, where)
  else
    write_at_attr($82, s, row, 1, where);
  question := pos('? (Y/N)', s);
  if question = 0 then
    exit;
  fill_attr_bytes(where^[row, question + 3], highlight_attr, 1);
  fill_attr_bytes(where^[row, question + 5], highlight_attr, 1);
end;

procedure message_wait_key(s: string80);
var
  attr: word;
begin
  attr := message_attr;
  message_attr := alert_attr;
  save_bottom_line;
  draw_message_line(25, s + '  PRESS ANY KEY ', screen);
  wait_key;
  restore_bottom_line;
  message_attr := attr;
end;

function ask_yes_no(s: string80): boolean;
begin
  save_bottom_line;
  draw_message_line(25, s + '? (Y/N)', screen);
  wait_key_in_set(yes_no_keys);
  ask_yes_no := upcase(key) = 'Y';
  restore_bottom_line;
  key := #0;
end;

procedure blank_back_screen;
begin
  unpack_to(blank_screen, back_screen);
end;

procedure clear_row(row: word);
var
  first_cell: word_ptr;
begin
  first_cell := @blank_row;
  first_cell^ := (row - 1) * 80 + 1;
  unpack_to(blank_row, back_screen);
end;

procedure save_bottom_line;
begin
  move_bytes(screen^[25], saved_line, 160);
end;

procedure restore_bottom_line;
begin
  move_bytes(saved_line, screen^[25], 160);
end;

{ Puts the cursor on row 27. }
procedure hide_cursor;
var
  regs: registers;
begin
  regs.ah := 2;
  regs.bh := 0;
  regs.dh := 26;
  regs.dl := 1;
  intr($10, regs);
end;

{ seed := seed * 31421 + 6927 (mod 65536); the result is seed * n div 65536 + 1. }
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

function random_1_to_n(n: word): integer;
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

function key_waiting: boolean;
var
  regs: registers;
begin
  regs.ah := 1;
  intr($16, regs);
  key_waiting := regs.flags and fzero <> fzero;
end;

procedure video_setup;
begin
  monochrome := bios_video_mode = 7;
  if monochrome then
    screen := ptr($B000, 0)
  else
  begin
    if bios_video_mode <> 3 then
      textmode(3);
    screen := ptr($B800, 0);
  end;
end;

procedure shell_to_dos;
begin
  spare_screen^ := screen^;
  gotoxy(1, 1);
  blank_back_screen;
  screen^ := back_screen^;
  textattr := 15;
  writeln('Type EXIT to return...');
  exec(getenv('COMSPEC'), '');
  if doserror = 8 then
    message_wait_key('Not enough memory')
  else if doserror = 2 then
    message_wait_key('Cannot find "COMMAND.COM"')
  else if doserror <> 0 then
    message_wait_key('Error trying to run DOS shell');
  video_setup;
  screen^ := spare_screen^;
  hide_cursor;
end;

{ Waits for a key and discards those typed ahead. Extended keys become scan code + 100, with the gaps in the cursor block
  closed: Home 171, Up 172, PgUp 173, Left 174, Right 175, End 176, Down 177, PgDn 178. F5 (163) prints the screen.
  Control-Break halts the program. }
procedure read_key;
var
  regs: registers;
begin
  if key_pushed then
    key_pushed := false
  else
    repeat
      regs.ax := 0;
      intr($16, regs);
      if regs.ax = 0 then
        halt;
      if regs.al = 0 then
      begin
        case regs.ah of
          75: dec(regs.ah);
          77: dec(regs.ah, 2);
          79..81: dec(regs.ah, 3);
        end;
        inc(regs.al, regs.ah + 100);
      end;
      key := chr(regs.al);
      if (key = #166) and shell_key_enabled then
        shell_to_dos
      else if key = #163 then
        print_screen;
    until not key_waiting and (key <> #163);
  last_key := key;
end;

procedure wait_key;
begin
  read_key;
  key := #0;
end;

procedure push_back_key(c: char);
begin
  key_pushed := true;
  key := c;
end;

procedure wait_key_in_set(keys: key_set);
begin
  repeat
    read_key;
  until key in keys;
end;

function number_to_string(n: longint): string20;
var
  s: string20;
begin
  str(n, s);
  number_to_string := s;
end;

procedure fatal_message(s: string80);
begin
  message_wait_key(s);
  halt;
end;

procedure get_mem_zeroed(var p; size: word);
begin
  if size > maxavail then
    fatal_message('Insufficient memory to run program');
  getmem(pointer(p), size);
  fill_bytes(pointer(p)^, size, 0);
end;

function printer_ready: boolean;
var
  regs: registers;
  error: shortint;
begin
  regs.ah := 2;
  regs.dx := 0;
  intr($17, regs);
  if regs.ah and 64 = 64 then
    error := 1
  else if regs.ah and 8 = 8 then
    error := 2
  else
    error := 0;
  if error <> 0 then
    message_wait_key('Printer ' + printer_errors[error]);
  printer_ready := error = 0;
end;

procedure print_screen;
var
  col, row: byte;
  ch: char;
  f: file;
begin
  if printer_ready then
  begin
    save_bottom_line;
    draw_message_line(25, 'Printing...', screen);
    assign(f, 'prn');
    rewrite(f, 1);
    for row := 1 to 25 do
    begin
      for col := 1 to 80 do
      begin
        ch := screen^[row, col].ch;
        if (ch < ' ') or (ch > #128) then
          ch := ' ';
        blockwrite(f, ch, 1);
      end;
      blockwrite(f, crlf, 2);
    end;
    for col := 1 to 2 do
      blockwrite(f, crlf, 2);
    close(f);
    if ioresult = 0 then;
    restore_bottom_line;
  end;
end;

{ Bits are numbered from 1. }
function test_bit(n, value: word): boolean;
begin
  test_bit := boolean(value shr (n - 1) and 1);
end;

procedure include_bit(n: word; var bits: byte);
begin
  bits := bits or 1 shl (n - 1);
end;

procedure exclude_bit(n: word; var bits: byte);
begin
  bits := bits and not (1 shl (n - 1));
end;

procedure assign_bit(n: word; var bits: byte; on: boolean);
begin
  if on then
    include_bit(n, bits)
  else
    exclude_bit(n, bits);
end;

procedure toggle_bit(n: word; var bits: byte);
begin
  bits := bits xor 1 shl (n - 1);
end;

function min(a, b: longint): longint;
begin
  if a > b then
    min := b
  else
    min := a;
end;

function max(a, b: longint): longint;
begin
  if a > b then
    max := a
  else
    max := b;
end;

{ Edits s in the columns col .. width - 1 of a row. Return and Escape end it; Escape restores s, as an empty result does. }
procedure edit_string(var s: string; max_len, col, width, row: byte);
var
  unused, first: byte;              { first: the leftmost character shown }
  cursor: integer;
  saved, blank: string;
  fresh: boolean;                   { nothing typed yet: a character replaces the whole text }

  procedure blink_until_key(row, col: word);
  var
    old: word;
  begin
    old := word(screen^[row, col]);
    while not key_waiting do
      if odd(bios_clock div 3) then
        word(screen^[row, col]) := old
      else
        word(screen^[row, col]) := old and $F000 or $0F02;
    word(screen^[row, col]) := old;
  end;

  procedure redraw;
  begin
    textattr := 5;
    s[1] := upcase(s[1]);
    first := max(cursor - width + 1, 1);
    if length(s) > 0 then
      write_at(copy(s, first, width), row, col, screen);
    if length(s) < width then
    begin
      blank[0] := chr(width - length(s));
      write_at(blank, row, col + length(s), screen);
    end;
    if length(s) < cursor then
      write_at(' ', row, min(col + width - 1, col + length(s)), screen);
  end;

  procedure store_char(c: char);
  begin
    if (max_len > cursor) and (insert_mode or (length(s) < cursor)) and (length(s) < max_len) then
      insert(c, s, cursor)
    else
      s[cursor] := c;
    if max_len = cursor then
      s[0] := chr(max_len);
  end;

begin
  width := width - col;
  fill_bytes(blank[1], 255, 177);
  saved := s;
  cursor := 1;
  fresh := true;
  if row <> 25 then
  begin
    unpack_to(edit_help, screen);
    write_right_attr(14, number_to_string(max_len), 25, 44, screen);
  end;
  repeat
    redraw;
    blink_until_key(row, col + cursor - first);
    read_key;
    case key of
      ' '..'~':
        begin
          if fresh then
            s := upcase(key)
          else if s[cursor - 1] = ' ' then
            store_char(upcase(key))
          else
            store_char(key);
          if max_len > cursor then
            inc(cursor);
        end;
      #183, #7:                     { Del, Ctrl-G }
        delete(s, cursor, 1);
      #8:
        begin
          if cursor > 1 then
            dec(cursor);
          delete(s, cursor, 1);
        end;
      #27:
        s := saved;
      #182:                         { Ins }
        insert_mode := not insert_mode;
      #174:                         { Left }
        if cursor > 1 then
        begin
          dec(cursor);
          if (length(s) = cursor) and (s[cursor] = ' ') then
            dec(s[0]);
        end;
      #175:                         { Right }
        if max_len > cursor then
        begin
          if length(s) + 1 = cursor then
            store_char(' ');
          inc(cursor);
        end;
      #215:                         { Ctrl-Left }
        begin
          if (cursor > 1) and (s[cursor - 1] = ' ') then
            dec(cursor);
          while (cursor > 1) and (s[cursor - 1] <> ' ') do
            dec(cursor);
        end;
      #216:                         { Ctrl-Right }
        begin
          while (length(s) > cursor) and (s[cursor] <> ' ') do
            inc(cursor);
          if (cursor > 1) and (max_len > cursor) then
            inc(cursor);
        end;
      #171:                         { Home }
        cursor := 1;
      #176:                         { End }
        cursor := min(length(s) + 1, max_len);
    end;
    fresh := false;
  until key in [#13, #27];
  while (s[length(s)] = ' ') and (length(s) > 0) do
    dec(s[0]);
  cursor := 1;
  redraw;
  if length(s) = 0 then
    s := saved;
end;

procedure exit_restore_screen;
begin
  if paramstr(1) = 'BAMI' then
    exit;
  blank_back_screen;
  unpack_to(goodbye_screen, back_screen);
  gotoxy(1, 25);
  screen^ := back_screen^;
end;

procedure highlight_back(row, col: word; count: integer);
begin
  fill_attr_bytes(back_screen^[row, col], $70, count);
end;

{ The menu movers apply the cursor key in key to a position 1 .. count. }
procedure move_byte(var v: byte; count: word);
begin
  case key of
    #173, #171:
      v := 1;
    #178, #176:
      v := count;
    #172:
      if v > 1 then
        dec(v);
    #177:
      if v < count then
        inc(v);
  end;
end;

procedure move_byte_wrap(var v: byte; count: word);
begin
  case key of
    #172:
      if v > 1 then
        dec(v)
      else
        v := count;
    #177:
      if v < count then
        inc(v)
      else
        v := 1;
  else
    move_byte(v, count);
  end;
end;

procedure move_word(var v: word; count: word);
begin
  case key of
    #173, #171:
      v := 1;
    #178, #176:
      v := count;
    #172:
      if v > 1 then
        dec(v);
    #177:
      if v < count then
        inc(v);
  end;
end;

procedure move_word_wrap(var v: word; count: word);
begin
  case key of
    #172:
      if v > 1 then
        dec(v)
      else
        v := count;
    #177:
      if v < count then
        inc(v)
      else
        v := 1;
  else
    move_word(v, count);
  end;
end;

procedure show_and_move(var v: word; count: word);
begin
  screen^ := back_screen^;
  read_key;
  move_word_wrap(v, count);
end;

{ A list of count items shown page at a time: top is the first item shown, line the selected row of the page. }
procedure scroll_list(var line, top: word; page, count: word);
var
  item: word;

  procedure place(new_line, new_top: word);
  begin
    line := new_line;
    top := new_top;
  end;

begin
  item := top + line - 1;
  case key of
    #177:
      if item < count then
        if line = page then
          place(line, top + 1)
        else
          place(line + 1, top);
    #172:
      if item > 1 then
        if line = 1 then
          place(line, top - 1)
        else
          place(line - 1, top);
    #173:
      if top > 1 then
        if page + 1 <= top then
          place(line, top - page)
        else
          place(line, 1)
      else
        place(1, top);
    #178:
      if top + page - 1 < count then
        if page * 2 + top <= count then
          place(line, top + page)
        else
          place(line, count - page + 1)
      else
        place(min(count, page), top);
    #171:
      place(1, 1);
    #176:
      place(min(page, count), max(1, -longint(page) + 1 + count));
  end;
end;

function message_if(flag: boolean; s: string80): boolean;
begin
  message_if := flag;
  if flag then
    message_wait_key(s);
end;

procedure draw_title_screen;
begin
  unpack_to(wait_screen, screen);
end;

{ Reports dos_error, if any. True: the user wants to try again. }
function retry_file_error(stop: boolean): boolean;
var
  s: string80;
begin
  retry_file_error := false;
  if dos_error <> 0 then
  begin
    case dos_error of
      2: s := 'Illegal file name or file not found';
      3: s := 'Path not found';
      12: s := 'Read only/hidden file';
      15: s := 'No such drive';
      101: s := 'Disk is full';
      152: s := 'No disk in drive';
      154: s := 'Bad disk sector';
      254: s := 'Incompatible file';
    else
      s := 'File handling error';
    end;
    if (dos_error <> 255) and ask_yes_no(s + ' - try again') then
      retry_file_error := true
    else if stop then
      halt
    else
      retry_file_error := false;
  end;
end;

procedure to_asciiz(s: string80; var dest: asciiz);
begin
  move_bytes(s[1], dest, length(s));
  dest[length(s)] := #0;
end;

procedure take_result(var regs: registers);
begin
  with regs do
    if flags and fcarry = fcarry then
    begin
      handle := 0;
      dos_error := ax;
    end
    else
    begin
      dos_error := 0;
      handle := ax;
    end;
end;

procedure close_file;
var
  regs: registers;
begin
  if handle = 0 then
    exit;
  regs.bx := handle;
  regs.ah := $3E;
  msdos(regs);
end;

procedure open_or_create(name: string80; dos_function: word);
var
  regs: registers;
  path: asciiz;
begin
  if pos(' ', name) <> 0 then
    dos_error := 2
  else
  begin
    to_asciiz(name, path);
    regs.ds := sseg;
    regs.dx := ofs(path);
    regs.cx := 0;
    regs.ax := dos_function;
    msdos(regs);
    take_result(regs);
  end;
end;

{ The result is undefined when there is nothing to write or no open file. }
function write_file(var data; count: word): boolean;
var
  regs: registers;
  ok: boolean;
begin
  if (count = 0) or (handle = 0) then
    exit;
  regs.ds := seg(data);
  regs.dx := ofs(data);
  regs.ah := $40;
  regs.bx := handle;
  regs.cx := count;
  msdos(regs);
  ok := (regs.flags and fcarry <> fcarry) and (regs.ax = regs.cx);
  write_file := ok;
  if not ok then
    dos_error := 101;
end;

procedure read_file(var data; count: word);
var
  regs: registers;
begin
  if (count = 0) or (handle = 0) then
    exit;
  regs.ds := seg(data);
  regs.dx := ofs(data);
  regs.ah := $3F;
  regs.bx := handle;
  regs.cx := count;
  msdos(regs);
  bytes_read := regs.cx;
  if regs.flags and fcarry = fcarry then
    dos_error := regs.ax;
  if (regs.ax <> 0) and (regs.ax < regs.cx) then
    bytes_read := regs.ax;
end;

function create_file(name: string80): boolean;
begin
  open_or_create(name, $3C00);
  create_file := dos_error = 0;
end;

function open_file(name: string80): boolean;
begin
  open_or_create(name, $3D02);
  open_file := dos_error = 0;
end;

function drive_not_c_or_d: boolean;
var
  regs: registers;
begin
  regs.ah := $19;
  msdos(regs);
  drive_not_c_or_d := (regs.al < 2) or (regs.al > 3);
end;

procedure read_date;
var
  month, day, weekday: word;
begin
  getdate(this_year, month, day, weekday);
end;

{ Adds delta to v; past high it goes on from low, and the reverse. }
procedure add_wrapped(var v: word; low, high: word; delta: integer);
begin
  if delta > 0 then
    if high >= v + delta then
      inc(v, delta)
    else
      v := low + (v + delta - high) - 1
  else if low <= v + delta then
    inc(v, delta)
  else
    v := high + (v + delta) - low + 1;
end;

procedure add_wrapped_byte(var v: byte; low, high: byte; delta: integer);
var
  w: word;
begin
  w := v;
  add_wrapped(w, low, high, delta);
  v := w;
end;

{ Counts how often a loop like delay_ms's runs in one 55 ms tick of the BIOS clock. }
procedure calibrate_delay;
var
  tick: word;
  n: longint;
begin
  n := 0;
  tick := bios_clock;
  repeat until tick <> bios_clock;
  tick := bios_clock;
  repeat
    inc(n);
  until tick <> bios_clock;
  delay_count := n div 55;
end;

procedure delay_ms(ms: word);
var
  i: word;
  n: longint;
begin
  if ms > 0 then
    for i := 1 to ms do
    begin
      n := 0;
      repeat
        inc(n);
      until n = delay_count;
    end;
end;

procedure toggle_sound;
begin
  speaker_off;
  muted := not muted;
end;

procedure speaker_on;
begin
  if not muted then
    inline(
      $B0/$B6/$E6/$43/      { mov al,$B6; out $43,al }
      $E4/$61/              { in  al,$61 }
      $0C/$03/              { or  al,3   }
      $E6/$61);             { out $61,al }
end;

procedure speaker_off;
begin
  if not muted then
    inline(
      $E4/$61/              { in  al,$61  }
      $24/$FC/              { and al,$FC  }
      $E6/$61);             { out $61,al  }
end;

procedure beep(frequency, ms: word);
begin
  set_frequency(frequency);
  delay_ms(ms);
  speaker_off;
end;

procedure set_frequency(frequency: word);
begin
  if not muted then
  begin
    speaker_on;
    frequency := 1193181 div frequency;
    port[$42] := lo(frequency);
    port[$42] := hi(frequency);
  end;
end;

{ note 0..11 is a semitone of the octave; the timer's divisor doubles with every octave down. }
procedure play_note(octave, note, length: word);
var
  divisor: word;
begin
  if not muted then
  begin
    inc(note, transpose);
    while note > 11 do
    begin
      inc(octave);
      dec(note, 12);
    end;
    divisor := round(exp(ln(2) * ((15 - octave) + (11 - note) / 12)));
    port[$42] := lo(divisor);
    port[$42] := hi(divisor);
  end;
  delay_ms(length * tempo);
end;

procedure play_jingle(times: word);
var
  i, unused_1, unused_2, unused_3: word;
begin
  speaker_on;
  times := times * (delay_count div 10);
  tempo := 1;
  for i := 1 to times do
  begin
    play_note(6, 9, 1);
    play_note(6, 7, 1);
  end;
  speaker_off;
end;

procedure clamp_integer(var v: integer; low, high: integer);
begin
  if v < low then
    v := low;
  if v > high then
    v := high;
end;

procedure clamp_shortint(var v: shortint; low, high: shortint);
begin
  if v < low then
    v := low;
  if v > high then
    v := high;
end;

{ The parameter Q starts the game without sound. }
begin
  if check_loader and (paramstr(1) <> 'BAMI') then
    halt;
  muted := upcase_string(paramstr(1)) = 'Q';
  { The original has an unused empty string constant here, which the compiler leaves behind for a call in dead code. Which
    routine was called is not recoverable. }
  if debugging then
    message_wait_key('');
  video_setup;
  calibrate_delay;
  get_mem_zeroed(back_screen, sizeof(screen_type));
  get_mem_zeroed(spare_screen, sizeof(screen_type));
  hide_cursor;
  rng_word_ptr := @randseed;
  exitproc := @exit_restore_screen;
  hide_cursor;
  read_date;
end.
