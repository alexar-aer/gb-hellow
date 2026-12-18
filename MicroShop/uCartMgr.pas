/// MicroShop project clients carts manager
unit uCartMgr;

interface

uses
    SysUtils,
    Classes,
    uConsts,
    uTypes,
    uTools,
    uProdCache;

type
    TCartMgr = class
    private
        FItems: TGoodsItemDynArray;
        FCurrent: TCartTotal;
        FClientCarts: TCartsTotalDynArray;
        FJournalPath: string;
        FCartGroups: TCartGroupDynArray;
        FCartsPath: string;
    public
        constructor Create(const CartsPath, JournalPath: string);
        destructor Destroy; override;
        procedure LoadJournal;
        procedure SaveJournal;
        procedure SetClient(Code: string);
        procedure AddItem(const Art: string; Qty: Integer);
        procedure CalcTotals(Rate: Integer);
        procedure SaveCart(const Dir: string);
        procedure ClearCurrent;
        function GetFYOrders(const Code: string): Integer;

        procedure RebuildCartGroups;
        function CartGroupCount: Integer;
        function CartGroup(const AIndex: Integer): TCartGroup;
        procedure ToggleCartGroup(const AIndex: Integer);
        function FindCartGroupByClient(const Code: string): Integer;
        function ClientCart(const Code: string; out Indices:
            TIntegerDynArray): Integer;

        property Current: TCartTotal read FCurrent;
        property Items: TGoodsItemDynArray read FItems;
        property CartGroups: TCartGroupDynArray read FCartGroups;
        property Clients: TCartsTotalDynArray read FClientCarts;
        property JournalPath: string read FJournalPath write
            FJournalPath;
        property CartsPath: string read FCartsPath write FCartsPath;
    end;

implementation
uses StrUtils,
    DateUtils;

constructor TCartMgr.Create(const CartsPath, JournalPath: string);
begin
    inherited Create;
    FJournalPath := JournalPath;
    FCartsPath := CartsPath;
    LoadJournal;
    RebuildCartGroups;
end;

destructor TCartMgr.Destroy;
begin
    inherited;
end;

procedure TCartMgr.LoadJournal;
var
    sl, cols, clients    : TStringList;
    i                    : Integer;
    ct                   : TCartTotal;
    fn                   : string;
    p                    : Integer;
begin
    SetLength(FClientCarts, 0);
    if not FileExists(FJournalPath) then Exit;
    sl := TStringList.Create;
    cols := TStringList.Create;
    clients := TStringList.Create;
    clients.Duplicates := dupIgnore;
    clients.CaseSensitive := False;
    try
        sl.LoadFromFile(FJournalPath);
        for i := 0 to sl.Count - 1 do begin
            SplitCSV(sl[i], cols);
            if cols.Count >= 2 then begin
                fn := cols[0];
                p := Pos(C_CLIENT_PREFIX, fn);
                if p > 0 then begin
                    Inc(p, Length(C_CLIENT_PREFIX));
                    ct.ClientCode := Copy(fn, p, C_CLIENT_DIGITS);
                    Inc(p, C_CLIENT_DIGITS);
                    if ct.ClientCode[1] = '+' then begin
                        //Retail Client number +1(234)567-89-01 = 12 symbols
                        ct.ClientCode := ct.ClientCode
                            + Copy(fn, p, 2);
                        Inc(p, 2);
                        ct.IsRegistered := False;
                    end else
                        ct.IsRegistered := True;

                    ct.CartFileName := fn;
                    ct.PackValue100 := SI100(cols.Values['PV']);
                    ct.Names := SI0(cols.Values['names'], 1);
                    ct.Quantity := SI0(cols.Values[C_X_STOCK], 1);

                    ct.PackValue100 := SI100(cols.Values['PV']);
                    // Get cart date from file date
                    if FileExists(FCartsPath + fn) then
                        ct.CartDate := FileDateToDateTime(
                            FileAge(FCartsPath + fn))
                    else
                        ct.CartDate := StartOfTheYear(Now); //YYYY0101

                    ct.CartDate := YMDToDateDef(Copy(fn, p, 8),
                        ct.CartDate);

                    SetLength(FClientCarts, Length(FClientCarts) + 1);
                    FClientCarts[High(FClientCarts)] := ct;
                    clients.Add(ct.ClientCode);
                end;
            end;
        end;
        i := clients.Count;
        while i > 0 do begin
            Dec(i);
            p := IndexOf(FClientCarts, clients[i]); //first record
            ct := FClientCarts[p];
            while p < Length(FClientCarts) - 1 do begin
                Inc(p);
                if SameText(FClientCarts[p].ClientCode, clients[i]) then begin
                    Inc(ct.Quantity, FClientCarts[p].Quantity);
                    Inc(ct.PriceRetail, FClientCarts[p].PriceRetail);
                    Inc(ct.PriceBuy, FClientCarts[p].PriceBuy);
                    Inc(ct.Wholesale100, FClientCarts[p].Wholesale100);
                    Inc(ct.PackValue100, FClientCarts[p].PackValue100);
                    //Fresh Rate
                    ct.Rate10000 := FClientCarts[p].Rate10000;
                    Inc(ct.Weight100, FClientCarts[p].Weight100);
                    Inc(ct.Delivery, FClientCarts[p].Delivery);
                end;
            end;

        end;                            //while i>0
    finally
        cols.Free;
        sl.Free;
        clients.Free;
    end;
