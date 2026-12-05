/// Implements TMainForm - Delphi 7 / ANSI
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uMain;
interface
uses
    //Common uses:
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

    //Project uses:
    uTypes,
    uConsts,
    uToolsNum,
    uToolsStr,
    uConfig,
    uGraphics,
    uCSVdriver,
    uController,
    uCalc,
    uImage,
    uIni,
    uRichHint;

type
    TMainForm = class(TForm)
        pnlUp: TPanel;
        pnlLeft: TPanel;
        pnlRight: TPanel;
        pnlMain: TPanel;
        pnlCart: TPanel;
        splLeft: TSplitter;
        splRight: TSplitter;
        pbMain: TPaintBox;
        lbCart: TListBox;
        lbProducts: TListBox;
        lblProductInfo: TLabel;
        lblRate: TLabel;
        lblSearch: TLabel;
        lblFee: TLabel;
        lblDelivery: TLabel;
        lblLink: TLabel;
        lblStatus: TLabel;
        btnSaveCart: TBitBtn;
        btnClearCart: TBitBtn;
        edtSearch: TEdit;
        edtRate: TEdit;
        edtFee: TEdit;
        edtDelivery: TEdit;
        tmrStatus: TTimer;
        dlgOpenPicture: TOpenPictureDialog;
        dlgSave: TSaveDialog;
        procedure FormCreate(Sender: TObject);
        procedure edtChange(Sender: TObject);
        procedure FormResize(Sender: TObject);
        procedure btnClearCartClick(Sender: TObject);
        procedure pbMainPaint(Sender: TObject);
        procedure pnlMainResize(Sender: TObject);
        procedure FormKeyDown(Sender: TObject; var Key: Word; Shift:
            TShiftState);
        procedure btnSaveCartClick(Sender: TObject);
        procedure tmrStatusTimer(Sender: TObject);
        procedure lbProductsDblClick(Sender: TObject);
        procedure lbProductsClick(Sender: TObject);
    private
        FUpdatingUI: Boolean;
        FController: TController;
    public
    end;

var
    MainForm             : TMainForm;

implementation
{$R *.dfm}

procedure TMainForm.edtChange(Sender: TObject);
begin
    if FUpdatingUI or not Assigned(FController) then Exit;
    if Sender = edtSearch then
        FController.ApplyFilter(edtSearch.Text)
    else if Sender = edtRate then begin
        Config.RatePer10000 := SI0(edtRate.Text);
        FController.RefreshCart;
        SaveIni;
    end else if Sender = edtFee then begin
        Config.FeeComission := SI0(edtFee.Text);
        FController.RefreshCart;
        SaveIni;
    end else if Sender = edtDelivery then begin
        Config.Delivery := SI0(edtDelivery.Text);
        FController.RefreshCart;
        SaveIni;
    end;
end;

procedure TMainForm.FormCreate(Sender: TObject);
begin
    tmrStatus.Enabled := False;
    DoubleBuffered := True;

    FController := TController.Create(Self);  /// before any edit assignment
    Config.WorkRect := pbMain.ClientRect;
    Config.Canvas := pbMain.Canvas;
    FUpdatingUI := True;
    try
        edtRate.Text := RUR(Config.RatePer10000)
            + '/' + LZ100(InverseRate100(Config.RatePer10000)) + C_TG;
        edtFee.Text := LZ(Config.FeeComission) + '%';
        edtDelivery.Text := RUR(Config.Delivery);
        edtSearch.Text := '';
    finally
        FUpdatingUI := False;
    end;
    lblStatus.Caption := 'Loading...';
    lblProductInfo.Caption := '..';
    LoadIni;
    FController.LoadProducts(Config.PathBase + Config.FileName);
    tmrStatus.Interval := C_Timer_Interval;
    tmrStatus.Enabled := True;
end;

procedure TMainForm.FormResize(Sender: TObject);
var
    w20                  : Integer;
begin
    w20 := MainForm.Width div 4;
    pnlLeft.Width := Max(10, w20);
    pnlRight.Width := Max(20, w20);
end;

procedure TMainForm.pnlMainResize(Sender: TObject);
begin
    Config.WorkRect := pbMain.ClientRect;
    Config.Canvas := pbMain.Canvas;
end;

procedure TMainForm.pbMainPaint(Sender: TObject);
begin
    DrawCachedImage(pbMain.Canvas, pbMain.ClientRect);
end;

procedure TMainForm.btnClearCartClick(Sender: TObject);
begin
    FController.ClearCart;
end;

procedure TMainForm.btnSaveCartClick(Sender: TObject);
begin
    FController.SaveCartToFile(Config.PathBase + CART_FILE_NAME);
end;

procedure TMainForm.FormKeyDown(Sender: TObject; var Key: Word; Shift:
    TShiftState);
begin
    if Key = VK_ESCAPE then Close
    else if (Key = VK_SPACE) and not (ActiveControl is TCustomEdit)
        then
        FController.AddToCart(lbProducts.ItemIndex);
end;

procedure TMainForm.tmrStatusTimer(Sender: TObject);
begin
    if FUpdatingUI then Exit;
    FUpdatingUI := True;
    try
        if FController.Initialized then begin
            FController.Tick;
            lblStatus.Caption := Config.Info;
        end;
    finally
        FUpdatingUI := False;
    end;
end;

procedure TMainForm.lbProductsClick(Sender: TObject);
begin
    FController.RefreshCart;
end;

procedure TMainForm.lbProductsDblClick(Sender: TObject);
begin
    FController.AddToCart(lbProducts.ItemIndex);
end;

end.

