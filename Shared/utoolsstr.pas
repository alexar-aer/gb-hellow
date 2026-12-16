/// String helpers (shared)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uToolsStr;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}

interface

uses
    /// 1 Commons uses:
    SysUtils,

    /// 3 Project uses:
    uConsts,
    uTypes,
    uToolsNum;

function LZ(const V: Integer; const Width: Word = 2): string;
overload;
function LZ(const V: TValue; const Width: Word = 2): string; overload;
function LZ100(const V: Integer): string; overload;
function LZ100(const V: TValue;
    const MultDecimals: Integer = 100): string; overload;

function SI0(const S: string;
    const DefVal: Integer = 0): Integer; overload;
function SI0(const S: string;
    const DefVal: TValue = 0): TValue; overload;

function SI100(const S: string;
    const MaxDecimals: Word = 2): Integer; overload;
//function SI100(const S: string;
//    const MaxDecimals: Word = 2): TValue; overload;

function Trim(const S: string): string;

function TrimLeft(const S: string): string;

function TrimRight(const S: string): string;

function Spaces(const Count: Integer = 10;
    const Spc: string = C_SPACE): string;

function MaxSymbols(const S: string; MaxLen: Word =
    C_StringMaxLen): string;

function IfThen(const What: Boolean; const IfTrue, IfFalse:
    string): string; overload;

function IfThen(const What: Boolean; const IfTrue, IfFalse:
    Integer): Integer; overload;

function IfThen(const What: Boolean; const IfTrue, IfFalse:
    TValue): TValue; overload;

function TENGE(const Sum: Integer = 0): string;

function RUR(const Sum: Integer = 0): string;

function EUR(const Sum: Integer = 0): string;

function FilterSafeURL(const S: string): string;

function AtRate(const ARatePer10000: Integer): string;

function FormatProduct(const AProduct: TProduct; const
    AIndex: Integer = 0): string;
function IsArticleParam(const ParamS: string): Boolean;

function PadR(const S: string; const W: integer =
    C_StringMaxLen; const Pad: string = C_SPACE): string;
function PadL(const S: string; const W: integer =
    C_StringMaxLen; const Pad: string = C_SPACE): string;
function PadC(const S: string; const W: integer = 81;
    const Pad: string = C_SPACE): string;
procedure SplitStr(const S: string; Sep: char; out Parts:
    TStringListDynArray);
procedure AddUnique(var Arr: TStringListDynArray; const S: string);
procedure AddUniqueArr(var Arr: TStringListDynArray; const AddS:
    TStringListDynArray);

implementation
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====

uses
    ucalc,
    uconfig;

function LZ(const V: Integer; const Width: Word): string;
begin
    if V < 0 then
        Result := '-' + LZ(-V, Max(Width - 1, 1))
    else begin
        Result := IntToStr(V);
        while Length(Result) < Width do
            Result := '0' + Result;
    end;
end;

function LZ100(const V: Integer): string;
begin
    Result := LZ(V div 100) + ',' + LZ(V mod 100);
end;

function LZ(const V: TValue; const Width: Word): string;
begin
    if V < 0 then
        Result := '-' + LZ(-V, Max(Width - 1, 1))
    else begin
        Result := IntToStr(V);
        while Length(Result) < Width do
            Result := '0' + Result;
    end;
end;

function LZ100(const V: TValue; const MultDecimals: Integer = 100):
    string;
begin
    Result := LZ(V div MultDecimals) + ',' + LZ(V mod MultDecimals);
end;

function SI0(const S: string; const DefVal: Integer): Integer;
var
    i, code              : Integer;
    t                    : string;
    FoundNumbers         : Boolean;
begin
    t := '';
    i := 1;
    FoundNumbers := False;
    //Scanning S for integers up to first Space after nums
    while (i < Length(S)) do begin
        if not (S[i] in ['0'..'9']) then begin
            if FoundNumbers then Break else Continue;
        end else begin
            FoundNumbers := True;
            t := t + S[i];
        end;
        Inc(i);
    end;                                //while
    if FoundNumbers and (t <> '') then begin
        Val(t, Result, code);
        if code <> 0 then
            Result := DefVal;
    end else
        Result := DefVal;
end;                                    //func

