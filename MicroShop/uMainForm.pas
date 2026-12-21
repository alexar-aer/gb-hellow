/// MicroShop main form: TreeView groups/clients, colored product list
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uMainForm;
interface
uses
    /// 15 Common uses:
    Windows,
    Messages,
    SysUtils,
    Variants,
    Classes,
    Graphics,
    Controls,
    Forms,
    Dialogs,
    StdCtrls,
    ExtCtrls,
    ShellAPI,
    Buttons,
    JPEG,
    ComCtrls,

    /// 10 Project uses:
    uConsts,
    uTypes,
    uTools,
    uProdCache,
    uCartMgr,
    uDesktop,
    uSplash,
    uGroups,
    uClientPrices,
    uPalette;

type
    TMainForm = class(TForm)
        pnlLeft: TPanel;
        pnlRight: TPanel;
        pnlTop: TPanel;
        pnlBottom: TPanel;
        pnlCenter: TPanel;
        pnlEdits: TPanel;
        pnlProductTools: TPanel;
        pnlCartTools: TPanel;
        splLeft: TSplitter;
        splRight: TSplitter;
        splProductTool: TSplitter;
        splClients: TSplitter;
        pbMain: TPaintBox;
        lbProductList: TListBox;
        lbCarts: TListBox;
        lblInfo: TLabel;
        lblStatus: TLabel;
        lblLink: TLabel;
        lblFind: TLabel;
        lblRate10000: TLabel;
        lblFeePercent: TLabel;
        lblCurrentCart: TLabel;
        lblCurrentGroup: TLabel;
        edtFind: TEdit;
        edtRate10000: TEdit;
        edtFeePercent: TEdit;
        lbLog: TListBox;
        btnSave: TBitBtn;
        btnClear: TBitBtn;
        Timer1: TTimer;
        chkAllCheck: TCheckBox;
        chkUncheckAll: TCheckBox;
        tvGroups: TTreeView;
        tvClients: TTreeView;
        procedure FormCreate(Sender: TObject);
        procedure FormDestroy(Sender: TObject);
        procedure Timer1Timer(Sender: TObject);
        procedure pbMainPaint(Sender: TObject);
        procedure lblLinkClick(Sender: TObject);
        procedure edtRateChange(Sender: TObject);
        procedure btnSaveClick(Sender: TObject);
        procedure btnClearClick(Sender: TObject);
        procedure lbProductListDblClick(Sender: TObject);
        procedure lbCartsDblClick(Sender: TObject);
        procedure edtFindChange(Sender: TObject);
        procedure chkAllCheckClick(Sender: TObject);
        procedure chkUncheckAllClick(Sender: TObject);
        procedure FormResize(Sender: TObject);
        procedure FormKeyDown(Sender: TObject; var Key: Word;
            Shift: TShiftState);
        procedure FormKeyPress(Sender: TObject; var Key: Char);
        procedure lblInfoDblClick(Sender: TObject);
        procedure lbCartsClick(Sender: TObject);
        procedure lblLinkMouseMove(Sender: TObject; Shift:
            TShiftState; X,
            Y: Integer);
        procedure lbProductListDrawItem(Control: TWinControl;
            Index: Integer; Rect: TRect; State: TOwnerDrawState);
        procedure lblStatusDblClick(Sender: TObject);
        procedure tvClientsCustomDrawItem(Sender:
            TCustomTreeView;
            Node: TTreeNode; State: TCustomDrawState; var DefaultDraw:
            Boolean);
        procedure tvClientsChange(Sender: TObject; Node:
            TTreeNode);
        procedure tvClientsDblClick(Sender: TObject);
        procedure tvGroupsChange(Sender: TObject; Node: TTreeNode);
        procedure lbProductListClick(Sender: TObject);
        procedure pbMainClick(Sender: TObject);
    private
        FCartMgr: TCartMgr;
        FRoot, FPricesDir, FImagesDir,
            FWebDir, FCartsDir, FLogsDir: string;
        FCurrentImg: TBitmap;
        FCurrentPictureFile: string;
        FBaseTree: TGroupTree;
        FClientTrees: array of TGroupTree;
        FListItems: TIntegerDynArray;   /// индексы в Tree.Cache
        FListTree: TGroupTree;          /// источник текущего списка
        FListArticles: TStringList;
        FClientPriced: TStringList;     /// артикулы клиентского прайса
        FClientCodes: TStringList;
        FMarkArts, FSeenCarts: TStringList;  //жирное выделение особых позиций
        FGroupBack: TColor;
        FFilter: string;
        FStartedAt: Cardinal;
        procedure LoadImage(const Art: string);
        procedure RefreshGroupTrees;
        procedure FillTvGroups;
        procedure AddGroupNode(AParent: TTreeNode; ANode: TGroupNode);
        procedure RefreshClientTrees;
        procedure RefreshProductList;
        procedure RefreshCartList;
        procedure RefreshClientPriced;
        procedure UpdateGroupColor;
        procedure Log(const S: string; const LogLevel: Integer =
            C_LOG_INFO);
        procedure SelectProduct(AIndex: Integer);
        procedure ShowProductInfo(AIndex: Integer);
        procedure EditCartItem(AIndex: Integer);
        procedure EditProductPrice(AIndex: Integer);
        procedure AddToCart(const Art: string);
        procedure ChangeQty(ADelta: Integer);
        procedure NewCartRequest;
        procedure OpenCartForClient(const ACode: string);
        procedure CheckAndLoadGoods;
        procedure UpdateStatus;
        procedure RebuildMarks;         //особое выделение строк листов
        function ClientHasUnseenCart(const ACode: string): Boolean;
    public
        CurrentProductIdx: Integer;
        CurrentProductArticule: TArticule;
        procedure AppException(Sender: TObject; E: Exception);
    end;

var
    MainForm             : TMainForm;

