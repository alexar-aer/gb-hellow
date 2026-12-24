/// MicroShop: single thread-safe owner of all shared data
unit uConfig;
interface
uses
    Classes,
    Contnrs,
    SysUtils,
    SyncObjs,
    Graphics,
    uConsts,
    uTypes,
    uTools,
    uPalette,
    uSerialize,
    uDeserialize;

type
    TConfig = class
    private
        FLock: TCriticalSection;
        FGoods: TProductList;
        FRoot: TGroupNode;
        FCarts: TCartList;
        FCurrent: TCart;
        FRate: TValue;
        FNextNo: Integer;
        FRootDir, FPricesDir, FCartsDir, FLogsDir, FWebDir,
            FImagesDir: string;
        FGoodsTime: TDateTime;
        FGroupMeta: TStringList;        //Group Metadata container
        procedure BuildTree;
        procedure Touch; /// autosave session after mutations
        function NextOrder(const ACode: string): Integer;
    public
        constructor Create;
        destructor Destroy; override;
        procedure Lock;
        procedure Unlock;
        /// paths / rate
        property PricesDir: string read FPricesDir;
        property CartsDir: string read FCartsDir;
        property LogsDir: string read FLogsDir;
        property WebDir: string read FWebDir;
        property ImagesDir: string read FImagesDir;
        property Rate: TValue read FRate;
        /// goods
        function Goods: TProductList;
        function Root: TGroupNode;
        function Product(const AArt: string): TProduct;
        function GroupColor(const APath: string): TColor;
        procedure ReloadGoods;
        function GoodsChanged: Boolean;
        procedure Recalc(const ARate: TValue);
        procedure SaveWeb;
        /// carts
        function Carts: TCartList;
        function Current: TCart;
        procedure SelectCart(ACart: TCart);
        function NewCart(const ACode: string): TCart;
        function ForkCart(ACart: TCart; const ACode: string): TCart;
        procedure AddItem(const AArt: string; AQty: Integer);
        procedure ChangeQty(const AArt: string; ADelta: Integer);
        procedure RemoveItem(const AArt: string);
        procedure ClearCurrent;
        procedure SetCartCode(ACart: TCart; const ACode: string);
        procedure SaveCurrent(const ACode: string);
        procedure MarkSeen(ACart: TCart);
        procedure CartTotals(ACart: TCart; out ARub, APV: TValue;
            out ANames: Integer);
        /// session
        procedure SaveSession;
        procedure DropSession;
        function SessionDirty: Boolean;
    end;

var
    Config               : TConfig;

implementation
var
    FCurrentKeyDummy     : string; /// временный ключ текущей корзины из сессии

    // Вспомогательная функция поиска узла по пути:

function FindNodeByPath(ARoot: TGroupNode; const APath: string):
    TGroupNode;
var
    i                    : Integer;
begin
    if SameText(ARoot.Path, APath) then begin
        Result := ARoot;
        Exit;
    end;
    for i := 0 to ARoot.Kids.Count - 1 do begin
        Result := FindNodeByPath(TGroupNode(ARoot.Kids[i]), APath);
        if Result <> nil then Exit;
    end;
    Result := nil;
end;

{ TConfig }

constructor TConfig.Create;
var
    i                    : Integer;
