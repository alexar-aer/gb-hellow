/// MicroShop project goods rows manipulators
unit uProdRows;

interface

uses
    SysUtils,
    Classes,
    uConsts,
    uTypes,
    uTools;

///Split CSVRow into SL Key=Value strings, return SL.Count
function CSVToSL(const CSV: string; var SL: TStringList): Integer;
function CSVToGoodSL(const CSV: string; var SL: TStringList): Integer;
function SLToCartTotal(SL: TStringList): TCartTotal;
function SLToCSV(SL: TStringList): string;

/// Create SL with GoodItems/CartTotal (CSV) rows
function GoodsItemsToSL(GoodItems: TGoodsItemDynArray;
    var SL: TStringList): Integer;
function CartTotalToSL(CartTotal: TCartTotal;
    var SL: TStringList): Integer;

function GetProductCSV(const Art: string): string;
function GetProductWebRow(SL: TStringList): string;
implementation
uses
    uProdCache,
    uPalette;

///Split CSVRow into SL Key=Value strings, return SL.Count

function CSVToSL(const CSV: string; var SL: TStringList): Integer;
begin
    if SL = nil then SL := TStringList.Create
    else SL.Clear;

    SplitCSV(CSV, SL, [CSV_SEPARATOR]);
    Result := SL.Count;
end;                                    //func

function CSVToGoodSL(const CSV: string; var SL: TStringList): Integer;
var
    cols                 : TStringList;
    i, p                 : Integer;
    s                    : string;
    rate, value          : TValue;

    function GetColKV(const ColNum: integer;
        const XKey: string): string;
    begin
        Result := XKey + C_KEY_VALUE_SEP + Trim(cols[ColNum]);
    end;                                //func

begin
    Result := C_ZERO;
    if (CSV = '') then Exit;
    if SL = nil then SL := TStringList.Create
    else SL.Clear;

    cols := TStringList.Create;
    try
        SplitCSV(CSV, cols);
        if cols.Count >= CSV_FIELDS_COUNT - 1 then begin
            with SL do begin
                CaseSensitive := False;

                Add(GetColKV(COL_GROUP, C_X_GROUP));
                Add(GetColKV(COL_ARTICULE, C_X_ARTICULE));
                Add(GetColKV(COL_NAME, C_X_NAME));
                Add(GetColKV(COL_WEIGHT, C_X_WEIGHT));
                Add(GetColKV(COL_RETAIL, C_X_RETAIL));
                Add(GetColKV(COL_BUY, C_X_BUY));
                Add(GetColKV(COL_WHOLESALE, C_X_WHOLESALE));
                Add(GetColKV(COL_PACKVALUE, C_X_PACKVALUE));

                for i := COL_COMMENT to cols.Count - 1 do begin
                    s := Trim(cols[i]);
                    if s = '' then Continue;
                    /// Add KV-values
                    p := Pos(C_KEY_VALUE_SEP, s);
                    if (p > 1) and (Pos(C_SPACE,
                        Copy(s, 1, p - 1)) = 0) then begin
                        Add(s);         // Single keywords only
                    end else begin      //add special XKey "TEXT"
                        if Values[C_X_TEXT] <> '' then
                            Values[C_X_TEXT] :=
                                Values[C_X_TEXT] + C_X_SEP + s
                        else
                            Add(C_X_TEXT + C_KEY_VALUE_SEP + s);
                    end;
                end;

                /// Filling in the default values

                if Values[C_X_PACK] = '' then
                    Values[C_X_PACK] := '1';
                if Values[C_X_URL] = '' then
                    Values[C_X_URL] := C_URL_PREFIX +
                        Values[C_X_ARTICULE];
                // Get Rate 1 RUB for 10000 TENGE
                rate := Si0(Values[C_X_RATE10000], C_RATE_10000TENGE);
                Values[C_X_RATE10000] := LZ(rate);
                // Calc RUB of Retail
                value := Si0(Values[C_X_RETAIL], 0);
                Values[C_X_RUB_RETAIL] := LZ(rate * value div 10000);
                // Calc RUB of Buy
                value := Si0(Values[C_X_BUY], 0);
                Values[C_X_RUB_BUY] := LZ(rate * value div 10000);
                // Calc RUB PV-RATE of 1 pcs in FixedDecimal(2)-format
                value := Si100(Values[C_X_WHOLESALE], 2);
                Values[C_X_RATE_WHOLESALE_PV] := LZ(value *
                    C_RATE_WHOLESALE_PV div 100 * rate div 10000);
                // Calc NETTO-weight in grams of 1 pcs
                s := Values[C_X_WEIGHT];
                if s = '' then begin
                    s := '100';         //Default 100 grams
                    value := 100;
                end else begin
                    p := 0; //Search end of first integer in S
                    for i := 1 to Length(s) do begin
                        if s[i] in C_Numbers then
                            p := i else if p > 0 then Break;
                    end;
                    value := Si0(Copy(s, 1, p), 0);
                end;                    //else if s=''
                Values[C_X_NETTO] := LZ(value);
                // Calc Delivery sum of 1 pcs
                p := Si0(Values[C_X_DELIVERY], C_DELIVERY1000G);
                if p = 0 then p := C_DELIVERY1000G;
                Values[C_X_DELIVERY] := LZ(value * p div 1000);

            end;                        //with SL
            Result := SL.Count;
        end;
    finally
        cols.Free;
    end;                                //finally try TStringList
