/// MicroShop UI/UX: trees, owner-draw, selection, keyboard. No data ownership.
unit uController;
interface
uses
    Classes,
    Windows,
    Contnrs,
    SysUtils,
    Graphics,
    Controls,
    Forms,
    Dialogs,
    StdCtrls,
    ComCtrls,
    ExtCtrls,
    JPEG,
    Clipbrd,
    ShellAPI,
    ImgList,

    uConsts,
    uTypes,
    uTools,
    uPalette,
    uConfig,
    uDesktop,
    uSplash;

const
    TVS_NOHSCROLL        = $0200;

type
    TController = class
    private
        FForm: TForm;
        FtvGoods, FtvCarts: TTreeView;
        FInfo, FStatus, FLink, FGroup: TLabel;
        FRate: TEdit;
        FPaint: TPaintBox;
        FLog: TListBox;
        FImg: TBitmap;
        FImgArt: string;
        FStarted: Cardinal;
        FFaded: Boolean;
        FUpdating: Boolean;
        FImageList: TImageList;
        FImageKeys: TStringList;

        procedure AddGoodsNode(AParent: TTreeNode; ANode: TGroupNode);
        function ArticleOfNode(ANode: TTreeNode): string;
        function ArticleOfCartItem(ANode: TTreeNode): string;
        function NodePath(ANode: TTreeNode): string;
        function CartOfNode(ANode: TTreeNode): TCart;
        function FindCartNode(const AKey: string): TTreeNode;
        procedure ShowProduct(const AArt: string);
        procedure LoadPicture(const AArt: string);
        procedure RefreshStatus;
        procedure Log(const S: string);
        procedure DrawRow(Sender: TCustomTreeView; Node: TTreeNode;
            State: TCustomDrawState; ABack: TColor; ABold: Boolean;
            AFont: TColor);
    public
        constructor Create(AForm: TForm);
        destructor Destroy; override;
        procedure Attach;
        procedure RefreshGoods;
        procedure RefreshCarts;
        procedure Repaint;
        procedure GoodsChange(Sender: TObject; ANode: TTreeNode);
        procedure GoodsDblClick(Sender: TObject);
        procedure GoodsDraw(Sender: TCustomTreeView; Node: TTreeNode;
            State: TCustomDrawState; var DefaultDraw: Boolean);
        procedure CartsChange(Sender: TObject; ANode: TTreeNode);
        procedure CartsDblClick(Sender: TObject);
        procedure CartsDraw(Sender: TCustomTreeView; Node: TTreeNode;
            State: TCustomDrawState; var DefaultDraw: Boolean);
        procedure AddSelected;
        procedure SaveCart;
        procedure NewCart;
        procedure ClearCart;
        procedure RateChange;
        procedure KeyDown(var Key: Word; Shift: TShiftState);
        procedure KeyPress(var Key: Char);
        procedure Tick;
        procedure Paint;
        procedure Shutdown;
        procedure PictureClick(Sender: TObject);
        procedure LinkClick(Sender: TObject);
        function LoadGroupBitmap(const AKey: string): TBitmap;
        function ImageIndexOf(const AKey: string): Integer;

    end;

implementation

procedure NoHScroll(ATree: TTreeView);
begin
    ATree.Handle;                       /// гарантируем создание
    SetWindowLong(ATree.Handle, GWL_STYLE,
        GetWindowLong(ATree.Handle, GWL_STYLE) or TVS_NOHSCROLL);
end;

{ TController }

constructor TController.Create(AForm: TForm);
begin
    inherited Create;
    FForm := AForm;
    FImg := TBitmap.Create;
    FStarted := GetTickCount;
    FFaded := False;
    FImageKeys := TStringList.Create;
    FImageKeys.CaseSensitive := False;
end;

destructor TController.Destroy;
begin
    FImageKeys.Free;
    FImageList.Free;
    FImg.Free;
    inherited Destroy;
end;

procedure TController.Attach;

    function Ctl(const AName: string): TControl;
    begin
        Result := TControl(FForm.FindComponent(AName));
        if Result = nil then
            raise Exception.Create('Attach: control "' + AName +
                '" not found');
    end;
