/// MicroShop exclusive client prices: prices\client<code>.csv
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uClientPrices;
interface
uses
    SysUtils,
    Classes,
    uConsts,
    uTypes,
    uTools,
    uProdRows,
    uProdCache;

var
    ClientPricesDir      : string = '';

    /// 2 Имя файла: client + LZ(code, 10 или 12 для '+7') + '.csv'
function ClientPriceName(const ACode: string): string;
function ClientPriceFile(const ACode: string): string;
/// 3 Список кодов, имеющих файл цены
procedure ListClientPriceCodes(ACodes: TStrings);
procedure ClientPricedArticles(const ACode: string; AList: TStrings);
/// 4 Чтение/запись клиентского прайса
function LoadClientCache(const ACode: string): TStringListDynArray;
procedure SaveClientCache(const ACode: string;
    ACache: TStringListDynArray);
procedure SetClientPrice(const ACode: string; AProduct: TStringList;
    const AKey: string; AValue: TValue);
procedure RemoveClientPrice(const ACode, AArt: string);
function GetClientPrice(const ACode, AArt, AKey: string;
    ADef: TValue): TValue;

implementation

function ClientPriceName(const ACode: string): string;
var
    d                    : Integer;
begin
    d := C_CLIENT_DIGITS;
    if (ACode <> '') and (ACode[1] = '+') then Inc(d, 2);
    Result := C_CLIENT_PREFIX + LZ(ACode, d) + C_CLIENT_EXT;
end;                                    //func

function ClientPriceFile(const ACode: string): string;
begin
    Result := ClientPricesDir + ClientPriceName(ACode);
end;                                    //func

procedure ListClientPriceCodes(ACodes: TStrings);
var
    sr                   : TSearchRec;
    fn, code             : string;
    n                    : Integer;
begin
    if FindFirst(ClientPricesDir + C_CLIENT_PREFIX + '*'
        + C_CLIENT_EXT, faAnyFile, sr) = 0 then begin
        try
            repeat
                if (sr.Attr and faDirectory) = 0 then begin
                    fn := sr.Name;
                    n := Length(C_CLIENT_PREFIX);
                    code := Copy(fn, n + 1, Length(fn) - n -
                        Length(C_CLIENT_EXT));
                    if (code <> '') and (ACodes.IndexOf(code) < 0)
                        then
                        ACodes.Add(code);
                end;
            until FindNext(sr) <> 0;
        finally
            FindClose(sr);
        end;
    end;
end;                                    //proc

function LoadClientCache(const ACode: string): TStringListDynArray;
begin
    SetLength(Result, 0);
    LoadGoodsInto(Result, ClientPriceFile(ACode));
end;                                    //func

procedure SaveClientCache(const ACode: string;
    ACache: TStringListDynArray);
var
    sl                   : TStringList;
    i                    : Integer;
    fn                   : string;
begin
    fn := ClientPriceFile(ACode);
    if Length(ACache) = 0 then begin
        /// записей не осталось — файл стирается с диска
        if FileExists(fn) then DeleteFile(fn);
        Exit;
    end;
    sl := TStringList.Create;
    try
        sl.Add(CSV_HEADER);
        for i := 0 to High(ACache) do
            if ACache[i] <> nil then begin
                sl.Add(GetProductWebRow(ACache[i]));
            end;
        sl.SaveToFile(fn);
    finally
        sl.Free;
    end;
end;                                    //proc

procedure SetClientPrice(const ACode: string; AProduct: TStringList;
    const AKey: string; AValue: TValue);
var
    cache                : TStringListDynArray;
    row                  : TStringList;
    i, idx               : Integer;
    rate                 : TValue;
begin
    cache := LoadClientCache(ACode);
    idx := C_DEFAULT;
    for i := 0 to High(cache) do
        if SameText(cache[i].Values[C_X_ARTICULE],
            AProduct.Values[C_X_ARTICULE]) then begin
            idx := i;
            Break;
        end;
    if idx = C_DEFAULT then begin
        row := TStringList.Create;
        row.Assign(AProduct);
        SetLength(cache, Length(cache) + 1);
        cache[High(cache)] := row;
        idx := High(cache);
    end;
    rate := SI0(cache[idx].Values[C_X_RATE10000], C_RATE_10000TENGE);
    cache[idx].Values[AKey] := LZ(AValue, 1);
    if AKey = C_X_BUY then
        cache[idx].Values[C_X_RUB_BUY] := LZ(AValue * rate div 10000,
            1)
    else if AKey = C_X_RETAIL then
        cache[idx].Values[C_X_RUB_RETAIL] := LZ(AValue * rate div
            10000, 1);
    SaveClientCache(ACode, cache);
    FreeCache(cache);
end;                                    //proc

procedure RemoveClientPrice(const ACode, AArt: string);
var
    cache                : TStringListDynArray;
    i, k                 : Integer;
begin
    cache := LoadClientCache(ACode);
    k := C_DEFAULT;
    for i := 0 to High(cache) do
        if SameText(cache[i].Values[C_X_ARTICULE], AArt) then begin
            k := i;
            Break;
        end;
    if k <> C_DEFAULT then begin
        cache[k].Free;
        for i := k to High(cache) - 1 do cache[i] := cache[i + 1];
        SetLength(cache, Length(cache) - 1);
        SaveClientCache(ACode, cache);  /// пусто -> DeleteFile внутри
    end;
    FreeCache(cache);
end;                                    //proc

function GetClientPrice(const ACode, AArt, AKey: string;
    ADef: TValue): TValue;
var
    cache                : TStringListDynArray;
    i                    : Integer;
begin
    Result := ADef;
    cache := LoadClientCache(ACode);
    for i := 0 to High(cache) do
        if SameText(cache[i].Values[C_X_ARTICULE], AArt) then begin
            Result := SI0(cache[i].Values[AKey], ADef);
            Break;
        end;
    FreeCache(cache);
end;                                    //func

procedure ClientPricedArticles(const ACode: string; AList: TStrings);
var
    cache                : TStringListDynArray;
    i                    : Integer;
begin
    AList.Clear;
    cache := LoadClientCache(ACode);
    for i := 0 to High(cache) do
        if cache[i] <> nil then
            AList.Add(cache[i].Values[C_X_ARTICULE]);
    FreeCache(cache);
end;                                    //proc

end.
// ==== ==== ==== ==== ==== ==== ==== END. ==== ==== ==== ==== ====

