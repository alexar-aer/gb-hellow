{$A8,B-,C+,D+,E-,F-,G+,H+,I+,J+,K-,L+,M-,N+,O+,P+,Q+,R+,S-,T+,U-,V+,W-,X+,Y+,Z1}
{$MINSTACKSIZE $00004000}
{$MAXSTACKSIZE $00100000}
{$IMAGEBASE $00400000}
{$APPTYPE GUI}
{$WARN SYMBOL_DEPRECATED ON}
{$WARN SYMBOL_LIBRARY ON}
{$WARN SYMBOL_PLATFORM ON}
{$WARN UNIT_LIBRARY ON}
{$WARN UNIT_PLATFORM ON}
{$WARN UNIT_DEPRECATED ON}
{$WARN HRESULT_COMPAT ON}
{$WARN HIDING_MEMBER ON}
{$WARN HIDDEN_VIRTUAL ON}
{$WARN GARBAGE ON}
{$WARN BOUNDS_ERROR ON}
{$WARN ZERO_NIL_COMPAT ON}
{$WARN STRING_CONST_TRUNCED ON}
{$WARN FOR_LOOP_VAR_VARPAR ON}
{$WARN TYPED_CONST_VARPAR ON}
{$WARN ASG_TO_TYPED_CONST ON}
{$WARN CASE_LABEL_RANGE ON}
{$WARN FOR_VARIABLE ON}
{$WARN CONSTRUCTING_ABSTRACT ON}
{$WARN COMPARISON_FALSE ON}
{$WARN COMPARISON_TRUE ON}
{$WARN COMPARING_SIGNED_UNSIGNED ON}
{$WARN COMBINING_SIGNED_UNSIGNED ON}
{$WARN UNSUPPORTED_CONSTRUCT ON}
{$WARN FILE_OPEN ON}
{$WARN FILE_OPEN_UNITSRC ON}
{$WARN BAD_GLOBAL_SYMBOL ON}
{$WARN DUPLICATE_CTOR_DTOR ON}
{$WARN INVALID_DIRECTIVE ON}
{$WARN PACKAGE_NO_LINK ON}
{$WARN PACKAGED_THREADVAR ON}
{$WARN IMPLICIT_IMPORT ON}
{$WARN HPPEMIT_IGNORED ON}
{$WARN NO_RETVAL ON}
{$WARN USE_BEFORE_DEF ON}
{$WARN FOR_LOOP_VAR_UNDEF ON}
{$WARN UNIT_NAME_MISMATCH ON}
{$WARN NO_CFG_FILE_FOUND ON}
{$WARN MESSAGE_DIRECTIVE ON}
{$WARN IMPLICIT_VARIANTS ON}
{$WARN UNICODE_TO_LOCALE ON}
{$WARN LOCALE_TO_UNICODE ON}
{$WARN IMAGEBASE_MULTIPLE ON}
{$WARN SUSPICIOUS_TYPECAST ON}
{$WARN PRIVATE_PROPACCESSOR ON}
{$WARN UNSAFE_TYPE OFF}
{$WARN UNSAFE_CODE OFF}
{$WARN UNSAFE_CAST OFF}
unit uTools;

interface

uses
    Classes,
    Windows,
    SysUtils,
    uConsts,
    uTypes;

function Max(const A, B: integer): integer;overload;
function Min(const A, B: integer): integer;overload;
function InBound(const V, A, B: integer): boolean;overload;
function InBoundEx(const V, A, B: integer): boolean;overload;
function InIndex(const AIndex: integer; const ADynArray:
    TIntegerDynArray): boolean;
overload;
function InIndex(const AIndex: integer; const ADynArray:
    TProductDynArray): boolean;
overload;
function InIndex(const AIndex: integer; const ADynArray:
    TCartDynArray): boolean;
overload;
function LZ(const V: integer; Width: word = 2): string;overload;
function SI0(const S: string): integer;overload; // SI0 = StrToIntDef0
function Trim(const S: string): string;
function TrimLeft(const S: string): string;
function TrimRight(const S: string): string;
function TENGE(const Sum: int64 = 0): string;
function RUR(const Sum: int64 = 0): string;
function EUR(const Sum: int64 = 0): string;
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

function RUR(const Sum: int64 = 0): string;
begin                                   //в‚¬в‚ЅВЈв‚ё
    Result := 'руб';
    if Sum <> 0 then Result := LZ(Sum) + Result;
end;

function EUR(const Sum: int64 = 0): string;
begin                                   //в‚¬в‚ЅВЈв‚ё
    Result := 'евро';
    if Sum <> 0 then Result := LZ(Sum) + Result;
end;

function TENGE(const Sum: int64 = 0): string;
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