function SI0(const S: string; const DefVal: TValue): TValue;
var
    i, code              : Integer;
    t                    : string;
    FoundNumbers         : Boolean;
begin
    t := '';
    i := 1;
    FoundNumbers := False;
    //Scanning S for integers up to first Space after nums
    while (i < Length(S)) do begin
        if not (S[i] in ['0'..'9']) then begin
            if FoundNumbers then Break else Continue;
        end else begin
            FoundNumbers := True;
            t := t + S[i];
        end;
        Inc(i);
    end;                                //while
    if FoundNumbers and (t <> '') then begin
        Val(t, Result, code);
        if code <> 0 then
            Result := DefVal;
    end else
        Result := DefVal;
end;                                    //func

function SI100(const S: string;
    const MaxDecimals: Word = 2): Integer;
var
    i, code, DecCount    : Integer;
    t                    : string;
    SeenDot              : Boolean;
begin
    Result := 0;
    t := '';
    DecCount := 0;
    SeenDot := False;
    i := 1;
    while (i <= Length(S)) and (DecCount < MaxDecimals) do begin
        if S[i] in ['0'..'9'] then begin
            t := t + S[i];
            if SeenDot then
                Inc(DecCount);
        end else if S[i] in C_DecimalSeparators then
            SeenDot := True;
        Inc(i);
    end;
    while DecCount < MaxDecimals do begin
        t := t + '0';
        Inc(DecCount);
    end;
    if t <> '' then begin
        Val(t, Result, code);
        if code <> 0 then
            Result := 0;
    end;
end;

function SI100(const S: string;
    const MaxDecimals: Word = 2): TValue; overload;
var
    i, code, DecCount    : Integer;
    t                    : string;
    SeenDot              : Boolean;
begin
    Result := 0;
    t := '';
    DecCount := 0;
    SeenDot := False;
    i := 1;
    while (i <= Length(S)) and (DecCount < MaxDecimals) do begin
        if S[i] in ['0'..'9'] then begin
            t := t + S[i];
            if SeenDot then
                Inc(DecCount);
        end else if S[i] in C_DecimalSeparators then
            SeenDot := True;
        Inc(i);
    end;
    while DecCount < MaxDecimals do begin
        t := t + '0';
        Inc(DecCount);
    end;
    if t <> '' then begin
        Val(t, Result, code);
        if code <> 0 then
            Result := 0;
    end;
end;

function Trim(const S: string): string;
var
    Ofs, Len             : Integer;
begin
    Len := Length(S);
    while (Len > 0) and (S[Len] in C_WhiteSpace) do
        Dec(Len);
    Ofs := 1;
    while (Ofs <= Len) and (S[Ofs] in C_WhiteSpace) do
        Inc(Ofs);
    Result := Copy(S, Ofs, 1 + Len - Ofs);
end;

function TrimLeft(const S: string): string;
var
    i, l                 : Integer;
begin
    l := Length(S);
    i := 1;
    while (i <= l) and (S[i] in C_WhiteSpace) do
        Inc(i);
    Result := Copy(S, i, l);
end;

function TrimRight(const S: string): string;
var
    l                    : Integer;
begin
    l := Length(S);
    while (l > 0) and (S[l] in C_WhiteSpace) do
        Dec(l);
    Result := Copy(S, 1, l);
end;

function Spaces(const Count: Integer = 10;
    const Spc: string = C_SPACE): string;
var
    i                    : Integer;
begin
    Result := '';
    for i := 1 to Count do
        Result := Result + Spc;
end;

function MaxSymbols(const S: string; MaxLen: Word): string;
begin
    if Length(S) > MaxLen then
        Result := Copy(S, 1, MaxLen)
    else
        Result := S;
end;

function IfThen(const What: Boolean; const IfTrue, IfFalse:
    string): string;
begin
    if What then
        Result := IfTrue
    else
        Result := IfFalse;
end;

function IfThen(const What: Boolean; const IfTrue, IfFalse:
    Integer): Integer;
begin
    if What then
        Result := IfTrue
    else
        Result := IfFalse;
end;

function IfThen(const What: Boolean; const IfTrue, IfFalse:
    TValue): TValue;
begin
    if What then
        Result := IfTrue
    else
        Result := IfFalse;
end;