implementation
{$R *.dfm}

{ ==== lifecycle ==== }

procedure TMainForm.FormCreate(Sender: TObject);
begin
    Application.OnException := AppException;
    InstallCriticalFilter;
    DoubleBuffered := True;
    pnlCenter.DoubleBuffered := True;
    FRoot := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)))
        + C_FOLDER_ROOT;
    FPricesDir := IncludeTrailingPathDelimiter(FRoot + C_DIR_SEP +
        C_FOLDER_PRICES);
    FImagesDir := IncludeTrailingPathDelimiter(FRoot + C_DIR_SEP +
        C_FOLDER_IMAGES);
    FWebDir := IncludeTrailingPathDelimiter(FRoot + C_DIR_SEP +
        C_FOLDER_WEB);
    FCartsDir := IncludeTrailingPathDelimiter(FRoot + C_DIR_SEP +
        C_FOLDER_CARTS);
    FLogsDir := IncludeTrailingPathDelimiter(FRoot + C_DIR_SEP +
        C_FOLDER_LOGS);
    ForceDirectories(FPricesDir);
    ForceDirectories(FImagesDir);
    ForceDirectories(FWebDir);
    ForceDirectories(FCartsDir);
    ForceDirectories(FLogsDir);
    uDesktop.PathImages := FImagesDir;
    ClientPricesDir := FPricesDir;
    FCartMgr := TCartMgr.Create(FCartsDir, FLogsDir + C_JOURNAL_FILE);
    try
        if FileExists(FCartMgr.JournalFile) then
            lbLog.Items.LoadFromFile(FCartMgr.JournalFile);
    except
        Error('Reading Journal file:' + FCartMgr.JournalFile);
    end;                                //except..try LoadFromFile
    FCurrentImg := TBitmap.Create;
    FListArticles := TStringList.Create;
    FClientPriced := TStringList.Create;
    FClientCodes := TStringList.Create;

    FMarkArts := TStringList.Create;
    FMarkArts.Sorted := True;
    FMarkArts.Duplicates := dupIgnore;
    FMarkArts.CaseSensitive := False;
    FSeenCarts := TStringList.Create;
    FSeenCarts.CaseSensitive := False;

    FBaseTree := TGroupTree.Create;
    CurrentProductIdx := C_DEFAULT;
    CurrentProductArticule := '';
    /// списки: владелец-отрисовка для цвета/жирного/акцента
    lbProductList.Style := lbOwnerDrawFixed;
    lbProductList.OnDrawItem := lbProductListDrawItem;
    pnlLeft.Width := ClientWidth div 4;
    pnlRight.Width := ClientWidth div 4;
    lblInfo.Caption := 'Выберите товар';
    edtRate10000.Text := IntToStr(C_RATE_10000TENGE);
    lblRate10000.Caption := '&Kурс 10000 тенге:';
    edtFeePercent.Text := IntToStr(C_FEE_COMISSION) + ' %';
    lblFeePercent.Caption := 'Комиссия %';
    btnSave.Caption := 'Сохранить заказ';
    btnClear.Caption := 'Очистить';
    Timer1.Interval := C_Timer_Interval;
    lbProductList.ItemHeight := lbProductList.Canvas.TextHeight('Wg')
        + 6;
    lbCarts.ItemHeight := lbCarts.Canvas.TextHeight('Wg')
        + 6;
    Log('MicroShop started.');
    CheckAndLoadGoods;
    RefreshGroupTrees;
    RefreshClientTrees;
    RefreshCartList;
    FStartedAt := GetTickCount;
    Timer1.Tag := 2500;
end;                                    //proc

procedure TMainForm.FormDestroy(Sender: TObject);
var
    i                    : Integer;
begin
    Timer1.Enabled := False;
    lbProductList.OnDrawItem := nil;
    lbProductList.OnClick := nil;
    lbProductList.OnDblClick := nil;
    lbCarts.OnClick := nil;
    lbCarts.OnDblClick := nil;
    tvGroups.OnChange := nil;
    tvClients.OnChange := nil;
    tvClients.OnDblClick := nil;
    tvClients.OnCustomDrawItem := nil;
    try
        lbProductList.Clear;
        lbCarts.Clear;
        tvGroups.Items.Clear;
        tvClients.Items.Clear;
        SetLength(FListItems, 0);
        FListTree := nil;
        ClearCache;
        for i := 0 to High(FClientTrees) do FClientTrees[i].Free;
        SetLength(FClientTrees, 0);
        FreeAndNil(FBaseTree);
    except on E: Exception do
            LogException(E, 'EXC[Destroy.cache]:', C_LOG_ERROR);
    end;
    try
        FreeAndNil(FCurrentImg);
    except
    end;
    try
        FreeAndNil(FListArticles);
    except
    end;
    try
        FreeAndNil(FClientPriced);
    except
    end;
    try
        FreeAndNil(FClientCodes);
    except
    end;
    try
        FreeAndNil(FMarkArts);
    except
    end;
    try
        FreeAndNil(FSeenCarts);
    except
    end;
    try
        FreeAndNil(FCartMgr);
    except
    end;
    try
        Log('MicroShop closed.');
    except
    end;
end;                                    //proc

procedure TMainForm.AppException(Sender: TObject; E: Exception);
begin
    LogException(E, 'EXC[VCL.OnException]:');
end;                                    //proc

{ ==== goods loading ==== }