begin
    inherited Create;
    FLock := TCriticalSection.Create;
    FGoods := TProductList.Create;
    FCarts := TCartList.Create;
    FRoot := TGroupNode.Create;
    FRate := C_RATE_10000TENGE;
    FNextNo := 0;
    FRootDir :=
        IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)))
        + C_FOLDER_ROOT;
    FPricesDir := IncludeTrailingPathDelimiter(FRootDir + C_DIR_SEP +
        C_FOLDER_PRICES);
    FCartsDir := IncludeTrailingPathDelimiter(FRootDir + C_DIR_SEP +
        C_FOLDER_CARTS);
    FLogsDir := IncludeTrailingPathDelimiter(FRootDir + C_DIR_SEP +
        C_FOLDER_LOGS);
    FWebDir := IncludeTrailingPathDelimiter(FRootDir + C_DIR_SEP +
        C_FOLDER_WEB);
    FImagesDir := IncludeTrailingPathDelimiter(FRootDir + C_DIR_SEP +
        C_FOLDER_IMAGES);
    ForceDirectories(FPricesDir);
    ForceDirectories(FCartsDir);
    ForceDirectories(FLogsDir);
    ForceDirectories(FWebDir);
    ForceDirectories(FImagesDir);

    /// 1,2: прайс + журнал, затем сессия
    FGroupMeta := TStringList.Create;
    FGroupMeta.CaseSensitive := False;
    uDeserialize.LoadGoods(FPricesDir + CSV_FILE_NAME, FGoods,
        FGroupMeta);
    FGoodsTime := FileDateToDateTime(FileAge(FPricesDir +
        CSV_FILE_NAME));
    uDeserialize.LoadJournal(FLogsDir + C_JOURNAL_FILE, FCarts);
    uDeserialize.LoadSession(FLogsDir + C_SESSION_FILE, FCarts,
        FCurrentKeyDummy);
    BuildTree;
    FNextNo := 0;
    for i := 0 to FCarts.Count - 1 do
        if FCarts[i].CartNo > FNextNo then
            FNextNo := FCarts[i].CartNo;
    if FCurrentKeyDummy <> '' then
        FCurrent := FCarts.ByKey(FCurrentKeyDummy);
    if FCurrent = nil then begin
        if FCarts.Count > 0 then FCurrent := FCarts[0]
        else FCurrent := NewCart('');
    end;
end;                                    //constructor

destructor TConfig.Destroy;
begin
    try
        FRoot.Free;
    except
    end;
    try
        FCarts.Free;
    except
    end;
    try
        FGoods.Free;
    except
    end;
    try
        FLock.Free;
    except
    end;
    FGroupMeta.Free;
    inherited Destroy;
end;                                    //destructor

procedure TConfig.Lock;
begin
    FLock.Enter;
end;

procedure TConfig.Unlock;
begin
    FLock.Leave;
end;

function TConfig.Goods: TProductList;
begin
    Lock;
    try
        Result := FGoods;
    finally Unlock;
    end;
end;

function TConfig.Root: TGroupNode;
begin
    Lock;
    try
        Result := FRoot;
    finally Unlock;
    end;
end;

function TConfig.Carts: TCartList;
begin
    Lock;
    try
        Result := FCarts;
    finally Unlock;
    end;
end;

function TConfig.Current: TCart;
begin
    Lock;
    try
        Result := FCurrent;
    finally Unlock;
    end;
end;

function TConfig.Product(const AArt: string): TProduct;
begin
    Lock;
    try
        Result := FGoods.ByArt(AArt);
    finally Unlock;
    end;
end;

function TConfig.GroupColor(const APath: string): TColor;

    function Find(N: TGroupNode; const P: string): TGroupNode;
    var
        i                : Integer;
    begin
        Result := nil;
        if SameText(N.Path, P) then begin
            Result := N;
            Exit;
        end;
        for i := 0 to N.Kids.Count - 1 do begin
            Result := Find(TGroupNode(N.Kids[i]), P);
            if Result <> nil then Exit;
        end;
    end;
var
    N                    : TGroupNode;
begin
    Lock;
    try
        Result := clWindow;
        N := Find(FRoot, APath);
        if N <> nil then Result := N.BackColor;
    finally Unlock;
    end;
end;                                    //func

procedure TConfig.BuildTree;
var
    i, k, pSep           : Integer;
    P                    : TProduct;
    parts                : TStringList;
    node, kid            : TGroupNode;
    path, meta, GrCol, GrImg: string;

    procedure Paint(N: TGroupNode; AParentColor: TColor;
        AParentImg: string = '');
    var
        j                : Integer;
    begin
        if N.BackColor = clWindow then
            N.BackColor := AParentColor;

        if N.ImageKey = '' then
            N.ImageKey := AParentImg;

        for j := 0 to N.Products.Count - 1 do
            TProduct(N.Products[j]).BackColor := N.BackColor;
        for j := 0 to N.Kids.Count - 1 do
            Paint(TGroupNode(N.Kids[j]), c, N.ImageKey);
    end;
