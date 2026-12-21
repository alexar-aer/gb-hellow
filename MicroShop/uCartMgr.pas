/// MicroShop project clients carts manager
unit uCartMgr;

interface

uses
    SysUtils,
    Classes,
    uConsts,
    uTypes,
    uTools,
    uProdCache,
    uProdRows,
    uGroups,
    uClientPrices;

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
        constructor Create(const CartsPath, JournalFile: string);
        destructor Destroy; override;
        procedure LoadJournal;
        procedure SaveJournal;
        procedure SetClient(Code: string);
        function IndexOfItem(const AArt: string): Integer;
        procedure AddItem(const Art: string; Qty: Integer);
        procedure RemoveItem(const AIndex: Integer);
        function ClientIsRegistered(const Code: string): Boolean;
        procedure CalcTotals(Rate: Integer);
        procedure SaveCart(const Dir: string);
        procedure LoadCartFromFile(const AFileName: string);
        procedure SaveAs(const ANewCode: string);
        procedure ClearCurrent;
        function GetFYOrdersPV(const Code: string): TValue;

        procedure RebuildCartGroups;
        function CartGroupCount: Integer;
        function CartGroup(const AIndex: Integer): TCartGroup;
        procedure ToggleCartGroup(const AIndex: Integer);
        function FindCartGroupByClient(const Code: string): Integer;
        function ClientCarts(const Code: string; out Indices:
            TIntegerDynArray): Integer;

        property Current: TCartTotal read FCurrent;
        property Items: TGoodsItemDynArray read FItems;
        property CartGroups: TCartGroupDynArray read FCartGroups;
        property Clients: TCartsTotalDynArray read FClientCarts;
        property JournalFile: string read FJournalPath write
            FJournalPath;
        property CartsPath: string read FCartsPath write FCartsPath;
    end;

implementation
uses StrUtils,
    DateUtils;

constructor TCartMgr.Create(const CartsPath, JournalFile: string);
begin
    inherited Create;
    FJournalPath := JournalFile;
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
            // Collect old carts...
            SplitCSV(sl[i], cols);
            if cols.Count >= 2 then begin
                fn := cols[0];
                p := Pos(C_CLIENT_PREFIX, fn);
                if p > 0 then begin
                    Inc(p, Length(C_CLIENT_PREFIX));
                    ct.ClientCode := Copy(fn, p, C_CLIENT_DIGITS);
                    Inc(p, C_CLIENT_DIGITS);
                    if (Length(ct.ClientCode) > 0)
                        and (ct.ClientCode[1] = '+') then begin
                        //Retail Client number +1(234)567-89-01 = 12 symbols
                        ct.ClientCode := ct.ClientCode
                            + Copy(fn, p, 2);
                        Inc(p, 2);
                        ct.IsRegistered := False;
                    end else
                        ct.IsRegistered := True;
                    Debug('old Cart FName ' + fn +
                        '. Position of YMD', p);

                    ct.CartFileName := fn;
                    ct.PackValue100 := SI100(cols.Values['PV']);
                    ct.Names := SI0(cols.Values['names'], 1);
                    ct.Quantity := SI0(cols.Values[C_X_STOCK], 1);
                    //ct.PackValue100 := SI100(cols.Values['PV']);

                    // Get cart date from file date
                    if FileExists(FCartsPath + fn) then
                        ct.CartDate := FileDateToDateTime(
                            FileAge(FCartsPath + fn))
                    else
                        ct.CartDate := StartOfTheYear(Now); //YYYY0101
                    if (p <= Length(fn)) and (fn[p] = '_') then
                        inc(p);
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
                if SameText(FClientCarts[p].ClientCode, clients[i])
                    then begin
                    Inc(ct.Quantity, FClientCarts[p].Quantity);
                    Inc(ct.PriceRetail, FClientCarts[p].PriceRetail);
                    Inc(ct.PriceBuy, FClientCarts[p].PriceBuy);
                    Inc(ct.Wholesale100,
                        FClientCarts[p].Wholesale100);
                    Inc(ct.PackValue100,
                        FClientCarts[p].PackValue100);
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
    i, Cnt, FYcnt        : Integer;
    FYStart              : TDateTime;
