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
    Classes,
    Types,
    SysUtils,
    StrUtils,

    /// 3 Project uses:
    uSrcConsts,
    uSrcTypes,
    uToolsStr;


function IsWordCh(C: char): boolean;
function FindWord(const LowText, LowWord: string; From: integer):
    integer;
function ListFiles(const Dir, Ext: string): TStringDynArray;
function ReadIdent(const S: string; var Idx: integer): string;
function CountLines(const S: string): integer;

implementation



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


end.

