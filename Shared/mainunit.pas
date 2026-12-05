unit MainUnit;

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
    ConfigUnit,
    Dialogs,
    StdCtrls,
    MacroEngine,
    ExtCtrls;

type
    TFormMain = class(TForm)
        pnlBottom: TPanel;
        lblStatus: TLabel;
        Timer5: TTimer;
        pnlRight: TPanel;
        splRight: TSplitter;
        lstLOG: TListBox;
        pnlMain: TPanel;
        pbMain: TPaintBox;
        pnlLeft: TPanel;
        lstMacros: TListBox;
    pnlRulerHoriz: TPanel;
    splRulerHoriz: TSplitter;
    pnlRulerVert: TPanel;
    splRulerVert: TSplitter;
    pbRulerVert: TPaintBox;
    pbRulerHoriz: TPaintBox;
        procedure FormCreate(Sender: TObject);
        procedure FormKeyUp(Sender: TObject; var Key: Word;
            Shift: TShiftState);
        procedure FormResize(Sender: TObject);
        procedure Timer5Timer(Sender: TObject);
        procedure pbMainPaint(Sender: TObject);
        procedure pbMainMouseMove(Sender: TObject; Shift:
            TShiftState; X, Y: Integer);
        procedure pnlMainResize(Sender: TObject);
        procedure lstLOGMouseMove(Sender: TObject; Shift:
            TShiftState; X, Y: Integer);
        procedure pbMainMouseDown(Sender: TObject; Button:
            TMouseButton; Shift: TShiftState; X, Y: Integer);
        procedure pbMainMouseUp(Sender: TObject; Button:
            TMouseButton; Shift: TShiftState; X, Y: Integer);
        procedure pbMainClick(Sender: TObject);
        procedure pbMainDblClick(Sender: TObject);
        procedure lstLOGKeyUp(Sender: TObject; var Key: Word;
            Shift: TShiftState);
        procedure lstMacrosClick(Sender: TObject);
        procedure lstMacrosKeyUp(Sender: TObject; var Key:
            Word; Shift: TShiftState);
        procedure FormCloseQuery(Sender: TObject; var
            CanClose: Boolean);
    procedure pbRulerVertPaint(Sender: TObject);
    procedure pbRulerHorizPaint(Sender: TObject);
    private
        { Private declarations }
		FConfig: IConfig;//Интерфейс к Config=class
        FIsDblClickPending: Boolean;    // Флаг для отслеживания двойного щелчка
        FIsClickPending: Boolean; // Флаг для отслеживания одинарного щелчка
		FIsRedrawPending: Boolean;//Флаг для отслеживания изменений на графике
        procedure WMLButtonDblClk(var Message:
            TWMLButtonDblClk); message WM_LBUTTONDBLCLK;
        //procedure WMLButtonDblClk(var Message: TWMLButtonDblClk); message WM_LBUTTONDBLCLK;
        procedure WMNCLButtonDblClk(var Message:
            TWMNCHitTest); message WM_NCLBUTTONDBLCLK;         // Новый обработчик
    public
        { Public declarations }
        property Config: IConfig read FConfig;
        MacroEngine: TMacroEngine;
    end;

var
    FormMain: TFormMain;

implementation

{$R *.lfm}

uses
    Drawings;

procedure TFormMain.FormCreate(Sender: TObject);
begin
    DoubleBuffered := True;
    FConfig := TConfig.Create(pbMain.Canvas, pbMain.ClientRect,
        lstLog.Items);
	
    if Config.GlobalState = gsERROR then begin
        if AppLogger <> nil then 
			AppLogger.Error('Application failed to start!', ERR_CRITICAL);
		Close;
    end else begin
		FIsRedrawPending := True;
		Timer5.Enabled := True;
        FIsDblClickPending := False;
        MacroEngine := TMacroEngine.Create(Config);
    pnlMain.Caption := '';
	
	if AppLogger <> nil then 
		AppLogger.Log('Application started.');
    end;//else if GlobalState<> gsERROR
		
		
end;

procedure TFormMain.FormKeyUp(Sender: TObject; var Key: Word;
    Shift: TShiftState);
begin
    Timer5.Enabled := False;
    Config.ShiftState := Shift;
    Config.LastKey := Key;
    if Key = 27 then
        Close;
end;

procedure TFormMain.FormResize(Sender: TObject);
begin
    FIsRedrawPending := True;
    HideMouse(Config);
    Config.DrawRect := pbMain.ClientRect;
end;

procedure TFormMain.Timer5Timer(Sender: TObject);
begin
    HideMouse(Config);
	if FIsRedrawPending and Assigned(Config) then
        FConfig.DoRedraw;
    Timer5.Enabled := False;