end;

procedure TCartMgr.SaveJournal;
var
    sl                   : TStringList;
    i                    : Integer;
begin
    sl := TStringList.Create;
    try
        for i := 0 to High(FClientCarts) do begin
            sl.Add(FClientCarts[i].CartFileName + ';PV=' +
                LZ100(FClientCarts[i].PackValue100));
        end;
        sl.SaveToFile(FJournalPath);
    finally
        sl.Free;
    end;
end;

procedure TCartMgr.SetClient(Code: string);
var
    s                    : string;
    i, cnt               : Integer;
    FYStart              : TDateTime;
begin
    FCurrent.IsRegistered := True;
    s := Trim(Code);
    if (Length(s) >= 12) and (Copy(s, 1, 2) = '+7') then begin
        s := Copy(s, 3, 10);
        FCurrent.IsRegistered := False;
    end;
    FCurrent.ClientCode := Copy(s, 1, C_CLIENT_DIGITS);

    FYStart := GetFinYearStart(Now);
    cnt := 0;
    for i := 0 to High(FClientCarts) do begin
        if FClientCarts[i].ClientCode = FCurrent.ClientCode then begin
            if FClientCarts[i].CartDate < FYStart then Inc(cnt);
        end;
    end;

    SetLength(FItems, 0);
    if (cnt > 0) and (GetFYOrders(FCurrent.ClientCode) = 0) then begin
        AddItem(C_RENEW_ARTICULE, 1);
    end;
end;

function TCartMgr.GetFYOrders(const Code: string): Integer;
var
    i                    : Integer;
    FYStart              : TDateTime;
begin
    Result := 0;
    FYStart := GetFinYearStart(Now);
    for i := 0 to High(FClientCarts) do begin
        if (FClientCarts[i].ClientCode = Code) and
            (FClientCarts[i].CartDate
            >= FYStart) then
            Inc(Result);
    end;
end;

procedure TCartMgr.AddItem(const Art: string; Qty: Integer);
var
    i                    : Integer;
    found                : Boolean;
begin
    found := False;
    for i := 0 to High(FItems) do begin
        if FItems[i].Articule = Art then begin
            FItems[i].Qty := FItems[i].Qty + Qty;
            found := True;
            Break;
        end;
    end;
    if not found then begin
        SetLength(FItems, Length(FItems) + 1);
        FItems[High(FItems)].Articule := Art;
        FItems[High(FItems)].Qty := Qty;
    end;
end;

