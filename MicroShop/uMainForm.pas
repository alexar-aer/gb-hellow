/// MicroShop main form module
unit uMainForm;

interface

uses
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
    uConsts,
    uTypes,
    uTools,
    uProdCache,
    uCartMgr;

type
    TMainForm = class(TForm)
        pnlLeft: TPanel;
        pnlRight: TPanel;
        pnlTop: TPanel;
        pnlBottom: TPanel;
        pnlCenter: TPanel;
        pnlEdits: TPanel;
        splLeft: TSplitter;
        splRight: TSplitter;
        pnlProductTools: TPanel;
        pnlCartTools: TPanel;
        pbMain: TPaintBox;
        lbProductList: TListBox;
        lbCarts: TListBox;
        lblInfo: TLabel;
        lblStatus: TLabel;
        lblLink: TLabel;
        lblFind: TLabel;
        edtFind: TEdit;
        lblRate10000: TLabel;
        edtRate10000: TEdit;
        edtFeePercent: TEdit;
        lblFeePercent: TLabel;
        lbLog: TListBox;
        btnSave: TBitBtn;
        btnClear: TBitBtn;
        Timer1: TTimer;
        lblCurrentCart: TLabel;
        procedure FormCreate(Sender: TObject);
        procedure FormDestroy(Sender: TObject);
        procedure Timer1Timer(Sender: TObject);
        procedure pbMainPaint(Sender: TObject);
        procedure lblLinkClick(Sender: TObject);
        procedure edtRateChange(Sender: TObject);
        procedure lbCartsDblClick(Sender: TObject);
        procedure btnSaveClick(Sender: TObject);
        procedure btnClearClick(Sender: TObject);
        procedure lbProductListDblClick(Sender: TObject);
    private
        //    pnlLeft, pnlRight, pnlTop, pnlBottom: TPanel;
        //	pnlCenter, pnlEdits, pnlProductTools, pnlCartTools: TPanel;
        //    splLeft, splRight: TSplitter;
        //	lbProductList, lbCarts: TListBox;
        //    pbMain: TPaintBox;
        //    lblInfo, lblLink, lblStatus: TLabel;
        //    lblFind, lblRate10000, lblFeePercent, lblCurrentCart: TLabel;
        //	edtFind, edtRate10000, edtFeePercent: TEdit;
        //    btnSave, btnClear: TButton;
        //    Timer1: TTimer;

        FCartMgr: TCartMgr;
        FRoot, FPricesDir, FImagesDir, FWebDir, FCartsDir, FLogsDir:
            string;
        FCurrentImg: TBitmap;
        FCurrentArt: string;

        procedure LoadImage(const Art: string);
        procedure RefreshProductList;
        procedure RefreshCartList;
        procedure AddToCart(const Art: string);
        procedure CheckAndLoadGoods;
    public
    end;

var
    MainForm             : TMainForm;

implementation

{$R *.dfm}
// DFM is bypassed via dynamic creation, but required by Delphi IDE if not removed.
// To compile without DFM, remove {$R *.dfm} and ensure FormCreate handles all UI.

procedure TMainForm.FormCreate(Sender: TObject);
begin
    MainForm.DoubleBuffered := True;
    pnlCenter.DoubleBuffered := True;

    FRoot := IncludeTrailingPathDelimiter(ExtractFilePath(ParamStr(0)))
        + C_FOLDER_ROOT;
    FPricesDir := IncludeTrailingPathDelimiter(FRoot + DirSep +
        C_FOLDER_PRICES);
    FImagesDir := IncludeTrailingPathDelimiter(FRoot + DirSep +
        C_FOLDER_IMAGES);
    FWebDir := IncludeTrailingPathDelimiter(FRoot + DirSep +
        C_FOLDER_WEB);
    FCartsDir := IncludeTrailingPathDelimiter(FRoot + DirSep +
        C_FOLDER_CARTS);
    FLogsDir := IncludeTrailingPathDelimiter(FRoot + DirSep +
        C_FOLDER_LOGS);

    ForceDirectories(FPricesDir);
    ForceDirectories(FImagesDir);
    ForceDirectories(FWebDir);
    ForceDirectories(FCartsDir);
    ForceDirectories(FLogsDir);

    FCartMgr := TCartMgr.Create(FLogsDir + C_JOURNAL_FILE);
    if FileExists(FCartMgr.JournalPath) then
        lbLog.Items.LoadFromFile(FCartMgr.JournalPath);
    FCurrentImg := TBitmap.Create;

    lblInfo.Caption := 'Выберите товар';
    edtRate10000.Text := IntToStr(C_RATE_10000TENGE);
    lblRate10000.Caption := '&Kурс 10000 тенге:';
    btnSave.Caption := 'Сохранить заказ';
    btnClear.Caption := 'Очистить';

    Timer1.Interval := C_Timer_Interval;

    CheckAndLoadGoods;
    RefreshProductList;
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
    Timer1.Enabled := False;
    ClearCache;
    FCurrentImg.Free;
    FCartMgr.Free;
