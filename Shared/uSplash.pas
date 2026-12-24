/// Splash: desktop picture before main form, 2s alpha fade 255->0
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      Project MicroShop v. 2026.12.15 Shared                          //
// Stats: code=158 procs=6
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uSplash;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    /// 7 Common uses:
    Windows,
    Messages,
    Classes,
    SysUtils,
    Graphics,
    Controls,
    Forms,
    ExtCtrls,
    /// 1 Project uses:
    uDesktop,
    uPalette;

type
    TSplashForm = class(TForm)
        procedure FormClick(Sender: TObject);
        procedure FormClose(Sender: TObject; var Action:
            TCloseAction);
        procedure KeyPress(Sender: TObject; var Key: Char);reintroduce;
    private
        /// 4 Fields
        FImage: TImage;
        FTimer: TTimer;
        FStart: Cardinal;
        FPictureMode: Boolean;
        /// 1 UX
    public
        constructor Create(AOwner: TComponent); override;
        procedure FadeOut;
        procedure FadeTick(Sender: TObject);
    end;                                //TSplashForm = class(TForm)

    /// 2 Entry points (вызывать из .dpr)
procedure ShowSplash;
procedure FadeSplash;
//Common tools for show images
procedure ShowPictureFullScreen(ABmp: TBitmap;
    const ACaption: string = '');
procedure ClosePictureViewers;
implementation // ==== ==== ==== ==== IMPLEMENTATION ==== ==== ==== ====
const
    C_FADE_MS            = 2000;        /// ровно 2 секунды
    C_TICK_MS            = 25;          /// ~80 шагов, плавно

var
    FSplash              : TSplashForm = nil;
    FViewers             : TList = nil;

procedure RegisterViewer(AF: TSplashForm);
begin
    if FViewers = nil then
        FViewers := TList.Create;
    FViewers.Add(AF);
end;

procedure UnregisterViewer(AF: TSplashForm);
begin
    if FViewers <> nil then
        FViewers.Remove(AF);
end;

procedure ClosePictureViewers;
var
    i                    : Integer;
begin
    if FViewers <> nil then begin
        for i := FViewers.Count - 1 downto 0 do begin
            TSplashForm(FViewers[i]).FTimer.Enabled := False;
            TSplashForm(FViewers[i]).OnClose := nil;
            TSplashForm(FViewers[i]).Free;
        end;
        FViewers.Clear;
    end;                                //if <> nil
end;

procedure ShowSplash;
begin
    if FSplash = nil then begin
        FSplash := TSplashForm.Create(nil);
        FSplash.Show;
        FSplash.Update;
    end;
end;                                    //proc

procedure FadeSplash;
begin
    if FSplash <> nil then FSplash.FadeOut;
end;                                    //proc
{ TSplashForm }

constructor TSplashForm.Create(AOwner: TComponent);
var
    W, H, MW, MH, OW, OH : Integer;
    bmp                  : TBitmap;
begin
    inherited CreateNew(AOwner);        /// без dfm

    OnClose := FormClose;
    BorderStyle := bsNone;//Dialog;
    FormStyle := fsStayOnTop;
    Position := poScreenCenter;
    Color := DesktopColor;
    AlphaBlend := True;
    AlphaBlendValue := 255;
    /// размер = картинка, но не более 3/4 экрана (с сохранением пропорций)
    bmp := DesktopBitmap;
    OW := 1280;
    OH := 1280;
    if bmp <> nil then begin
        OW := bmp.Width;
        OH := bmp.Height;
    end;
    MW := Screen.Width * 4 div 5;
    MH := Screen.Height * 4 div 5;
    W := OW;
    H := OH;
    if (W > MW) or (H > MH) then begin
        if OW * MH > OH * MW then begin
            W := MW;
            H := MW * OH div OW;
        end else begin
            H := MH;
            W := MH * OW div OH;
        end;
    end;
    ClientWidth := W;
    ClientHeight := H;
    FImage := TImage.Create(Self);
    FImage.Parent := Self;
    FImage.Align := alClient;
    FImage.Stretch := True;
    FImage.Proportional := True;
    FImage.Center := True;
    FImage.OnClick := FormClick;
    if DesktopFile <> '' then
        FImage.Picture.LoadFromFile(DesktopFile);
    FTimer := TTimer.Create(Self);
    FTimer.Interval := C_TICK_MS;
    FTimer.Enabled := False;
    FTimer.OnTimer := FadeTick;
    KeyPreview := True;
    OnKeyPress := KeyPress;
end;                                    //constructor

procedure TSplashForm.FadeOut;
begin
    FStart := GetTickCount;
    FTimer.Enabled := True;
end;                                    //proc

procedure TSplashForm.FadeTick(Sender: TObject);
var
    t                    : Cardinal;
begin
    t := GetTickCount - FStart;
    if t >= C_FADE_MS then begin
        FTimer.Enabled := False;
        AlphaBlendValue := 0;
        FSplash := nil;
        Release;                        /// безопасное самоуничтожение
    end else
        AlphaBlendValue := 255 - (t * 255 div C_FADE_MS);
end;                                    //proc

procedure ShowPictureFullScreen(ABmp: TBitmap;
    const ACaption: string = '');
var
    f                    : TSplashForm;
begin
    if (ABmp = nil) or (ABmp.Width = 0) then Exit;
    f := TSplashForm.Create(nil);
    RegisterViewer(f);
    f.FPictureMode := True;
    f.FTimer.Enabled := False;
    f.AlphaBlend := False; /// layered-окно на весь экран не нужно
    f.BorderStyle := bsNone;
    f.WindowState := wsMaximized;
    f.Color := ABmp.Canvas.Pixels[0, 0];
    f.Caption := ACaption;
    f.FImage.Picture.Bitmap.Assign(ABmp);
    f.FImage.Canvas.Font.Size := 12;
    f.FImage.Canvas.Brush.Color := f.Color;
    f.FImage.Canvas.Font.Color := ContrastColor(f.Color);
    f.FImage.Canvas.TextOut(0, 0, ACaption);
    f.Show;
end;

procedure TSplashForm.FormClick(Sender: TObject);
begin
    if FTimer <> nil then FTimer.Enabled := False;
    AlphaBlendValue := 0;
    if FSplash = Self then FSplash := nil;
    Release;
end;

procedure TSplashForm.KeyPress(Sender: TObject; var Key: Char);
begin
    if Key = #27 then Close;
end;

procedure TSplashForm.FormClose(Sender: TObject; var Action:
    TCloseAction);
begin
    UnregisterViewer(Self);
end;
initialization
finalization
    try
        ClosePictureViewers;
    except
    end;
    try
        if FViewers <> nil then FreeAndNil(FViewers);
    except
    end;
end. // ==== ==== ==== ==== ==== ==== ==== END. ==== ==== ==== ==== ====

