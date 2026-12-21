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
    uDesktop;

type
    TSplashForm = class(TForm)
        procedure FormClick(Sender: TObject);
    private
        /// 4 Fields
        FImage: TImage;
        FTimer: TTimer;
        FStart: Cardinal;
        FPictureMode: Boolean;
        /// 1 UX
        procedure FadeTick(Sender: TObject);
        procedure WMLButtonUp(var Msg: TWMLButtonUp); message
            WM_LBUTTONUP;
        procedure FormClose(Sender: TObject; var Action:
            TCloseAction);
    public
        constructor Create(AOwner: TComponent); override;
        procedure FadeOut;
    end;                                //TSplashForm = class(TForm)

    /// 2 Entry points (вызывать из .dpr)
procedure ShowSplash;
procedure FadeSplash;
//Common tools for show images
procedure ShowPictureFullScreen(ABmp: TBitmap; const ACaption: string =
    '');
implementation // ==== ==== ==== ==== IMPLEMENTATION ==== ==== ==== ====

const
    C_FADE_MS            = 2000;        /// ровно 2 секунды
    C_TICK_MS            = 25;          /// ~80 шагов, плавно

var
    FSplash              : TSplashForm = nil;

procedure ShowSplash;
begin
    if FSplash = nil then begin
        FSplash := TSplashForm.Create(nil);
        FSplash.Show;
        FSplash.Update;                 /// видим ƒќ загрузки прайсов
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
    BorderStyle := bsDialog;
    FormStyle := fsStayOnTop;
    Position := poScreenCenter;
    Color := DesktopColor;
    AlphaBlend := True;
    AlphaBlendValue := 255;
    /// размер = картинка, но не более 3/4 экрана (с сохранением пропорций)
    bmp := DesktopBitmap;
    OW := 640;
    OH := 480;
    if bmp <> nil then begin
        OW := bmp.Width;
        OH := bmp.Height;
    end;
    MW := Screen.Width * 3 div 4;
    MH := Screen.Height * 3 div 4;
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
    if DesktopFile <> '' then
        FImage.Picture.LoadFromFile(DesktopFile);
    FTimer := TTimer.Create(Self);
    FTimer.Interval := C_TICK_MS;
    FTimer.Enabled := False;
    FTimer.OnTimer := FadeTick;
    OnClick := FormClick;
    OnClose := FormClose;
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

procedure TSplashForm.WMLButtonUp(var Msg: TWMLButtonUp);
begin
    Msg.Result := 0;
    FormClick(Self);
end;                                    //proc

procedure ShowPictureFullScreen(ABmp: TBitmap; const ACaption: string =
    '');
var
    f                    : TSplashForm;
begin
    if (ABmp = nil) or (ABmp.Width = 0) then Exit;
    f := TSplashForm.Create(nil);
    f.Caption := ACaption;
    f.FPictureMode := True;
    f.FTimer.Enabled := False;
    f.WindowState := wsMaximized;
    f.FImage.Picture.Bitmap.Assign(ABmp);
    f.Show; /// закрытие Ч по щелчку (FormClick)
end;

procedure TSplashForm.FormClose(Sender: TObject; var Action:
    TCloseAction);
begin
    if FSplash = Self then FSplash := nil;
    FTimer.Enabled := False;
    Action := caFree;
end;                                    //proc

procedure TSplashForm.FormClick(Sender: TObject);
begin
    FTimer.Enabled := False;
    AlphaBlendValue := 0;
    Close;
end;

end. // ==== ==== ==== ==== ==== ==== ==== END. ==== ==== ==== ==== ====