begin
    FRoot.Free;
    FRoot := TGroupNode.Create;
    FRoot.Name := CSV_FILE_NAME;
    FRoot.Path := '';
    FRoot.BackColor := clWindow;        //default color
    parts := TStringList.Create;
    try
        for i := 0 to FGoods.Count - 1 do begin
            P := FGoods[i];
            SplitGroupPath(P.GroupPath, parts);
            node := FRoot;
            path := '';
            for k := 0 to parts.Count - 1 do begin
                if path = '' then path := parts[k] else
                    path := path + C_DIR_SEP + parts[k];
                kid := node.FindKid(parts[k]);
                if kid = nil then begin
                    kid := TGroupNode.Create;
                    kid.Name := parts[k];
                    kid.Path := path;
                    kid.BackColor := clWindow; //Default color
                    node.Kids.Add(kid);
                end;
                node := kid;
            end;
            node.Products.Add(P);
        end;                            //for i

        for i := 0 to FGroupMeta.Count - 1 do begin
            path := FGroupMeta.Names[i];
            meta := FGroupMeta.ValueFromIndex[i];
            node := FindNodeByPath(FRoot, path);
            if node <> nil then begin
                pSep := Pos(C_X_SEP, meta);
                if pSep > 0 then begin
                    GrCol := Trim(Copy(meta, 1, pSep - 1));
                    GrImg := TRim(Copy(meta, pSep + 1, MaxInt));
                    node.BackColor := ParseColor(GrCol, clWindow);
                    node.ImageKey := GrImg;
                end else                    //if pSep
                if meta<>'' then
                node.BackColor := ParseColor(meta,clWindows);
            end;                        //if node <> nil
        end;                            //for i
        Paint(FRoot, clWindow, '');
    finally parts.Free;
    end;
end;                                    //proc

procedure TConfig.ReloadGoods;
begin
    Lock;
    try
        uDeserialize.LoadGoods(FPricesDir + CSV_FILE_NAME, FGoods,
            FGroupMeta);
        FGoodsTime := FileDateToDateTime(FileAge(FPricesDir +
            CSV_FILE_NAME));
        Recalc(FRate);
        BuildTree;
    finally Unlock;
    end;
end;                                    //proc

function TConfig.GoodsChanged: Boolean;
var
    fn                   : string;
begin
    fn := FPricesDir + CSV_FILE_NAME;
    Lock;
    try
        Result := FileExists(fn)
            and (FileDateToDateTime(FileAge(fn)) > FGoodsTime);
    finally Unlock;
    end;
end;                                    //func

procedure TConfig.Recalc(const ARate: TValue);
var
    i                    : Integer;
    P                    : TProduct;
begin
    Lock;
    try
        FRate := ARate;
        for i := 0 to FGoods.Count - 1 do begin
            P := FGoods[i];
            P.Rate10000 := ARate;
            P.RubRetail := P.Retail * ARate div 10000;
            P.RubBuy := P.Buy * ARate div 10000;
            P.Netto := SI0(P.Weight);
            P.Delivery := P.Netto * C_DELIVERY1000G div 1000;
        end;
    finally Unlock;
    end;
end;                                    //proc

procedure TConfig.SaveWeb;
begin
    Lock;
    try
        uSerialize.WriteWeb(FWebDir + C_WEB_GOODS_NAME, FGoods,
            FRate);
    finally Unlock;
    end;
end;                                    //proc

function TConfig.NextOrder(const ACode: string): Integer;
begin
    Result := FCarts.LastOrder(ACode) + 1;
end;

function TConfig.NewCart(const ACode: string): TCart;
begin
    Lock;
    try
        Inc(FNextNo);
        Result := TCart.Create;
        Result.Key := 'C' + IntToStr(FNextNo);
        Result.CartNo := FNextNo;
        Result.ClientCode := ACode;
        Result.IsRegistered := (ACode = '') or (ACode[1] <> '+');
        Result.OrderNo := NextOrder(ACode);
        Result.Rate10000 := FRate;
        FCarts.Add(Result);
        FCurrent := Result;
        Touch;
    finally Unlock;
    end;
end;                                    //func

function TConfig.ForkCart(ACart: TCart; const ACode: string): TCart;
var
    i                    : Integer;
    it                   : TCartItem;
