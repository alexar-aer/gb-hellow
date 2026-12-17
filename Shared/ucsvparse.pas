/// CSV parsing / mapping (shared, pure)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uCSVparse;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    /// 2 Common uses:
    Classes,
    SysUtils,

    /// 5 Project uses:
    uConsts,
    uTypes,
    uToolsNum,
    uToolsStr,
    uConfig,
    uCalc;

function Explode(const S: string; var List: TStringList;
    const Delim: Char = ';'): Boolean;
function ParseMappingString(var S: string; var Mapping:
    TFieldMapping): Boolean;
function CreateCSVRow(const List: TStringList): string;
function GetRowProduct(const Pr: TProduct): string;
function MapAndCreateProduct(const Cols: TStringList;
    const Mapping: TFieldMapping): TProduct;
procedure ExportProductComment(const Pr: TProduct; const Cols:
    TStringList; const ForcedSave: Boolean = False);
function CommentText(const AComment: string): string;
function GetExtra(const AComment, AKey, ADef: string): string;
function SetExtra(const AComment, AKey, AValue: string): string;
function BuildComment(const AText: string; const Pr: TProduct; ARate:
    Int64): string;
function ProductRow(const Pr: TProduct; ARate: Int64): string;
function GetStock(const Pr: TProduct): Int64;
procedure SetStock(var Pr: TProduct; const AValue: Int64);

implementation
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
uses
    uProdComment;

function Explode(const S: string; var List: TStringList; const Delim:
    Char): Boolean;
var
    i, start, len        : Integer;
begin
    Result := False;
    len := Length(S);
    if (len > 0) and (List <> nil) then begin
        start := 1;
        for i := 1 to len do
            if S[i] = Delim then begin
                List.Add(Copy(S, start, i - start));
                start := i + 1;
            end;
        List.Add(Copy(S, start, len - start + 1));
        Result := True;
    end;
end;

function ParseMappingString(var S: string; var Mapping:
    TFieldMapping): Boolean;
var
    i, p, code, value    : Integer;
    tmp, item            : string;
begin
    Result := False;
    FillDynArray(Mapping, -1);
    tmp := S + ';';
    i := 0;
    p := Pos(';', tmp);
    while (p > 0) and (i < Length(Mapping)) do begin
        item := Trim(Copy(tmp, 1, p - 1));
        if item = '' then value := -1
        else begin
            Val(item, value, code);
            if code <> 0 then value := -1 else Result := True;
        end;
        Mapping[i] := value;
        tmp := Copy(tmp, p + 1, Length(tmp));
        p := Pos(';', tmp);
        Inc(i);
    end;
end;

function CreateCSVRow(const List: TStringList): string;
begin
    Result := '';
    if (List <> nil) and (List.Count > 0) then begin
        //List.StrictDelimiter := True;
        List.Delimiter := CSV_SEPARATOR;
        Result := List.DelimitedText;
    end;
end;

function GetRowProduct(const Pr: TProduct): string;

    procedure AddS(const S: string; Mult: Integer = 1);
    begin
        Result := Result + CSV_SEPARATOR + MaxSymbols(S, C_StringMaxLen
            * Mult);
    end;

begin
    Result := MaxSymbols(Pr.Group, C_StringMaxLen * 4);
    AddS(Pr.Articule);
    AddS(Pr.Name, 5);
    AddS(Pr.Weight);
    AddS(LZ100(Pr.PackValue100));
    AddS(LZ100(Pr.Weight100));
    AddS(LZ(Pr.PriceBuy, 1));
    AddS(LZ(Pr.PriceRetail, 1));
    AddS(LZ100(Pr.Wholesale100));
    //AddS(Pr.URL, 10);
    AddS(Pr.Comment, 10);
end;

function MapAndCreateProduct(const Cols: TStringList;
    const Mapping: TFieldMapping): TProduct;

    function GetCol(AIdx: Integer): string;
    begin
        if (AIdx >= 0) and (AIdx < Cols.Count) then
            Result := Trim(Cols[AIdx]) else Result := '';
    end;

begin
    Result := EmptyProduct;
    Result.Group := MaxSymbols(GetCol(Mapping[COL_GROUP]), 4 *
        C_StringMaxLen);
    Result.Articule := MaxSymbols(GetCol(Mapping[COL_ARTICULE]));
    Result.Name := MaxSymbols(GetCol(Mapping[COL_NAME]), 5 *
        C_StringMaxLen);
    Result.Weight := MaxSymbols(GetCol(Mapping[COL_WEIGHT]));
    Result.PriceRetail := SI0(GetCol(Mapping[COL_RETAIL]), TValue(0));
    Result.PriceBuy := SI0(GetCol(Mapping[COL_BUY]), TValue(0));
    Result.Wholesale100 := SI100(GetCol(Mapping[COL_WHOLESALE]));
    Result.PackValue100 := SI100(GetCol(Mapping[COL_PACKVALUE]));
    //Result.Barcode := MaxSymbols(GetCol(Mapping[COL_BARCODE]));

