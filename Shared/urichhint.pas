/// RTF / plain hint window sized to content (shared)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uRichHint;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    Windows,
    SysUtils,
    Classes,
    Graphics,
    Controls,
    Forms,
{$IFNDEF FPC}
    RichEdit,
    ComCtrls,
{$ENDIF}
    uToolsNum;

const
    C_HINT_TWIPS         = 1440;
    C_HINT_MAX_H         = 320;
    C_HINT_MIN_W         = 220;

type
    TRichHintWindow = class(THintWindow)
    public
        function CalcHintRect(MaxWidth: Integer; const AHint: string;
            AData: Pointer): TRect; override;
        procedure Paint; override;
    end;

implementation

{$IFNDEF FPC}
var
    FMeasure             : TRichEdit;
    FLoadedHint          : string;

function MeasureRE: TRichEdit;
begin
    if not Assigned(FMeasure) then begin
        FMeasure := TRichEdit.Create(nil);
        FMeasure.Parent := Application.MainForm;
        FMeasure.Visible := False;
        FMeasure.PlainText := False;
        FMeasure.BorderStyle := bsNone;
    end;
    Result := FMeasure;
end;

procedure LoadHintRE(const ARTF: string);
var
    Stream               : TStringStream;
begin
    if ARTF = FLoadedHint then Exit;
    FLoadedHint := ARTF;
    Stream := TStringStream.Create(ARTF);
    try
        Stream.Position := 0;
        MeasureRE.Lines.LoadFromStream(Stream);
    finally
        Stream.Free;
    end;
end;

function RTFHeight(const ARTF: string; AWidth: Integer): Integer;
var
    Fmt                  : TFormatRange;
    DC, LogX, LogY       : Integer;
begin
    LoadHintRE(ARTF);
    DC := GetDC(0);
    try
        LogX := GetDeviceCaps(DC, LOGPIXELSX);
        LogY := GetDeviceCaps(DC, LOGPIXELSY);
        Fmt.hdc := 0;
        Fmt.hdcTarget := DC;
        Fmt.rc.Left := 0;
        Fmt.rc.Top := 0;
        Fmt.rc.Right := AWidth * C_HINT_TWIPS div LogX;
        Fmt.rc.Bottom := 100000;
        Fmt.rcPage := Fmt.rc;
        Fmt.chrg.cpMin := 0;
        Fmt.chrg.cpMax := -1;
        MeasureRE.Perform(EM_FORMATRANGE, 0, Integer(@Fmt));
        MeasureRE.Perform(EM_FORMATRANGE, 0, 0);
        Result := Fmt.rc.Bottom * LogY div C_HINT_TWIPS + 8;
    finally
        ReleaseDC(0, DC);
    end;
end;
{$ENDIF}

function HintWidth(MaxWidth: Integer): Integer;
begin
    Result := Min(MaxWidth, Screen.Width - 32);
    if Assigned(Application.MainForm) then
        Result := Min(Result, Application.MainForm.ClientWidth);
    Result := Max(Result, C_HINT_MIN_W);
end;

function TRichHintWindow.CalcHintRect(MaxWidth: Integer;
    const AHint: string; AData: Pointer): TRect;
var
    W, H                 : Integer;
{$IFDEF FPC}
    Bmp                  : TBitmap;
    Lines, i             : Integer;
    Cur, Word            : string;
{$ENDIF}
begin
    W := HintWidth(MaxWidth);
{$IFDEF FPC}
    Bmp := TBitmap.Create;
    try
        Bmp.Canvas.Font.Name := 'Tahoma';
        Bmp.Canvas.Font.Size := 10;
        Lines := 1;
        Cur := '';
        for i := 1 to Length(AHint) do begin
            if AHint[i] in [#10, #13] then begin
                Inc(Lines);
                Cur := '';
            end else begin
                Word := Cur + AHint[i];
                if Bmp.Canvas.TextWidth(Word) > W - 8 then begin
                    Inc(Lines);
                    Cur := AHint[i];
                end else Cur := Word;
            end;
        end;
        H := Lines * Bmp.Canvas.TextHeight('Wg') + 8;
    finally
        Bmp.Free;
    end;
{$ELSE}
    H := RTFHeight(AHint, W - 8);
{$ENDIF}
    Result := Rect(0, 0, W, Min(H, C_HINT_MAX_H));
end;

procedure TRichHintWindow.Paint;
{$IFNDEF FPC}
var
    Fmt                  : TFormatRange;
    LogX, LogY           : Integer;
    RE                   : TRichEdit;
{$ENDIF}
begin
    Canvas.Brush.Color := clInfoBk;
    Canvas.FillRect(ClientRect);
{$IFNDEF FPC}
    LoadHintRE(Caption);
    RE := MeasureRE;
    RE.Parent := Self;
    RE.SetBounds(0, 0, Width, Height);
    LogX := GetDeviceCaps(Canvas.Handle, LOGPIXELSX);
    LogY := GetDeviceCaps(Canvas.Handle, LOGPIXELSY);
    Fmt.hdc := Canvas.Handle;
    Fmt.hdcTarget := Canvas.Handle;
    Fmt.rc.Left := 4 * C_HINT_TWIPS div LogX;
    Fmt.rc.Top := 4 * C_HINT_TWIPS div LogY;
    Fmt.rc.Right := (Width - 4) * C_HINT_TWIPS div LogX;
    Fmt.rc.Bottom := (Height - 4) * C_HINT_TWIPS div LogY;
    Fmt.rcPage := Fmt.rc;
    Fmt.chrg.cpMin := 0;
    Fmt.chrg.cpMax := -1;
    RE.Perform(EM_FORMATRANGE, 1, Integer(@Fmt));
    RE.Perform(EM_FORMATRANGE, 0, 0);
    RE.Parent := Application.MainForm;
{$ELSE}
    Canvas.Font.Name := 'Tahoma';
    Canvas.Font.Size := 10;
    Canvas.TextOut(4, 4, Caption);
{$ENDIF}
end;

initialization
{$IFNDEF FPC}
    HintWindowClass := TRichHintWindow;
{$ENDIF}
finalization
{$IFNDEF FPC}
    FMeasure.Free;
{$ENDIF}
end.