end;

// Обработчик сообщения WM_NCLBUTTONDBLCLK

procedure TFormMain.WMNCLButtonDblClk(var Message: TWMNCHitTest);
var
    HitTestResult: Integer;
begin
    FIsDblClickPending := True;
    HideMouse(Config);
    // Получаем, куда кликнули
    HitTestResult := SendMessage(Self.Handle, WM_NCHITTEST,
        0, GetMessagePos);

    // Проверяем, кликнули ли по заголовку (HTCAPTION)
    if HitTestResult = HTCAPTION then begin
        // Отменяем стандартное поведение Windows (сворачивание)
        Message.Result := 0; // Возвращаем 0, чтобы Windows не обрабатывал дальше
        // Выполняем своё действие: переключение полноэкранного режима
        if WindowState = wsNormal then
            WindowState := wsMaximized
        else if WindowState = wsMaximized then
            WindowState := wsNormal;

        // Не вызываем inherited для этого сообщения, чтобы избежать стандартного поведения
        Exit;                           // Важно выйти после обработки
    end
    else begin
        // Если клик был не по заголовку, позволяем стандартной обработке
        inherited;
    end;                                //else if
end;                                    //proc WinMsg-NoClientDblClick

procedure TFormMain.pbMainPaint(Sender: TObject);
begin
    if FIsRedrawPending and Assigned(Config) then
        FConfig.DoRedraw;
end;

procedure TFormMain.pbMainMouseMove(Sender: TObject; Shift:
    TShiftState; X, Y: Integer);
begin
    Timer5.Enabled := True;
    Config.ShiftState := Shift;
    Config.Mouse := Point(X, Y);
    lblStatus.Caption := Config.Status;
    pbRulerVert.Invalidate;
    pbRulerHoriz.Invalidate;
end;

procedure TFormMain.pnlMainResize(Sender: TObject);
begin
    Timer5.Enabled := True;
    Config.DrawRect := pbMain.ClientRect;
    lblStatus.Caption := Config.Status;
    FormMain.Invalidate;
end;

procedure TFormMain.lstLOGMouseMove(Sender: TObject; Shift:
    TShiftState; X, Y: Integer);
begin
    HideMouse(Config);
    lblStatus.Caption := Config.Status;
end;

procedure TFormMain.pbMainMouseDown(Sender: TObject; Button:
    TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
    Config.MouseDown(X, Y, Shift);      //, Button);
    lblStatus.Caption := Config.Status;
end;

procedure TFormMain.pbMainMouseUp(Sender: TObject; Button:
    TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
    Config.MouseUp(X, Y, Shift);        //, Button);
    lblStatus.Caption := Config.Status;
end;

procedure TFormMain.pbMainClick(Sender: TObject);
begin
    FIsClickPending := True;
    if FIsDblClickPending then begin
        FIsDblClickPending := False;
    end
    else
        Config.MouseClick;
end;

procedure TFormMain.pbMainDblClick(Sender: TObject);
begin
    FIsClickPending := False;
    Config.MouseDblClick;
end;

procedure TFormMain.WMLButtonDblClk(var Message: TWMLButtonDblClk);
begin
    inherited;
    FIsDblClickPending := True;
end;

procedure TFormMain.lstLOGKeyUp(Sender: TObject; var Key:
    Word; Shift: TShiftState);
begin
    Timer5.Enabled := False;
    Config.ShiftState := Shift;
    Config.LastKey := Key;
    if Key = 27 then
        Close;
end;

procedure TFormMain.lstMacrosClick(Sender: TObject);
var
    i: integer;
begin
    i := lstMacros.ItemAtPos(Config.Mouse, True);
    if i > 0 then begin
        //    MacroEngine.
    end;                                //index MACROs
end;

procedure TFormMain.lstMacrosKeyUp(Sender: TObject; var Key:
    Word; Shift: TShiftState);
begin
    Timer5.Enabled := False;
    Config.ShiftState := Shift;
    Config.LastKey := Key;
    if Key = 27 then
        Close;
end;

procedure TFormMain.FormCloseQuery(Sender: TObject; var
    CanClose: Boolean);
begin
    if (MacroEngine <> nil) then
        MacroEngine.Destroy;
    if (Config <> nil) then
        Config.Destroy;
end;

procedure TFormMain.pbRulerVertPaint(Sender: TObject);
begin
  DrawVertRuler(config, pbRulerVert.Canvas, pbMain.Top - pnlRulerVert.Top);
end;

procedure TFormMain.pbRulerHorizPaint(Sender: TObject);
begin
  DrawHorizRuler(Config, pbRulerHoriz.Canvas, pbMain.Left - pnlRulerHoriz.Left);
end;

end.

