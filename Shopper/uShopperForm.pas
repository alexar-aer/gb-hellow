/// Implements TShopperForm: carts left, items right, product image center
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ShopperProject v. 2026.12.05.1                                //
//      Copyright (C) 2026 Home Computers Inc.                        //
//      _330 lines, _12 procs, __ consts, __ types, _1 globals.       //
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uShopperForm;

interface

uses
    /// Common uses: 13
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
    Jpeg,

    /// Project uses: 3
    uShopperTools,
    uShopperJson,
    uShopperServer;

type
    TShopperForm = class(TForm)

        /// Control panels: 6
        pnlUp: TPanel;
        pnlBottom: TPanel;
        pnlCenter: TPanel;
        pnlLeft: TPanel;
        pnlRight: TPanel;
        pnlMain: TPanel;

        /// Splitters: 4
        splLeft: TSplitter;
        splRight: TSplitter;
        splTop: TSplitter;
        splBottom: TSplitter;

        /// Work area: 1
        pbMain: TPaintBox;

        /// Lists: 2
        lstCarts: TListBox;
        lstItems: TListBox;

        /// Static text: 4
        lblHeader: TLabel;
        lblServer: TLabel;
        lblCarts: TLabel;
        lblItems: TLabel;
        lblStatus: TLabel;

        /// Buttons: 1
        btnShop: TButton;

        /// Operational: 1
        tmrShopper: TTimer;

        /// 2 Setters
        procedure FormCreate(Sender: TObject);
        procedure FormDestroy(Sender: TObject);

        /// 6 proc UX
        procedure FormKeyPress(Sender: TObject; var Key: Char);
        procedure tmrShopperTimer(Sender: TObject);
        procedure lstCartsClick(Sender: TObject);
        procedure lstItemsClick(Sender: TObject);
        procedure lstCartsDrawItem(Control: TWinControl; Index: Integer;
            Rect: TRect; State: TOwnerDrawState);
        procedure lstItemsDrawItem(Control: TWinControl; Index: Integer;
            Rect: TRect; State: TOwnerDrawState);
        procedure pbMainPaint(Sender: TObject);
        procedure btnShopClick(Sender: TObject);

        ///
    private
        { Private declarations }
        FServer              : TShopperServer;
        FCfg                 : TShopperConfig;
        FPicture             : TPicture;
        FImgKey              : string;
        FCarts               : TList;   /// owned TJsonNode per cart file
        FItems               : TList;   /// refs into current cart (not owned)
        FSig                 : string;
        FLastTry             : TDateTime;
        FSelName             : string;
        FSelInfo             : string;
        FLogBuf              : TStringList;

        procedure RefreshCarts(AForce: Boolean);
        procedure LoadImage(const AKey: string);
        function UrlLabel: string;
    public
        { Public declarations }
    end;

var
    ShopperForm              : TShopperForm;

implementation

{$R *.dfm}

{ TShopperForm }

procedure TShopperForm.FormCreate(Sender: TObject);
begin
    DoubleBuffered := True;
    pnlMain.DoubleBuffered := True;

    FCfg := LoadShopperConfig(AppRoot);
    FPicture := TPicture.Create;
    FCarts := TList.Create;
    FItems := TList.Create;
    FLogBuf := TStringList.Create;

    FServer := TShopperServer.Create(FCfg);
    FServer.Start;
    FLastTry := Now;
    lblServer.Caption := UrlLabel;
    lblStatus.Caption := 'Ready. Carts folder: ' + FCfg.CartsDir;

    RefreshCarts(True);
end;

procedure TShopperForm.FormDestroy(Sender: TObject);
var
    i                    : Integer;
begin
    tmrShopper.Enabled := False;
    FServer.Free;
    for i := 0 to FCarts.Count - 1 do
        TJsonNode(FCarts[i]).Free;
    FCarts.Free;
    FItems.Free;
    FPicture.Free;
    FLogBuf.Free;
end;

function TShopperForm.UrlLabel: string;
var
    ip                   : string;
begin
    ip := FCfg.Ip;
    if ip = '0.0.0.0' then ip := '127.0.0.1';
    Result := 'http://' + ip + ':' + IntToStr(FCfg.Port);
    if FServer.Active then
        Result := Result + '  ·  ON'
    else
        Result := Result + '  ·  OFF';
end;                                    //func

