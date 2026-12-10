/// Implements price edit service: RunEdit - upsert product into CSV
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.07                                       //
//      Copyright (C) 2026 Home Computres Inc.                          //
// Stats: lines=221 code=163 procs=8
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uSvcEdit;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    /// Common uses:
    SysUtils,
    Classes,

    /// Project uses:
    uConsts,
    uTypes,
    uToolsNum,
    uToolsStr,
    uConfig,
    uCalc,
    uCSVdriver,
    uCSVparse,
    uSvcOut,
    uProdComment;

function UrlDecode(const S: string): string; //func
function ParsePost(const AData: string; AList: TStrings): Boolean;  //func
function IsArticleParam(const AArg: string): Boolean; //func
function ProductFromPost(const AData: string;
    out AProd: TProduct): Boolean;      //func
function ProductFromRow(const ARow: string;
    out AProd: TProduct): Boolean;      //func
function UpsertProduct(var AProducts: TProductDynArray;
    const AProd: TProduct): Integer;    //func
procedure SaveGoods(const AFileName: string;
    const AProducts: TProductDynArray); //proc
function RunEdit(const AData: string; AClient: Int64;
    AOut: TStrings): Integer;           //func

implementation

const
    C_GOODS_PREFIX       = 'goods_';    //client overlay file prefix
    C_GOODS_EXT          = '.csv';      //client overlay file ext

function UrlDecode(const S: string): string; //func
var
    i, code              : Integer;
    ch                   : Char;
begin
    Result := '';
    i := 1;
    while i <= Length(S) do begin
        ch := S[i];
        if (ch = '%') and (i + 2 <= Length(S)) then begin
            code := StrToIntDef('$' + Copy(S, i + 1, 2), -1);
            if code >= 0 then begin
                Result := Result + Chr(code);
                Inc(i, 3);
            end else begin
                Result := Result + ch;
                Inc(i);
            end;
        end else if ch = '+' then begin
            Result := Result + ' ';
            Inc(i);
        end else begin
            Result := Result + ch;
            Inc(i);
        end;
    end;
end;                                    //func

function ParsePost(const AData: string; AList: TStrings): Boolean;  //func
var
    parts                : TStringList;
    i, p                 : Integer;
    s                    : string;
begin
    Result := False;
    if AList = nil then Exit;
    parts := TStringList.Create;
    try
        parts.Text := StringReplace(AData, '&', CRLF, [rfReplaceAll]);
        for i := 0 to parts.Count - 1 do begin
            s := Trim(parts[i]);
            if s = '' then Continue;
            p := Pos('=', s);
            if p = 0 then Continue;
            AList.Add(UrlDecode(Copy(s, 1, p - 1)) + '=' +
                UrlDecode(Copy(s, p + 1, MaxInt)));
            Result := True;
        end;                            //for parts
    finally
        parts.Free;
    end;
end;                                    //func

function IsArticleParam(const AArg: string): Boolean; //func
begin
    Result := (Trim(AArg) <> '') and
        (Pos('=', AArg) = 0) and (Pos('&', AArg) = 0) and
        (Pos(';', AArg) = 0) and (Copy(AArg, 1, 1) <> '/');
end;                                    //func

function ProductFromPost(const AData: string;
    out AProd: TProduct): Boolean;      //func
var
    pairs                : TStringList;
    i, p                 : Integer;
    key, val             : string;
begin
    Result := False;
    AProd := EmptyProduct;
    AProd.Article := '';                /// EmptyProduct is not empty
    pairs := TStringList.Create;
    try
        if not ParsePost(AData, pairs) then Exit;
        for i := 0 to pairs.Count - 1 do begin
            p := Pos('=', pairs[i]);
            key := LowerCase(Copy(pairs[i], 1, p - 1));
            val := Copy(pairs[i], p + 1, MaxInt);
            if key = 'article' then AProd.Article := val
            else if key = 'barcode' then AProd.Barcode := val
            else if key = 'name' then AProd.Name := val
            else if key = 'group' then AProd.GroupName := val
            else if key = 'weight' then AProd.Weight := val
            else if key = 'url' then AProd.URL := val
            else if key = 'packqty' then AProd.PackQty := SI0(val)
            else if (key = 'pv') or (key = 'packvalue100') then
                AProd.PackValue100 := SI100(val)
            else if (key = 'pricekz') or (key = 'priceretail') then
                AProd.PriceRetail := SI0(val)
            else if key = 'pricebuy' then AProd.PriceBuy := SI0(val)
            else if key = 'wholesale' then
                AProd.PriceWholesale100 := SI100(val);
        end;                            //for pairs
        Result := Trim(AProd.Article) <> '';
    finally
        pairs.Free;
    end;
