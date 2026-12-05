/// Standalone Pascal lexer (no SynEdit, no LCL)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uPasLex;
{$IFDEF FPC}{$mode objfpc}{$H+}{$ENDIF}

interface

uses SysUtils;

type
  TLexKind = (lkIdent, lkString, lkNum, lkSym, lkSpace,
    lkLineCmt, lkBlockCmt, lkDirective);

  TLexToken = record
    Kind: TLexKind;
    Txt: string;
    Low: string;
    Line: integer;
  end;
  TLexArray = array of TLexToken;

function LexPas(const AText: string): TLexArray;

implementation

function LexPas(const AText: string): TLexArray;
var
  s: string;
  i, j, n, cap, len, ln: integer;
  ch: char;
  k: TLexKind;

  procedure Emit(AKind: TLexKind; const ATxt: string; ALine: integer);
  begin
    if ATxt = '' then Exit;
    if n >= cap then
    begin
      if cap = 0 then cap := 1024
      else
        cap := cap * 2;
      SetLength(Result, cap);
    end;
    Result[n].Kind := AKind;
    Result[n].Txt := ATxt;
    Result[n].Low := LowerCase(ATxt);
    Result[n].Line := ALine;
    Inc(n);
  end;

  /// многострочный комментарий: токен на каждую физическую строку
  procedure EmitSpan(AKind: TLexKind; a, b: integer);
  var
    p, st: integer;
    seg: string;
  begin
    st := a;
    p := a;
    while p <= b do
    begin
      if s[p] in [#10, #13] then
      begin
        seg := Copy(s, st, p - st);
        if seg = '' then seg := ' ';
        Emit(AKind, seg, ln);
        if (s[p] = #13) and (p < b) and (s[p + 1] = #10) then
        begin
          Inc(p);                       /// пропускаем #10
          Inc(ln);
          st := p + 1;
        end
        else
        begin
          Inc(ln);
          st := p + 1;
        end;
      end;
      Inc(p);
    end;
    seg := Copy(s, st, b - st + 1);
    if seg = '' then seg := ' ';
    Emit(AKind, seg, ln);
  end;

begin
  Result := nil;
  n := 0;
  cap := 0;
  s := AText;
  len := Length(s);
  ln := 1;
  i := 1;
  while i <= len do
  begin
    ch := s[i];
    if ch = #10 then
    begin
      Inc(ln);
      Inc(i);
      Continue;
    end;
    if ch = #13 then
    begin
      if (i < len) and (s[i + 1] = #10) then Inc(i);
      Inc(ln);
      Inc(i);
      Continue;
    end;
    if ch in [' ', #9] then
    begin
      Inc(i);
      Continue;
    end;

    if ch = '''' then                       /// 'литерал' с '' внутри
    begin
      j := i + 1;
      while j <= len do
      begin
        if s[j] = '''' then
        begin
          if (j < len) and (s[j + 1] = '''') then Inc(j, 2)
          else
          begin
            Inc(j);
            Break;
          end;
        end
        else if s[j] in [#10, #13] then Break
        else
          Inc(j);
      end;
      Emit(lkString, Copy(s, i, j - i), ln);
      i := j;
      Continue;
    end;

    if ch = '#' then                        /// #13 / #$0D
    begin
      j := i + 1;
      while (j <= len) and (s[j] in ['0'..'9', '$', 'A'..'F', 'a'..'f']) do Inc(j);
      Emit(lkString, Copy(s, i, j - i), ln);
      i := j;
      Continue;
    end;

    if (ch = '/') and (i < len) and (s[i + 1] = '/') then
    begin
      j := i;
      while (j <= len) and not (s[j] in [#10, #13]) do Inc(j);
      Emit(lkLineCmt, Copy(s, i, j - i), ln);
      i := j;
      Continue;
    end;

    if ch = '{' then
    begin
      j := i + 1;
      while (j <= len) and (s[j] <> '}') do Inc(j);
      if j <= len then Inc(j);
      if (i < len) and (s[i + 1] = '$') then k := lkDirective
      else
        k := lkBlockCmt;
      EmitSpan(k, i, j - 1);
      i := j;
      Continue;
    end;

    if (ch = '(') and (i < len) and (s[i + 1] = '*') then
    begin
      j := i + 2;
      while j <= len do
      begin
        if (s[j] = '*') and (j < len) and (s[j + 1] = ')') then
        begin
          Inc(j, 2);
          Break;
        end;
        Inc(j);
      end;
      if (i + 2 <= len) and (s[i + 2] = '$') then k := lkDirective
      else
        k := lkBlockCmt;
      EmitSpan(k, i, j - 1);
      i := j;
      Continue;
    end;

    if ch in ['A'..'Z', 'a'..'z', '_'] then
    begin
      j := i + 1;
      while (j <= len) and (s[j] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) do Inc(j);
      Emit(lkIdent, Copy(s, i, j - i), ln);
      /// ключевые слова тоже lkIdent
      i := j;
      Continue;
    end;

    if (ch = '$') and (i < len) and (s[i + 1] in ['0'..'9', 'A'..'F', 'a'..'f']) then
    begin
      j := i + 1;
      while (j <= len) and (s[j] in ['0'..'9', 'A'..'F', 'a'..'f']) do Inc(j);
      Emit(lkNum, Copy(s, i, j - i), ln);
      i := j;
      Continue;
    end;

    if ch in ['0'..'9'] then
    begin
      j := i + 1;
      while (j <= len) and (s[j] in ['0'..'9', '.', 'e', 'E', '+', '-']) do
      begin
        if (s[j] in ['+', '-']) and not (s[j - 1] in ['e', 'E']) then Break;
        Inc(j);
      end;
      Emit(lkNum, Copy(s, i, j - i), ln);
      i := j;
      Continue;
    end;

    Emit(lkSym, ch, ln);
    Inc(i);
  end;
  SetLength(Result, n);
end;

end.
