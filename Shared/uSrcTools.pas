/// Small helpers (shared)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uSrcTools;
{$IFDEF FPC}
{$MODE objfpc}{$H+}
{$WARN 5091 OFF} //Warning of no intialized vars.
{$ENDIF}
interface

uses
    /// 3 Common uses:
    Classes, Types,
    SysUtils,
    StrUtils,

    /// 2 Project uses:
    uSrcConsts,
    uSrcTypes;

const
{$IFDEF FPC}
    DirSep               = DirectorySeparator;
{$ELSE}
    DirSep               = '\';         /// D7: PathDelim
{$ENDIF}

function LZ(const V: integer; const Width: word = 2): string;
function Spaces(const Len: integer = 10; const S: string = SPC):
    string;
function PadR(const S: string; const W: integer): string;
function PadL(const S: string; const W: integer): string;
function PadC(const S: string; const Pad: string = SPC; const W:
    integer = 81): string;
function NormDir(const D: string): string;
function IsWordCh(C: char): boolean;
function FindWord(const LowText, LowWord: string; From: integer):
    integer;
procedure SplitStr(const S: string; Sep: char; out Parts:
    TStringDynArray);
procedure AddUnique(var Arr: TStringDynArray; const S: string);
procedure AddUniqueArr(var Arr: TStringDynArray; const AddS:
    TStringDynArray);
function ListFiles(const Dir, Ext: string): TStringDynArray;
function ReadIdent(const S: string; var Idx: integer): string;
function IfThen(const What: boolean; IfTrue: string; IfFalse: string =
    ''): string;
function CountLines(const S: string): integer;
function NormPath(const P: string): string;

implementation

function LZ(const V: integer; const Width: word): string;
begin
    Result := IntToStr(V);
    while Length(Result) < Width do Result := '0' + Result;
end;

function Spaces(const Len: integer = 10; const S: string = SPC):
    string;
begin
    Result := S;
    while Length(Result) < Len do Result := Result + S;
end;

function PadR(const S: string; const W: integer): string;
begin
    Result := S;
    while Length(Result) < W do Result := Result + ' ';
end;

function PadL(const S: string; const W: integer): string;
begin
    Result := S;
    while Length(Result) < W do Result := ' ' + Result;
end;

function PadC(const S: string; const Pad: string = SPC; const W:
    integer = 81): string;
var
    PadLen               : integer;
begin
    if Length(S) >= W then Result := S
    else begin
        PadLen := (W - Length(S)) div 2;
        Result := Spaces(PadLen, Pad) + IfThen(PadLen * 2 + Length(S)
            < W, S + SPC, S) +
            Spaces(PadLen, Pad);
        if Length(Result) < W then Result := Result + Pad;
    end;
end;

function NormDir(const D: string): string;
begin
    Result :=
        IncludeTrailingPathDelimiter(NormPath(ExpandFileName(D)));
end;

function IsWordCh(C: char): boolean;
begin
    Result := C in ['A'..'Z', 'a'..'z', '0'..'9', '_', '.'];
end;

function FindWord(const LowText, LowWord: string; From: integer):
    integer;
var
    p, l, n              : integer;
begin
    Result := 0;
    l := Length(LowWord);
    n := Length(LowText);
    if (l = 0) or (From < 1) or (From > n) then Exit;
    p := PosEx(LowWord, LowText, From);
    while (Result = 0) and (p > 0) do begin
        if ((p = 1) or not IsWordCh(LowText[p - 1])) and
            ((p + l > n) or not IsWordCh(LowText[p + l])) then
            Result := (p)
        else p := PosEx(LowWord, LowText, p + 1);
    end;                                //while p
end;                                    //func

procedure SplitStr(const S: string; Sep: char; out Parts:
    TStringDynArray);
var
    i, start, n          : integer;
begin
    Parts := nil;
    n := 0;
    start := 1;
    for i := 1 to Length(S) + 1 do
        if (i > Length(S)) or (S[i] = Sep) then begin
            SetLength(Parts, n + 1);
            Parts[n] := Copy(S, start, i - start);
            Inc(n);
            start := i + 1;
        end;
end;

procedure AddUnique(var Arr: TStringDynArray; const S: string);
var
    i                    : integer;
begin
    for i := 0 to High(Arr) do
        if SameText(Arr[i], S) then Exit;
    SetLength(Arr, Length(Arr) + 1);
    Arr[High(Arr)] := S;
end;

procedure AddUniqueArr(var Arr: TStringDynArray; const AddS:
    TStringDynArray);
var
    i                    : integer;
begin
    for i := 0 to High(AddS) do
        AddUnique(Arr, AddS[i]);
end;

function ListFiles(const Dir, Ext: string): TStringDynArray;
var
    sr                   : TSearchRec;
begin
    Result := nil;
    if FindFirst(NormDir(Dir) + '*' + Ext, faAnyFile, sr) = 0 then
        repeat
            if (sr.Attr and faDirectory) = 0 then
                AddUnique(Result, NormDir(Dir) + sr.Name);
        until FindNext(sr) <> 0;
    FindClose(sr);
end;

function ReadIdent(const S: string; var Idx: integer): string;
begin
    Result := '';
    while (Idx <= Length(S)) and (S[Idx] = ' ') do Inc(Idx);
    while (Idx <= Length(S)) and IsWordCh(S[Idx]) do begin
        Result := Result + S[Idx];
        Inc(Idx);
    end;
end;

function IfThen(const What: boolean; IfTrue: string; IfFalse: string):
    string;
begin
    if What then Result := IfTrue
    else
        Result := IfFalse;
end;

function CountLines(const S: string): integer;
var
    i                    : integer;
begin
    Result := 0;
    if S = '' then Exit;
    Result := 1;
    for i := 1 to Length(S) do begin
        if S[i] = #10 then Inc(Result)
        else if S[i] = #13 then begin
            if (i < Length(S)) and (S[i + 1] = #10) then Continue;  /// #13#10 = одна строка
            Inc(Result);
        end;
    end;
    if (Length(S) > 0) and (S[Length(S)] in [#10, #13]) then
        Dec(Result);
end;

function NormPath(const P: string): string;
var
    parts, keep          : TStringDynArray;
    i, n                 : integer;
    s, drive             : string;
    tail                 : boolean;
begin
    Result := ('');
    if P <> '' then begin
        s := StringReplace(P, '/', DirSep,
            [rfReplaceAll]);
        if Copy(s, 1, 2) = '\\' then
            Result := (s)               //Save comments
        else begin                      /// UNC не трогаем
            tail := s[Length(s)] = DirSep;
            drive := '';
            if (Length(s) >= 2) and (s[2] = ':') then begin
                drive := Copy(s, 1, 2);
                s := Copy(s, 3, Length(s));
            end;
            SplitStr(s, DirSep, parts);
            keep := nil;
            n := 0;
            for i := 0 to High(parts) do begin
                if (parts[i] = '') or (parts[i] = '.') then Continue;
                if parts[i] = '..' then begin
                    if n > 0 then Dec(n);
                    Continue;
                end;
                SetLength(keep, n + 1);
                keep[n] := parts[i];
                Inc(n);
            end;
            Result := drive;
            for i := 0 to n - 1 do
                Result := Result + DirSep + keep[i];
            if Result = '' then Result := DirSep;
            if tail then
                Result := IncludeTrailingPathDelimiter(Result);
        end;                            //else if Copy(s, 1, 2) ='\\'
    end;                                //if
end;                                    //func

end.

