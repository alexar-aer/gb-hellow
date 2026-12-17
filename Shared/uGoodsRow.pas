/// CSV row <-> TStringList Key=Value (goods + comment + web prices)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.11  Shared                             //
//      Copyright (C) 2026 Home Computres Inc.                        //
// Stats: code=156 procs=11 consts=20
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uGoodsRow;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    /// 2 Common uses:
    Classes,
    SysUtils,
    /// 3 Project uses:
    uConsts,
    uTypes,
    uToolsStr,
    uCalc;

/// 3 Standard TStringList tools
function NewKV: TStringList;
function SplitLines(const S: string; Sep: Char): TStringList;
function IsKeyChars(const S: string): Boolean;

/// 5 goods.csv Converting row <-> KV and parsing
function RowToKV(const ARow: string): TStringList;
function KVToRow(AKV: TStringList): string;
function IsCoreKey(const AKey: string): Boolean;
function CommentOf(AKV: TStringList): string;
function GetProductFromSL(const AKV: TStringList): TProduct;
function GetProductSL(const AProd: TProduct; ASL: TStringList):
    Boolean;

/// 3 web prices row <-> KV + scalar
function WebRowOf(AKV: TStringList; ARate: Int64): string;
function WebRowToKV(const ARow: string): TStringList;
function KVInt(AKV: TStringList; const AKey: string;
    ADef: Integer = 0): Integer;

implementation // ==== ==== ==== ==== IMPLEMENTATION ==== ==== ==== ====

function NewKV: TStringList;
begin
    Result := TStringList.Create;
    Result.CaseSensitive := False;
    Result.Sorted := True;
end;                                    //func

function SplitLines(const S: string; Sep: Char): TStringList;
begin
    /// ??????????? ????????: ';' -> CRLF -> Text (?????? ??????? ?????)
    Result := TStringList.Create;
    Result.Text := StringReplace(S, Sep, CRLF, [rfReplaceAll]);
end;                                    //func

function IsKeyChars(const S: string): Boolean;
var
    i                    : Integer;
begin
    Result := S <> '';
    for i := 1 to Length(S) do
        if not (S[i] in ['A'..'Z', 'a'..'z', '0'..'9', '_']) then begin
            Result := False;
            Exit;
        end;
end;                                    //func

function IsCoreKey(const AKey: string): Boolean;
begin
    Result := Pos('|' + LowerCase(AKey) + '|', C_CORE_KEYS) > 0;
end;                                    //func

function GetCol(ALines: TStringList; AIndex: Integer): string;
begin
    if (AIndex >= 0) and (AIndex < ALines.Count) then
        Result := Trim(ALines[AIndex])
    else
        Result := '';
end;                                    //local

function KVInt(AKV: TStringList; const AKey: string;
    ADef: Integer): Integer;
begin
    Result := SI0(AKV.Values[AKey], ADef);
end;                                    //func

function RowToKV(const ARow: string): TStringList;
var
    cols, segs           : TStringList;
    i, p                 : Integer;
    s                    : string;
begin
    Result := NewKV;
    cols := SplitLines(ARow, CSV_SEPARATOR);
    try
        Result.Values[C_X_GROUP] := GetCol(cols, COL_GROUP);
        Result.Values[C_X_ARTICULE] := GetCol(cols, COL_ARTICULE);
        Result.Values[C_X_NAME] := GetCol(cols, COL_NAME);
        Result.Values[C_X_WEIGHT] := GetCol(cols, COL_WEIGHT);
        Result.Values[C_X_RETAIL] :=
            LZ(SI0(GetCol(cols, COL_RETAIL), TValue(0)), 1);
        Result.Values[C_X_BUY] := LZ(SI0(GetCol(cols, COL_BUY),
            TValue(0)), 1);
        Result.Values[C_X_WHOLESALE] :=
            LZ(SI100(GetCol(cols, COL_WHOLESALE)), 1); /// N100
        Result.Values[C_X_PACKVALUE] :=
            LZ(SI100(GetCol(cols, COL_PACKVALUE)), 1); /// N100
        Result.Values[C_X_URL] := CSV_URL_PREFIX
            + Result.Values[C_X_ARTICULE];

        /// Extract from Comments all eXtras 'Key=Value':
        segs := SplitLines(GetCol(cols, COL_COMMENT), C_X_SEP);
        try
            for i := 0 to segs.Count - 1 do begin
                s := Trim(segs[i]);
                if s = '' then Continue;
                p := Pos('=', s);
                if (p > 1) and IsKeyChars(Copy(s, 1, p - 1)) then
                    Result.Add(s)
                else
                    Result.Values[C_X_TEXT] := Result.Values[C_X_TEXT]
                        + C_X_SEP + s;
            end;
        finally
            segs.Free;
        end;
        if Result.Values[C_X_PACK] = '' then
            Result.Values[C_X_PACK] := '1';
    finally
        cols.Free;
    end;
end;                                    //func

