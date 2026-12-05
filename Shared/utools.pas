unit uTools;

interface

uses
    Classes,
    Windows,
    SysUtils,
    uConsts,
    uTypes;

function Max(const A, B: integer): integer;
function Min(const A, B: integer): integer;
function InBound(const V, A, B: integer): boolean;
function InBoundEx(const V, A, B: integer): boolean;
function InIndex(const AIndex: integer; const ADynArray:
    TIntegerDynArray): boolean;
overload;
function InIndex(const AIndex: integer; const ADynArray:
    TProductDynArray): boolean;
overload;
function InIndex(const AIndex: integer; const ADynArray:
    TCartDynArray): boolean;
overload;
function LZ(const V: integer; Width: word = 2): string;
function SI0(const S: string): integer; // SI0 = StrToIntDef0
function Trim(const S: string): string;
function TrimLeft(const S: string): string;
function TrimRight(const S: string): string;
function TENGE(const Sum: integer = 0): string;
function RUR(const Sum: integer = 0): string;
function EUR(const Sum: integer = 0): string;
/// Конвертация кодировок DOS (OEM 866) <-> ANSI (Windows 1251)
function DosToAnsi(const S: string): string;
function AnsiToDos(const S: string): string;

implementation

function Max(const A, B: integer): integer;
begin
    if A > B then Result := A
    else
        Result := B;
end;

function Min(const A, B: integer): integer;
begin
    if A < B then Result := A
    else
        Result := B;
end;

function InBound(const V, A, B: integer): boolean;
begin
    Result := (V >= Min(A, B)) and (V <= Max(A, B));
end;

function InBoundEx(const V, A, B: integer): boolean;
begin
    Result := (V > Min(A, B)) and (V < Max(A, B));
end;

function InIndex(const AIndex: integer; const ADynArray:
    TIntegerDynArray): boolean;
begin
    Result := InBound(AIndex, Low(ADynArray), High(ADynArray));
end;

function InIndex(const AIndex: integer; const ADynArray:
    TProductDynArray): boolean;
begin
    Result := InBound(AIndex, Low(ADynArray), High(ADynArray));
end;

function InIndex(const AIndex: integer; const ADynArray:
    TCartDynArray): boolean;
begin
    Result := InBound(AIndex, Low(ADynArray), High(ADynArray));

end;

function LZ(const V: integer; Width: word): string;
begin
    if V < 0 then Result := '-' + LZ(-V, Max(Width - 1, 1))
    else begin
        Result := IntToStr(V);
        while Length(Result) < Width do Result := '0' + Result;
    end;

end;

function SI0(const S: string): integer;
var
    i, code              : integer;
    t                    : string;
begin
    t := '';
    for i := 1 to Length(S) do
        if S[i] in ['0'..'9'] then t := t + S[i];
    if t = '' then Result := 0
    else begin
        Val(t, Result, code);
        if code <> 0 then Result := 0;
    end;
end;

function Trim(const S: string): string;
var
    Ofs, Len             : integer;
begin
    Len := Length(S);
    while (Len > 0) and (S[Len] in C_WhiteSpace) do
        Dec(Len);
    Ofs := 1;
    while (Ofs <= Len) and (S[Ofs] in C_WhiteSpace) do
        Inc(Ofs);
    Result := Copy(S, Ofs, 1 + Len - Ofs);
end;

{   TrimLeft returns a copy of S with all blank characters on the left stripped off  }

function TrimLeft(const S: string): string;
var
    i, l                 : integer;
begin
    l := Length(S);
    i := 1;
    while (i <= l) and (S[i] in C_WhiteSpace) do
        Inc(i);
    Result := Copy(S, i, l);
end;

{   TrimRight returns a copy of S with all blank characters on the right stripped off  }

function TrimRight(const S: string): string;
var
    l                    : integer;
begin
    l := Length(S);
    while (l > 0) and (S[l] in C_WhiteSpace) do
        Dec(l);
    Result := Copy(S, 1, l);
end;

function RUR(const Sum: integer = 0): string;
begin                                   //в‚¬в‚ЅВЈв‚ё
    Result := 'руб';
    if Sum <> 0 then Result := LZ(Sum) + Result;
end;

function EUR(const Sum: integer = 0): string;
begin                                   //в‚¬в‚ЅВЈв‚ё
    Result := 'евро';
    if Sum <> 0 then Result := LZ(Sum) + Result;
end;

function TENGE(const Sum: integer = 0): string;
begin
    Result := 'тг';
    if Sum <> 0 then Result := LZ(Sum) + Result;
end;

function DosToAnsi(const S: string): string;
begin
    if S <> '' then begin
        SetLength(Result, Length(S));
        OemToCharBuff(PChar(S), PChar(Result), Length(S));
    end else
        Result := '';
end;

function AnsiToDos(const S: string): string;
begin
    if S <> '' then begin
        SetLength(Result, Length(S));
        CharToOemBuff(PChar(S), PChar(Result), Length(S));
    end else
        Result := '';
end;
end.