// ==== ==== ==== ==== Carts ==== ==== ==== ====

procedure TShopperForm.RefreshCarts(AForce: Boolean);
var
    sig, savedFile       : string;
    names                : TStringList;
    sr                   : TSearchRec;
    i, idx, savedItem    : Integer;
    node, items          : TJsonNode;
    title                : string;
begin
    sig := DirSignature(FCfg.CartsDir, '*.json');
    if not AForce and (sig = FSig) then Exit;
    FSig := sig;

    savedFile := '';
    if (lstCarts.ItemIndex >= 0)
        and (lstCarts.ItemIndex < FCarts.Count) then
        savedFile := TJsonNode(FCarts[lstCarts.ItemIndex]).Name;
    savedItem := lstItems.ItemIndex;

    for i := 0 to FCarts.Count - 1 do
        TJsonNode(FCarts[i]).Free;
    FCarts.Clear;
    FItems.Clear;
    lstCarts.Items.BeginUpdate;
    lstCarts.Items.Clear;

    names := TStringList.Create;
    try
        names.Sorted := True;
        if FindFirst(FCfg.CartsDir + '*.json', faAnyFile, sr) = 0 then begin
            repeat
                if (sr.Attr and faDirectory) = 0 then
                    names.Add(sr.Name);
            until FindNext(sr) <> 0;
            FindClose(sr);
        end;

        for i := 0 to names.Count - 1 do begin
            node := JsonParseUtf8(
                ReadFileRaw(FCfg.CartsDir + names[i]));
            if node = nil then Continue;  /// file mid-write: skip this tick
            node.Name := names[i];
            FCarts.Add(node);

            title := node.Str('title').AsString;
            if title = '' then title := node.Str('user').AsString;
            items := node.Child('items');
            idx := 0;
            if items <> nil then idx := items.Count;
            lstCarts.Items.Add(title + ' · ' + IntToStr(idx) + ' it · '
                + IntToStr(node.Int('total')) + ' r');
        end;
    finally
        names.Free;
    end;
    lstCarts.Items.EndUpdate;
    lblCarts.Caption := '  CARTS · ' + IntToStr(FCarts.Count);

    /// Restore selection
    idx := -1;
    for i := 0 to FCarts.Count - 1 do
        if TJsonNode(FCarts[i]).Name = savedFile then idx := i;
    if (idx < 0) and (lstCarts.Items.Count > 0) then idx := 0;
    lstCarts.ItemIndex := idx;
    lstCartsClick(nil);
    if (savedItem >= 0) and (savedItem < lstItems.Items.Count) then begin
        lstItems.ItemIndex := savedItem;
        lstItemsClick(nil);
    end;
end;                                    //proc

procedure TShopperForm.lstCartsClick(Sender: TObject);
var
    node, items, k       : TJsonNode;
    i                    : Integer;
    cust                 : string;
begin
    FItems.Clear;
    lstItems.Items.BeginUpdate;
    lstItems.Items.Clear;
    FSelName := '';
    FSelInfo := '';

    if (lstCarts.ItemIndex >= 0)
        and (lstCarts.ItemIndex < FCarts.Count) then begin
        node := TJsonNode(FCarts[lstCarts.ItemIndex]);
        items := node.Child('items');
        if items <> nil then
            for i := 0 to items.Count - 1 do begin
                k := items.Item(i);
                FItems.Add(k);
                lstItems.Items.Add(k.Str('name').AsString);
            end;

        cust := node.Child('customer') <> nil
            ? '' : '';                  /// placeholder removed below
        cust := '';
        if node.Child('customer') <> nil then
            cust := node.Child('customer').Str('name').AsString + '  '
                + node.Child('customer').Str('phone').AsString;
        lblStatus.Caption := '  ' + node.Str('status').AsString
            + '  ·  ' + cust + '  ·  total: '
            + IntToStr(node.Int('total')) + ' r.'
            + '  ·  ' + node.Name;
        lblItems.Caption := '  CART ITEMS · ' + IntToStr(FItems.Count);

        if lstItems.Items.Count > 0 then begin
            lstItems.ItemIndex := 0;
            lstItemsClick(nil);
        end else
            pbMain.Invalidate;
    end else begin
        lblItems.Caption := '  CART ITEMS';
        pbMain.Invalidate;
    end;
    lstItems.Items.EndUpdate;
end;