begin
    PathImages := Config.ImagesDir;
    ReloadDesktop;
    FtvGoods := TTreeView(Ctl('tvGroups'));
    FtvCarts := TTreeView(Ctl('tvClients'));
    FInfo := TLabel(Ctl('lblInfo'));
    FStatus := TLabel(Ctl('lblStatus'));
    FLink := TLabel(Ctl('lblLink'));
    FLink.OnClick := LinkClick;
    FGroup := TLabel(Ctl('lblCurrentGroup'));
    FRate := TEdit(Ctl('edtRate10000'));
    FPaint := TPaintBox(Ctl('pbMain'));
    FPaint.OnClick := PictureClick;
    FLog := TListBox(Ctl('lbLog'));
    /// CHG: вся отрисовка и события — только здесь
    FtvGoods.OnChange := GoodsChange;
    FtvGoods.OnDblClick := GoodsDblClick;
    FtvGoods.OnCustomDrawItem := GoodsDraw;
    FtvCarts.OnChange := CartsChange;
    FtvCarts.OnDblClick := CartsDblClick;
    FtvCarts.OnCustomDrawItem := CartsDraw;
    FtvGoods.ShowRoot := True;
    FtvGoods.ShowLines := True;
    FtvGoods.ShowButtons := True;
    FtvGoods.Indent := 22;
    FtvCarts.ShowRoot := True;
    FtvCarts.ShowLines := True;
    FtvCarts.ShowButtons := True;
    FtvCarts.Indent := 22;
    FImageList := TImageList.Create(nil);
    FImageList.Width := 16;
    FImageList.Height := 16;
    FtvGoods.Images := FImageList;
    NoHScroll(FtvGoods);
    NoHScroll(FtvCarts);
end;

function TController.LoadGroupBitmap(const AKey: string): TBitmap;
var
    pic                  : TPicture;
    fn                   : string;
begin
    Result := nil;
    fn := Config.ImagesDir + AKey;
    Error('GroupImage: ' + fn);
    if not FileExists(fn) then fn := fn + '.jpg';
    if not FileExists(fn) then fn := Config.ImagesDir + AKey + '.bmp';
    if not FileExists(fn) then Exit;
    pic := TPicture.Create;
    try
        try
            pic.LoadFromFile(fn);
        except Exit;
        end;
        Result := TBitmap.Create;
        Result.Width := FImageList.Width;
        Result.Height := FImageList.Height;
        Result.Canvas.Brush.Color := clFuchsia;
        Result.Canvas.FillRect(Rect(0, 0, Result.Width,
            Result.Height));
        Result.Canvas.StretchDraw(Rect(0, 0, Result.Width,
            Result.Height), pic.Graphic);
    finally pic.Free;
    end;
end;

function TController.ImageIndexOf(const AKey: string): Integer;
var
    i                    : Integer;
    bmp                  : TBitmap;
begin
    Result := -1;
    if AKey = '' then Exit;
    i := FImageKeys.IndexOf(AKey);
    if i >= 0 then Result := Integer(FImageKeys.Objects[i])
    else begin
        bmp := LoadGroupBitmap(AKey);
        if bmp <> nil then begin
            Result := FImageList.AddMasked(bmp, clFuchsia);
            bmp.Free;
            FImageKeys.AddObject(AKey, TObject(Result));
        end;
    end;
end;

procedure TController.Log(const S: string);
begin
    WriteLog(S, C_LOG_INFO);
    if FLog <> nil then begin
        FLog.Items.Add('[' + LogDate + '] ' + S);
        while FLog.Items.Count > C_LOG_MAX_LINES do
            FLog.Items.Delete(0);
    end;
end;

function TController.ArticleOfNode(ANode: TTreeNode): string;
var
    p                    : Integer;
begin
    Result := '';
    if (ANode = nil) or (ANode.Count > 0) then Exit;
    p := Pos(' ', ANode.Text);
    if p > 1 then Result := Copy(ANode.Text, 1, p - 1) else
        Result := ANode.Text;