procedure TCartMgr.CalcTotals(Rate: Integer);
var
    i, idx               : Integer;
    itemSl               : TStringList;
    price, pv, ws, weight: Int64;
begin
    FCurrent.Rate10000 := Rate;
    FCurrent.Names := 0;
    FCurrent.Quantity := 0;
    FCurrent.PriceRetail := 0;
    FCurrent.PriceBuy := 0;
    FCurrent.Wholesale100 := 0;
    FCurrent.PackValue100 := 0;
    FCurrent.Weight100 := 0;

    for i := 0 to High(FItems) do begin
        idx := FindProduct(FItems[i].Articule);
        if idx >= 0 then begin
            itemSl := GoodsCache[idx];
            price := SI0(itemSl.Values[C_X_RETAIL]);
            pv := SI100(itemSl.Values[C_X_PACKVALUE]);
            ws := SI100(itemSl.Values[C_X_WHOLESALE]);
            weight := SI0(itemSl.Values[C_X_NETTO]);
            if weight = 0 then
                weight := SI0(itemSl.Values[C_X_WEIGHT]);

            if FCurrent.IsRegistered then begin
                Inc(FCurrent.PriceBuy, SI0(itemSl.Values[C_X_BUY]) *
                    FItems[i].Qty);
            end;
            Inc(FCurrent.PriceRetail, price * FItems[i].Qty);
            Inc(FCurrent.PackValue100, pv * FItems[i].Qty);
            Inc(FCurrent.Wholesale100, ws * FItems[i].Qty);
            Inc(FCurrent.Weight100, weight * FItems[i].Qty);
            Inc(FCurrent.Quantity, FItems[i].Qty);
            Inc(FCurrent.Names);
        end;
    end;
    FCurrent.Delivery := (FCurrent.Weight100 * C_DELIVERY1000G) div
        1000;
end;

procedure TCartMgr.SaveCart(const Dir: string);
var
    fn, path             : string;
    sl                   : TStringList;
    i, idx               : Integer;
    itemSl               : TStringList;
    ct                   : TCartTotal;
begin
    fn := C_CART_PREFIX + C_CLIENT_PREFIX + FCurrent.ClientCode + '_'
        +
        FormatDateTime('yyyymmdd-hhnn', Now) + '_PV_' +
        LZ100(FCurrent.PackValue100) + C_CLIENT_EXT;
    path := IncludeTrailingPathDelimiter(Dir) + fn;

    sl := TStringList.Create;
    try
        sl.Add('Client=' + FCurrent.ClientCode + ';Registered=' +
            IfThen(FCurrent.IsRegistered, '1', '0'));
        for i := 0 to High(FItems) do begin
            idx := FindProduct(FItems[i].Articule);
            if idx >= 0 then begin
                itemSl := GoodsCache[idx];
                sl.Add(FItems[i].Articule + ';' +
                    IntToStr(FItems[i].Qty) + ';' +
                    itemSl.Values[C_X_NAME]);
            end;
        end;
        sl.SaveToFile(path);
    finally
        sl.Free;
    end;

    ct := FCurrent;
    ct.CartFileName := fn;
    ct.CartDate := Now;
    SetLength(FClientCarts, Length(FClientCarts) + 1);
    FClientCarts[High(FClientCarts)] := ct;
    SaveJournal;
end;

procedure TCartMgr.ClearCurrent;
begin
    SetLength(FItems, 0);
    FillChar(FCurrent, SizeOf(FCurrent), 0);
end;

// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====

function TCartMgr.CartGroupCount: Integer;
begin

end;

procedure TCartMgr.RebuildCartGroups;
begin

end;

function TCartMgr.CartGroup(const AIndex: Integer): TCartGroup;
begin

end;

function TCartMgr.ClientCart(const Code: string;
    out Indices: TIntegerDynArray): Integer;
begin

end;

function TCartMgr.FindCartGroupByClient(const Code: string): Integer;
begin

end;

procedure TCartMgr.ToggleCartGroup(const AIndex: Integer);
begin

end;

end.

