{ Unit 16D6: the help viewer for GOAL.HLP. Complete: every routine of the original unit, in its order. The names are
  ours.

  The file is read into memory whole. Offset 0 of the buffer holds a line feed, the text starts at 1; a line's offset
    is that of its
  first character. The screen shows 24 lines, rows 1 to 24, and a status line. }
{$V-}
unit helpview;
interface
type
  text_buffer = array[0..39999] of char;
const
  line_end: array[1..2] of char = #13#10;
  top_line: word = 1;               { the line in row 1, and its offset }
  top_offset: word = 1;
  row: byte = 1;                    { the row that jumps are relative to; a found word is shown in it }
  column: byte = 1;                 { the column just after a found word }
  { use the arrows to move, F to find word, P for print-out, esc to exit }
  status_line: array[0..91] of byte = (
    $81,$07,$01,$50,$FF,$04,$C4,$00,$07,$20,$75,$73,$65,$20,$FF,$07, { ...P..... use .. }
    $1B,$18,$19,$1A,$FF,$04,$20,$74,$6F,$20,$6D,$6F,$76,$65,$2C,$20, { ...... to move,  }
    $FF,$07,$46,$FF,$04,$20,$74,$6F,$20,$66,$69,$6E,$64,$20,$77,$6F, { ..F.. to find wo }
    $72,$64,$2C,$20,$FF,$07,$50,$20,$FF,$04,$66,$6F,$72,$20,$70,$72, { rd, ..P ..for pr }
    $69,$6E,$74,$2D,$6F,$75,$74,$2C,$20,$FF,$07,$65,$73,$63,$FF,$04, { int-out, ..esc.. }
    $20,$74,$6F,$20,$65,$78,$69,$74,$20,$C4,$00,$07);                 {  to exit ... }
  { enter word to find: ... (max 20 characters) }
  ask_word_line: array[0..73] of byte = (
    $81,$07,$01,$50,$FF,$04,$C4,$00,$07,$20,$FF,$05,$65,$6E,$74,$65, { ...P..... ..ente }
    $72,$20,$77,$6F,$72,$64,$20,$74,$6F,$20,$66,$69,$6E,$64,$FF,$07, { r word to find.. }
    $3A,$FF,$04,$20,$00,$0E,$FF,$07,$20,$20,$FF,$04,$20,$00,$04,$28, { :.. ....  .. ..( }
    $FF,$05,$6D,$61,$78,$20,$32,$30,$20,$63,$68,$61,$72,$61,$63,$74, { ..max 20 charact }
    $65,$72,$73,$FF,$04,$29,$20,$C4,$00,$09);                         { ers..) ... }
  { use spacebar to find next entry }
  found_line: array[0..57] of byte = (
    $81,$07,$01,$50,$FF,$04,$C4,$00,$17,$FF,$05,$20,$FF,$04,$75,$73, { ...P....... ..us }
    $65,$20,$FF,$07,$73,$70,$61,$63,$65,$62,$61,$72,$FF,$04,$20,$74, { e ..spacebar.. t }
    $6F,$20,$66,$69,$6E,$64,$20,$6E,$65,$78,$74,$20,$65,$6E,$74,$72, { o find next entr }
    $79,$FF,$05,$20,$FF,$04,$C4,$00,$16,$00);                         { y.. ...... }
  { no match found - press any key }
  not_found_line: array[0..47] of byte = (
    $81,$07,$01,$50,$FF,$04,$C4,$00,$17,$FF,$05,$20,$6E,$6F,$20,$6D, { ...P....... no m }
    $61,$74,$63,$68,$20,$66,$6F,$75,$6E,$64,$20,$2D,$20,$70,$72,$65, { atch found - pre }
    $73,$73,$20,$61,$6E,$79,$20,$6B,$65,$79,$FF,$04,$20,$C4,$00,$17); { ss any key.. ... }
  search_text: string[20] = 'SOCCER';
var
  buffer: ^text_buffer;
  size: word;
  line_count: word;
  unused_99B8: word;
  draw_row: byte;
  help_file: file;

function scan_for(forwards: boolean; c: char; var start; count: word): word;
procedure search(var line_ends, distance: word; var pattern, from, upto; exact: boolean);
procedure show_help;

implementation
uses crt, dos, utility;
type
  string_ptr = ^string;