end;

procedure TMainForm.CheckAndLoadGoods;
var
    fn                   : string;
    fAge                 : Integer;
begin
    fn := FPricesDir + CSV_FILE_NAME;
    if FileExists(fn) then begin
        fAge := FileAge(fn);
        if (fAge <> -1) and (FileDateToDateTime(fAge) > LastModify)
            then begin
            LoadGoods(fn);
            SaveWebGoods(FWebDir + C_WEB_GOODS_NAME,
                SI0(edtRate10000.Text));
            RefreshProductList;
        end;
    end;
end;

procedure TMainForm.Timer1Timer(Sender: TObject);
begin
    CheckAndLoadGoods;
end;

procedure TMainForm.RefreshProductList;
var
    i                    : Integer;
    grp, lastGrp         : string;
begin
    lbProductList.Items.BeginUpdate;
    try
        lbProductList.Clear;
        lastGrp := '';
        for i := 0 to High(GoodsCache) do begin
            grp := GoodsCache[i].Values[C_X_GROUP];
            if grp <> lastGrp then begin
                lbProductList.Items.Add('[' + grp + ']');
                lastGrp := grp;
            end;
            lbProductList.Items.AddObject(
                GoodsCache[i].Values[C_X_ARTICULE] + C_SPACE +
                Copy(GoodsCache[i].Values[C_X_NAME], 1,
                    C_StringMaxLen),
                TObject(i)
                );
        end;
    finally
        lbProductList.Items.EndUpdate;
    end;
end;

procedure TMainForm.LoadImage(const Art: string);
var
    sr                   : TSearchRec;
    path                 : string;
    jpg                  : TJPEGImage;
begin
    FCurrentImg.Width := 0;
    FCurrentImg.Height := 0;
    path := FImagesDir + Art + GOODS_ImageMask;
    if FindFirst(path, faAnyFile, sr) = 0 then begin
        try
            jpg := TJPEGImage.Create;
            try
                jpg.LoadFromFile(FImagesDir + sr.Name);
                FCurrentImg.Assign(jpg);
            finally
                jpg.Free;
            end;
        except
        end;
        FindClose(sr);
    end;
end;

procedure TMainForm.pbMainPaint(Sender: TObject);
var
    r                    : TRect;
    aspect               : Double;
    w, h                 : Integer;
begin
    pbMain.Canvas.Brush.Color := clBtnFace;
    pbMain.Canvas.FillRect(pbMain.ClientRect);
    if (FCurrentImg.Width > 0) and (FCurrentImg.Height > 0) then begin
        aspect := FCurrentImg.Width / FCurrentImg.Height;
        w := pbMain.Width;
        h := Round(w / aspect);
        if h > pbMain.Height then begin
            h := pbMain.Height;
            w := Round(h * aspect);
        end;
        r := Rect((pbMain.Width - w) div 2, (pbMain.Height - h) div 2,
            (pbMain.Width + w) div 2, (pbMain.Height + h) div 2);
        pbMain.Canvas.StretchDraw(r, FCurrentImg);
    end;
end;

procedure TMainForm.lblLinkClick(Sender: TObject);
begin
    if lblLink.Caption <> '' then
        ShellExecute(0, 'open', PChar(lblLink.Caption), nil, nil,
            SW_SHOWNORMAL);
end;

procedure TMainForm.edtRateChange(Sender: TObject);
begin
    SaveWebGoods(FWebDir + C_WEB_GOODS_NAME, SI0(edtRate10000.Text));
    FCartMgr.CalcTotals(SI0(edtRate10000.Text));
    RefreshCartList;
end;

procedure TMainForm.AddToCart(const Art: string);
var
    code                 : string;
begin
    if Art = '' then Exit;
    if FCartMgr.Current.ClientCode = '' then begin
        if not InputQuery('Новая корзина',
            'Введите код клиента или телефон (+7...):', code) then Exit;
        FCartMgr.SetClient(code);
    end;
    FCartMgr.AddItem(Art, 1);
    FCartMgr.CalcTotals(SI0(edtRate10000.Text));
    RefreshCartList;
end;

procedure TMainForm.RefreshCartList;
var
    i                    : Integer;
    idx                  : Integer;
    itemSl               : TStringList;