end;                                    //func

function GetProductCSV(const Art: string): string;
var
    Idx                  : Integer;
    SL                   : TStringList;
begin
    Result := '';
    Idx := FindProduct(Art);
    if Idx <> C_DEFAULT then begin
        SL := GoodsCache[Idx];
        if SL <> nil then begin
            SL.Delimiter := CSV_SEPARATOR;
            Result := SL.DelimitedText;
        end;                            //if SL
    end;                                //if Idx
end;                                    //func

function GetProductWebRow(SL: TStringList): string;
var
    j                    : Integer;
    key, val, v          : string;
    Rate                 : TValue;
begin
    Rate := si0(SL.Values[C_X_RATE10000], C_RATE_10000TENGE);
    Result := SL.Values[C_X_GROUP] + ';' + SL.Values[C_X_ARTICULE] +
        ';'
        + SL.Values[C_X_NAME] + ';' + SL.Values[C_X_WEIGHT] + ';'
        + SL.Values[C_X_RETAIL] + ';' + SL.Values[C_X_BUY] + ';'
        + SL.Values[C_X_WHOLESALE] + ';' + SL.Values[C_X_PACKVALUE] +
        ';';
    val := 'URL=' + UrlEncode(SL.Values[C_X_URL])
        + ';Pack=' + UrlEncode(SL.Values[C_X_PACK]);
    if Rate > 0 then val := val + ';Rate=' + LZ(Rate, 1);
    for j := 0 to SL.Count - 1 do begin
        key := SL.Names[j];
        if (key = '') or
            (Pos(C_X_SEP + key + C_X_SEP, C_CORE_KEYS) > 0) then
            Continue;
        v := SL.ValueFromIndex[j];
        /// CHG: цвет группы в web уходит “ќЋ№ ќ в HTML-форме
        if SameText(key, C_X_GROUP_BACK_COLOR) then
            v := NormalizeColorHTML(v);
        val := val + ';' + key + '=' + UrlEncode(v);
    end;
    Result := Result + val;
end;                                    //func

function GoodsItemsToSL(GoodItems: TGoodsItemDynArray;
    var SL: TStringList): Integer;
var
    i                    : Integer;
    src                  : string;
    row                  : TStringList;