procedure TShopperForm.lstItemsClick(Sender: TObject);
var
    k                    : TJsonNode;
    img                  : string;
    qty, price           : Integer;
begin
    if (lstItems.ItemIndex >= 0)
        and (lstItems.ItemIndex < FItems.Count) then begin
        k := TJsonNode(FItems[lstItems.ItemIndex]);
        img := k.Str('image').AsString;
        if img = '' then img := k.Str('id').AsString + '.jpg';
        qty := k.Int('qty', 1);
        price := k.Int('price');
        FSelName := k.Str('name').AsString;
        FSelInfo := Format('%d x %d r. = %d r.', [qty, price, qty * price]);
        LoadImage(img);
    end;
    pbMain.Invalidate;
end;

procedure TShopperForm.LoadImage(const AKey: string);
var
    path                 : string;
begin
    if AKey = FImgKey then Exit;
    FImgKey := AKey;
    FPicture.Assign(nil);
    path := FCfg.ImagesDir + SafeFile(AKey);
    if FileExists(path) then
        try
            FPicture.LoadFromFile(path);
        except
            FPicture.Assign(nil);       /// broken file: draw placeholder
        end;
end;                                    //proc

// ==== ==== ==== ==== Drawing ==== ==== ==== ====

procedure TShopperForm.lstCartsDrawItem(Control: TWinControl;
    Index: Integer; Rect: TRect; State: TOwnerDrawState);
var
    node                 : TJsonNode;
    s                    : string;
    dot                  : TColor;
begin
    with lstCarts.Canvas do begin
        if odSelected in State then
            Brush.Color := $00C9E3BF    /// mint selection
        else
            Brush.Color := clWindow;
        Pen.Color := Brush.Color;
        FillRect(Rect);
        if Index >= FCarts.Count then Exit;
        node := TJsonNode(FCarts[Index]);
        if node.Str('status') = 'sent' then
            dot := clGreen
        else
            dot := $0024A5F5;           /// amber = draft
        Brush.Color := dot;
        Pen.Color := dot;
        Ellipse(Rect.Left + 8, Rect.Top + 9,
            Rect.Left + 16, Rect.Top + 17);
        Font.Name := 'Tahoma';
        Font.Size := 9;
        Font.Color := clBlack;
        s := lstCarts.Items[Index];
        Windows.ExtTextOut(Handle, Rect.Left + 22, Rect.Top + 5,
            ETO_CLIPPED, @Rect, PChar(s), Length(s), nil);
    end;
end;                                    //proc

procedure TShopperForm.lstItemsDrawItem(Control: TWinControl;
    Index: Integer; Rect: TRect; State: TOwnerDrawState);
var
    k                    : TJsonNode;
    s, sum               : string;
    r2                   : TRect;
begin
    with lstItems.Canvas do begin
        if odSelected in State then
            Brush.Color := $00C9E3BF
        else
            Brush.Color := clWindow;
        Pen.Color := Brush.Color;
        FillRect(Rect);
        if Index >= FItems.Count then Exit;
        k := TJsonNode(FItems[Index]);
        Font.Name := 'Tahoma';
        Font.Size := 9;
        Font.Color := clBlack;

        /// qty chip
        Brush.Color := $002E3D0F;
        Pen.Color := $002E3D0F;
        RoundRect(Rect.Left + 4, Rect.Top + 4,
            Rect.Left + 34, Rect.Bottom - 4, 6, 6);
        Font.Color := clWhite;
        s := 'x' + IntToStr(k.Int('qty', 1));
        TextOut(Rect.Left + 9, Rect.Top + 4, s);

        /// name (clipped) + sum (right)
        Font.Color := clBlack;
        sum := IntToStr(k.Int('qty', 1) * k.Int('price')) + ' r';
        r2 := Rect;
        Inc(r2.Left, 40);
        Dec(r2.Right, TextWidth(sum) + 10);
        s := k.Str('name').AsString;
        Windows.ExtTextOut(Handle, r2.Left, Rect.Top + 4,
            ETO_CLIPPED, @r2, PChar(s), Length(s), nil);
        TextOut(Rect.Right - TextWidth(sum) - 6, Rect.Top + 4, sum);
    end;
end;                                    //proc

procedure TShopperForm.pbMainPaint(Sender: TObject);
var
    C                    : TCanvas;
    R, avail, band       : TRect;
    iw, ih, dw, dh       : Integer;
    dx, dy, rad          : Integer;
    scale                : Double;
    initials             : string;
