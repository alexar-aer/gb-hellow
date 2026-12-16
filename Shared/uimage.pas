/// Image cache / find (shared, JPG only)
unit uImage;
{$IFDEF FPC}
{$MODE objfpc}
{$H+}
{$ENDIF}

interface
uses
    SysUtils,
    Classes,
    Graphics,
    Types,
{$IFDEF FPC}
    FPReadJPEG,
{$ELSE}
    Jpeg,
{$ENDIF}
    uConsts,
    uDesktop;

function FindFirstJpg(const ADir, AKey: string): string;
function FindProductImage(const ADir, ABarcode, AArticle: string):
    string;
function LoadProductImage(const AFileName: string): Boolean;
function ImageBackColor: TColor;
procedure DrawCachedImage(ACanvas: TCanvas; const ARect: TRect);
procedure ClearImageCache;

implementation
var
    FBmp                 : TBitmap = nil;
    FName                : string = '';
    FBack                : TColor = clGreen;

function FindFirstJpg(const ADir, AKey: string): string;
var
    Dir, Key, Exact      : string;
    sr                   : TSearchRec;
begin
    Result := '';
    Key := Trim(AKey);
    if Key = '' then Exit; /// пустой ключ дал бы '*.jpg' = чужое фото
    Dir := IncludeTrailingPathDelimiter(ADir);

    /// 1. Точное имя: <Key>.jpg
    Exact := Dir + Key + CART_ImageExt;
    if FileExists(Exact) then begin
        Result := Exact;
        Exit;
    end;

    /// 2. Префикс: <Key>*.jpg — первый обычный файл
    if SysUtils.FindFirst(Dir + Key + CART_ImageMask, faAnyFile, sr) =
        0 then
        try
            repeat
                if (sr.Attr and (faDirectory)) = 0 then begin
                    Result := Dir + sr.Name;
                    Break;
                end;
            until SysUtils.FindNext(sr) <> 0;
        finally
            SysUtils.FindClose(sr);
        end;
end;                                    //func

function FindProductImage(const ADir, ABarcode, AArticle: string):
    string;
begin
    Result := FindFirstJpg(ADir, ABarcode); /// 1. Barcode*.jpg
    if (Result = '') and (AArticle <> ABarcode) then
        Result := FindFirstJpg(ADir, AArticle); /// 2. Article*.jpg
end;                                    //func

function LoadProductImage(const AFileName: string): Boolean;
var
    Pic                  : TPicture;
begin
    Result := False;
    if AFileName = FName then begin
        Result := FBmp <> nil;
        Exit;
    end;
    FName := AFileName;
    FBack := DesktopColor;
    if FBmp <> nil then FreeAndNil(FBmp);
    if (AFileName = '') or not FileExists(AFileName) then Exit;
    Pic := TPicture.Create;
    try
        try
            Pic.LoadFromFile(AFileName);
            FBmp := TBitmap.Create;
            FBmp.PixelFormat := pf24bit;
            FBmp.Assign(Pic.Graphic);
            if (FBmp.Width > 0) and (FBmp.Height > 0) then
                FBack := FBmp.Canvas.Pixels[0, 0];  /// ????? ??????? ???????
            Result := True;
        except
            if FBmp <> nil then FreeAndNil(FBmp);
            FBack := clGreen;
        end;
    finally
        Pic.Free;
    end;
end;

function ImageBackColor: TColor;
begin
    Result := FBack;
end;

procedure DrawCachedImage(ACanvas: TCanvas; const ARect: TRect);
var
    W, H, NewW, NewH     : Integer;
    Aspect               : Double;
    R                    : TRect;
begin
    ACanvas.Brush.Color := FBack;
    ACanvas.Brush.Style := bsSolid;
    ACanvas.FillRect(ARect);            /// Fill by default color
    if FBmp = nil then begin
        DrawDesktop(ACanvas, ARect);
    end else begin
        W := FBmp.Width;
        H := FBmp.Height;
        if (W = 0) or (H = 0) then Exit;
        Aspect := W / H;
        NewW := ARect.Right - ARect.Left;
        NewH := ARect.Bottom - ARect.Top;
        if (NewH > 0) and ((NewW / NewH) > Aspect) then
            NewW := Round(NewH * Aspect)
        else if Aspect > 0 then
            NewH := Round(NewW / Aspect);
        R := Rect(ARect.Left, ARect.Top, ARect.Left + NewW, ARect.Top
            +
            NewH);
        ACanvas.StretchDraw(R, FBmp);
    end;                                //else if = nil
end;                                    //proc

procedure ClearImageCache;
begin
    if FBmp <> nil then FreeAndNil(FBmp);
    FName := '';
    FBack := DesktopColor;
end;

initialization
finalization
    ClearImageCache;
end.

