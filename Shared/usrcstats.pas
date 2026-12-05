/// Primitive code statistics: segments by ';' and structural keywords
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uSrcStats;
{$IFDEF FPC}{$mode objfpc}{$H+}{$ENDIF}
interface
uses
  Classes, SysUtils,
  uSrcTypes, uDict;

procedure StripComments(const S: string; out Clean: string;
  out AComments, ABlanks: integer);
procedure AnalyzeUnit(const AText: string; var S: TFileStats;
  AFileNode, AProjNode: TDictNode);

implementation

const
  CSect = '|interface|implementation|initialization|finalization|';
  CDecl = '|type|var|const|uses|label|resourcestring|';
  CRout = '|procedure|function|constructor|destructor|';
  CStru = '|do|then|of|finally|except|else|repeat|until|';

/// Комментарии затираются, литералы сохраняются (в них пути in '...')
procedure StripComments(const S: string; out Clean: string;
  out AComments, ABlanks: integer);
var
  i, st: integer;
  ch, nx: char;
  hadCmt, hasText, hasChars: boolean;
begin
  AComments := 0;
  ABlanks := 0;
  SetLength(Clean, Length(S));
  st := 0;
  hadCmt := False; hasText := False; hasChars := False;
  for i := 1 to Length(S) do
  begin
    ch := S[i];
    if i < Length(S) then nx := S[i + 1] else nx := #0;
    case st of
      0: if ch = '''' then begin st := 4; Clean[i] := ch; end
         else if (ch = '/') and (nx = '/') then begin st := 1; Clean[i] := ' '; end
         else if ch = '{' then begin st := 2; Clean[i] := ' '; end
         else if (ch = '(') and (nx = '*') then begin st := 3; Clean[i] := ' '; end
         else Clean[i] := ch;
      1: if ch in [#10, #13] then begin st := 0; Clean[i] := ch; end
         else Clean[i] := ' ';
      2: begin
           if ch = '}' then st := 0;
           if ch in [#10, #13] then Clean[i] := ch else Clean[i] := ' ';
         end;
      3: begin
           if (ch = '*') and (nx = ')') then st := 0;
           if ch in [#10, #13] then Clean[i] := ch else Clean[i] := ' ';
         end;
      4: begin
           if ch = '''' then st := 0;
           Clean[i] := ch;
         end;
    end;
    if st in [1, 2, 3] then hadCmt := True;
    if ch > ' ' then hasText := True;
    hasChars := True;
    if ch = #10 then
    begin
      if hadCmt then Inc(AComments);
      if not hasText and not hadCmt then Inc(ABlanks);
      hadCmt := False; hasText := False; hasChars := False;
    end;
  end;
  if hasChars then
  begin
    if hadCmt then Inc(AComments);
    if not hasText and not hadCmt then Inc(ABlanks);
  end;
end;

procedure AnalyzeUnit(const AText: string; var S: TFileStats;
  AFileNode, AProjNode: TDictNode);
var
  sl, words: TStringList;
  clean, w: string;
  i, j, len, depth, blocks, nameCount: integer;
  sec, ctx: integer;   /// sec: 0/1=interface/2=implementation; ctx: 0/1=type/2=var/3=const/4=uses
  sep: char;
  hasCode: boolean;
  ch: char;
  FT, FV, FC, FU, PT, PV, PC, PU: TDictNode;

  procedure Flush;
  var
    k: integer;
  begin
    if words.Count > 0 then
    begin
      if sec = 1 then
        case ctx of
          1: if sep = '=' then begin FT.Add(words[0]); PT.Add(words[0]); end;
          2: if sep = ':' then
               for k := 0 to nameCount - 1 do
               begin
                 FV.Add(words[k]);
                 PV.Add(words[k]);
               end;
          3: if sep = ':' then begin FV.Add(words[0]); PV.Add(words[0]); end
             else if sep = '=' then begin FC.Add(words[0]); PC.Add(words[0]); end;
        end;
      /// кодовые строки: тело метода (depth=1) + уровень implementation
      if hasCode and ((depth = 1) or ((depth = 0) and (sec = 2))) then
        Inc(S.Code);
    end;
    words.Clear;
    sep := #0;
    nameCount := 0;
    hasCode := False;
  end;