begin
    Lock;
    try
        Inc(FNextNo);
        Result := TCart.Create;
        Result.Key := 'C' + IntToStr(FNextNo);
        Result.CartNo := FNextNo;
        Result.ClientCode := ACode;
        Result.IsRegistered := (ACode = '') or (ACode[1] <> '+');
        Result.OrderNo := NextOrder(ACode);
        Result.Rate10000 := FRate;
        for i := 0 to ACart.Items.Count - 1 do begin
            it := TCartItem.Create;
            it.Articule := ACart.Items[i].Articule;
            it.Qty := ACart.Items[i].Qty;
            Result.Items.Add(it);
        end;
        ACart.Dirty := False; /// старый заказ остаётся чистым
        FCarts.Add(Result);
        FCurrent := Result;
        Touch;
    finally Unlock;
    end;
end;                                    //func

procedure TConfig.SelectCart(ACart: TCart);
begin
    Lock;
    try
        if ACart = nil then Exit;
        FCurrent := ACart;
        if ACart.Saved and (ACart.Items.Count = 0) and (ACart.FileName
            <> '') then
            uDeserialize.LoadCartFile(FCartsDir + ACart.FileName,
                ACart);
        ACart.Seen := True;
    finally Unlock;
    end;
end;                                    //proc

procedure TConfig.MarkSeen(ACart: TCart);
begin
    Lock;
    try
        if ACart <> nil then ACart.Seen := True;
    finally Unlock;
    end;
end;                                    //proc

procedure TConfig.AddItem(const AArt: string; AQty: Integer);
var
    it                   : TCartItem;
begin
    Lock;
    try
        if FCurrent = nil then Exit;
        /// правка сохранённой корзины = новый заказ-копия
        if FCurrent.Saved then
            FCurrent := ForkCart(FCurrent, FCurrent.ClientCode);
        it := FCurrent.Items.ByArt(AArt);
        if it = nil then begin
            it := TCartItem.Create;
            it.Articule := AArt;
            it.Qty := 0;
            FCurrent.Items.Add(it);
        end;
        it.Qty := it.Qty + AQty;
        FCurrent.Dirty := True;
        Touch;
    finally Unlock;
    end;
end;                                    //proc

procedure TConfig.ChangeQty(const AArt: string; ADelta: Integer);
var
    it                   : TCartItem;
begin
    Lock;
    try
        if FCurrent = nil then Exit;
        if FCurrent.Saved then
            FCurrent := ForkCart(FCurrent, FCurrent.ClientCode);
        it := FCurrent.Items.ByArt(AArt);
        if it = nil then Exit;
        it.Qty := it.Qty + ADelta;
        if it.Qty < 1 then it.Qty := 1;
        FCurrent.Dirty := True;
        Touch;
    finally Unlock;
    end;
end;                                    //proc

procedure TConfig.RemoveItem(const AArt: string);
var
    it                   : TCartItem;
begin
    Lock;
    try
        if FCurrent = nil then Exit;
        if FCurrent.Saved then
            FCurrent := ForkCart(FCurrent, FCurrent.ClientCode);
        it := FCurrent.Items.ByArt(AArt);
        if it <> nil then FCurrent.Items.Remove(it);
        FCurrent.Dirty := True;
        Touch;
    finally Unlock;
    end;
end;                                    //proc

procedure TConfig.ClearCurrent;
begin
    Lock;
    try
        if FCurrent = nil then Exit;
        if FCurrent.Saved then
            FCurrent := ForkCart(FCurrent, FCurrent.ClientCode);
        FCurrent.Items.Clear;
        FCurrent.Dirty := True;
        Touch;
    finally Unlock;
    end;
end;                                    //proc

procedure TConfig.SetCartCode(ACart: TCart; const ACode: string);
begin
    Lock;
    try
        if ACart = nil then Exit;
        if ACart.Saved then ACart := ForkCart(ACart, ACode)
        else begin
            ACart.ClientCode := ACode;
            ACart.IsRegistered := (ACode = '') or (ACode[1] <> '+');
            ACart.OrderNo := NextOrder(ACode);
            ACart.Dirty := True;
        end;
        FCurrent := ACart;
        Touch;
    finally Unlock;
    end;
end;                                    //proc

