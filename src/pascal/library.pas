{ Not part of the game: a program that uses the same parts of Turbo Pascal 5.5's System, Crt and Dos units as the
  game does, so that the linker produces the same three library segments. opengoal2/library.py takes them from it.
  Its statements have no meaning beyond that; do not run it. }
program library;

uses Crt, Dos;

{$IFDEF PAD}
const pad: string[201] = '';
{$ENDIF}
type cs = set of char;
scr = array[0..1999] of word;

var f: file;
t: text;
s, s2: string;
i, j: integer;
l: longint;
x, y: real;
w: word;
p: pointer;

  a, b: cs;
sa, sb: scr;
c: char;
reg: registers;
sr: searchrec;
h, m, sec, hu: word;

begin
{$IFDEF PAD} s := pad; {$ENDIF}
  sa := sb;
l := l * w;
l := l div 7;
getmem(p, 10);
freemem(p, 10);
l := memavail;
l := maxavail;

  s2 := s;
s := copy(s2, 2, 3);
s := s + s2;
i := pos(s, s2);
if s = s2 then i := 1;
s := c;
insert(s, s2, 1);
delete(s, 1, 2);

  a := a + b;
if c in [chr(i)] then i := 2;
randomize;

  x := x + y;
x := x - y;
x := x * y;
x := x / y;
if x < y then i := 1;
x := l;
l := round(x);
l := trunc(x);

  x := sqrt(x);
x := ln(x);
x := exp(x);
x := arctan(x);

  str(l, s);
val(s, l, i);

  assign(t, s);
rewrite(t);
readln(t, s);
writeln(t, s);
close(t);

  assign(f, s);
rewrite(f, 1);
{$I-} blockread(f, s, 1);
blockwrite(f, s, 1);
{$I+} i := ioresult;
seek(f, l);
close(f);

  s := paramstr(0);
c := upcase(c);

  msdos(reg);
intr(16, reg);
gettime(h, m, sec, hu);
getdate(h, m, sec, hu);
findfirst(s, 0, sr);
findnext(sr);
exec(s, s);
s := getenv(s);

  halt(0);

end.