function CommentOf(AKV: TStringList): string;
var
    i                    : Integer;
    k                    : string;
begin
    Result := AKV.Values[C_X_TEXT];
    for i := 0 to AKV.Count - 1 do begin
        k := AKV.Names[i];
        if (k <> '') and not IsCoreKey(k) then
            Result := Result + CSV_SEPARATOR + AKV[i]; /// 'Pack=12'
    end;
end;                                    //func

function GetProductFromSL(const AKV: TStringList): TProduct;
begin
    with Result do begin
        Articule := MaxSymbols(AKV.Values[C_X_ARTICULE],
            C_StringMaxLen);
        Group := MaxSymbols(AKV.Values[C_X_GROUP], 4 *
            C_StringMaxLen);
        Name := MaxSymbols(AKV.Values[C_X_NAME], 5 * C_StringMaxLen);
        Weight := MaxSymbols(AKV.Values[C_X_WEIGHT], C_StringMaxLen);
        PriceRetail := KVInt(AKV, C_X_RETAIL);
        PriceBuy := KVInt(AKV, C_X_BUY);
        Wholesale100 := KVInt(AKV, C_X_WHOLESALE);
        PackValue100 := KVInt(AKV, C_X_PACKVALUE);
        Comment := CommentOf(AKV);
        //        Comment := Comment + AKV.Values[C_X_TEXT];
        //        Comment := Comment+MaxSymbols(AKV.Values[C_X_URL], 10 * C_StringMaxLen);
    end;                                //with Result
end;                                    //func

function GetProductSL(const AProd: TProduct; ASL: TStringList):
    Boolean;
const
    KVS                  = C_KEY_VALUE_SEPARATOR;
begin
    if ASL = nil then
        ASL := TStringList.Create
    else
        ASL.Clear;
    with AProd, ASL do begin
        Duplicates := dupIgnore;
        CaseSensitive := False;
        Delimiter := CSV_SEPARATOR;
        Add(C_X_ARTICULE + KVS + Articule);
        Add(C_X_GROUP + KVS + Group);
    end;                                //with
end;

function KVToRow(AKV: TStringList): string;
var
    S                    : string;
begin
    S := CSV_SEPARATOR;
    Result :=
        MaxSymbols(AKV.Values[C_X_GROUP], 4 * C_StringMaxLen) + S +
        MaxSymbols(AKV.Values[C_X_ARTICULE], C_StringMaxLen) + S +
        MaxSymbols(AKV.Values[C_X_NAME], 5 * C_StringMaxLen) + S +
        MaxSymbols(AKV.Values[C_X_WEIGHT], C_StringMaxLen) + S +
        LZ(KVInt(AKV, C_X_RETAIL), 1) + S +
        LZ(KVInt(AKV, C_X_BUY), 1) + S +
        LZ100(KVInt(AKV, C_X_WHOLESALE)) + S +
        LZ100(KVInt(AKV, C_X_PACKVALUE)) + S +
        AKV.Values[C_X_BARCODE] + S +
        MaxSymbols(AKV.Values[C_X_URL], 10 * C_StringMaxLen) + S +
        CommentOf(AKV);
end;                                    //func

function WebRowOf(AKV: TStringList; ARate: Int64): string;
var
    S                    : string;
begin
    /// ?????? ???????????? + 4 ???? RUB; ??????<=20, ???<=80
    S := CSV_SEPARATOR;
    Result :=
        MaxSymbols(AKV.Values[C_X_GROUP], C_StringMaxLen) + S +
        AKV.Values[C_X_ARTICULE] + S +
        MaxSymbols(AKV.Values[C_X_NAME], C_StringMaxLen * 10) + S +
        LZ(ConvertToRub(KVInt(AKV, C_X_RETAIL), ARate), 1) + S +
        LZ(ConvertToRub(KVInt(AKV, C_X_BUY), ARate), 1) + S +
        LZ(ConvertToRub(KVInt(AKV, C_X_WHOLESALE), ARate), 1) + S +
        LZ(KVInt(AKV, C_X_PACKVALUE), 1);
end;                                    //func

function WebRowToKV(const ARow: string): TStringList;
var
    cols                 : TStringList;
begin
    Result := NewKV;
    cols := SplitLines(ARow, CSV_SEPARATOR);
    try
        Result.Values[C_X_GROUP] := GetCol(cols, 0);
        Result.Values[C_X_ARTICULE] := GetCol(cols, 1);
        Result.Values[C_X_NAME] := GetCol(cols, 2);
        Result.Values[C_X_RETAIL] := GetCol(cols, 3);
        Result.Values[C_X_BUY] := GetCol(cols, 4);
        Result.Values[C_X_WHOLESALE] := GetCol(cols, 5);
        Result.Values[C_X_PACKVALUE] := GetCol(cols, 6);
    finally
        cols.Free;
    end;
end;                                    //func

end. // ==== ==== ==== ==== ==== ==== ==== END. ==== ==== ==== ==== ====

