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
function CommentOf(const AKV: TStringList): string;
function GetProductFromSL(const AKV: TStringList):TProduct;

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
    Result := Pos('|' + LowerCase(AKey) + '|', C_CORE) > 0;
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
        Result.Values[GK_GROUP] := GetCol(cols, COL_GROUP);
        Result.Values[GK_ARTICLE] := GetCol(cols, COL_ARTICLE);
        Result.Values[GK_NAME] := GetCol(cols, COL_NAME);
        Result.Values[GK_WEIGHT] := GetCol(cols, COL_WEIGHT);
        Result.Values[GK_RETAIL] :=
            LZ(SI0(GetCol(cols, COL_RETAIL)), 1);
        Result.Values[GK_BUY] := LZ(SI0(GetCol(cols, COL_BUY)), 1);
        Result.Values[GK_WS100] :=
            LZ(SI100(GetCol(cols, COL_WHOLESALE)), 1); /// N100
        Result.Values[GK_PV100] :=
            LZ(SI100(GetCol(cols, COL_PV)), 1); /// N100
        Result.Values[GK_BARCODE] := GetCol(cols, COL_BARCODE);
        Result.Values[GK_URL] :=
            FilterSafeURL(GetCol(cols, COL_URL));
        if Result.Values[GK_URL] = '' then
            Result.Values[GK_URL] :=
                CSV_URL_PREFIX + Result.Values[GK_ARTICLE];
        /// ??????? 10: ????????? ????? + extras 'Key=Value'
        segs := SplitLines(GetCol(cols, COL_COMMENT), CSV_SEPARATOR);
        try
            for i := 0 to segs.Count - 1 do begin
                s := Trim(segs[i]);
                if s = '' then Continue;
                p := Pos('=', s);
                if (p > 1) and IsKeyChars(Copy(s, 1, p - 1)) then
                    Result.Add(s)
                else if Result.Values[GK_TEXT] = '' then
                    Result.Values[GK_TEXT] := s;
            end;
        finally
            segs.Free;
        end;
        if Result.Values[GK_PACK] = '' then
            Result.Values[GK_PACK] := '1';
    finally
        cols.Free;
    end;
end;                                    //func

function CommentOf(AKV: TStringList): string;
var
    i                    : Integer;
    k                    : string;
begin
    Result := AKV.Values[GK_TEXT];
    for i := 0 to AKV.Count - 1 do begin
        k := AKV.Names[i];
        if (k <> '') and not IsCoreKey(k) then
            Result := Result + CSV_SEPARATOR + AKV[i]; /// 'Pack=12'
    end;
end;                                    //func

function GetProductFromSL(const AKV: TStringList):TProduct;
begin
    with Result do begin
        Articule := MaxSymbols()
    end;//with Result
end;//func
function KVToRow(AKV: TStringList): string;
var
    S                    : string;
begin
    S := CSV_SEPARATOR;
    Result :=
        MaxSymbols(AKV.Values[GK_GROUP], 4 * C_StringMaxLen) + S +
        MaxSymbols(AKV.Values[GK_ARTICLE], C_StringMaxLen) + S +
        MaxSymbols(AKV.Values[GK_NAME], 5 * C_StringMaxLen) + S +
        MaxSymbols(AKV.Values[GK_WEIGHT], C_StringMaxLen) + S +
        LZ(KVInt(AKV, GK_RETAIL), 1) + S +
        LZ(KVInt(AKV, GK_BUY), 1) + S +
        LZ100(KVInt(AKV, GK_WS100)) + S +
        LZ100(KVInt(AKV, GK_PV100)) + S +
        AKV.Values[GK_BARCODE] + S +
        MaxSymbols(AKV.Values[GK_URL], 10 * C_StringMaxLen) + S +
        CommentOf(AKV);
end;                                    //func

function WebRowOf(AKV: TStringList; ARate: Int64): string;
var
    S                    : string;
begin
    /// ?????? ???????????? + 4 ???? RUB; ??????<=20, ???<=80
    S := CSV_SEPARATOR;
    Result :=
        MaxSymbols(AKV.Values[GK_GROUP], C_StringMaxLen) + S +
        AKV.Values[GK_ARTICLE] + S +
        MaxSymbols(AKV.Values[GK_NAME], C_NAME_WEB_MAX) + S +
        LZ(ConvertToRub(KVInt(AKV, GK_RETAIL), ARate), 1) + S +
        LZ(ConvertToRub(KVInt(AKV, GK_BUY), ARate), 1) + S +
        LZ(ConvertToRub(KVInt(AKV, GK_WS100), ARate), 1) + S +
        LZ(KVInt(AKV, GK_PV100), 1);
end;                                    //func

function WebRowToKV(const ARow: string): TStringList;
var
    cols                 : TStringList;
begin
    Result := NewKV;
    cols := SplitLines(ARow, CSV_SEPARATOR);
    try
        Result.Values[GK_GROUP] := GetCol(cols, 0);
        Result.Values[GK_ARTICLE] := GetCol(cols, 1);
        Result.Values[GK_NAME] := GetCol(cols, 2);
        Result.Values[WK_RETAIL] := GetCol(cols, 3);
        Result.Values[WK_BUY] := GetCol(cols, 4);
        Result.Values[WK_WS100] := GetCol(cols, 5);
        Result.Values[WK_PV100] := GetCol(cols, 6);
    finally
        cols.Free;
    end;
end;                                    //func

end. // ==== ==== ==== ==== ==== ==== ==== END. ==== ==== ==== ==== ====