begin
    if SL = nil then SL := TStringList.Create;
    Result := 0;
    for i := 0 to High(GoodItems) do begin
        src := GetProductCSV(GoodItems[i].Articule);  /// uProdCache, by Articule
        if src = '' then Continue;
        row := TStringList.Create;
        try
            row.Delimiter := CSV_SEPARATOR;
            row.DelimitedText := src;
            row.Values[C_X_STOCK] := LZ(GoodItems[i].Qty, 1);
            SL.Add(GetProductWebRow(row));
            Inc(Result);
        finally
            row.Free;
        end;
    end;
end;                                    //func

function CartTotalToSL(CartTotal: TCartTotal; var SL: TStringList):
    Integer;
begin
    if SL = nil then SL := TStringList.Create;
    with CartTotal do
        SL.Add(C_X_VIP + C_KEY_VALUE_SEP + IfThen(IsRegistered, '1',
            '0')
            + ';' + C_CLIENT_PREFIX + C_KEY_VALUE_SEP + ClientCode
            + ';' + C_X_ORDER + C_KEY_VALUE_SEP + LZ(ClientOrder, 3)
            + ';' + C_X_NAME + 's' + C_KEY_VALUE_SEP + LZ(Names, 1)
            + ';' + C_X_STOCK + C_KEY_VALUE_SEP + LZ(Quantity, 1)
            + ';' + C_X_RETAIL + C_KEY_VALUE_SEP + LZ(PriceRetail, 1)
            + ';' + C_X_BUY + C_KEY_VALUE_SEP + LZ(PriceBuy, 1)
            + ';' + C_X_WHOLESALE + C_KEY_VALUE_SEP +
            LZ100(Wholesale100)
            + ';' + C_X_PACKVALUE + C_KEY_VALUE_SEP +
            LZ100(PackValue100)
            + ';' + C_X_RATE10000 + C_KEY_VALUE_SEP + LZ(Rate10000, 1)
            + ';' + C_X_NETTO + C_KEY_VALUE_SEP + LZ100(Weight100)
            + ';' + C_X_DELIVERY + C_KEY_VALUE_SEP + LZ(Delivery, 1)
            + ';' + C_X_RUB_RETAIL + C_KEY_VALUE_SEP
            + LZ(PriceRetail * Rate10000 div 10000, 1)
            + ';' + C_X_RUB_BUY + C_KEY_VALUE_SEP
            + LZ(PriceBuy * Rate10000 div 10000, 1));
    Result := 1;
end;                                    //func

function SLToCartTotal(SL: TStringList): TCartTotal;
var
    kv                   : TStringList;
begin
    Result := GetEmptyCartTotal;
    if (SL = nil) or (SL.Count = 0) then Exit;
    kv := TStringList.Create;
    try
        CSVToSL(SL[0], kv);
        kv.CaseSensitive := False;
        Result.IsRegistered := kv.Values[C_X_VIP] <> '0';
        Result.ClientCode := kv.Values[C_CLIENT_PREFIX];
        Result.ClientOrder := SI0(kv.Values[C_X_ORDER], 1);
        Result.Quantity := SI0(kv.Values[C_X_STOCK]);
        Result.Names := SI0(kv.Values[C_X_NAME + 's']);
        Result.PriceRetail := SI0(kv.Values[C_X_RETAIL]);
        Result.PriceBuy := SI0(kv.Values[C_X_BUY]);
        Result.Wholesale100 := SI100(kv.Values[C_X_WHOLESALE]);
        Result.PackValue100 := SI100(kv.Values[C_X_PACKVALUE]);
        Result.Rate10000 := SI0(kv.Values[C_X_RATE10000]);
        Result.Weight100 := SI100(kv.Values[C_X_NETTO]);
        Result.Delivery := SI0(kv.Values[C_X_DELIVERY]);
    finally
        kv.Free;
    end;
end;                                    //func

function SLToCSV(SL: TStringList): string;
var
    i                    : Integer;
begin
    Result := '';
    if SL <> nil then
        for i := 0 to SL.Count - 1 do begin
            if i > 0 then Result := Result + CSV_SEPARATOR;
            Result := Result + SL[i];
        end;
end;                                    //func

end.