end;

function TController.ArticleOfCartItem(ANode: TTreeNode): string;
var
    s                    : string;
    p                    : Integer;
begin
    Result := '';
    if ANode = nil then Exit;
    s := Copy(ANode.Text, Pos('=', ANode.Text) + 2, MaxInt);
    p := Pos(' ', s);
    if p > 1 then Result := Copy(s, 1, p - 1) else Result := s;
end;

function TController.NodePath(ANode: TTreeNode): string;
begin
    Result := '';
    while (ANode <> nil) and (ANode.Parent <> nil) do begin
        if Result = '' then Result := ANode.Text
        else Result := ANode.Text + '\' + Result;
        ANode := ANode.Parent;
    end;
end;

function TController.CartOfNode(ANode: TTreeNode): TCart;
var
    code, s              : string;
    no                   : Integer;
begin
    Result := nil;
    if ANode = nil then Exit;
    /// CHG: поднимаемся с позиции товара на уровень корзины
    while (ANode.Parent <> nil) and (ANode.Parent.Parent <> nil) do
        ANode := ANode.Parent;
    if ANode.Parent = nil then Exit;
    code := ANode.Parent.Text;
    s := ANode.Text;
    no := SI0(Copy(s, Pos('#', s) + 1, MaxInt));
    if code = C_NO_DATA then Result := Config.Carts.ByNo(no)
    else Result := Config.Carts.ByClientOrder(code, no);
end;

function TController.FindCartNode(const AKey: string): TTreeNode;
var
    i                    : Integer;
    C                    : TCart;
begin
    Result := nil;
    for i := 0 to FtvCarts.Items.Count - 1 do begin
        C := CartOfNode(FtvCarts.Items[i]);
        if (C <> nil) and SameText(C.Key, AKey) then begin
            Result := FtvCarts.Items[i];
            Exit;
        end;
    end;
end;

{ ==== goods tree ==== }

procedure TController.AddGoodsNode(AParent: TTreeNode;
    ANode: TGroupNode);
var
    i                    : Integer;
    tn                   : TTreeNode;
    P                    : TProduct;
begin
    tn := FtvGoods.Items.AddChild(AParent, ANode.Name);
    tn.ImageIndex := ImageIndexOf(ANode.ImageKey);
    tn.SelectedIndex := tn.ImageIndex;
    for i := 0 to ANode.Kids.Count - 1 do begin
        AddGoodsNode(tn, TGroupNode(ANode.Kids[i]));
    end;                                //for i
    for i := 0 to ANode.Products.Count - 1 do begin
        P := TProduct(ANode.Products[i]);
        FtvGoods.Items.AddChild(tn, P.Articule + ' ' + P.Name);
    end;                                //for i
    /// CHG: НЕ раскрываем здесь; состояние восстанавливает RefreshGoods
end;

procedure TController.RefreshGoods;
var
    i                    : Integer;
    n                    : TTreeNode;
    keep                 : TStringList;
    selArt, selPath      : string;
begin
    if FUpdating then Exit;
    FUpdating := True;
    keep := TStringList.Create;
    selArt := '';
    selPath := '';
    if FtvGoods.Selected <> nil then begin
        if FtvGoods.Selected.Count = 0 then
            selArt := ArticleOfNode(FtvGoods.Selected)
        else selPath := NodePath(FtvGoods.Selected);
    end;
    for i := 0 to FtvGoods.Items.Count - 1 do
        if FtvGoods.Items[i].Expanded then
            keep.Add(NodePath(FtvGoods.Items[i]));
    FtvGoods.Items.BeginUpdate;
    try
        FtvGoods.Items.Clear;
        for i := 0 to Config.Root.Kids.Count - 1 do
            AddGoodsNode(nil, TGroupNode(Config.Root.Kids[i]));
        for i := 0 to FtvGoods.Items.Count - 1 do begin
            n := FtvGoods.Items[i];
            if keep.IndexOf(NodePath(n)) >= 0 then n.Expand(False);
        end;
        if keep.Count = 0 then
            for i := 0 to FtvGoods.Items.Count - 1 do
                if FtvGoods.Items[i].Parent = nil then
                    FtvGoods.Items[i].Expand(False);
        for i := 0 to FtvGoods.Items.Count - 1 do begin
            n := FtvGoods.Items[i];
            if (selArt <> '') and (n.Count = 0)
                and SameText(ArticleOfNode(n), selArt) then begin
                n.Selected := True;
                Break;
            end;
            if (selPath <> '') and (n.Count > 0)
                and SameText(NodePath(n), selPath) then begin
                n.Selected := True;
                Break;
            end;
        end;
    finally
        FtvGoods.Items.EndUpdate;
        keep.Free;
        FUpdating := False;
    end;
