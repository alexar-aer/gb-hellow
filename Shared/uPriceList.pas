/// Goods load / merge / upsert / row<->product
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//                                                                    //
//      ProjectShop v. 2026.12.05   Shared                            //
//                                                                    //
//      Copyright (C) 2026 Home Computres Inc.                        //
//                                                                    //
//      156 lines, _8 procs, _1 consts, _0 types, _0 globals,         //
//       _8 uses.                                                     //
//                                                                    //
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uPriceList;

{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}

interface

uses
    /// 2 Common uses:
    Classes,
    SysUtils,

    /// 6 Project uses:
    uConsts,
    uTypes,
    uToolsStr,
    uConfig,
    uCSVparse,
    uCSVdriver;

/// 1 Загрузка прайса в массив (без кеша). Comment-файлы не создаёт.
function LoadGoods(const AFileName: string;
    out AProducts: TProductDynArray): Boolean;

/// 1 Поиск по Артикул или Штрихкод; -1 если нет.
function FindProduct(const AProducts: TProductDynArray;
    const ACode: string): Integer;

/// 1 Наложение overlay на base по Артикул (наследующий прайс).
procedure MergeInto(var ABase: TProductDynArray;
    const AOverlay: TProductDynArray);

/// 1 Замена по Артикул или добавление.
procedure UpsertProduct(var AProducts: TProductDynArray;
    const APr: TProduct);

/// 1 Каноническая строка прайса (порядок COL_*), курс для RUB-доп.
function ProductRow(const APr: TProduct; ARate: Int64): string;

/// 1 Сохранение прайса; AHeader='' -> ASCII-транслит заголовка.
procedure SaveGoods(const AFileName: string;
    const AProducts: TProductDynArray; const AHeader: string = '');

/// 1 TProduct из разобранных POST-пар (APairs уже url-decoded).
function ProductFromPost(const APairs: TStringList;
    const ABase: TProduct): TProduct;

/// 1 TProduct из одной CSV-строки (позиционный COL_DEFAULT_MAP).
function ProductFromRow(const ARow: string): TProduct;

implementation

const
    /// ASCII-заголовок по умолчанию (позиционный маппинг его не требует)
    C_HDR_DEFAULT        =
        'GROUP;ARTICLE;PRODUCT;VOLUME;RETAIL;BUY;WHOLESALE;PV;BARCODE;URL;COMMENT';

    // ==== ==== ==== ==== Load / Find / Merge ==== ==== ==== ==== ==== ====

function LoadGoods(const AFileName: string;
    out AProducts: TProductDynArray): Boolean;
var
    rdr                  : TCSVReader;
    save                 : Boolean;
begin
    Result := False;
    SetLength(AProducts, 0);
    if not FileExists(AFileName) then Exit;
    save := Config.UseComments;
    Config.UseComments := False; /// CLI/кеш не плодит Comments\*.txt
    try
        rdr := TCSVReader.Create(AFileName);
        try
            Result := rdr.Load(AProducts);
        finally
            rdr.Free;
        end;
    finally
        Config.UseComments := save;
    end;
end;                                    //func

function FindProduct(const AProducts: TProductDynArray;
    const ACode: string): Integer;
var
    i                    : Integer;
    s                    : string;
begin
    Result := -1;
    s := Trim(ACode);
    if s = '' then Exit;
    i := 0;
    while (Result = -1) and (i < High(AProducts)) do begin
        if SameText(AProducts[i].Article, s)
            or SameText(AProducts[i].Barcode, s) then
            Result := (i);
        Inc(i);
    end;                                //with i
end;                                    //func

procedure MergeInto(var ABase: TProductDynArray;
    const AOverlay: TProductDynArray);
var
    i, k, n              : Integer;
begin
    for i := 0 to High(AOverlay) do begin
        k := FindProduct(ABase, AOverlay[i].Article);
        if k >= 0 then ABase[k] := AOverlay[i]  /// своя цена перекрывает базу
        else begin
            n := Length(ABase);
            SetLength(ABase, n + 1);
            ABase[n] := AOverlay[i];
        end;
    end;