procedure TConfig.SaveCurrent(const ACode: string);
var
    rub, pv              : TValue;
    names                : Integer;
begin
    Lock;
    try
        if FCurrent = nil then Exit;
        if ACode <> '' then begin
            FCurrent.ClientCode := ACode;
            FCurrent.IsRegistered := ACode[1] <> '+';
            FCurrent.OrderNo := NextOrder(ACode);
        end;
        if FCurrent.ClientCode = '' then Exit;  /// код обязателен для сохранения
        if FCurrent.Saved then
            FCurrent := ForkCart(FCurrent, FCurrent.ClientCode);
        CartTotals(FCurrent, rub, pv, names);
        FCurrent.FileName := C_CART_PREFIX + C_CLIENT_PREFIX
            + LZ(FCurrent.ClientCode, C_CLIENT_DIGITS
            + IfThen(FCurrent.ClientCode[1] = '+', 2, 0))
            + '_' + LogDate + '_' + LZ(FCurrent.OrderNo, 3) +
            C_CLIENT_EXT;
        uSerialize.WriteCart(FCartsDir + FCurrent.FileName, FCurrent,
            FGoods);
        uSerialize.AppendJournal(FLogsDir + C_JOURNAL_FILE, FCurrent,
            rub, pv, names);
        FCurrent.Saved := True;
        FCurrent.Dirty := False;
        FCurrent.Seen := True;
        Touch;
    finally Unlock;
    end;
end;                                    //proc

procedure TConfig.CartTotals(ACart: TCart; out ARub, APV: TValue;
    out ANames: Integer);
var
    i                    : Integer;
    P                    : TProduct;
    sum                  : TValue;
begin
    Lock;
    try
        ARub := 0;
        APV := 0;
        ANames := 0;
        if ACart = nil then Exit;
        for i := 0 to ACart.Items.Count - 1 do begin
            P := FGoods.ByArt(ACart.Items[i].Articule);
            if P = nil then Continue;
            if ACart.IsRegistered then sum := P.RubBuy else
                sum := P.RubRetail;
            ARub := ARub + sum * ACart.Items[i].Qty;
            APV := APV + P.PackValue100 * ACart.Items[i].Qty;
            Inc(ANames);
        end;
    finally
        Unlock;
    end;
end;                                    //proc

function TConfig.SessionDirty: Boolean;
var
    i                    : Integer;
begin
    Lock;
    try
        Result := False;
        for i := 0 to FCarts.Count - 1 do
            if FCarts[i].Dirty or not FCarts[i].Saved then begin
                Result := True;
                Exit;
            end;
    finally Unlock;
    end;
end;                                    //func

procedure TConfig.Touch;
begin
    /// вызывается внутри Lock: пишем сессию сразу (защита от аварий)
    if SessionDirty then
        uSerialize.WriteSession(FLogsDir + C_SESSION_FILE, FCarts,
            FCurrent.Key)
    else if FileExists(FLogsDir + C_SESSION_FILE) then
        DeleteFile(FLogsDir + C_SESSION_FILE);
end;                                    //proc

procedure TConfig.SaveSession;
begin
    Lock;
    try
        if SessionDirty then
            uSerialize.WriteSession(FLogsDir + C_SESSION_FILE, FCarts,
                FCurrent.Key)
        else DropSession;
    finally Unlock;
    end;
end;                                    //proc

procedure TConfig.DropSession;
begin
    if FileExists(FLogsDir + C_SESSION_FILE) then
        DeleteFile(FLogsDir + C_SESSION_FILE);
end;                                    //proc

initialization
    try
        Config := TConfig.Create;
    except
        on E: Exception do begin
            WriteLog('CRITICAL[Config.Create]: ' + E.ClassName + ': '
                + E.Message, C_LOG_CRITICAL);
            Config := nil;              /// полуобъект не оставляем
        end;
    end;
finalization
    WriteLog('FIN: uConfig begin', C_LOG_DEBUG);
    try
        FreeAndNil(Config);
    except
        on E: Exception do
            WriteLog('EXC[Config.final]: ' + E.ClassName + ': ' +
                E.Message,
                C_LOG_ERROR);
    end;
    WriteLog('FIN: uConfig end', C_LOG_DEBUG);
end.