end;

procedure TController.GoodsChange(Sender: TObject; ANode: TTreeNode);
var
    art                  : string;
begin
    if FUpdating then Exit;
    if ANode = nil then Exit;
    FGroup.Caption := 'GROUP: ' + NodePath(ANode);
    art := ArticleOfNode(ANode);
    if art <> '' then ShowProduct(art);
end;

procedure TController.GoodsDblClick(Sender: TObject);
var
    art                  : string;
begin
    art := ArticleOfNode(FtvGoods.Selected);
    if art = '' then Exit;
    Config.AddItem(art, 1);
    Log('+' + art);
    RefreshCarts;
    RefreshStatus;
    Repaint;
end;

procedure TController.DrawRow(Sender: TCustomTreeView;
    Node: TTreeNode; State: TCustomDrawState;
    ABack: TColor; ABold: Boolean; AFont: TColor);
var
    R                    : TRect;
begin
    if csDestroying in Sender.ComponentState then Exit;

    Sender.Canvas.Brush.Color := ABack;
    Sender.Canvas.Brush.Style := bsSolid;
    Sender.Canvas.FillRect(Node.DisplayRect(False));
    Sender.Canvas.Font.Color := AFont;
    if ABold then Sender.Canvas.Font.Style := [fsBold]
    else Sender.Canvas.Font.Style := [];
    R := Node.DisplayRect(True);
    Inc(R.Left, 4);
    Dec(R.Right, 2);
    DrawText(Sender.Canvas.Handle, PChar(Node.Text), -1, R,
        DT_LEFT or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX
        or DT_END_ELLIPSIS);
    Sender.Canvas.Font.Style := [];
end;

procedure TController.GoodsDraw(Sender: TCustomTreeView;
    Node: TTreeNode;
    State: TCustomDrawState; var DefaultDraw: Boolean);
var
    c, fc                : TColor;
    art                  : string;
    P                    : TProduct;
    bold                 : Boolean;
begin
    if csDestroying in Sender.ComponentState then Exit;
    DefaultDraw := False;               /// CHG: рисуем сами
    art := ArticleOfNode(Node);
    P := nil;
    if art <> '' then P := Config.Product(art);
    if P <> nil then c := P.BackColor
    else c := Config.GroupColor(NodePath(Node));
    if cdsSelected in State then c := DarkenColor(c, 70);
    fc := ContrastColor(c);
    bold := (P <> nil) and (Config.Current <> nil)
        and (Config.Current.Items.ByArt(art) <> nil);

    Sender.Canvas.Brush.Color := c;
    Sender.Canvas.Brush.Style := bsSolid;
    Sender.Canvas.FillRect(Node.DisplayRect(False));  /// ??? ???? ??????
    Sender.Canvas.Font.Color := fc;
    if bold then Sender.Canvas.Font.Style := [fsBold]
    else Sender.Canvas.Font.Style := [];
    DefaultDraw := True;
    //DrawRow(Sender, Node, State, c, bold, fc);
end;

{ ==== carts tree ==== }

procedure TController.RefreshCarts;
var
    i, j, k              : Integer;
    tn, cn, sel          : TTreeNode;
    codes, keep          : TStringList;
    Cart, cur            : TCart;
    P                    : TProduct;
    selKey, selArt       : string;