procedure TMainForm.CheckAndLoadGoods;
begin
    if FileExists(FPricesDir + CSV_FILE_NAME) then begin
        if FileDateToDateTime(FileAge(FPricesDir + CSV_FILE_NAME)) >
            LastModify then begin
            LoadGoods(FPricesDir + CSV_FILE_NAME);
            SaveWebGoods(FWebDir + C_WEB_GOODS_NAME);
            RefreshGroupTrees;
            RefreshClientPriced;
            if CurrentProductArticule <> '' then begin
                CurrentProductIdx :=
                    FindProduct(CurrentProductArticule);
                if InIndex(CurrentProductIdx, GoodsCache) then
                    ShowProductInfo(CurrentProductIdx);
            end;
            lblStatus.Caption :=
                Format('Загружено: %d тов. / пропущено: %d',
                [Length(GoodsCache), LastDropped]);
            Log('Goods loaded: ' + LZ(Length(GoodsCache)) +
                ', skipped '
                + LZ(LastDropped) + '.', C_LOG_INFO);
            pbMain.Invalidate;
        end;
    end else
        Error('GOODS File [' + FPricesDir + CSV_FILE_NAME +
            '] not found!');
end;                                    //proc

procedure TMainForm.Timer1Timer(Sender: TObject);
var
    Elapsed              : Cardinal;
begin
    try
        CheckAndLoadGoods;
        if Timer1.Tag > 0 then begin
            Elapsed := GetTickCount - FStartedAt;
            if Integer(Elapsed) >= Timer1.Tag then begin
                FadeSplash;
                Timer1.Tag := 0;
            end;
        end;
    except
        on E: Exception do
            LogException(E, 'EXC[Timer1]:', C_LOG_ERROR);
    end;
end;                                    //proc

{ ==== group trees ==== }

procedure TMainForm.RefreshGroupTrees;
var
    i, n                 : Integer;
    codes                : TStringList;
    cache                : TStringListDynArray;
    sel                  : string;
begin
    FListTree := nil;
    sel := '';
    if tvGroups.Selected <> nil then
        sel := TGroupNode(tvGroups.Selected.Data).Path;
    for i := 0 to High(FClientTrees) do FClientTrees[i].Free;
    SetLength(FClientTrees, 0);
    /// корень = имя текущего прайса
    FBaseTree.Build(ExtractFileName(CSV_FILE_NAME), GoodsCache,
        False);
    /// клиентские прайсы — отдельные корневые группы
    codes := TStringList.Create;
    try
        ListClientPriceCodes(codes);
        SetLength(FClientTrees, codes.Count);
        for i := 0 to codes.Count - 1 do begin
            FClientTrees[i] := TGroupTree.Create;
            SetLength(cache, 0);
            LoadGoodsInto(cache, ClientPriceFile(codes[i]));
            FClientTrees[i].Build(ClientPriceName(codes[i]), cache,
                True);
        end;
    finally
        codes.Free;
    end;
    FillTvGroups;
    n := 0;
    while (n < tvGroups.Items.Count) and (sel <> '')
        and (TGroupNode(tvGroups.Items[n].Data).Path <> sel) do
        Inc(n);
    if n < tvGroups.Items.Count then
        tvGroups.Items[n].Selected := True
    else if tvGroups.Items.Count > 0 then
        tvGroups.Items[0].Selected := True;
    RefreshProductList;
end;                                    //proc

procedure TMainForm.AddGroupNode(AParent: TTreeNode; ANode:
    TGroupNode);
var
    tn                   : TTreeNode;
    i                    : Integer;
begin
    tn := tvGroups.Items.AddChildObject(AParent,
        ANode.Name + ' (' + LZ(ANode.SubCount, 1) + ')', ANode);
    for i := 0 to High(ANode.Kids) do AddGroupNode(tn, ANode.Kids[i]);
end;                                    //proc

procedure TMainForm.FillTvGroups;
var
    i                    : Integer;
    tn                   : TTreeNode;
begin
    tvGroups.Items.BeginUpdate;
    try
        tvGroups.Items.Clear;
        tn := tvGroups.Items.AddChildObject(nil, FBaseTree.Root.Name,
            FBaseTree.Root);
        for i := 0 to High(FBaseTree.Root.Kids) do
            AddGroupNode(tn, FBaseTree.Root.Kids[i]);
        tn.Expand(False);
        for i := 0 to High(FClientTrees) do begin
            tn := tvGroups.Items.AddChildObject(nil,
                FClientTrees[i].Root.Name,
                FClientTrees[i].Root);
            tn.Expand(False);
        end;
    finally
        tvGroups.Items.EndUpdate;
    end;
end;                                    //proc

procedure TMainForm.tvGroupsChange(Sender: TObject; Node: TTreeNode);
begin
    if csDestroying in ComponentState then Exit;
    if Node = nil then Exit;
    lblCurrentGroup.Caption := 'GROUP: '
        + TGroupNode(Node.Data).Path;
    UpdateGroupColor;
    RefreshProductList;
end;                                    //proc

procedure TMainForm.UpdateGroupColor;
var
    node                 : TGroupNode;
    html                 : string;
begin
    node := nil;
    if tvGroups.Selected <> nil then
        node := TGroupNode(tvGroups.Selected.Data);
    html := '';
    if node <> nil then html := node.EffectiveColor;
    /// цвет из прайса (#RRGGBB); нет — системный/гамма
    FGroupBack := ParseColor(html, ListBack);
    lbProductList.Color := FGroupBack;
    lbProductList.Font.Color := ContrastColor(FGroupBack);
    lbProductList.Invalidate;
end;                                    //proc

procedure TMainForm.chkAllCheckClick(Sender: TObject);
begin
    tvGroups.FullCollapse;
end;                                    //proc

procedure TMainForm.chkUncheckAllClick(Sender: TObject);
begin
    tvGroups.FullExpand;
end;                                    //proc

{ ==== product list ==== }

procedure TMainForm.RefreshProductList;
var
    node                 : TGroupNode;
    idxArr               : TIntegerDynArray;
    i, k                 : Integer;
    SL                   : TStringList;
    art, nm              : string;