begin
  FillChar(S, SizeOf(S), 0);
  FT := AFileNode.Branch('type', True);
  FV := AFileNode.Branch('var', True);
  FC := AFileNode.Branch('const', True);
  FU := AFileNode.Branch('uses', True);
  PT := AProjNode.Branch('type', True);
  PV := AProjNode.Branch('var', True);
  PC := AProjNode.Branch('const', True);
  PU := AProjNode.Branch('uses', True);
  sl := TStringList.Create;
  words := TStringList.Create;
  try
    sl.Text := AText;
    S.Lines := sl.Count;                 /// строки = TStringList.Count
    StripComments(AText, clean, S.Comments, S.Blank);
    len := Length(clean);
    i := 1; sec := 0; ctx := 0; depth := 0; blocks := 0;
    sep := #0; nameCount := 0; hasCode := False;
    while i <= len do
    begin
      ch := clean[i];
      if ch in ['A'..'Z', 'a'..'z', '_'] then
      begin
        j := i;
        while (j <= len) and (clean[j] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) do Inc(j);
        w := LowerCase(Copy(clean, i, j - i));
        i := j;
        if words.Count = 0 then          /// ключевое слово в начале сегмента
        begin
          if Pos('|' + w + '|', CSect) > 0 then
          begin
            Flush;
            if w = 'interface' then sec := 1 else sec := 2;
            ctx := 0;
            Continue;
          end;
          if Pos('|' + w + '|', CRout) > 0 then
          begin
            Flush;
            if sec = 2 then Inc(S.Procs);   /// примитивный счёт слов
            ctx := 0;
            Continue;
          end;
          if Pos('|' + w + '|', CDecl) > 0 then
          begin
            Flush;
            if w = 'type' then ctx := 1
            else if w = 'var' then ctx := 2
            else if w = 'const' then ctx := 3
            else if w = 'uses' then ctx := 4
            else ctx := 0;
            Continue;
          end;
        end;
        if w = 'begin' then begin Flush; Inc(depth); Continue; end;
        if w = 'end' then
        begin
          Flush;
          if blocks > 0 then Dec(blocks)
          else if depth > 0 then Dec(depth);
          Continue;
        end;
        if (w = 'try') or (w = 'case') then begin Flush; Inc(blocks); Continue; end;
        if Pos('|' + w + '|', CStru) > 0 then begin Flush; Continue; end;
        if ctx = 4 then
        begin
          if w <> 'in' then begin FU.Add(w); PU.Add(w); end;
        end
        else
        begin
          words.Add(w);
          hasCode := True;
        end;
        Continue;
      end;
      if ch = '''' then                  /// литерал пропускаем целиком
      begin
        Inc(i);
        while i <= len do
          if clean[i] = '''' then
          begin
            if (i < len) and (clean[i + 1] = '''') then Inc(i, 2)
            else begin Inc(i); Break; end;
          end
          else Inc(i);
        hasCode := True;
        Continue;
      end;
      if ch in ['0'..'9'] then
      begin
        while (i <= len) and (clean[i] in ['0'..'9', '.', '$', 'A'..'F', 'a'..'f']) do Inc(i);
        hasCode := True;
        Continue;
      end;
      if ch = ';' then begin Flush; Inc(i); Continue; end;
      if (sep = #0) and (words.Count > 0) and ((ch = ':') or (ch = '=')) then
      begin
        sep := ch;
        if ch = ':' then nameCount := words.Count;
      end;
      Inc(i);
    end;
    Flush;
    S.Types := FT.Unique;
    S.Globals := FV.Unique;
    S.Consts := FC.Unique;
    S.Useses := FU.Unique;
  finally
    words.Free;
    sl.Free;
  end;
end;

end.
