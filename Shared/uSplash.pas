/// Splash: desktop picture before main form, 2s alpha fade 255->0
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.15  AmwayShop                          //
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uSplash;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    /// 7 Common uses:
    Windows,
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
    private
        /// 3 Fields
        FImage: TImage;
        FTimer: TTimer;
        FStart: Cardinal;
        /// 1 UX
        procedure FadeTick(Sender: TObject);
        procedure FormClick(Sender: TObject);
    public
        constructor Create(AOwner: TComponent); override;
        procedure FadeOut;
    end;                                //TSplashForm = class(TForm)

    /// 2 Entry points (вызывать из .dpr)
procedure ShowSplash;
procedure FadeSplash;

implementation // ==== ==== ==== ==== IMPLEMENTATION ==== ==== ==== ====

const
    C_FADE_MS            = 2000;        /// ровно 2 секунды
    C_TICK_MS            = 25;          /// ~80 шагов, плавно

var
    FSplash              : TSplashForm = nil;

    { TSplashForm }

constructor TSplashForm.Create(AOwner: TComponent);
var
    W, H, MW, MH, OW, OH : Integer;
    bmp                  : TBitmap;
begin
    inherited CreateNew(AOwner);        /// без dfm
    BorderStyle := bsNone;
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
    if FSplash <> nil then FSplash.OnClick := FormClick;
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

procedure ShowSplash;
begin
    if FSplash = nil then begin
        FSplash := TSplashForm.Create(nil);
        FSplash.Show;
        FSplash.Update;                 /// видим ДО загрузки прайсов
    end;
end;                                    //proc

procedure FadeSplash;
begin
    if FSplash <> nil then FSplash.FadeOut;
end;                                    //proc

procedure TSplashForm.FormClick(Sender: TObject);
begin
    FadeSplash;
end;

end. // ==== ==== ==== ==== ==== ==== ==== END. ==== ==== ==== ==== ====
// Stats: code=104 procs=5