begin
    FListTree := nil;
    SetLength(FListItems, 0);
    FListArticles.Clear;
    lbProductList.Items.BeginUpdate;
    try
        lbProductList.Clear;
        if tvGroups.Selected <> nil then begin
            node := TGroupNode(tvGroups.Selected.Data);
            FListTree := node.Tree;
            node.Collect(idxArr); /// текущая группа + все вложенные
            for k := 0 to High(idxArr) do begin
                SL := FListTree.Cache[idxArr[k]];
                if SL = nil then Continue;
                art := SL.Values[C_X_ARTICULE];
                nm := SL.Values[C_X_NAME];
                if (FFilter <> '') and (Pos(FFilter, UpperCase(art)) =
                    0)
                    and (Pos(FFilter, UpperCase(nm)) = 0) then
                    Continue;
                i := Length(FListItems);
                SetLength(FListItems, i + 1);
                FListItems[i] := idxArr[k];
                FListArticles.Add(art);
                lbProductList.Items.Add(art + C_SPACE + nm);
            end;
        end;
    finally
        lbProductList.Items.EndUpdate;
    end;
    lbProductList.Invalidate;
end;                                    //proc

procedure TMainForm.lbProductListDrawItem(Control: TWinControl;
    Index: Integer; Rect: TRect; State: TOwnerDrawState);
var
    lb                   : TListBox;
    art                  : string;
    back, fc             : TColor;
begin
    if csDestroying in ComponentState then Exit;
    if FListArticles = nil then Exit;
    lb := Control as TListBox;
    art := '';
    if (Index >= 0) and (Index < FListArticles.Count) then
        art := FListArticles[Index];
    back := lb.Color;
    if odSelected in State then back := DarkenColor(back, 70);
    fc := ContrastColor(back);
    /// акцентный цвет — товар есть в клиентском прайсе
    if (FClientPriced <> nil)
        and (FClientPriced.IndexOf(art) >= 0) then
        fc := AccentColor(lb.Color);
    lb.Canvas.Brush.Color := back;
    lb.Canvas.Font.Color := fc;
    /// жирный — товар в текущей корзине
    if (FMarkArts <> nil)
        and (FMarkArts.Count > 0)
        and (FMarkArts.IndexOf(art) >= 0) then
        lb.Canvas.Font.Style := [fsBold]
    else lb.Canvas.Font.Style := [];

    lb.Canvas.FillRect(Rect);
    lb.Canvas.TextOut(Rect.Left + 2, Rect.Top + 1,
        lb.Items[Index]);
    lb.Canvas.Font.Style := [];
end;                                    //proc

procedure TMainForm.SelectProduct(AIndex: integer);
var
    i                    : Integer;
begin
    if (FListTree <> nil) and InIndex(AIndex, FListTree.Cache) then
        begin
        CurrentProductIdx := AIndex;
        CurrentProductArticule :=
            FListTree.Cache[AIndex].Values[C_X_ARTICULE];
        ShowProductInfo(AIndex);
        LoadImage(CurrentProductArticule);
        pbMain.Invalidate;
        i := FListArticles.IndexOf(CurrentProductArticule);
        if i >= 0 then lbProductList.ItemIndex := i;
    end;
end;                                    //proc

procedure TMainForm.ShowProductInfo(AIndex: integer);
var
    SL                   : TStringList;
    rate, price          : TValue;
    art, nm, key         : string;
begin
    /// CHG: источник — артикул, а не индекс чужого кеша
    SL := ProductSL(CurrentProductArticule);
    if SL = nil then Exit;
    art := SL.Values[C_X_ARTICULE];
    rate := SI0(edtRate10000.Text);
    key := IfThen(FCartMgr.Current.IsRegistered, C_X_BUY, C_X_RETAIL);
    price := SI0(SL.Values[key]);
    nm := SL.Values[C_X_NAME] + IfThen(FCartMgr.Current.IsRegistered,
        ' VIP', '');
    lblInfo.Caption := art + C_SPACE + nm + ' | ' + LZ(price) +
        ' тг / '
        + LZ(price * rate div 10000, 1) + ' руб'
        + IfThen(SL.Values[C_X_STOCK] <> '', ' | ост.' +
        SL.Values[C_X_STOCK]);
    lblLink.Caption := SL.Values[C_X_URL];
    Info('Selected: ' + art);
end;                                    //proc

procedure TMainForm.lbProductListDblClick(Sender: TObject);
var
    i                    : Integer;
begin
    i := lbProductList.ItemIndex;
    if InIndex(i, FListItems) then
        AddToCart(FListTree.Cache[FListItems[i]].Values[C_X_ARTICULE])
end;                                    //proc

procedure TMainForm.edtFindChange(Sender: TObject);
begin
    FFilter := UpperCase(Trim(edtFind.Text));
    RefreshProductList;
end;                                    //proc

{ ==== client prices editing ==== }

procedure TMainForm.EditProductPrice(AIndex: Integer);
var
    SL                   : TStringList;
    art, key, s, code    : string;
    base, cur, v         : TValue;
    reg                  : Boolean;
begin
    code := FCartMgr.Current.ClientCode;
    if (code = '') or not InIndex(AIndex, FListItems) then Exit;
    SL := ProductSL(CurrentProductArticule);
    //SL := FListTree.Cache[FListItems[AIndex]];
    if SL <> nil then begin
        art := SL.Values[C_X_ARTICULE];
        reg := FCartMgr.Current.IsRegistered;
        key := IfThen(reg, C_X_BUY, C_X_RETAIL);
        base := SI0(SL.Values[key]);
        cur := GetClientPrice(code, art, key, base);
        s := IntToStr(cur);
        if InputQuery('Цена ' + art, IfThen(reg, 'Buy', 'Retail')
            + ' (стандарт ' + IntToStr(base) + ' тенге):', s) then
                begin
            v := SI0(s, cur);
            if v = base then
                RemoveClientPrice(code, art)
            else
                SetClientPrice(code, SL, key, v);
            RefreshClientPriced;
            RefreshGroupTrees;
            RefreshProductList;
            Log('Price ' + art + ' -> ' + LZ(v, 1), C_LOG_INFO);
        end;                            //if InputQuery
    end;                                //if <>nil