{ The number of line feeds in size bytes, the end counting as one. }
function count_lines(var start; size: word): word;
begin
  inline(
    $FC/                    { cld                 }
    $C4/$7E/$06/            { les  di,[bp+6]      start }
    $8B/$4E/$04/            { mov  cx,[bp+4]      size }
    $33/$D2/                { xor  dx,dx          }
    $B0/$0A/                { mov  al,10          }
    $F2/$AE/                { next: repne scasb   }
    $42/                    { inc  dx             }
    $83/$F9/$00/            { cmp  cx,0           }
    $77/$F8/                { ja   next           }
    $89/$56/$FE);           { mov  [bp-2],dx      the result }
end;

{ How many bytes to read from start to pass count line feeds, going no further than either end of the buffer. }
function line_distance(count: word; forwards: boolean; var start; size, offset: word): word;
begin
  inline(
    $1E/                    { push ds             }
    $C5/$76/$08/            { lds  si,[bp+8]      start }
    $FC/                    { cld                 }
    $8B/$5E/$04/            { mov  bx,[bp+4]      offset: bytes left when going back }
    $80/$7E/$0C/$01/        { cmp  byte [bp+12],1 forwards }
    $74/$04/                { je   ahead          }
    $FD/                    { std                 }
    $E9/$07/$00/            { jmp  start_scan     }
    $8B/$56/$06/            { ahead: mov dx,[bp+6]  size }
    $2B/$D3/                { sub  dx,bx          }
    $89/$D3/                { mov  bx,dx          }
    $33/$C9/                { start_scan: xor cx,cx }
    $8B/$56/$0E/            { mov  dx,[bp+14]     count }
    $41/                    { next: inc cx        }
    $AC/                    { lodsb               }
    $83/$FB/$00/            { cmp  bx,0           }
    $74/$0B/                { je   done           }
    $4B/                    { dec  bx             }
    $3C/$0A/                { cmp  al,10          }
    $75/$F4/                { jne  next           }
    $4A/                    { dec  dx             }
    $83/$FA/$00/            { cmp  dx,0           }
    $75/$EE/                { jne  next           }
    $89/$4E/$FE/            { done: mov [bp-2],cx the result }
    $1F);                   { pop  ds             }
end;

{ p points to the character before a text of len characters; that byte serves as the length of a string for a moment.
  }
function is_upper_case(p: pointer; len: byte): boolean;
var
  saved: char;
  s: string_ptr;
begin
  s := p;
  saved := s^[0];
  s^[0] := chr(len);
  is_upper_case := s^ = upcase_string(s^);
  s^[0] := saved;
end;

{ How many bytes to read from start to pass count characters c. }
function scan_for(forwards: boolean; c: char; var start; count: word): word;
begin
  inline(
    $1E/                    { push ds             }
    $8B/$4E/$06/            { mov  cx,[bp+6]      count }
    $C5/$76/$08/            { lds  si,[bp+8]      start }
    $32/$F6/                { xor  dh,dh          }
    $8A/$56/$0C/            { mov  dl,[bp+12]     c }
    $33/$DB/                { xor  bx,bx          }
    $E3/$18/                { jcxz done           }
    $80/$7E/$0E/$01/        { cmp  byte [bp+14],1 forwards }
    $74/$04/                { je   ahead          }
    $FD/                    { std                 }
    $E9/$01/$00/            { jmp  next           }
    $FC/                    { ahead: cld          }
    $AC/                    { next: lodsb         }
    $43/                    { inc  bx             }
    $83/$FB/$00/            { cmp  bx,0           }
    $74/$06/                { je   done           }
    $38/$D0/                { cmp  al,dl          }
    $75/$F5/                { jne  next           }
    $E2/$F3/                { loop next           }
    $89/$5E/$FE/            { done: mov [bp-2],bx the result }
    $1F);                   { pop  ds             }
end;

{ Draws the line at offset in draw_row and goes to the next row. A line in capitals is a heading. }
procedure draw_line(offset, line: word);
var
  len: integer;
  s: string_ptr;
  saved: char;