begin
    FCurrent.IsRegistered := True;
    s := Trim(Code);
    if (s <> '') and (s[1] = '+') then //If phone as code then UNregistered client
        FCurrent.IsRegistered := False;
    FCurrent.ClientCode := MaxSymbols(s, C_StringMaxLen);

    FYStart := GetFinYearStart(Now);
    cnt := 0;
    FYcnt := 0;
    for i := 0 to High(FClientCarts) do begin
        // Count Client orders
        if SameText(FClientCarts[i].ClientCode, FCurrent.ClientCode)
            then begin
            Inc(Cnt);
            // Count of current FinYear Client Orders
            if FClientCarts[i].CartDate >= FYStart then Inc(FYcnt);
        end;
    end;

    SetLength(FItems, 0);
    // Add into first Order at current FinanceYear
    // an RENEW fee for Registered client.
    if FCurrent.IsRegistered and (Cnt > 0) and (FYcnt = 0) then
        AddItem(C_RENEW_ARTICULE, 1);
    FCurrent.ClientOrder := FYcnt + 1;
end;

function TCartMgr.GetFYOrdersPV(const Code: string): TValue;
var
    i                    : Integer;
    FYStart              : TDateTime;
begin
    Result := C_ZERO;
    FYStart := GetFinYearStart(Now);
    for i := 0 to High(FClientCarts) do begin
        if SameText(FClientCarts[i].ClientCode, Code)
            and (FClientCarts[i].CartDate >= FYStart) then begin
            Inc(Result, FClientCarts[i].PackValue100);
        end;                            //if
    end;                                //for i
end;                                    //func

procedure TCartMgr.AddItem(const Art: string; Qty: Integer);
var
    i                    : Integer;
    Found                : Boolean;
begin
    Found := False;
    i := 0;
    while (not Found) and (i < Length(FItems)) do begin
        if FItems[i].Articule = Art then begin
            FItems[i].Qty := FItems[i].Qty + Qty;
            Found := True;
        end else Inc(i);
    end;                                //while i
    if not Found then begin
        SetLength(FItems, Length(FItems) + 1);
        FItems[High(FItems)].Articule := Art;
        FItems[High(FItems)].Qty := Qty;
    end;
end;

procedure TCartMgr.CalcTotals(Rate: Integer);
var
    i, idx               : Integer;
    itemSL               : TStringList;
    price, buy, ws, pv,
        weight, qty      : TValue;
begin
    with FCurrent do begin
        CartDate := Now;
        Rate10000 := Rate;
        Names := C_ZERO;
        PriceRetail := C_ZERO;
        PriceBuy := C_ZERO;
        Wholesale100 := C_ZERO;
        PackValue100 := C_ZERO;
        Weight100 := C_ZERO;
        Quantity := C_ZERO;

        for i := 0 to High(FItems) do begin
            idx := FindProduct(FItems[i].Articule);
            if idx <> C_DEFAULT then begin
                itemSL := GoodsCache[idx];
                qty := FItems[i].Qty;
                price := SI0(itemSL.Values[C_X_RETAIL]);
                buy := SI0(itemSL.Values[C_X_BUY]);
                pv := SI100(itemSL.Values[C_X_PACKVALUE]);
                ws := SI100(itemSL.Values[C_X_WHOLESALE]);
                weight := SI0(itemSL.Values[C_X_NETTO]);

                Inc(PriceBuy, buy * qty);
                Inc(PriceRetail, price * qty);
                Inc(Wholesale100, ws * qty);
                Inc(PackValue100, pv * qty);
                Inc(Weight100, weight * qty);
                Inc(Quantity, qty);
                Inc(Names);
            end;                        //if Idx
        end;                            //for i
        Delivery := (Weight100 * C_DELIVERY1000G) div 1000;

    end;                                //with FCurrent
end;                                    //proc

procedure TCartMgr.SaveCart(const Dir: string);
var
    fn, path             : string;
    sl                   : TStringList;
    ct                   : TCartTotal;
begin
    fn := C_CART_PREFIX + C_CLIENT_PREFIX
        + LZ(FCurrent.ClientCode, C_CLIENT_DIGITS)
        + C_UNDERSCORE + LogDate + C_CLIENT_EXT;
    path := IncludeTrailingPathDelimiter(Dir) + fn;
    sl := TStringList.Create;
    try
        CartTotalToSL(FCurrent, sl);    // 1 строка итоги (KV)
        GoodsItemsToSL(FItems, sl);     // строки товаров = web-формат
        sl.SaveToFile(path);
    finally
        sl.Free;
    end;                                //finally..try TStringList
    FCurrent.CartFileName := fn;
    FCurrent.CartDate := Now;
    ct := FCurrent;
    SetLength(FClientCarts, Length(FClientCarts) + 1);
    FClientCarts[High(FClientCarts)] := ct;
    SaveJournal;
end;                                    //proc

procedure TCartMgr.LoadCartFromFile(const AFileName: string);
var
    line                 : string;
    sl, row              : TStringList;
    i, q                 : Integer;