begin
    lbCarts.Items.BeginUpdate;
    try
        lbCarts.Clear;
        if FCartMgr.Current.ClientCode <> '' then begin
            lbCarts.Items.Add('Клиент: ' + FCartMgr.Current.ClientCode
                +
                IfThen(FCartMgr.Current.IsRegistered, ' (Рег)',
                    ' (Гость)'));
            for i := 0 to High(FCartMgr.Items) do begin
                idx := FindProduct(FCartMgr.Items[i].Articule);
                if idx >= 0 then begin
                    itemSl := GoodsCache[idx];
                    lbCarts.Items.Add(
                        LZ(FCartMgr.Items[i].Qty, 2) + C_SPACE +
                            C_KEY_VALUE_SEPARATOR + C_SPACE +
                        FCartMgr.Items[i].Articule + ' ' +
                            itemSl.Values[C_X_NAME]
                        );
                end;
            end;
            lblStatus.Caption := Format('Итого: %d руб | PV: %s',
                [(FCartMgr.Current.PriceRetail *
                    FCartMgr.Current.Rate10000) div 10000,
                LZ100(FCartMgr.Current.PackValue100)]);
        end else begin
            lblStatus.Caption := 'Корзина пуста';
        end;
    finally
        lbCarts.Items.EndUpdate;
    end;
end;

procedure TMainForm.lbCartsDblClick(Sender: TObject);
var
    code                 : string;
    qtyStr               : string;
    idx, i               : Integer;
    art                  : string;
begin
    if lbCarts.ItemIndex <= 0 then begin
        // Dbl click on empty or header
        if InputQuery('Новая корзина', 'Код клиента:', code) then begin
            FCartMgr.SetClient(code);
            FCartMgr.CalcTotals(SI0(edtRate10000.Text));
            RefreshCartList;
        end;
    end else begin
        // Dbl click on item
        i := lbCarts.ItemIndex - 1;
        if (i >= 0) and (i <= High(FCartMgr.Items)) then begin
            art := FCartMgr.Items[i].Articule;
            qtyStr := IntToStr(FCartMgr.Items[i].Qty);
            if InputQuery('Количество',
                'Введите кол-во (0 для удаления):', qtyStr) then begin
                idx := StrToIntDef(qtyStr, -1);
                if idx = 0 then begin
                    // Delete logic (simplified: clear and re-add)
                end else if idx > 0 then begin
                    FCartMgr.Items[i].Qty := idx;
                    FCartMgr.CalcTotals(SI0(edtRate10000.Text));
                    RefreshCartList;
                end;
            end;
        end;
    end;
end;

procedure TMainForm.btnSaveClick(Sender: TObject);
begin
    if FCartMgr.Current.ClientCode = '' then begin
        ShowMessage('Корзина пуста');
        Exit;
    end;
    FCartMgr.SaveCart(FCartsDir);
    ShowMessage('Заказ сохранен: ' + FCartMgr.Current.CartFileName);
    FCartMgr.ClearCurrent;
    RefreshCartList;
end;

procedure TMainForm.btnClearClick(Sender: TObject);
begin
    if FCartMgr.Current.ClientCode = '' then Exit;
    if MessageDlg('Очистить корзину #' + FCartMgr.Current.ClientCode +
        '?',
        mtConfirmation, [mbYes, mbNo], 0) = mrYes then begin
        FCartMgr.ClearCurrent;
        RefreshCartList;
    end;
end;

procedure TMainForm.lbProductListDblClick(Sender: TObject);
var
    idx                  : Integer;
    itemSl               : TStringList;
    rate, price          : Int64;
begin
    if lbProductList.ItemIndex < 0 then Exit;
    idx :=
        Integer(lbProductList.Items.Objects[lbProductList.ItemIndex]);
    if idx < 0 then begin
        AddToCart(FCurrentArt);         // Click on header or empty
        Exit;
    end;

    itemSl := GoodsCache[idx];
    FCurrentArt := itemSl.Values[C_X_ARTICULE];

    rate := SI0(edtRate10000.Text);
    if FCartMgr.Current.IsRegistered then
        price := SI0(itemSl.Values[C_X_BUY])
    else
        price := SI0(itemSl.Values[C_X_RETAIL]);

    lblInfo.Caption := Format('%s %s | %d тг / %d руб',
        [FCurrentArt, itemSl.Values[C_X_NAME], price, (price * rate)
            div 10000]);
    lblLink.Caption := itemSl.Values[C_X_URL];

    LoadImage(FCurrentArt);
    pbMain.Invalidate;

    if Sender = lbProductList then AddToCart(FCurrentArt);
end;


// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
end.