end;                                    //proc

procedure TMainForm.RefreshClientPriced;
begin
    if FCartMgr.Current.ClientCode <> '' then
        ClientPricedArticles(FCartMgr.Current.ClientCode,
            FClientPriced)
    else FClientPriced.Clear;
    lbProductList.Invalidate;
end;                                    //proc

{ ==== clients tree / carts ==== }

procedure TMainForm.RefreshClientTrees;
var
    i, k                 : Integer;
    sr                   : TSearchRec;
    tn, cn               : TTreeNode;
    code, cname, fn      : string;
    names, keep          : TStringList;
begin
    keep := TStringList.Create;
    for i := 0 to tvClients.Items.Count - 1 do
        if (tvClients.Items[i].Parent = nil) and
            tvClients.Items[i].Expanded then
            keep.Add(tvClients.Items[i].Text);
    FClientCodes.Clear;
    for i := 0 to High(FCartMgr.Clients) do
        if FClientCodes.IndexOf(FCartMgr.Clients[i].ClientCode) < 0
            then
            FClientCodes.Add(FCartMgr.Clients[i].ClientCode);
    if (FCartMgr.Current.ClientCode <> '') and
        (FClientCodes.IndexOf(FCartMgr.Current.ClientCode) < 0) then
        FClientCodes.Add(FCartMgr.Current.ClientCode);
    ListClientPriceCodes(FClientCodes);
    names := TStringList.Create;
    names.Sorted := True;
    names.Duplicates := dupIgnore;
    tvClients.Items.BeginUpdate;
    try
        tvClients.Items.Clear;
        for i := 0 to FClientCodes.Count - 1 do begin
            code := FClientCodes[i];
            cname := C_CLIENT_PREFIX + LZ(code, C_CLIENT_DIGITS
                + IfThen((code <> '') and (code[1] = '+'), 2, 0));
            tn := tvClients.Items.AddChildObject(nil, cname
                + IfThen(FCartMgr.ClientIsRegistered(code), ' [VIP]',
                ' [клиент]'),
                Pointer(i + 1));
            tn.Expanded := keep.IndexOf(tn.Text) >= 0;
            names.Clear;
            try
                if FindFirst(FCartsDir + C_CART_PREFIX + cname + '*' +
                    C_CLIENT_EXT,
                    faAnyFile, sr) = 0 then
                    try
                        repeat
                            if (sr.Attr and faDirectory) = 0 then
                                names.Add(sr.Name);
                        until FindNext(sr) <> 0;
                    finally
                        FindClose(sr);
                    end;
            except
                Error('Find client cart file: ' + cname);
            end;                        //except..try FindFirst
            for k := 0 to High(FCartMgr.Clients) do
                if SameText(FCartMgr.Clients[k].ClientCode, code) then
                    names.Add(FCartMgr.Clients[k].CartFileName);
            for k := 0 to names.Count - 1 do begin
                cn := tvClients.Items.AddChildObject(tn, names[k],
                    nil);
                if not FileExists(FCartsDir + names[k]) then
                    cn.ImageIndex := 1;
            end;
            fn := ClientPriceName(code);
            if FileExists(FPricesDir + fn) then
                tvClients.Items.AddChildObject(tn, fn, Pointer(-1));
        end;
    finally
        tvClients.Items.EndUpdate;
        names.Free;
        keep.Free;
    end;
end;                                    //proc

procedure TMainForm.tvClientsChange(Sender: TObject; Node: TTreeNode);
var
    fn                   : string;
    ci                   : Integer;
begin
    if csDestroying in ComponentState then Exit;
    if (Node = nil) then Exit;
    if (Node.Parent = nil) then begin
        RebuildMarks;
        RefreshProductList;
        UpdateStatus;
    end else begin
        // Если старая корзина есть на диске -> товары в lbCarts
        fn := FCartsDir + Node.Text;
        ci := Integer(Node.Parent.Data) - 1;
        // Код клиента - родительская группа
        if InIndex(ci, FClientCodes) then
            FCartMgr.SetClient(FClientCodes[ci]);
        try
            if (Integer(Node.Data) = 0) and FileExists(fn) then begin
                FCartMgr.LoadCartFromFile(fn);
                FCartMgr.CalcTotals(SI0(edtRate10000.Text));
                FSeenCarts.Add(fn);
                RebuildMarks;
                RefreshProductList;
                RefreshCartList;
                RefreshClientTrees;
                UpdateStatus;
                Info('Client ' + LZ(FClientCodes[ci], C_CLIENT_DIGITS)
                    + ' Cart loaded: ' + Node.Text);
            end;
        except
            Error('Loading cart from file: ' + fn);
        end;                            //except..try LoadCartFromFile
    end;                                //else if
end;                                    //proc

procedure TMainForm.tvClientsDblClick(Sender: TObject);
var
    Node                 : TTreeNode;
    code, fn             : string;
begin
    Node := tvClients.Selected;
    if Node = nil then Exit;
    if (Node.Parent <> nil) and (Integer(Node.Data) = 0) then begin
        /// двойной клик по корзине: новый код + товары из файла
        fn := FCartsDir + Node.Text;
        if not FileExists(fn) then Exit;
        code := FCartMgr.Current.ClientCode;
        if InputQuery('Новая корзина?',
            'Введите код клиента или телефон (+7...):', code) then
                begin
            FCartMgr.SetClient(code);
            FCartMgr.LoadCartFromFile(fn);
            FCartMgr.CalcTotals(SI0(edtRate10000.Text));
            RefreshClientTrees;
            RefreshClientPriced;
            RefreshCartList;
            RefreshProductList;
            UpdateStatus;
            Log('Cart reopened as ' + code + ': ' + Node.Text,
                C_LOG_INFO);
        end;
    end else if Node.Parent = nil then
        OpenCartForClient(FClientCodes[Integer(Node.Data) - 1]);