function TENGE(const Sum: Integer): string;
begin
    Result := C_TG;
    if Sum <> 0 then
        Result := LZ(Sum) + Result;
end;

function RUR(const Sum: Integer): string;
begin
    Result := C_RUR;
    if Sum <> 0 then
        Result := LZ(Sum) + Result;
end;

function EUR(const Sum: Integer): string;
begin
    Result := C_EUR;
    if Sum <> 0 then
        Result := LZ(Sum) + Result;
end;

function FilterSafeURL(const S: string): string;
var
    i                    : Integer;
    c                    : Char;
    lowS                 : string;
begin
    Result := '';
    for i := 1 to Length(S) do begin
        c := S[i];
        if c in ['A'..'Z', 'a'..'z', '0'..'9', '-', '.', '_',
            '~', ':', '/', '?', '#', '[', ']', '@', '!', '$',
            '&', '''', '(', ')', '*', '+', ',', ';', '=', '%'] then
            Result := Result + c;
    end;
    lowS := LowerCase(Trim(Result));
    if (Pos('http://', lowS) <> 1) and (Pos('https://', lowS)
        <> 1) then
        Result := '';
end;

function AtRate(const ARatePer10000: Integer): string;
begin
    Result := '@' + LZ100(InverseRate100(ARatePer10000)) + C_TG;
end;

function FormatProduct(const AProduct: TProduct; const
    AIndex: Integer = 0): string;
begin
    Result := Format('(%s) %s [%s] | %d %s / %d %s | %s PV',
        [AProduct.Article, AProduct.Name, AProduct.Weight,
        AProduct.PriceRetail, C_TG, ProductTotalRUR(AProduct,
            Config.RatePer10000), C_RUR,
            LZ100(AProduct.PackValue100)]);
    if AIndex <> 0 then
        Result := Format('[%d] ', [AIndex]) + Result;
end;

function IsArticleParam(const ParamS: string): Boolean;
/// Параметр = код товара: только буквы/цифры, без '/', '-', '=', '&', ';'
var
    i                    : Integer;
begin
    Result := False;
    if (ParamS = '') or (Length(ParamS) > C_StringMaxLen) then Exit;
    if ParamS[1] in ['/', '-'] then Exit;
    i := 1;
    while i <= Length(ParamS) do begin
        if not (ParamS[i] in ['0'..'9', 'A'..'Z', 'a'..'z']) then
            Exit;
        Inc(i);
    end;
    Result := True;
end;

function PadR(const S: string; const W: integer =
    C_StringMaxLen; const Pad: string = C_SPACE): string;
begin
    Result := S + Spaces(W - Length(S), Pad);
end;

function PadL(const S: string; const W: integer =
    C_StringMaxLen; const Pad: string = C_SPACE): string;
begin
    Result := Spaces(W - Length(S), Pad) + S;
end;

function PadC(const S: string; const W: integer = 81;
    const Pad: string = C_SPACE): string;
var
    PadLen               : integer;
begin
    if Length(S) >= W then Result := S
    else begin
        PadLen := (W - Length(S)) div 2;
        Result := Spaces(PadLen, Pad) + IfThen(PadLen * 2 + Length(S)
            < W, S + C_SPACE, S) +
            Spaces(PadLen, Pad);
        if Length(Result) < W then Result := Result + Pad;
    end;
end;

procedure SplitStr(const S: string; Sep: char;
    var Parts: TStringListDynArray);
begin
    SetLength(Parts, Length(Parts) + 1);
    Parts[High(Parts)] := TStringList.Create;
    with Parts[High(Parts)] do begin
        Delimitter := Sep;
        DelimitedText := S;
    end;                                //with
end;

procedure AddUnique(var AStringList: TStringListDynArray; const S:
    string);
begin
    if AStingList.IndexOf(S) = -1 then
        AStringList.Add(S);
end;

procedure AddUniqueArr(var Arr: TStringListDynArray;
    const AddS: TStringListDynArray);
var
    i               : integer;
begin
    SetLength(Arr, Arr.Count);
    for i := 0 to High(AddS) do begin
        Arr[i] := TStringList.Create;
        Arr[i].Delimitter := CSV_SEPARATOR;
        Arr[i].AddStrings(AddS[i]);
    end;
end;

// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
end.

