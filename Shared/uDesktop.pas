/// Desktop background: JPG preferred, BMP fallback (shared)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.15  Shared                             //
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uDesktop;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    /// 4 Common uses:
    SysUtils,
    Graphics,
    Types,
    {$IFDEF FPC}FPReadJPEG,{$ELSE}Jpeg,{$ENDIF}
    /// 1 Project uses:
    uConfig;

/// 4 Desktop picture
function DesktopFile: string;
function DesktopBitmap: TBitmap;
function DesktopColor: TColor;
procedure DrawDesktop(ACanvas: TCanvas; const ARect: TRect);
procedure ReloadDesktop;

implementation // ==== ==== ==== ==== IMPLEMENTATION ==== ==== ==== ====

var
    FBmp                 : TBitmap = nil;
    FName                : string = '';
    FBack                : TColor = clBtnFace;
    FTried               : Boolean = False;

function FindDesktop: string;
var
    sr                   : TSearchRec;
begin
    // 1. JPG рядом с exe-каталогом images (предпочтительно)
    Result := Config.PathImages + 'Desktop.jpg';
    if not FileExists(Result) and
		SysUtils.FindFirst(Config.PathImages + 'Desktop*.jpg',
			faAnyFile, sr) = 0 then 
	begin
		Result := Config.PathImages + sr.Name;
		SysUtils.FindClose(sr);
	end else // 2. BMP-версия в подпапке BMP
		Result := Config.PathImages + 'BMP\Desktop.bmp';
    if not FileExists(Result) then Result := '';
end;                                    //func

procedure ReloadDesktop;
var
    Pic                  : TPicture;
    fn                   : string;
begin
    FTried := True;
    fn := FindDesktop;
    if fn = FName then Exit;
    FName := fn;
    if FBmp <> nil then FreeAndNil(FBmp);
    FBack := clBtnFace;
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
            FBack := clBtnFace;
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

procedure DrawDesktop(ACanvas: TCanvas; const ARect: TRect);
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
    /// cover: масштаб по большей стороне, центр, края за_clip
    if (RW * H) > (RH * W) then begin
        NW := RW;
        NH := RW * H div W;
    end else begin
        NH := RH;
        NW := RH * W div H;
    end;
    R := Rect(ARect.Left + (RW - NW) div 2,
        ARect.Top + (RH - NH) div 2,
        ARect.Left + (RW - NW) div 2 + NW,
        ARect.Top + (RH - NH) div 2 + NH);
    ACanvas.StretchDraw(R, FBmp);
end;                                    //proc
initialization
finalization //== ==== ==== ==== ====  FINALIZATION  ==== ==== ==== ====
    if FBmp <> nil then FreeAndNil(FBmp);

end. // ==== ==== ==== ==== ==== ==== ==== END. ==== ==== ==== ==== ====
// Stats: code=96 procs=6