end;                                    //proc

procedure TMainForm.RefreshCartList;
var
    i, idx               : Integer;
begin
    lbCarts.Items.BeginUpdate;
    try
        lbCarts.Clear;
        for i := 0 to High(FCartMgr.Items) do begin
            idx := FindProduct(FCartMgr.Items[i].Articule);
            lbCarts.Items.Add(LZ(FCartMgr.Items[i].Qty, 2) + C_SPACE
                + C_KEY_VALUE_SEP + C_SPACE
                + FCartMgr.Items[i].Articule
                + C_SPACE + GetProductName(idx));
        end;
    finally
        lbCarts.Items.EndUpdate;
    end;
    if FCartMgr.Current.ClientCode <> '' then
        lblCurrentCart.Caption := 'Текущая:' +
            FCartMgr.Current.ClientCode
    else lblCurrentCart.Caption := 'Корзина пуста';
    lbProductList.Invalidate;           /// жирный шрифт обновился
end;                                    //proc

procedure TMainForm.lbCartsDblClick(Sender: TObject);
begin
    EditCartItem(lbCarts.ItemIndex);
end;                                    //proc

procedure TMainForm.OpenCartForClient(const ACode: string);
var
    code                 : string;
begin
    code := ACode;
    if InputQuery('Новая корзина?',
        'Введите код клиента или телефон (+7...):', code) then begin
        FCartMgr.SetClient(code);
        RefreshClientTrees;
        RefreshClientPriced;
        FCartMgr.CalcTotals(SI0(edtRate10000.Text));
        Log('Новая корзина: ' + FCartMgr.Current.ClientCode);
        RefreshCartList;
        RefreshProductList;
        UpdateStatus;
    end;
end;                                    //proc

{ ==== cart operations ==== }

procedure TMainForm.AddToCart(const Art: string);
var
    code                 : string;
begin
    if Art = '' then Exit;
    if FCartMgr.Current.ClientCode = '' then begin
        code := '';
        if not InputQuery('Новая корзина?',
            'Введите код клиента или телефон (+7...):', code) then
            Exit;
        FCartMgr.SetClient(code);
        RefreshClientTrees;
        RefreshClientPriced;
    end;
    FCartMgr.AddItem(Art, 1);
    FCartMgr.CalcTotals(SI0(edtRate10000.Text));
    Info('+' + Art + ' (всего ' + LZ(FCartMgr.Current.Quantity) +
        ')');
    RefreshCartList;
    UpdateStatus;
end;                                    //proc

procedure TMainForm.ChangeQty(ADelta: Integer);
var
    i                    : Integer;
begin
    i := lbCarts.ItemIndex;
    if not InIndex(i, FCartMgr.Items) then Exit;
    FCartMgr.Items[i].Qty := FCartMgr.Items[i].Qty + ADelta;
    if FCartMgr.Items[i].Qty < 1 then FCartMgr.Items[i].Qty := 1;
    FCartMgr.CalcTotals(SI0(edtRate10000.Text));
    RefreshCartList;
    UpdateStatus;
    lbCarts.ItemIndex := i;
end;                                    //proc

procedure TMainForm.EditCartItem(AIndex: Integer);
var
    s                    : string;
    q                    : Integer;
begin
    if not InIndex(AIndex, FCartMgr.Items) then Exit;
    s := IntToStr(FCartMgr.Items[AIndex].Qty);
    if InputQuery('Количество', 'Введите кол-во (0 — удалить):', s)
        then begin
        q := SI0(s, 0);
        if q <= 0 then FCartMgr.RemoveItem(AIndex)
        else FCartMgr.Items[AIndex].Qty := q;
        FCartMgr.CalcTotals(SI0(edtRate10000.Text));
        RefreshCartList;
        UpdateStatus;
    end;
end;                                    //proc

procedure TMainForm.NewCartRequest;
var
    code                 : string;
    dlg                  : TForm;
    res                  : TModalResult;
    i                    : Integer;
    btn                  : TButton;
begin
    if Length(FCartMgr.Items) > 0 then begin
        dlg := CreateMessageDialog('Сохранить корзину '
            + FCartMgr.Current.ClientCode + '?',
            mtConfirmation, [mbYes, mbNo, mbCancel]);
        try
            for i := 0 to dlg.ComponentCount - 1 do
                if dlg.Components[i] is TButton then begin
                    btn := TButton(dlg.Components[i]);
                    case btn.ModalResult of
                        mrYes: btn.Caption :=
                            'Сохранить под новым кодом клиента';
                        mrNo: btn.Caption := 'Очистить корзину';
                        mrCancel: btn.Caption := 'Отмена';
                    end;
                    btn.Width := 190;
                end;
            dlg.Width := 620;
            res := dlg.ShowModal;
        finally
            dlg.Free;
        end;
        if res = mrCancel then Exit;
        if res = mrYes then begin
            code := FCartMgr.Current.ClientCode;
            if not InputQuery('Сохранить под новым кодом',
                'Код клиента:', code) then Exit;
            FCartMgr.SaveAs(code);
            RefreshClientTrees;
        end else
            FCartMgr.ClearCurrent;
    end;
    code := FCartMgr.Current.ClientCode; /// вставлен текущий код
    if InputQuery('Новая корзина?',
        'Введите код клиента или телефон (+7...):', code) then begin
        FCartMgr.SetClient(code);
        FCartMgr.CalcTotals(SI0(edtRate10000.Text));
        RefreshClientTrees;
        RefreshClientPriced;
        RefreshCartList;
        RefreshProductList;
        UpdateStatus;
    end;