end;                                    //proc

procedure UpsertProduct(var AProducts: TProductDynArray;
    const APr: TProduct);
var
    i, n                 : Integer;
begin
    i := FindProduct(AProducts, APr.Article);
    if i >= 0 then AProducts[i] := APr
    else begin
        n := Length(AProducts);
        SetLength(AProducts, n + 1);
        AProducts[n] := APr;
    end;
end;                                    //proc

// ==== ==== ==== ==== Row / Save ==== ==== ==== ==== ==== ==== ==== ====

function ProductRow(const APr: TProduct; ARate: Int64): string;
begin
    /// канон: тот же вызов, что в uCSVparse/uGoodsCache.LineHash
    Result := uCSVparse.ProductRow(APr, ARate);
end;                                    //func

procedure SaveGoods(const AFileName: string;
    const AProducts: TProductDynArray; const AHeader: string);
var
    sl                   : TStringList;
    hdr                  : string;
    i                    : Integer;
begin
    hdr := AHeader;
    if hdr = '' then hdr := C_HDR_DEFAULT;
    sl := TStringList.Create;
    try
        sl.Add(hdr);
        for i := 0 to High(AProducts) do
            sl.Add(ProductRow(AProducts[i], Config.RatePer10000));
        sl.SaveToFile(AFileName);
    finally
        sl.Free;
    end;
end;                                    //proc

// ==== ==== ==== ==== POST / CSV row -> product ==== ==== ==== ==== ====

function PVal(const APairs: TStringList; const AKey, ADef: string):
    string;
var
    i                    : Integer;
begin
    i := APairs.IndexOfName(LowerCase(AKey));
    if i < 0 then Result := ADef else
        Result := APairs.ValueFromIndex[i];
end;                                    //local

function PInt(const APairs: TStringList; const AKey: string;
    ADef: Int64): Int64;
begin
    Result := SI0(PVal(APairs, AKey, ''), ADef);
end;                                    //local

function ProductFromPost(const APairs: TStringList;
    const ABase: TProduct): TProduct;
begin
    Result := ABase;
    Result.GroupName := PVal(APairs, 'group', Result.GroupName);
    Result.Article := PVal(APairs, 'article', PVal(APairs, 'art',
        Result.Article));
    Result.Name := PVal(APairs, 'name', Result.Name);
    Result.Weight := PVal(APairs, 'weight', Result.Weight);
    Result.Barcode := PVal(APairs, 'barcode', Result.Barcode);
    Result.URL := PVal(APairs, 'url', Result.URL);
    Result.PriceRetail := PInt(APairs, 'retail', Result.PriceRetail);
    Result.PriceBuy := PInt(APairs, 'buy', Result.PriceBuy);
    Result.PriceWholesale100 := SI100(PVal(APairs, 'wholesale',
        LZ100(Result.PriceWholesale100)));
    Result.PackValue100 := SI100(PVal(APairs, 'pv',
        LZ100(Result.PackValue100)));
    Result.PackQty := PInt(APairs, 'pack', Result.PackQty);
    if Result.Barcode = '' then
        Result.Barcode := MaxSymbols(Result.Article +
            CSV_BARCODE_SUFFIX);
    if Result.URL = '' then
        Result.URL := MaxSymbols(CSV_URL_PREFIX + Result.Article,
            10 * C_StringMaxLen);
end;                                    //func

function ProductFromRow(const ARow: string): TProduct;
var
    cols                 : TStringList;
    map                  : TFieldMapping;
    s                    : string;
begin
    Result := EmptyProduct;
    cols := TStringList.Create;
    try
        s := COL_DEFAULT_MAP;
        ParseMappingString(s, map);
        Explode(ARow, cols, CSV_SEPARATOR);
        if cols.Count > 0 then
            Result := MapAndCreateProduct(cols, map);
    finally
        cols.Free;
    end;
end;                                    //func

end.