begin
    C := pbMain.Canvas;
    R := pbMain.ClientRect;
    C.Brush.Color := $00201B16;
    C.Pen.Color := $00201B16;
    C.FillRect(R);

    if (FPicture.Graphic <> nil) and (FPicture.Width > 0)
        and (FPicture.Height > 0) then begin
        avail := Rect(R.Left + 16, R.Top + 16, R.Right - 16, R.Bottom - 64);
        iw := FPicture.Width;
        ih := FPicture.Height;
        scale := (avail.Right - avail.Left) / iw;
        if (avail.Bottom - avail.Top) / ih < scale then
            scale := (avail.Bottom - avail.Top) / ih;
        dw := Round(iw * scale);
        dh := Round(ih * scale);
        dx := avail.Left + ((avail.Right - avail.Left) - dw) div 2;
        dy := avail.Top + ((avail.Bottom - avail.Top) - dh) div 2;
        C.Brush.Color := clBlack;
        C.Pen.Color := clBlack;
        C.Rectangle(dx + 5, dy + 5, dx + dw + 5, dy + dh + 5);
        C.StretchDraw(Rect(dx, dy, dx + dw, dy + dh), FPicture.Graphic);
    end else if FSelName <> '' then begin
        /// Placeholder: colored circle + initials
        rad := (R.Bottom - R.Top) div 5;
        if rad > 70 then rad := 70;
        dx := (R.Left + R.Right) div 2;
        dy := (R.Top + R.Bottom - 48) div 2;
        C.Brush.Color := $004F6B2E;
        C.Pen.Color := $004F6B2E;
        C.Ellipse(dx - rad, dy - rad, dx + rad, dy + rad);
        initials := AnsiUpperCase(Copy(FSelName, 1, 2));
        C.Font.Name := 'Tahoma';
        C.Font.Size := 24;
        C.Font.Style := [fsBold];
        C.Font.Color := clWhite;
        C.Brush.Style := bsClear;
        C.TextOut(dx - C.TextWidth(initials) div 2,
            dy - C.TextHeight(initials) div 2, initials);
        C.Font.Size := 8;
        C.Font.Style := [];
        C.Font.Color := clSilver;
        C.TextOut(dx - C.TextWidth('no image file') div 2,
            dy + rad + 8, 'no image file');
        C.Brush.Style := bsSolid;
    end;

    /// Caption band
    band := Rect(R.Left, R.Bottom - 48, R.Right, R.Bottom);
    C.Brush.Color := $00141110;
    C.Pen.Color := $00141110;
    C.FillRect(band);
    C.Brush.Style := bsClear;
    C.Font.Name := 'Tahoma';
    C.Font.Size := 10;
    C.Font.Style := [fsBold];
    C.Font.Color := clWhite;
    C.TextOut(12, R.Bottom - 42, FSelName);
    C.Font.Size := 8;
    C.Font.Style := [];
    C.Font.Color := clSilver;
    C.TextOut(12, R.Bottom - 22, FSelInfo);
    C.Brush.Style := bsSolid;
end;                                    //proc

// ==== ==== ==== ==== UX ==== ==== ==== ====

procedure TShopperForm.tmrShopperTimer(Sender: TObject);
begin
    /// Retry server start every 10 s (port was busy etc.)
    if not FServer.Active then
        if Now - FLastTry > 10 / SecsPerDay then begin
            FServer.Start;
            FLastTry := Now;
            lblServer.Caption := UrlLabel;
        end;

    FServer.DrainLog(FLogBuf);
    if FLogBuf.Count > 0 then begin
        lblStatus.Caption := '  ' + FLogBuf[FLogBuf.Count - 1];
        FLogBuf.Clear;
    end;

    RefreshCarts(False);
end;

procedure TShopperForm.btnShopClick(Sender: TObject);
var
    ip                   : string;
begin
    ip := FCfg.Ip;
    if ip = '0.0.0.0' then ip := '127.0.0.1';
    ShellExecute(0, 'open',
        PChar('http://' + ip + ':' + IntToStr(FCfg.Port) + '/'),
        nil, nil, SW_SHOWNORMAL);
end;

procedure TShopperForm.FormKeyPress(Sender: TObject; var Key: Char);
begin
    if Key = #27 then Close;
end;

end.