end;                                    //proc

procedure TMainForm.btnSaveClick(Sender: TObject);
begin
    if FCartMgr.Current.ClientCode = '' then
        ShowMessage('Корзина пуста')
    else begin
        FCartMgr.SaveCart(FCartsDir);
        ShowMessage('Заказ сохранен: ' +
            FCartMgr.Current.CartFileName);
        Log('Заказ сохранен: ' + FCartMgr.Current.CartFileName);
        FCartMgr.ClearCurrent;
        RefreshClientTrees;
        RefreshCartList;
        RefreshProductList;
        UpdateStatus;
    end;
end;                                    //proc

procedure TMainForm.btnClearClick(Sender: TObject);
begin
    if FCartMgr.Current.ClientCode <> '' then
        if MessageDlg('Очистить корзину #' +
            FCartMgr.Current.ClientCode + '?',
            mtConfirmation, [mbYes, mbNo], 0) = mrYes then begin
            FCartMgr.ClearCurrent;
            Log('Корзина очищена');
            RefreshCartList;
            RefreshProductList;
            UpdateStatus;
        end;
end;                                    //proc

{ ==== keyboard ==== }

procedure TMainForm.FormKeyDown(Sender: TObject; var Key: Word;
    Shift: TShiftState);
begin
    if ActiveControl is TCustomEdit then Exit;
    case Key of
        VK_INSERT: begin
                NewCartRequest;
                Key := 0;
            end;
        VK_DELETE: begin
                if (ssCtrl in Shift) or (ssShift in Shift) then begin
                    FCartMgr.ClearCurrent;
                    Log('Корзина очищена клавишей', C_LOG_INFO);
                end else if lbCarts.ItemIndex >= 0 then
                    FCartMgr.RemoveItem(lbCarts.ItemIndex);
                FCartMgr.CalcTotals(SI0(edtRate10000.Text));
                RefreshCartList;
                UpdateStatus;
                Key := 0;
            end;
    end;
end;                                    //proc

procedure TMainForm.FormKeyPress(Sender: TObject; var Key: Char);
begin
    if ActiveControl is TCustomEdit then Exit;
    case Key of
        '+', '=': begin
                if lbCarts.ItemIndex >= 0 then ChangeQty(1)
                else if lbProductList.ItemIndex >= 0 then
                    AddToCart(FListArticles[lbProductList.ItemIndex]);
                Key := #0;
            end;
        '-': begin
                ChangeQty(-1);          /// до 1 включительно
                Key := #0;
            end;
    end;
end;                                    //proc

{ ==== misc ==== }

procedure TMainForm.LoadImage(const Art: string);
var
    sr                   : TSearchRec;
    jpg                  : TJPEGImage;
begin
    FCurrentImg.Width := 0;
    FCurrentImg.Height := 0;
    if (Art <> '') and (FindFirst(FImagesDir + Art + GOODS_ImageMask,
        faAnyFile, sr) = 0) then begin
        try
            jpg := TJPEGImage.Create;
            try
                FCurrentPictureFile := FImagesDir + sr.Name;
                jpg.LoadFromFile(FCurrentPictureFile);
                FCurrentImg.Assign(jpg);
            finally
                jpg.Free;
            end;
        except
        end;
        FindClose(sr);
    end;
end;                                    //proc

procedure TMainForm.pbMainPaint(Sender: TObject);
var
    r                    : TRect;
    aspect               : Double;
    w, h                 : Integer;
begin
    try
        DrawDesktop(pbMain.Canvas, pbMain.ClientRect);
        if (FCurrentImg.Width > 0) and (FCurrentImg.Height > 0) then
            begin
            aspect := FCurrentImg.Width / FCurrentImg.Height;
            w := pbMain.Width;
            h := Round(w / aspect);
            if h > pbMain.Height - 20 then begin
                h := pbMain.Height - 20;
                w := Round(h * aspect);
            end;
            r := Rect((pbMain.Width - w) div 2, (pbMain.Height - h)
                div
                2,
                (pbMain.Width + w) div 2, (pbMain.Height + h) div 2);
            pbMain.Canvas.Brush.Color := clBlack;
            pbMain.Canvas.FrameRect(r);
            InflateRect(r, -2, -2);
            pbMain.Canvas.StretchDraw(r, FCurrentImg);
        end;
    except
        on E: Exception do
            LogException(E, 'EXC[pbMain.Paint]:', C_LOG_ERROR);
    end;
end;                                    //proc

procedure TMainForm.lblLinkClick(Sender: TObject);
begin
    if lblLink.Caption <> '' then
        ShellExecute(0, 'open', PChar(lblLink.Caption), nil, nil,
            SW_SHOWNORMAL);
end;                                    //proc

procedure TMainForm.edtRateChange(Sender: TObject);
begin
    FCartMgr.CalcTotals(SI0(edtRate10000.Text));
    RefreshCartList;
    UpdateStatus;
    SaveWebGoods(FWebDir + C_WEB_GOODS_NAME);
    if CurrentProductArticule <> '' then
        ShowProductInfo(CurrentProductIdx);
end;                                    //proc

procedure TMainForm.UpdateStatus;
var
    rate, total          : TValue;
begin
    rate := SI0(edtRate10000.Text);
    if FCartMgr.Current.IsRegistered then begin
        total := (FCartMgr.Current.PriceBuy * rate) div 10000;
        lblStatus.Caption :=
            Format('Итого VIP: %d руб | PV: %s | %d поз.',
            [total, LZ100(FCartMgr.Current.PackValue100),
            FCartMgr.Current.Names]);
    end else begin
        total := (FCartMgr.Current.PriceRetail * rate) div 10000;
        lblStatus.Caption :=
            Format('Сумма клиента: %d руб. за %d поз.',
            [total, FCartMgr.Current.Names]);
    end;
end;                                    //proc

