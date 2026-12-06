/// Implements TMainForm - Delphi 7 / ANSI
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//                                                                    //
//      ProjectShop v. 2026.12.05   AmwayShop                         //
//                                                                    //
//      Copyright (C) 2026 Home Computres Inc.                        //
//                                                                    //
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uMain;

interface

uses
    /// 13 Common uses:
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
    Buttons,
    ExtDlgs,

    /// 13 Project uses:
    uTypes,
    uConsts,
    uToolsNum,
    uToolsStr,
    uConfig,
    uCalc,
    uCSVdriver,
    uController,
    uImage,
    uRichHint,
    uIni,
    uClients,
    uClientDlg;

type
    TMainForm = class(TForm)            ///24 comps 13 methods
        pnlUp: TPanel;
        pnlLeft: TPanel;
        pnlRight: TPanel;
        pnlMain: TPanel;
        pnlCart: TPanel;
        splLeft: TSplitter;
        splRight: TSplitter;
        pbMain: TPaintBox;
        lbProducts: TListBox;
        lbCart: TListBox;
        lblProductInfo: TLabel;
        lblLink: TLabel;
        lblStatus: TLabel;
        lblRate: TLabel;
        lblSearch: TLabel;
        edtSearch: TEdit;
        edtRate: TEdit;
        edtFee: TEdit;
        edtDelivery: TEdit;
        btnSaveCart: TBitBtn;
        btnClearCart: TBitBtn;
        tmrStatus: TTimer;
        dlgSave: TSaveDialog;
        dlgOpenPicture: TOpenPictureDialog;
        procedure FormCreate(Sender: TObject);
        procedure FormDestroy(Sender: TObject);
        procedure pnlMainResize(Sender: TObject);
        procedure pbMainPaint(Sender: TObject);
        procedure pbMainDblClick(Sender: TObject);
        procedure lblLinkClick(Sender: TObject);
        procedure tmrStatusTimer(Sender: TObject);
        procedure lbProductsClick(Sender: TObject);
        procedure lbProductsDblClick(Sender: TObject);
        procedure edtChange(Sender: TObject);
        procedure edtSearchChange(Sender: TObject);
        procedure btnSaveCartClick(Sender: TObject);
        procedure btnClearCartClick(Sender: TObject);
        procedure FormResize(Sender: TObject);
        procedure FormKeyPress(Sender: TObject; var Key: Char);
    private                             //2 fields 1 proc
        FController: TController;
        FUpdatingUI: Boolean;
        procedure OpenSelectedURL;
    public                              // 1 prop
        property Controller: TController read FController;
    end;

var                                     /// 1 globals
    MainForm             : TMainForm;

implementation                          // 1 internal func

{$R *.dfm}

/// Config.FileName может быть относительным (goods.csv) или абсолютным

function BaseGoods: string;
begin
    if (Pos(':', Config.FileName) > 0) or (Copy(Config.FileName, 1, 2)
        = '\\') then
        Result := Config.FileName
    else
        Result := Config.PathBase + Config.FileName;
end;

// ==== ==== ==== ==== Lifecycle ==== ==== ==== ==== ==== ==== ==== ====

procedure TMainForm.FormCreate(Sender: TObject);
begin
    FUpdatingUI := False;
    DoubleBuffered := True;
    pnlMain.DoubleBuffered := True;
    pbMain.ControlStyle := pbMain.ControlStyle + [csOpaque];

    LoadIni; // goods.ini -> Config ДО загрузки прайса
    FController := TController.Create(Self);
    Config.Canvas := pbMain.Canvas;
    Config.WorkRect := pbMain.ClientRect;

    FUpdatingUI := True;
    try
        edtRate.Text := LZ(Config.RatePer10000, 1);
        edtFee.Text := LZ(Config.FeeComission, 1) + '%';
        edtDelivery.Text := RUR(Config.Delivery);
        edtSearch.Text := '';
        lblRate.Caption := AtRate(Config.RatePer10000);
    finally
        FUpdatingUI := False;
    end;

    FController.LoadProducts(BaseGoods);

    tmrStatus.Interval := C_Timer_Interval;
    tmrStatus.Enabled := True;
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
    tmrStatus.Enabled := False;
    SaveIni; // курс/комиссия/доставка переживут рестарт
    if Assigned(FController) then FreeAndNil(FController);
end;

// ==== ==== ==== ==== Drawing ==== ==== ==== ==== ==== ==== ==== ==== ==

