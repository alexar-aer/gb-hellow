/// Desktop background: JPG preferred, BMP fallback (shared)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      Project MicroShop v. 2026.12.15  Shared                             //
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uDesktop;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    /// 4 Common uses:
    SysUtils,
    Graphics,
{$IFDEF FPC}
    FPReadJPEG,
{$ELSE}
    Jpeg,
{$ENDIF}
    Types,

    // 1 Project uses:
    uConsts;

/// 4 Desktop picture
function DesktopFile: string;
function DesktopBitmap: TBitmap;
function DesktopColor: TColor;
procedure DrawDesktop(ACanvas: TCanvas; const ARect: TRect;
    ACover: Boolean = False);
procedure ReloadDesktop;
var
    PathImages           : string;

implementation // ==== ==== ==== ==== IMPLEMENTATION ==== ==== ==== ====
 uses uTools;
var
    FBmp                 : TBitmap = nil;
    FName                : string = '';
    FBack                : TColor = clBtnFace;
    FTried               : Boolean = False;

function FindDesktop: string;
var
    sr                   : TSearchRec;
begin
    // 1. JPG р€дом с exe-каталогом images (предпочтительно)
    Result := PathImages + 'Desktop.jpg';
    if (FileExists(Result)) then Exit;
    if (SysUtils.FindFirst(PathImages + 'Desktop*.jpg',
        faAnyFile, sr) = 0) then begin
        Result := PathImages + sr.Name;
        SysUtils.FindClose(sr);
    end else                            // 2. BMP-верси€ в подпапке BMP
        Result := PathImages + 'BMP' + C_DIR_SEP + 'Desktop.bmp';
    if not FileExists(Result) then Result := '';
end;                                    //func

procedure ReloadDesktop;
var
    Pic                  : TPicture;
    fn                   : string;
begin
    FTried := True;
    fn := FindDesktop();
    if fn = FName then Exit;
    FName := fn;
    if FBmp <> nil then FreeAndNil(FBmp);
    FBack := clGreen;                   //BtnFace;
    if fn = '' then Exit;
    Pic := TPicture.Create;
    try
        try
            Pic.LoadFromFile(fn);       /// JPG/BMP через TPicture
            FBmp := TBitmap.Create;
            FBmp.PixelFormat := pf24bit;
            FBmp.Assign(Pic.Graphic);
            if (FBmp.Width > 0) and (FBmp.Height > 0) then
                FBack := FBmp.Canvas.Pixels[0, 0];
        except
            if FBmp <> nil then FreeAndNil(FBmp);
            FBack := clGreen;           //BtnFace;
        end;
    finally
        Pic.Free;
    end;
end;                                    //proc

function DesktopBitmap: TBitmap;
begin
    if not FTried then ReloadDesktop;
    Result := FBmp;
end;                                    //func

function DesktopColor: TColor;
begin
    if not FTried then ReloadDesktop;
    Result := FBack;
end;                                    //func

function DesktopFile: string;
begin
    if not FTried then ReloadDesktop;
    Result := FName;
end;                                    //func

procedure DrawDesktop(ACanvas: TCanvas; const ARect: TRect;
    ACover: Boolean = False);
var
    W, H, RW, RH, NW, NH : Integer;
    R                    : TRect;
begin
    if DesktopBitmap = nil then begin
        ACanvas.Brush.Color := FBack;
        ACanvas.Brush.Style := bsSolid;
        ACanvas.FillRect(ARect);
        Exit;
    end;
    W := FBmp.Width;
    H := FBmp.Height;
    RW := ARect.Right - ARect.Left;
    RH := ARect.Bottom - ARect.Top;
    if (W <= 0) or (H <= 0) or (RW <= 0) or (RH <= 0) then Exit;
    ACanvas.Brush.Color := FBack;
    ACanvas.Brush.Style := bsSolid;
    ACanvas.FillRect(ARect);
    if ACover then begin
        /// cover: масштаб по большей стороне, центр, кра€ за_clip
        if (RW * H)>(RH * W) then begin
            NW := RW;
            NH := RW * H div W;
        end else begin
            NH := RH;
            NW := RH * W div H;
        end;
    end else begin
        /// contain: картинка целиком ¬Ќ”“–» ARect, пропорции сохранены
        if (W * RH)>(RW * H) then begin
            NW := RW;
            NH := RW * H div W;
        end else begin
            NH := RH;
            NW := RH * W div H;
        end;
    end;                                //else if ACover
    if NW < 1 then NW := 1;
    if NH < 1 then NH := 1;

    R := Rect(ARect.Left + (RW - NW) div 2,
        ARect.Top + (RH - NH) div 2,
        ARect.Left + (RW - NW) div 2 + NW,
        ARect.Top + (RH - NH) div 2 + NH);
    /// Clamping Ч за границы ARect не рисуем никогда
    if R.Left < ARect.Left then R.Left := ARect.Left;
    if R.Top < ARect.Top then R.Top := ARect.Top;
    if R.Right > ARect.Right then R.Right := ARect.Right;
    if R.Bottom > ARect.Bottom then R.Bottom := ARect.Bottom;
    ACanvas.StretchDraw(R, FBmp);
end;                                    //proc
initialization
finalization //== ==== ==== ==== ====  FINALIZATION  ==== ==== ==== ====
    Debug('FIN: uDesktop begin');
    try
        if FBmp <> nil then FreeAndNil(FBmp);
    except
    end;
    Debug('FIN: uDesktop end');
end. // ==== ==== ==== ==== ==== ==== ==== END. ==== ==== ==== ==== ====
// Stats: code=96 procs=6