begin
    if FUpdating then Exit;
    FUpdating := True;
    keep := TStringList.Create;
    selKey := '';
    selArt := '';
    if FtvCarts.Selected <> nil then begin
        Cart := CartOfNode(FtvCarts.Selected);
        if Cart <> nil then selKey := Cart.Key;
        if (FtvCarts.Selected.Parent <> nil)
            and (FtvCarts.Selected.Parent.Parent <> nil) then
            selArt := ArticleOfCartItem(FtvCarts.Selected);
    end;
    for i := 0 to FtvCarts.Items.Count - 1 do
        if (FtvCarts.Items[i].Parent = nil) and
            FtvCarts.Items[i].Expanded then
            keep.Add(FtvCarts.Items[i].Text);
    codes := TStringList.Create;
    codes.Sorted := True;
    codes.Duplicates := dupIgnore;
    codes.Add(C_NO_DATA);
    for i := 0 to Config.Carts.Count - 1 do
        if Config.Carts[i].ClientCode <> '' then
            codes.Add(Config.Carts[i].ClientCode);
    FtvCarts.Items.BeginUpdate;
    try
        FtvCarts.Items.Clear;
        for i := 0 to codes.Count - 1 do begin
            tn := FtvCarts.Items.Add(nil, codes[i]);
            for j := 0 to Config.Carts.Count - 1 do begin
                Cart := Config.Carts[j];
                if (codes[i] = C_NO_DATA)<>(Cart.ClientCode = '') then
                    Continue;
                if (codes[i] <> C_NO_DATA)
                    and not SameText(Cart.ClientCode, codes[i]) then
                    Continue;
                cn := FtvCarts.Items.AddChild(tn, Cart.Caption);
                for k := 0 to Cart.Items.Count - 1 do begin
                    P := Config.Product(Cart.Items[k].Articule);
                    if P <> nil then
                        FtvCarts.Items.AddChild(cn,
                            LZ(Cart.Items[k].Qty,
                            2) + ' = '
                            + P.Articule + ' ' + P.Name)
                    else
                        FtvCarts.Items.AddChild(cn,
                            LZ(Cart.Items[k].Qty,
                            2) + ' = '
                            + Cart.Items[k].Articule);
                end;
            end;
            if keep.IndexOf(tn.Text) >= 0 then tn.Expand(False);
        end;
        /// текущая корзина всегда раскрыта и выделена
        cur := Config.Current;
        sel := nil;
        if cur <> nil then begin
            sel := FindCartNode(cur.Key);
            if sel <> nil then begin
                sel.Parent.Expand(False);
                sel.Expand(False);
            end;
        end;
        if (selArt <> '') and (sel <> nil) then begin
            for i := 0 to sel.Count - 1 do
                if SameText(ArticleOfCartItem(sel.Item[i]), selArt)
                    then begin
                    sel.Item[i].Selected := True;
                    sel := nil;
                    Break;
                end;
        end;
        if sel <> nil then sel.Selected := True;
    finally
        FtvCarts.Items.EndUpdate;
        codes.Free;
        keep.Free;
        FUpdating := False;
    end;
    RefreshStatus;
end;

procedure TController.CartsChange(Sender: TObject; ANode: TTreeNode);
var
    Cart                 : TCart;
begin
    if FUpdating then Exit;
    Cart := CartOfNode(ANode);
    if Cart = nil then Exit;
    if Cart = Config.Current then begin
        RefreshStatus;
    end else begin
        Config.SelectCart(Cart);
        RefreshCarts;
    end;
    Repaint;
end;

procedure TController.CartsDblClick(Sender: TObject);
var
    n                    : TTreeNode;
    C                    : TCart;
    code                 : string;
begin
    n := FtvCarts.Selected;
    if n = nil then begin
        NewCart;
        Exit;
    end;
    C := CartOfNode(n);
    if C = nil then begin
        if n.Parent = nil then NewCart;
        Exit;
    end;
    code := C.ClientCode;
    if not InputQuery('Код клиента',
        'Код клиента или телефон (+7...):', code) then Exit;
    if C.Saved then Config.ForkCart(C, code)
    else Config.SetCartCode(C, code);
    RefreshCarts;
    Repaint;
    Log('cart code -> ' + code);