end;                                    //func

function ProductFromRow(const ARow: string;
    out AProd: TProduct): Boolean;      //func
var
    cols                 : TStringList;
    map                  : TFieldMapping;
    s                    : string;
begin
    Result := False;
    AProd := EmptyProduct;
    AProd.Article := '';
    cols := TStringList.Create;
    try
        s := COL_DEFAULT_MAP;
        ParseMappingString(s, map);
        if not Explode(UrlDecode(Trim(ARow)), cols, CSV_SEPARATOR)
            then
            Exit;
        AProd := MapAndCreateProduct(cols, map);
        Result := Trim(AProd.Article) <> '';
    finally
        cols.Free;
    end;
end;                                    //func

function UpsertProduct(var AProducts: TProductDynArray;
    const AProd: TProduct): Integer;    //func
var
    i                    : Integer;
begin
    for i := 0 to High(AProducts) do
        if UpperCase(AProducts[i].Article) = UpperCase(AProd.Article)
            then begin
            AProducts[i] := AProd;
            Exit(i);
        end;
    Result := Length(AProducts);
    SetLength(AProducts, Result + 1);
    AProducts[Result] := AProd;
end;                                    //func

procedure SaveGoods(const AFileName: string;
    const AProducts: TProductDynArray); //proc
var
    sl                   : TStringList;
    i                    : Integer;
begin
    sl := TStringList.Create;
    try
        sl.Add(C_CSV_HEADER);
        for i := 0 to High(AProducts) do
            sl.Add(GetRowProduct(AProducts[i]));
        sl.SaveToFile(AFileName);
    finally
        sl.Free;
    end;
end;                                    //proc

function RunEdit(const AData: string; AClient: Int64;
    AOut: TStrings): Integer;           //func
var
    reader               : TCSVReader;
    products             : TProductDynArray;
    prod                 : TProduct;
    fileName             : string;
    rows, idx, err       : Integer;
begin
    Result := C_EXIT_BADARGS;
    if (Pos('&', AData) > 0) and (Pos('=', AData) > 0) then begin
        if not ProductFromPost(AData, prod) then begin
            AOut.Add('Error=empty article');
            Exit;
        end;
    end else if not ProductFromRow(AData, prod) then begin
        AOut.Add('Error=empty article');
        Exit;
    end;
    if Trim(prod.Article) = '' then begin
        AOut.Add('Error=empty article');
        Exit;
    end;
    if AClient > 0 then
        fileName := C_GOODS_PREFIX + IntToStr(AClient) + C_GOODS_EXT
    else
        fileName := Config.FileName;
    fileName := Config.PathBase + fileName;
    SetLength(products, 0);
    reader := TCSVReader.Create(fileName);
    try
        reader.Load(products);
        idx := UpsertProduct(products, prod);
        rows := Length(products);
        if idx = rows - 1 then AOut.Add('New=1') else
            AOut.Add('New=0');
        try
            RefreshRubComment(products[idx]);
            SaveGoods(fileName, products);
        except
            on E: Exception do begin
                AOut.Add('Error=IO: ' + E.Message);
                Result := C_EXIT_IO;
                Exit;
            end;
        end;                            //try save
    finally
        reader.Free;
    end;
    KV(AOut, 'File', fileName);
    KV(AOut, 'Article', prod.Article);
    KV0(AOut, 'PriceKZ', prod.PriceRetail);
    KV0(AOut, 'TotalRUB', ProductTotalRUR(prod, Config.RatePer10000,
        Config.Delivery));
    KV0(AOut, 'Rows', rows);
    Result := C_EXIT_OK;
end;                                    //func

initialization
finalization
end. // ==== END ====

