/// MicroShop: ALL deserialization lives here
unit uDeserialize;
interface
uses
    Classes,
    SysUtils,
    Graphics,
    uConsts,
    uTypes,
    uTools,
    uPalette;

function ParseProduct(const ARow: string): TProduct;
procedure LoadGoods(const AFile: string; AGoods: TProductList;
    AMeta: TStringList);
procedure LoadJournal(const AFile: string; ACarts: TCartList);
procedure LoadCartFile(const AFile: string; ACart: TCart);
procedure LoadSession(const AFile: string; ACarts: TCartList;
    out ACurrentKey: string);

implementation

function ParseProduct(const ARow: string): TProduct;
var
    cols                 : TStringList;
    i, p                 : Integer;
    s, pKey, pVal        : string;
begin
    Result := nil;
    cols := TStringList.Create;
    try
        SplitCSV(ARow, cols);
        if cols.Count < CSV_FIELDS_COUNT - 1 then Exit;
        Result := TProduct.Create;
        Result.Group := Trim(cols[COL_GROUP]);
        Result.Articule := Trim(cols[COL_ARTICULE]);
        Result.Name := Trim(cols[COL_NAME]);
        Result.Weight := Trim(cols[COL_WEIGHT]);
        Result.Retail := SI0(cols[COL_RETAIL]);
        Result.Buy := SI0(cols[COL_BUY]);
        Result.Wholesale100 := SI100(cols[COL_WHOLESALE]);
        Result.PackValue100 := SI100(cols[COL_PACKVALUE]);
        Result.Pack := 1;
        Result.URL := C_URL_PREFIX + Result.Articule;
        Result.GroupPath := StringReplace(Result.Group, '/', '\',
            [rfReplaceAll]);
        for i := COL_COMMENT to cols.Count - 1 do begin
            s := Trim(cols[i]);
            if s = '' then Continue;
            p := Pos('=', s);
            if (p > 1) and (Pos(' ', Copy(s, 1, p - 1)) = 0) then begin
                pKey := LowerCase(Copy(s, 1, p - 1));
                pVal := Copy(s, p + 1, MaxInt);
                if pKey = C_X_PACK then Result.Pack := SI0(pVal, 1)
                else if pKey = C_X_STOCK then Result.Stock := SI0(pVal)
                else if pKey = C_X_URL then Result.URL := pVal
                else if pKey = C_X_GROUP_IMAGE then
                    Result.GroupImage := AnsiDequotedStr(pVal, '"')
                else if pKey = C_X_GROUP_BACK_COLOR then
                    Result.ColorKV := pVal
                else Result.Comment := Result.Comment + C_SPACE + s;
            end else
                Result.Comment := Trim(Result.Comment + C_SPACE + s);
        end;
        Result.BackColor := clWindow;
    finally cols.Free;
    end;
end;                                    //func

procedure LoadGoods(const AFile: string; AGoods: TProductList;
    AMeta: TStringList);
var
    sl                   : TStringList;
    i                    : Integer;
    row                  : string;
    P                    : TProduct;
begin
    AGoods.Clear;
    if not FileExists(AFile) then Exit;
    if AMeta <> nil then AMeta.Clear;

    sl := TStringList.Create;
    try
        sl.LoadFromFile(AFile);
        for i := 1 to sl.Count - 1 do begin
            row := TrimComment(sl[i]);
            if (row <> '') then begin
                P := ParseProduct(row);
                if (P <> nil) then begin
                    if (P.Articule <> '') then AGoods.Add(P)
                    else begin          //Строка метаданных группы
                        if (AMeta <> nil) and (P.Group <> '') then
                            AMeta.Add(P.GroupPath + C_KEY_VALUE_SEP +
                                P.ColorKV + C_X_SEP + P.GroupImage);
                        P.Free;
                    end                 //else if Articule<>''
                end;                    //if P<> nil
            end;                        // if row<>''
        end;                            //for i
    finally sl.Free;
    end; //finally..try TStringList
end;                                    //proc

procedure LoadJournal(const AFile: string; ACarts: TCartList);
var
    sl, cols             : TStringList;
    i, p, nOrder         : Integer;
    fn, code             : string;
    C                    : TCart;