end;

procedure TController.CartsDraw(Sender: TCustomTreeView; Node:
    TTreeNode;
    State: TCustomDrawState; var DefaultDraw: Boolean);
var
    col, fc              : TColor;
    Cart                 : TCart;
    P                    : TProduct;
    art                  : string;
    bold                 : Boolean;
    i                    : Integer;
begin
    DefaultDraw := False;
    col := ListBack;
    fc := FontColor;
    bold := False;
    if (Node.Parent <> nil) and (Node.Parent.Parent <> nil) then begin
        art := ArticleOfCartItem(Node);
        P := Config.Product(art);
        if P <> nil then col := P.BackColor;
        fc := ContrastColor(col);
    end else if Node.Parent <> nil then begin
        Cart := CartOfNode(Node);
        if Cart <> nil then begin
            bold := not Cart.Seen or not Cart.Saved;
            if Cart.Dirty then fc := clRed else fc := FontColor;
        end;
    end else begin
        for i := 0 to Config.Carts.Count - 1 do
            if SameText(Config.Carts[i].ClientCode, Node.Text)
                and (not Config.Carts[i].Seen or not
                Config.Carts[i].Saved) then
                bold := True;
    end;
    if cdsSelected in State then col := DarkenColor(col, 70);
    DrawRow(Sender, Node, State, col, bold, fc);
end;

{ ==== actions ==== }

procedure TController.ShowProduct(const AArt: string);
var
    P                    : TProduct;
begin
    P := Config.Product(AArt);
    if P = nil then Exit;
    FInfo.Caption := P.Articule + ' ' + P.Name
        + ' | ' + LZ(P.Retail, 1) + ' тг / ' + LZ(P.RubRetail, 1) +
        ' руб'
        + ' | VIP ' + LZ(P.Buy, 1) + ' тг / ' + LZ(P.RubBuy, 1) +
        ' руб';
    FLink.Caption := P.URL;
    LoadPicture(AArt);
end;

procedure TController.LoadPicture(const AArt: string);
var
    sr                   : TSearchRec;
    jpg                  : TJPEGImage;
begin
    FImg.Width := 0;
    FImg.Height := 0;
    if FindFirst(Config.ImagesDir + AArt + GOODS_ImageMask, faAnyFile,
        sr) = 0 then begin
        try
            jpg := TJPEGImage.Create;
            try
                FImgArt := Config.ImagesDir + sr.Name;
                jpg.LoadFromFile(FImgArt);
                FImg.Assign(jpg);
            finally jpg.Free;
            end;
        except
        end;
        FindClose(sr);
    end;
    FPaint.Invalidate;
end;

procedure TController.Paint;
var
    r                    : TRect;
    w, h                 : Integer;
    aspect               : Double;
begin
    if csDestroying in FPaint.ComponentState then Exit;
    DrawDesktop(FPaint.Canvas, FPaint.ClientRect);
    if (FImg.Width > 0) and (FImg.Height > 0) then begin
        aspect := FImg.Width / FImg.Height;
        w := FPaint.Width;
        h := Round(w / aspect);
        if h > FPaint.Height - 20 then begin
            h := FPaint.Height - 20;
            w := Round(h * aspect);
        end;
        r := Rect((FPaint.Width - w) div 2, (FPaint.Height - h) div 2,
            (FPaint.Width + w) div 2, (FPaint.Height + h) div 2);
        FPaint.Canvas.StretchDraw(r, FImg);
    end;
end;

procedure TController.Repaint;
begin
    FtvGoods.Invalidate;
    FtvCarts.Invalidate;
    FPaint.Invalidate;
end;

procedure TController.RefreshStatus;
var
    rub, pv              : TValue;
    names                : Integer;
    C                    : TCart;