begin
  textattr := 6;
  if line < line_count then
  begin
    len := scan_for(true, #10, buffer^[offset], 1) - 2;
    if len > 0 then
    begin
      if is_upper_case(@buffer^[offset - 1], len) then
        textattr := 2;
      s := @buffer^[offset - 1];
      saved := s^[0];
      s^[0] := chr(min(80, len));
      write_at_attr(textattr, s^, draw_row, 1, back_screen);
      s^[0] := saved;
    end;
  end;
  inc(draw_row);
end;

function at_end(direction: shortint): boolean;
begin
  at_end := (top_line + row = line_count) and (direction = 1) or (top_line = 1) and (direction = -1);
end;

procedure scroll(direction: shortint; lines: word);
begin
  if at_end(direction) then
    exit;
  if direction = 1 then
    inc(top_offset, scan_for(true, #10, buffer^[top_offset], lines))
  else
    dec(top_offset, scan_for(false, #10, buffer^[top_offset - 2], lines));
  inc(top_line, lines * direction);
end;

procedure show_page(direction: shortint; lines: word);
var
  i: byte;
  offset: word;
begin
  if direction <> 0 then
    scroll(direction, lines);
  offset := top_offset;
  draw_row := 1;
  blank_back_screen;
  for i := 1 to 24 do
  begin
    draw_line(offset, top_line + i - 1);
    if offset < size then
      inc(offset, scan_for(true, #10, buffer^[offset], 1));
  end;
  unpack_to(status_line, back_screen);
  screen^ := back_screen^;
end;

procedure page(direction: shortint); forward;

{ Brings a line to the current row. }
procedure go_to(line, offset: word);
begin
  top_line := line;
  top_offset := offset;
  if (row <> 1) or (line <> 1) then
    scroll(-1, row);
  page(0);
end;

procedure go_home(new_row: word);
begin
  row := new_row;
  go_to(1, 1);
end;

procedure go_end;
begin
  if at_end(1) then
    exit;
  row := 23;
  go_to(line_count, size - 1);
end;

procedure page(direction: shortint);
begin
  if at_end(direction) then
    exit;
  if (direction = 0) or (direction = -1) and (top_line > 23) or (direction = 1) and (top_line + 46 <= line_count) then
    show_page(direction, 23)
  else if direction = -1 then
    go_home(1)
  else
    go_end;
end;

procedure move_line(direction: shortint);
begin
  if (direction = 1) and (top_line + 23 < line_count) or (direction = -1) then
    scroll(direction, 1);
  page(0);
end;

{ Shows the line that contains offset, and sets column to the place of offset in it. }
procedure go_to_offset(offset: word);
begin
  if line_count < 2 then
    line_count := 2;
  top_offset := offset - line_distance(1, false, buffer^[offset], size, offset) + 2;
  top_line := count_lines(buffer^[1], top_offset);
  column := offset + 1 - top_offset;
  if top_offset > size then
    go_end
  else if top_line < 23 then
    go_home(top_line)
  else if row <> 1 then
    scroll(-1, row - 1);
end;

procedure print_help;
var
  written: word;
begin
  if not ask_yes_no('Do you want a print out of the help file') or not printer_ready then
    exit;
  save_bottom_line;
  draw_message_line(25, 'Printing....', screen);
  assign(help_file, 'prn');
  rewrite(help_file, 1);
  blockwrite(help_file, buffer^[1], size, written);
  blockwrite(help_file, line_end, 2, written);
  close(help_file);
  restore_bottom_line;
end;

{ Looks for the string pattern after from, up to upto, in either direction. distance is 0 when it is not found, line_ends
  the number of
  line feeds passed. Unless exact, the text is compared in capitals; the pattern has to be in capitals then. }
procedure search(var line_ends, distance: word; var pattern, from, upto; exact: boolean);
begin
  inline(
    $1E/                    { push ds             }
    $8A/$56/$06/            { mov  dl,[bp+6]      exact }
    $C5/$4E/$08/            { lds  cx,[bp+8]      upto }
    $C5/$76/$0C/            { lds  si,[bp+12]     from }
    $C4/$7E/$10/            { les  di,[bp+16]     pattern }
    $32/$FF/                { xor  bh,bh          }
    $26/$8A/$1D/            { mov  bl,es:[di]     its length }
    $47/                    { inc  di             }
    $55/                    { push bp             }
    $B8/$00/$00/            { mov  ax,0           }
    $50/                    { push ax             line feeds so far }
    $39/$F1/                { next: cmp cx,si     }
    $74/$56/                { je   not_found      }
    $77/$04/                { ja   ahead          }
    $4E/                    { dec  si             }
    $E9/$01/$00/            { jmp  try            }
    $46/                    { ahead: inc si       }
    $8A/$04/                { try: mov al,[si]    }
    $26/$8A/$25/            { mov  ah,es:[di]     }
    $BD/$00/$00/            { mov  bp,0           characters matched }
    $3C/$0A/                { cmp  al,10          }
    $74/$20/                { je   line_feed      }
    $80/$FA/$01/            { test: cmp dl,1      }
    $74/$0A/                { je   same_case      }
    $3C/$61/                { cmp  al,'a'         }
    $72/$06/                { jb   same_case      }
    $3C/$7A/                { cmp  al,'z'         }
    $77/$02/                { ja   same_case      }
    $2C/$20/                { sub  al,32          }
    $3A/$C4/                { same_case: cmp al,ah }
    $75/$D6/                { jne  next           }
    $45/                    { inc  bp             }
    $39/$DD/                { cmp  bp,bx          }
    $73/$0D/                { jae  found          }
    $26/$8A/$23/            { mov  ah,es:[bp+di]  }
    $3E/$8A/$02/            { mov  al,ds:[bp+si]  }
    $EB/$E0/                { jmp  test           }
    $58/                    { line_feed: pop ax   }
    $40/                    { inc  ax             }
    $50/                    { push ax             }
    $EB/$C4/                { jmp  next           }
    $58/                    { found: pop ax       }
    $5D/                    { pop  bp             }
    $C4/$7E/$18/            { les  di,[bp+24]     line_ends }
    $AB/                    { stosw               }
    $8B/$C6/                { mov  ax,si          }
    $C5/$76/$0C/            { lds  si,[bp+12]     from }
    $39/$F0/                { cmp  ax,si          }
    $72/$05/                { jb   behind         }
    $29/$F0/                { sub  ax,si          }
    $E9/$03/$00/            { jmp  store          }
    $29/$C6/                { behind: sub si,ax   }
    $96/                    { xchg si,ax          }
    $C4/$7E/$14/            { store: les di,[bp+20]  distance }
    $AB/                    { stosw               }
    $E9/$0D/$00/            { jmp  done           }
    $58/                    { not_found: pop ax   }
    $5D/                    { pop  bp             }
    $C4/$7E/$18/            { les  di,[bp+24]     line_ends }
    $AB/                    { stosw               }
    $B8/$00/$00/            { mov  ax,0           }
    $C4/$7E/$14/            { les  di,[bp+20]     distance }
    $AB/                    { stosw               }
    $1F);                   { done: pop ds        }
end;

procedure find_word;
var
  distance, line_ends, len, start: word;

  function ask_word: boolean;
  begin
    unpack_to(ask_word_line, screen);
    edit_string(search_text, 20, 30, 50, 25);
    search_text := upcase_string(search_text);
    start := 1;
    len := length(search_text);
    ask_word := length(search_text) <> 0;
  end;

  { Moves start to the next match. }
  function find_next: boolean;
  begin
    search(line_ends, distance, search_text, buffer^[start], buffer^[size], false);
    find_next := distance <> 0;
    inc(start, distance);
    if distance <> 0 then
      exit;
    unpack_to(not_found_line, screen);
    read_key;
  end;

  procedure show_matches;
  begin
    repeat
      if not find_next then
        exit;
      go_to_offset(start + len);
      show_page(0, 0);
      unpack_to(found_line, screen);
      fill_attr_bytes(screen^[row, column - len], $4F, len);
      read_key;
    until (key <> ' ') and (key <> #13);
  end;

begin
  if ask_word then
    show_matches;
  show_page(0, 0);
end;

procedure browse;
var
  done: boolean;
begin
  page(0);
  repeat
    read_key;
    done := key = #27;
    case upcase(key) of
      #173: page(-1);               { PgUp }
      #178: page(1);                { PgDn }
      #171: go_home(1);
      #176: go_end;
      #177, #175: move_line(1);     { Down, Right }
      #172, #174: move_line(-1);    { Up, Left }
      'P': print_help;
      'F': find_word;
    end;
  until done;
end;

{ An error of the original: open_help opens the file with open_file, but this closes help_file, which is open only while
  printing. The DOS handle stays open, so that after 15 visits (seen in DOSBox) help reports that GOAL.HLP is not found. }
procedure close_help;
begin
  close(help_file);
  if ioresult = 0 then;
end;

{ Counts the lines, after adding a line end to the text. }
procedure measure_text;
var
  offset, lines: word;
begin
  offset := 0;
  lines := 0;
  move_bytes(line_end, buffer^[size], 2);
  repeat
    inc(lines);
    inc(offset, scan_for(true, #10, buffer^[offset], 1));
  until offset >= size;
  inc(size);
  line_count := lines;
  close_help;
end;

function open_help: boolean;
begin
  open_help := not message_if(not open_file('GOAL.HLP'), ' "GOAL.HLP" not found..');
end;

function enough_memory: boolean;
begin
  enough_memory := false;
  if memavail > 40000 then
    enough_memory := true
  else
  begin
    message_wait_key('not enough memory');
    close_help;
  end;
end;

procedure show_help;
begin
  if not open_help or not enough_memory then
    exit;
  getmem(buffer, 40000);
  buffer^[0] := #10;
  read_file(buffer^[1], 40000);     { a file of 40000 bytes would overrun the buffer; GOAL.HLP has 32569 }
  size := bytes_read;
  measure_text;
  browse;
  freemem(buffer, 40000);
end;

end.