procedure TMainForm.Log(const S: string; const LogLevel: Integer);
begin
    WriteLog(S, LogLevel);
    lbLog.Items.Add('[' + LogDate + '] ' + S);
    while lbLog.Items.Count > C_LOG_MAX_LINES do
        lbLog.Items.Delete(0);
end;                                    //proc

procedure TMainForm.FormResize(Sender: TObject);
begin
    pnlLeft.Width := ClientWidth div 4;
    pnlRight.Width := ClientWidth div 4;
end;                                    //proc

procedure TMainForm.lblInfoDblClick(Sender: TObject);
var
    i                    : Integer;
begin
    i := lbProductList.ItemIndex;
    if InIndex(i, FListItems) and
        (FCartMgr.Current.ClientCode <> '') then begin
        SelectProduct(FListItems[i]);
        EditProductPrice(i);
    end;
end;                                    //proc

procedure TMainForm.lbCartsClick(Sender: TObject);
var
    Idx                  : Integer;
    art                  : string;
begin
    Idx := lbCarts.ItemIndex;
    if InIndex(Idx, FCartMgr.Items) then begin
        Art := FCartMgr.Items[Idx].Articule;
        CurrentProductArticule := Art;
        ShowProductInfo(Idx);
        LoadImage(Art);
        pbMain.Invalidate;
        Idx := FListArticles.IndexOf(Art);
        if Idx >= 0 then lbProductList.ItemIndex := Idx;
    end;                                //InIndex Cart
end;                                    //proc

procedure TMainForm.lblLinkMouseMove(Sender: TObject; Shift:
    TShiftState;
    X, Y: Integer);
begin
    lblLink.Font.Color := clHotLight;
end;

procedure TMainForm.RebuildMarks;
var
    node                 : TTreeNode;
    sl, row              : TStringList;
    i, ci                : Integer;
    fn                   : string;
begin
    FMarkArts.Clear;
    node := tvClients.Selected;
    sl := TStringList.Create;
    row := TStringList.Create;
    ci := C_ZERO;
    try
        if (node <> nil) and (node.Parent <> nil)
            and (node.ImageIndex <> 1) then begin
            sl.Add(FCartsDir + node.Text); /// одна корзина
        end else if (node <> nil) and (node.Parent = nil) then
            ci := Integer(node.Data) - 1;
        if (ci >= 0) and (ci < FClientCodes.Count) then
            ListClientCarts(FClientCodes[ci], sl, FCartsDir)  /// все корзины клиента
        else
            for i := 0 to High(FCartMgr.Items) do /// текущая корзина
                FMarkArts.Add(FCartMgr.Items[i].Articule);
        for i := 0 to sl.Count - 1 do begin
            fn := sl[i];
            try
                if FileExists(fn) then begin
                    LoadCartArticles(fn, row);  /// uProdCache: CSVToGoodSL -> art
                    ci := FMarkArts.Count;
                    FMarkArts.AddStrings(row);
                    Debug('Load cart from file: ' + fn +
                        '. names', FMarkArts.Count - ci);
                end;                    //if FileExists
            except
                Error('Load cart from file:' + fn);
            end;
        end;
    finally
        row.Free;
        sl.Free;
    end;
    lbProductList.Invalidate;
end;                                    //proc

procedure TMainForm.tvClientsCustomDrawItem(Sender: TCustomTreeView;
    Node: TTreeNode; State: TCustomDrawState; var DefaultDraw:
    Boolean);
var
    fn                   : string;
begin
    if csDestroying in ComponentState then Exit;
    Sender.Canvas.Font.Style := [];
    Sender.Canvas.Font.Color := FontColor;
    if Node.ImageIndex = 1 then
        Sender.Canvas.Font.Color := clGray /// корзина без файла
    else if (Node.Parent <> nil) then begin
        fn := FCartsDir + Node.Text;
        if (FSeenCarts <> nil)
            and (FSeenCarts.IndexOf(fn) < 0) then
            Sender.Canvas.Font.Style := [fsBold]; /// новая корзина
    end else if ClientHasUnseenCart(Node.Text) then
        Sender.Canvas.Font.Style := [fsBold];  /// клиент с новым заказом
end;                                    //proc

procedure TMainForm.lblStatusDblClick(Sender: TObject);
begin
    ToggleGamma;
    ApplyGamma(Self);
    lbProductList.ItemHeight := lbProductList.Canvas.TextHeight('Wg')
        + 6;
    lbCarts.ItemHeight := lbCarts.Canvas.TextHeight('Wg') + 6;

    UpdateGroupColor;
    RefreshProductList;
    RefreshCartList;
    Log('Gamma: ' + IfThen(GammaMode = gmDay, 'Day', 'Night'));
end;

function TMainForm.ClientHasUnseenCart(const ACode: string): Boolean;
var
    sl                   : TStringList;
    i                    : Integer;
begin
    sl := TStringList.Create;
    try
        ListClientCarts(ACode, sl, FCartsDir);
        Result := False;
        for i := 0 to sl.Count - 1 do
            if FSeenCarts.IndexOf(sl[i]) < 0 then begin
                Result := True;
                Break;
            end;
    finally
        sl.Free;
    end;
end;                                    //func

procedure TMainForm.lbProductListClick(Sender: TObject);
var
    i                    : Integer;
begin
    if csDestroying in ComponentState then Exit;
    i := lbProductList.ItemIndex;
    if InIndex(i, FListItems) then
        SelectProduct(FListItems[i]);
end;

procedure TMainForm.pbMainClick(Sender: TObject);
begin
    if (FCurrentImg <> nil) and (FCurrentImg.Width > 0) then
        ShowPictureFullScreen(FCurrentImg, FCurrentPictureFile);
end;

end.
// ==== ==== ==== ==== ==== ==== ==== END. ==== ==== ==== ==== ====