//    Result.URL := MaxSymbols(FilterSafeURL(GetCol(Mapping[COL_URL])),
//        10 * C_StringMaxLen);
//    if Result.URL = '' then
//        Result.URL := MaxSymbols(CSV_URL_PREFIX + Result.Article, 10 *
//            C_StringMaxLen);
    Result.Comment := GetCol(Mapping[COL_COMMENT]);
    //    Result.PackQty := GetCommentInt(Result.Comment, C_X_PACK,
    //        Result.PackQty);
end;

procedure ExportProductComment(const Pr: TProduct; const Cols:
    TStringList; const ForcedSave: Boolean = False);
var
    sl                   : TStringList;
    i                    : Integer;
    fname                : string;
begin
    fname := Config.PathComments + Pr.Articule + '.txt';
    if ForcedSave or not FileExists(fname) then begin  /// only missing files, not every load
        sl := TStringList.Create;
        try
            sl.Add(FormatProduct(Pr));
            for i := COL_COMMENT to Cols.Count - 1 do
                sl.Add(Cols[i]);        //Copy comments
            sl.SaveToFile(fname);
        finally
            sl.Free;
        end;                            //finally try TStringList
    end;                                //if ForcedSave
end;

function CommentText(const AComment: string): string;
var
    p                    : Integer;
begin
    p := Pos(CSV_SEPARATOR, AComment);
    if p > 0 then Result := Trim(Copy(AComment, 1, p - 1))
    else Result := Trim(AComment);
end;

function GetExtra(const AComment, AKey, ADef: string): string;
var
    i, p                 : Integer;
    part, pre            : string;
begin
    Result := ADef;
    pre := LowerCase(AKey) + '=';
    i := 1;
    while i <= Length(AComment) do begin
        p := i;
        while (p <= Length(AComment)) and (AComment[p] <>
            CSV_SEPARATOR) do Inc(p);
        part := Trim(Copy(AComment, i, p - i));
        if Pos(pre, LowerCase(part)) = 1 then begin
            Result := Copy(part, Length(pre) + 1, Length(part));
            Exit;
        end;
        i := p + 1;
    end;
end;

function SetExtra(const AComment, AKey, AValue: string): string;
var
    i, p                 : Integer;
    part, pre            : string;
    done                 : Boolean;
begin
    Result := '';
    pre := LowerCase(AKey) + '=';
    done := False;
    i := 1;
    while i <= Length(AComment) do begin
        p := i;
        while (p <= Length(AComment)) and (AComment[p] <>
            CSV_SEPARATOR) do Inc(p);
        part := Trim(Copy(AComment, i, p - i));
        if Pos(pre, LowerCase(part)) = 1 then begin
            part := AKey + '=' + AValue;
            done := True;
        end;
        if part <> '' then begin
            if Result <> '' then Result := Result + CSV_SEPARATOR;
            Result := Result + part;
        end;
        i := p + 1;
    end;
    if not done then begin
        if Result <> '' then Result := Result + CSV_SEPARATOR;
        Result := Result + AKey + '=' + AValue;
    end;
end;

function BuildComment(const AText: string; const Pr: TProduct; ARate:
    Int64): string;
begin
    Result := AText;
    //Result := SetExtra(Result, C_X_PACK, LZ(Pr.PackQty, 1));
    Result := SetExtra(Result, C_X_STOCK, LZ(GetStock(Pr), 1));
    Result := SetExtra(Result, C_X_RATE10000, LZ(ARate, 1));
    Result := SetExtra(Result, C_X_RUB_RETAIL,
        LZ(ConvertToRub(Pr.PriceRetail, ARate), 1));
    Result := SetExtra(Result, C_X_RUB_BUY,
        LZ(ConvertToRub(Pr.PriceBuy, ARate), 1));
    Result := SetExtra(Result, C_X_WHOLESALE,
        LZ(ConvertToRub(Pr.Wholesale100 div 100, ARate), 1));
end;

function ProductRow(const Pr: TProduct; ARate: Int64): string;
var
    S                    : string;
begin
    S := CSV_SEPARATOR;
    Result := Pr.Group + S + Pr.Articule + S + Pr.Name + S +
        Pr.Weight + S +
        LZ(Pr.PriceRetail, 1) + S + LZ(Pr.PriceBuy, 1) + S +
        LZ100(Pr.Wholesale100) + S + LZ100(Pr.PackValue100) + S +
        //Pr.Barcode + S + Pr.URL + S +
        BuildComment(CommentText(Pr.Comment), Pr, ARate);
end;

function GetStock(const Pr: TProduct): Int64;
begin
    Result := SI0(GetExtra(Pr.Comment, C_X_STOCK, '0'), 0);
end;

procedure SetStock(var Pr: TProduct; const AValue: Int64);
begin
    /// SetExtra сохраняет свободный текст и прочие extras
    Pr.Comment := SetExtra(Pr.Comment, C_X_STOCK, LZ(AValue, 1));
end;
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
end.