procedure TMainForm.pnlMainResize(Sender: TObject);
begin
    Config.Canvas := pbMain.Canvas;
    Config.WorkRect := pbMain.ClientRect;
    pbMain.Invalidate;
end;

procedure TMainForm.pbMainPaint(Sender: TObject);
begin
    //фон = левый верхний пиксель картинки + StretchDraw из кеша
    DrawCachedImage(pbMain.Canvas, pbMain.ClientRect);
end;

// ==== ==== ==== ==== Browser ==== ==== ==== ==== ==== ==== ==== ==== ==

procedure TMainForm.OpenSelectedURL;
var
    Pr                   : TProduct;
begin
    if Assigned(FController) then begin
        Pr := FController.GetSelectedProduct;
        if Pr.Article = '' then Exit;
        if Pr.URL <> '' then
            FController.OpenURL(Pr.URL)
        else ShowMessage('No URL for ' + Pr.Article);
    end;                                // if Assigned
end;

procedure TMainForm.lblLinkClick(Sender: TObject);
begin
    OpenSelectedURL;
end;

procedure TMainForm.pbMainDblClick(Sender: TObject);
begin
    OpenSelectedURL;
end;

// ==== ==== ==== ==== Timer ==== ==== ==== ==== ==== ==== ==== ==== ====

procedure TMainForm.tmrStatusTimer(Sender: TObject);
begin
    if Assigned(FController) and FController.Initialized then
        FController.Tick;
    if FUpdatingUI then Exit;
    FUpdatingUI := True;
    try
        if lblStatus.Caption <> Config.Info then
            lblStatus.Caption := Config.Info;
    finally
        FUpdatingUI := False;
    end;
end;

// ==== ==== ==== ==== Lists ==== ==== ==== ==== ==== ==== ==== ==== ====

procedure TMainForm.lbProductsClick(Sender: TObject);
begin
    if Assigned(FController) then FController.RefreshCart;
end;

procedure TMainForm.lbProductsDblClick(Sender: TObject);
begin
    if Assigned(FController) then
        FController.AddToCart(lbProducts.ItemIndex);
end;

// ==== ==== ==== ==== Edits ==== ==== ==== ==== ==== ==== ==== ==== ====

procedure TMainForm.edtChange(Sender: TObject);
begin
    if FUpdatingUI then Exit;
    FUpdatingUI := True;
    try
        Config.RatePer10000 := SI0(edtRate.Text, C_RATE_10000TENGE);
        Config.FeeComission := SI0(edtFee.Text, C_FEE_COMISSION);
        Config.Delivery := SI0(edtDelivery.Text, C_DELIVERY);
        lblRate.Caption := AtRate(Config.RatePer10000);

        if Assigned(FController) then FController.RefreshCart;
    finally
        FUpdatingUI := False;
    end;
end;

procedure TMainForm.edtSearchChange(Sender: TObject);
begin
    if FUpdatingUI then Exit;
    FUpdatingUI := True;
    try
        if Assigned(FController) then
            FController.ApplyFilter(edtSearch.Text);
    finally
        FUpdatingUI := False;
    end;
end;

// ==== ==== ==== ==== Cart buttons ==== ==== ==== ==== ==== ==== ==== ==

procedure TMainForm.btnSaveCartClick(Sender: TObject);
var
    code                 : Int64;
    dlg                  : TClientDialog;
    fn                   : string;
begin
    if not Assigned(FController) then Exit;
    if FController.CartCount = 0 then begin
        ShowMessage('Cart is empty');
        Exit;
    end;
    code := Config.LastClientNumber;
    dlg := TClientDialog.Create(FController.Clients);
    try
        if not dlg.Execute(code) then Exit;
    finally
        dlg.Free;
    end;
    if code <= 0 then begin
        ShowMessage('Client number required');
        Exit;
    end;
    fn := FController.SaveCart(code);
    if fn <> '' then
        ShowMessage('Saved: ' + ExtractFileName(fn) + CRLF +
            Config.Info)
    else
        ShowMessage('Save failed');
end;

procedure TMainForm.btnClearCartClick(Sender: TObject);
begin
    if Assigned(FController) then FController.ClearCart;
end;

procedure TMainForm.FormResize(Sender: TObject);
var
    w                    : Integer;
begin
    w := MainForm.ClientWidth div 4;
    pnlLeft.Width := w;
    pnlRight.Width := w;
    pnlMain.Width := w * 2;
end;

procedure TMainForm.FormKeyPress(Sender: TObject; var Key: Char);
begin
    if Key = #27 then Close;
end;

end.