begin
    if not FileExists(AFileName) then Exit;
    sl := TStringList.Create;
    row := TStringList.Create;
    try
        sl.LoadFromFile(AFileName);
        SetLength(FItems, 0);

        for i := 0 to sl.Count - 1 do begin
            line := TrimComment(sl[i]);
            if (line = '')
                or (Pos(C_CLIENT_PREFIX, line) > 0) then
                Continue;
            if CSVToGoodSL(line, row) > 0 then begin
                q := SI0(row.Values[C_X_STOCK], 0);
                AddItem(row.Values[C_X_ARTICULE], q);
            end;
        end;                            //for i
    finally
        row.Free;
        sl.Free;
    end;
end;                                    //proc

procedure TCartMgr.SaveAs(const ANewCode: string);
begin
    FCurrent.ClientCode := ANewCode;
    SaveCart(FCartsPath);
    ClearCurrent;
end;                                    //proc

function TCartMgr.IndexOfItem(const AArt: string): Integer;
begin
    Result := IndexOf(FItems, AArt);
end;                                    //func

procedure TCartMgr.ClearCurrent;
begin
    SetLength(FItems, 0);
    FCurrent := GetEmptyCartTotal;
end;

// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====

function TCartMgr.CartGroupCount: Integer;
begin
    Result := Length(FCartGroups);
end;

procedure TCartMgr.RebuildCartGroups;
var
    codes, keep          : TStringList;
    i, g, k              : Integer;
begin
    keep := TStringList.Create;         /// Сохраняем Expanded по кодам
    keep.CaseSensitive := False;
    codes := TStringList.Create;
    codes.Sorted := True;
    codes.Duplicates := dupIgnore;
    try
        // Save expanded groups
        for i := 0 to High(FCartGroups) do
            if FCartGroups[i].Expanded then
                keep.Add(FCartGroups[i].ClientCode + '=1');
        for i := 0 to High(FClientCarts) do
            codes.Add(FClientCarts[i].ClientCode);
        SetLength(FCartGroups, codes.Count);
        for g := 0 to codes.Count - 1 do begin
            FCartGroups[g].ClientCode := codes[g];
            k := keep.IndexOfName(codes[g]);
            FCartGroups[g].Expanded := k >= 0;
            FCartGroups[g].CartIdx := C_DEFAULT;
        end;
    finally
        codes.Free;
        keep.Free;
    end;
end;                                    //proc

function TCartMgr.CartGroup(const AIndex: Integer): TCartGroup;
begin
    if InIndex(AIndex, FCartGroups) then
        Result := FCartGroups[AIndex]
    else Result := GetEmptyCartGroup;
end;

function TCartMgr.ClientCarts(const Code: string;
    out Indices: TIntegerDynArray): Integer;
var
    Idx                  : Integer;
begin
    SetLength(Indices, 0);
    Result := 0;
    for Idx := 0 to High(FClientCarts) do
        if SameText(FClientCarts[Idx].ClientCode, Code) then begin
            SetLength(Indices, Result + 1);
            Indices[Result] := Idx;
            Inc(Result);
        end;
end;                                    //func

function TCartMgr.FindCartGroupByClient(const Code: string): Integer;
var
    i                    : Integer;
begin
    Result := C_DEFAULT;
    i := 0;
    while (Result = C_DEFAULT) and (i < Length(FCartGroups)) do
        if SameText(FCartGroups[i].ClientCode, Code) then
            Result := i
        else Inc(i);
end;                                    //func

procedure TCartMgr.ToggleCartGroup(const AIndex: Integer);
begin
    if InIndex(AIndex, FCartGroups) then
        FCartGroups[AIndex].Expanded := not
            FCartGroups[AIndex].Expanded;
end;                                    //proc

function TCartMgr.ClientIsRegistered(const Code: string): Boolean;
var
    i                    : Integer;
begin
    if SameText(Code, FCurrent.ClientCode) then begin
        Result := FCurrent.IsRegistered;
    end else begin
        Result := True;
        for i := 0 to High(FClientCarts) do
            if SameText(FClientCarts[i].ClientCode, Code) then begin
                Result := FClientCarts[i].IsRegistered;
                Exit;
            end;                        //while i
    end;                                //else if SameText
end;                                    //func

procedure TCartMgr.RemoveItem(const AIndex: integer);
var
    i                    : Integer;
begin
    if InIndex(AIndex, FItems) then begin
        for i := AIndex to High(FItems) - 1 do
            FItems[i] := FItems[i + 1];
        SetLength(FItems, Length(FItems) - 1);
    end;                                //if
end;                                    //proc

end.

