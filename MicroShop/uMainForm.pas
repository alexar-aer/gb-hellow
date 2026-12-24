/// MicroShop form: only delegates to Controller
unit uMainForm;
interface
uses
    Windows,
    Messages,
    SysUtils,
    Classes,
    Graphics,
    Controls,
    Forms,
    Dialogs,
    StdCtrls,
    ComCtrls,
    ExtCtrls,
    Buttons,
    uConsts,
    uTools,
    uConfig,
    uPalette,
    uController,
    uSplash;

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

        pbMain: TPaintBox;
        lbLog: TListBox;
        tvGroups: TTreeView;
        tvClients: TTreeView;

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
        btnSave: TBitBtn;
        btnClear: TBitBtn;
        chkAllCheck: TCheckBox;
        chkUncheckAll: TCheckBox;

        Timer1: TTimer;

        procedure FormCreate(Sender: TObject);
        procedure FormDestroy(Sender: TObject);
        procedure FormResize(Sender: TObject);
        procedure FormKeyDown(Sender: TObject; var Key: Word; Shift:
            TShiftState);
        procedure FormKeyPress(Sender: TObject; var Key: Char);
        procedure Timer1Timer(Sender: TObject);
        procedure pbMainPaint(Sender: TObject);
        procedure btnSaveClick(Sender: TObject);
        procedure btnClearClick(Sender: TObject);
        procedure edtRateChange(Sender: TObject);
        procedure chkAllCheckClick(Sender: TObject);
        procedure chkUncheckAllClick(Sender: TObject);
        procedure AppException(Sender: TObject; E: Exception);
        procedure lblStatusClick(Sender: TObject);

    private
        FCtl: TController;
        FDestroyed: Boolean;
    public
    end;

var
    MainForm             : TMainForm;

implementation
{$R *.dfm}

procedure TMainForm.FormCreate(Sender: TObject);
begin
    Application.OnException := AppException;
    InstallCriticalFilter;
    DoubleBuffered := True;
    FCtl := TController.Create(Self);
    FCtl.Attach;
    edtRate10000.Text := IntToStr(Config.Rate);
    /// 3,4: пересчёт по курсу + web-прайс
    FCtl.RateChange;
    /// 5: деревья
    FCtl.RefreshGoods;
    FCtl.RefreshCarts;
    FCtl.Repaint;
    Timer1.Interval := C_Timer_Interval;
    Timer1.Enabled := True;
    Info('MicroShop started.');
end;

procedure TMainForm.FormDestroy(Sender: TObject);
begin
    if FDestroyed then Exit;
    FDestroyed := True;
    Timer1.Enabled := False;
    Timer1.OnTimer := nil;
    /// 1. снимаем ВСЕ вызовы в контроллер
    tvGroups.OnChange := nil;
    tvGroups.OnCustomDrawItem := nil;
    tvGroups.OnDblClick := nil;
    tvGroups.OnClick := nil;
    tvClients.OnChange := nil;
    tvClients.OnCustomDrawItem := nil;
    tvClients.OnDblClick := nil;
    tvClients.OnClick := nil;
    pbMain.OnPaint := nil;
    pbMain.OnClick := nil;
   try
    ClosePictureViewers;                //Снимаем "зрителя"
    except end;
    /// 2. сессия — пока данные живы
    try
        if FCtl <> nil then FCtl.Shutdown;
    except
        on E: Exception do
            LogException(E, 'EXC[shutdown]:', C_LOG_ERROR);
    end;
    /// 3. контроллер освобождается ДО очистки деревьев
    try FreeAndNil(FCtl);  except end;
    /// 4. теперь деревья можно чистить
    try
        tvGroups.Items.Clear;
    except
    end;
    try
        tvClients.Items.Clear;
    except
    end;
    Application.OnException := nil;
    try
        Info('MicroShop closed.');
    except
    end;
    CloseLog;
end;

procedure TMainForm.AppException(Sender: TObject; E: Exception);
begin
    LogException(E, 'EXC[VCL]:');
end;

procedure TMainForm.FormResize(Sender: TObject);
begin
    pnlLeft.Width := ClientWidth div 4;
    pnlRight.Width := ClientWidth div 4;
end;

procedure TMainForm.FormKeyDown(Sender: TObject; var Key: Word;
    Shift: TShiftState);
begin
    if ActiveControl is TCustomEdit then Exit;
    FCtl.KeyDown(Key, Shift);
end;

procedure TMainForm.FormKeyPress(Sender: TObject; var Key: Char);
begin
    if ActiveControl is TCustomEdit then Exit;
    FCtl.KeyPress(Key);
end;

procedure TMainForm.Timer1Timer(Sender: TObject);
begin
    try
        FCtl.Tick;
    except
        on E: Exception do
            LogException(E, 'EXC[timer]:', C_LOG_ERROR);
    end;
end;

procedure TMainForm.pbMainPaint(Sender: TObject);
begin
    try
        FCtl.Paint;
    except
        on E: Exception do
            LogException(E, 'EXC[paint]:', C_LOG_ERROR);
    end;
end;

procedure TMainForm.btnSaveClick(Sender: TObject);
begin
    FCtl.SaveCart;
end;

procedure TMainForm.btnClearClick(Sender: TObject);
begin
    FCtl.ClearCart;
end;

procedure TMainForm.edtRateChange(Sender: TObject);
begin
    FCtl.RateChange;
end;

procedure TMainForm.chkAllCheckClick(Sender: TObject);
begin
    tvGroups.FullCollapse;
    chkAllCheck.Checked := True;
end;

procedure TMainForm.chkUncheckAllClick(Sender: TObject);
begin
    tvGroups.FullExpand;
    chkUncheckAll.Checked := False;
end;

procedure TMainForm.lblStatusClick(Sender: TObject);
begin
    ToggleGamma;
    ApplyGamma(Self);
    FCtl.Repaint;
end;

end.

