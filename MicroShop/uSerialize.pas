/// MicroShop: ALL serialization lives here
unit uSerialize;
interface
uses
    Classes,
    SysUtils,
    uConsts,
    uTypes,
    uTools,
    uPalette;

function WebRow(AP: TProduct): string;
procedure WriteWeb(const AFile: string; AGoods: TProductList; ARate:
    TValue);
procedure WriteCart(const AFile: string; ACart: TCart; AGoods:
    TProductList);
procedure AppendJournal(const AFile: string; ACart: TCart;
    ARub, APV: TValue; ANames: Integer);
procedure WriteSession(const AFile: string; ACarts: TCartList;
    const ACurrentKey: string);

implementation

function WebRow(AP: TProduct): string;
var
    S                    : string;
begin
    S := CSV_SEPARATOR;
    Result := AP.Group + S + AP.Articule + S + AP.Name + S + AP.Weight
        + S
        + LZ(AP.Retail, 1) + S + LZ(AP.Buy, 1) + S +
        LZ100(AP.Wholesale100) + S
        + LZ100(AP.PackValue100) + S;
    Result := Result + 'URL=' + UrlEncode(AP.URL)
        + ';Pack=' + LZ(AP.Pack, 1)
        + ';Rate=' + LZ(AP.Rate10000, 1)
        + ';rubretail=' + LZ(AP.RubRetail, 1)
        + ';rubbuy=' + LZ(AP.RubBuy, 1)
        + ';netto=' + LZ(AP.Netto, 1)
        + ';delivery=' + LZ(AP.Delivery, 1)
        + ';stock=' + LZ(AP.Stock, 1);
    if AP.ColorKV <> '' then
        Result := Result + ';' + C_X_GROUP_BACK_COLOR + '='
            + UrlEncode(NormalizeColorHTML(AP.ColorKV));
    if AP.GroupImage <> '' then
        Result := Result + ';' + C_X_GROUP_IMAGE + '='
            + UrlEncode(AP.GroupImage);
    if AP.Comment <> '' then
        Result := Result + ';text=' + UrlEncode(AP.Comment);
end;                                    //func

procedure WriteWeb(const AFile: string; AGoods: TProductList; ARate:
    TValue);
var
    sl                   : TStringList;
    i                    : Integer;
begin
    sl := TStringList.Create;
    try
        sl.Add(CSV_HEADER);
        for i := 0 to AGoods.Count - 1 do sl.Add(WebRow(AGoods[i]));
        sl.SaveToFile(AFile);
    finally sl.Free;
    end;
end;                                    //proc

procedure WriteCart(const AFile: string; ACart: TCart; AGoods:
    TProductList);
var
    sl                   : TStringList;
    i                    : Integer;
    P                    : TProduct;
begin
    sl := TStringList.Create;
    try
        sl.Add(CSV_HEADER);
        for i := 0 to ACart.Items.Count - 1 do begin
            P := AGoods.ByArt(ACart.Items[i].Articule);
            if P = nil then Continue;
            /// WebRow даёт колонки+extras; для файла корзины проще собрать заново:
            sl.Add(P.Group
                + CSV_SEPARATOR + P.Articule
                + CSV_SEPARATOR + P.Name
                + CSV_SEPARATOR + P.Weight
                + CSV_SEPARATOR + LZ(P.Retail, 1)
                + CSV_SEPARATOR + LZ(P.Buy, 1)
                + CSV_SEPARATOR + LZ100(P.Wholesale100)
                + CSV_SEPARATOR + LZ100(P.PackValue100)
                + CSV_SEPARATOR + C_X_STOCK
                + C_KEY_VALUE_SEP + LZ(ACart.Items[i].Qty, 1)
                + CSV_SEPARATOR + C_X_URL
                + C_KEY_VALUE_SEP + UrlEncode(P.URL));
        end;
        sl.SaveToFile(AFile);
    finally
        sl.Free;
    end;
end;                                    //proc

procedure AppendJournal(const AFile: string; ACart: TCart;
    ARub, APV: TValue; ANames: Integer);
var
    sl                   : TStringList;
begin
    sl := TStringList.Create;
    try
        if FileExists(AFile) then sl.LoadFromFile(AFile);
        sl.Add(ACart.FileName + ';PV=' + LZ100(APV) + ';RUB=' +
            LZ(ARub, 1)
            + ';names=' + LZ(ANames, 1) + ';order=' +
            LZ(ACart.OrderNo, 3));
        sl.SaveToFile(AFile);
    finally sl.Free;
    end;
end;                                    //proc

procedure WriteSession(const AFile: string; ACarts: TCartList;
    const ACurrentKey: string);
var
    sl                   : TStringList;
    i, k                 : Integer;
    C                    : TCart;
begin
    sl := TStringList.Create;
    try
        sl.Add('CURRENT=' + ACurrentKey);
        for i := 0 to ACarts.Count - 1 do begin
            C := ACarts[i];
            sl.Add('CART=' + C.Key + '|' + LZ(C.CartNo, 1) + '|' +
                C.ClientCode
                + '|' + LZ(C.OrderNo, 1) + '|' +
                IfThen(C.IsRegistered,
                '1', '0')
                + '|' + IfThen(C.Saved, '1', '0') + '|' +
                IfThen(C.Dirty, '1', '0')
                + '|' + IfThen(C.Seen, '1', '0') + '|' + C.FileName
                + '|' + LZ(C.Rate10000, 1));
            for k := 0 to C.Items.Count - 1 do
                sl.Add('ITEM=' + C.Key + '|' + C.Items[k].Articule
                    + '|' + LZ(C.Items[k].Qty, 1));
        end;
        sl.SaveToFile(AFile);
    finally sl.Free;
    end;
end;                                    //proc

end.