begin
    C := Config.Current;
    Config.CartTotals(C, rub, pv, names);
    if C = nil then FStatus.Caption := 'нет корзины'
    else
        FStatus.Caption := C.Caption + ' | ' + LZ(rub, 1) +
            ' руб | PV '
            + LZ100(pv) + ' | ' + LZ(names, 1) + ' поз.';
end;

procedure TController.AddSelected;
var
    art                  : string;
begin
    art := ArticleOfNode(FtvGoods.Selected);
    if art = '' then Exit;
    Config.AddItem(art, 1);
    RefreshCarts;
    Repaint;
end;

procedure TController.SaveCart;
var
    code                 : string;
    C                    : TCart;
begin
    C := Config.Current;
    if C = nil then Exit;
    code := C.ClientCode;
    if code = '' then
        if not InputQuery('Сохранить корзину',
            'Код клиента или телефон (+7...):', code) then Exit;
    Config.SaveCurrent(code);
    RefreshCarts;
    Repaint;
    Log('saved: ' + Config.Current.FileName);
end;

procedure TController.NewCart;
begin
    Config.NewCart('');
    RefreshCarts;
    Repaint;
    Log('new cart #' + IntToStr(Config.Current.CartNo));
end;

procedure TController.ClearCart;
begin
    Config.ClearCurrent;
    RefreshCarts;
    Repaint;
end;

procedure TController.RateChange;
begin
    Config.Recalc(SI0(FRate.Text, C_RATE_10000TENGE));
    Config.SaveWeb;
    RefreshGoods;
    RefreshCarts;
    Repaint;
end;

procedure TController.KeyDown(var Key: Word; Shift: TShiftState);
var
    C                    : TCart;
    n                    : TTreeNode;
    art                  : string;
begin
    case Key of
        VK_INSERT: begin
                NewCart;
                Key := 0;
            end;
        VK_DELETE: begin
                if (ssCtrl in Shift) or (ssShift in Shift) then
                    ClearCart
                else begin
                    C := Config.Current;
                    n := FtvCarts.Selected;
                    art := ArticleOfCartItem(n);
                    if (C <> nil) and (art <> '') then
                        Config.RemoveItem(art);
                end;
                RefreshCarts;
                Repaint;
                Key := 0;
            end;
    end;
end;

procedure TController.KeyPress(var Key: Char);
var
    n                    : TTreeNode;
    art                  : string;
begin
    case Key of
        '+', '=': begin
                n := FtvCarts.Selected;
                art := ArticleOfCartItem(n);
                if art <> '' then Config.ChangeQty(art, 1) else
                    AddSelected;
                RefreshCarts;
                Repaint;
                Key := #0;
            end;
        '-': begin
                n := FtvCarts.Selected;
                art := ArticleOfCartItem(n);
                if art <> '' then begin
                    Config.ChangeQty(art, -1);
                    RefreshCarts;
                    Repaint;
                end;
                Key := #0;
            end;
    end;
end;

procedure TController.Tick;
begin
    if Config.GoodsChanged then begin
        Config.ReloadGoods;
        Config.SaveWeb;
        RefreshGoods;
        RefreshCarts;
        Repaint;
        Log('goods reloaded');
    end;
    if not FFaded and (GetTickCount - FStarted > 2500) then begin
        FadeSplash;
        FFaded := True;
    end;
end;

procedure TController.Shutdown;
begin
    Config.SaveSession;
end;

procedure TController.PictureClick(Sender: TObject);
begin
    if (FImg <> nil) and (FImg.Width > 0) then
        ShowPictureFullScreen(FImg, FImgArt);
end;

procedure TController.LinkClick(Sender: TObject);
var
    ALink                : string;
begin
    try
        if Sender is TLabel then
            ALink := (Sender as TLabel).Caption
        else ALink := '';

        Clipboard.AsText := ALink;
{$IFDEF MSWINDOWS}
        ShellExecute(0, 'open', PChar(ALink), nil, nil,
            SW_SHOWNORMAL);
{$ENDIF}
        Info('Opened: ' + ALink);
    except
        Error('URL open error');
    end;

end;

end.