begin
    if not FileExists(AFile) then Exit;
    sl := TStringList.Create;
    cols := TStringList.Create;
    try
        sl.LoadFromFile(AFile);
        for i := 0 to sl.Count - 1 do begin
            SplitCSV(sl[i], cols);
            if cols.Count < 1 then Continue;
            fn := cols[0];
            p := Pos(C_CLIENT_PREFIX, fn);
            if p = 0 then Continue;
            Inc(p, Length(C_CLIENT_PREFIX));
            code := Copy(fn, p, C_CLIENT_DIGITS);
            if (code <> '') and (code[1] = '+') then
                code := code + Copy(fn, p + C_CLIENT_DIGITS, 2);
            nOrder := SI0(cols.Values['order'], 0);
            if nOrder = 0 then nOrder := ACarts.LastOrder(code) + 1;
            if ACarts.ByClientOrder(code, nOrder) <> nil then
                Continue;
            C := TCart.Create;
            C.Key := 'J' + IntToStr(ACarts.Count + 1);
            C.ClientCode := code;
            C.OrderNo := nOrder;
            C.IsRegistered := (code = '') or (code[1] <> '+');
            C.Saved := True;
            C.Seen := True;
            C.FileName := fn;
            ACarts.Add(C);
        end;
    finally cols.Free;
        sl.Free;
    end;
end;                                    //proc

procedure LoadCartFile(const AFile: string; ACart: TCart);
var
    sl                   : TStringList;
    i                    : Integer;
    P                    : TProduct;
    it                   : TCartItem;
begin
    if not FileExists(AFile) then Exit;
    sl := TStringList.Create;
    try
        sl.LoadFromFile(AFile);
        ACart.Items.Clear;
        for i := 0 to sl.Count - 1 do begin
            P := ParseProduct(TrimComment(sl[i]));
            if P = nil then Continue;
            if (P.Articule = '') or (Pos(C_KEY_VALUE_SEP, P.Articule)
                > 0)
                or (SameText(P.Articule, 'ARTICULE')) then begin
                P.Free;
                Continue;
            end;
            it := ACart.Items.ByArt(P.Articule);
            if it = nil then begin
                it := TCartItem.Create;
                it.Articule := P.Articule;
                it.Qty := 0;
                ACart.Items.Add(it);
            end;
            if P.Stock > 0 then it.Qty := it.Qty + P.Stock
            else it.Qty := it.Qty + 1;
            P.Free;
        end;
    finally sl.Free;
    end;
end;                                    //proc

procedure LoadSession(const AFile: string; ACarts: TCartList;
    out ACurrentKey: string);
var
    sl, parts            : TStringList;
    i                    : Integer;
    C                    : TCart;
    it                   : TCartItem;
begin
    ACurrentKey := '';
    if not FileExists(AFile) then Exit;
    sl := TStringList.Create;
    parts := TStringList.Create;
    try
        sl.LoadFromFile(AFile);
        for i := 0 to sl.Count - 1 do begin
            if Pos('CURRENT=', sl[i]) = 1 then
                ACurrentKey := Copy(sl[i], 9, MaxInt)
            else if Pos('CART=', sl[i]) = 1 then begin
                SplitCSV(Copy(sl[i], 6, MaxInt), parts, ['|']);
                if parts.Count < 10 then Continue;
                if ACarts.ByKey(parts[0]) <> nil then Continue;
                C := TCart.Create;
                C.Key := parts[0];
                C.CartNo := SI0(parts[1], 1);
                C.ClientCode := parts[2];
                C.OrderNo := SI0(parts[3], 1);
                C.IsRegistered := parts[4] = '1';
                C.Saved := parts[5] = '1';
                C.Dirty := parts[6] = '1';
                C.Seen := parts[7] = '1';
                C.FileName := parts[8];
                C.Rate10000 := SI0(parts[9], C_RATE_10000TENGE);
                ACarts.Add(C);
            end else if Pos('ITEM=', sl[i]) = 1 then begin
                SplitCSV(Copy(sl[i], 6, MaxInt), parts, ['|']);
                if parts.Count < 3 then Continue;
                C := ACarts.ByKey(parts[0]);
                if C = nil then Continue;
                it := TCartItem.Create;
                it.Articule := parts[1];
                it.Qty := SI0(parts[2], 1);
                C.Items.Add(it);
            end;
        end;
    finally parts.Free;
        sl.Free;
    end;
end;                                    //proc

end.

