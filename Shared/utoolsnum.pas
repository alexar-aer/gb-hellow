/// Numeric / array helpers (shared)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uToolsNum;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    Classes,
    SysUtils,
    uConsts,
    uTypes;

function Max(const A, B: Integer): Integer; overload;
function Min(const A, B: Integer): Integer; overload;
function InBound(const V, A, B: Integer): Boolean; overload;
function InBoundEx(const V, A, B: Integer): Boolean; overload;
function Max(const A, B: TValue): TValue; overload;
function Min(const A, B: TValue): TValue; overload;
function InBound(const V, A, B: TValue): Boolean; overload;
function InBoundEx(const V, A, B: TValue): Boolean; overload;

function InIndex(const AIndex: Integer; const Arr: TIntegerDynArray):
    Boolean; overload;
function InIndex(const AIndex: Integer; const Arr: TStringListDynArray):
    Boolean; overload;
function InIndex(const AIndex: Integer; const Arr: TGoodsItemDynArray):
    Boolean; overload;
function InIndex(const AIndex: Integer; const Arr: TValueDynArray):
    Boolean; overload;
function InIndex(const AIndex: Integer; const AList: TStringList):
    Boolean; overload;
procedure FillDynArray(var Arr: TIntegerDynArray;
    const AVal: Integer = C_DEFAULT); overload;
procedure FillDynArray(var Arr: TFieldMapping;
    const AVal: Integer = C_DEFAULT); overload;
procedure FillDynArray(var Arr: TFieldMapping;
    const AVal: TValue = C_DEFAULT); overload;
procedure FillDynArray(var Arr: array of Boolean; const AVal: Boolean
    = False); overload;

implementation

function Max(const A, B: Integer): Integer;
begin
    if A > B then Result := A else Result := B;
end;

function Min(const A, B: Integer): Integer;
begin
    if A < B then Result := A else Result := B;
end;

function InBound(const V, A, B: Integer): Boolean;
begin
    Result := (V >= Min(A, B)) and (V <= Max(A, B));
end;

function InBoundEx(const V, A, B: Integer): Boolean;
begin
    Result := (V > Min(A, B)) and (V < Max(A, B));
end;

function Max(const A, B: TValue): TValue; overload;
begin
    if A > B then Result := A else Result := B;
end;

function Min(const A, B: TValue): TValue; overload;
begin
    if A < B then Result := A else Result := B;
end;

function InBound(const V, A, B: TValue): Boolean; overload;
begin
    Result := (V >= Min(A, B)) and (V <= Max(A, B));
end;

function InBoundEx(const V, A, B: TValue): Boolean; overload;
begin
    Result := (V > Min(A, B)) and (V < Max(A, B));
end;

function InIndex(const AIndex: Integer; const Arr: TIntegerDynArray):
    Boolean;
begin
    Result := (Length(Arr) > 0) and InBound(AIndex, Low(Arr),
        High(Arr));
end;

function InIndex(const AIndex: Integer; const Arr: TStringListDynArray):
    Boolean;
begin
    Result := (Length(Arr) > 0) and InBound(AIndex, Low(Arr),
        High(Arr));
end;

function InIndex(const AIndex: Integer; const Arr: TGoodsItemDynArray):
    Boolean;
begin
    Result := (Length(Arr) > 0) and InBound(AIndex, Low(Arr),
        High(Arr));
end;

function InIndex(const AIndex: Integer; const Arr: TValueDynArray):
    Boolean; overload;
begin
    Result := (Length(Arr) > 0) and InBound(AIndex, Low(Arr),
        High(Arr));
end;

function InIndex(const AIndex: Integer; const AList: TStringList):
    Boolean; overload;
begin
    Result := (AIndex >= 0) and (AList <> nil)
        and (AIndex < Alist.Count);
end;

procedure FillDynArray(var Arr: TIntegerDynArray;
    const AVal: Integer = C_DEFAULT);
var
    i                    : Integer;
begin
    for i := Low(Arr) to High(Arr) do Arr[i] := AVal;
end;

procedure FillDynArray(var Arr: TFieldMapping;
    const AVal: Integer = C_DEFAULT);
var
    i                    : Integer;
begin
    for i := Low(Arr) to High(Arr) do Arr[i] := AVal;
end;

procedure FillDynArray(var Arr: TFieldMapping;
    const AVal: TValue = C_DEFAULT); overload;
var
    i                    : Integer;
begin
    for i := Low(Arr) to High(Arr) do Arr[i] := AVal;
end;

procedure FillDynArray(var Arr: array of Boolean;
    const AVal: Boolean = False);
var
    i                    : Integer;
begin
    for i := Low(Arr) to High(Arr) do Arr[i] := AVal;
end;

end.

