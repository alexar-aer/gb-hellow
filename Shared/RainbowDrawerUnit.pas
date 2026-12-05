unit RainbowDrawerUnit;

interface

uses
    Windows,
    Graphics,
    Controls,
    Types,
    CommonTypes,
    CommonUtils,
    InterfacesUnit,
    SysUtils;

type
    // Predefined gradient stops in BGR format for TColor compatibility.
    TColorDynArray = array of TColor;
const
    C_PureColorsArray    : array[0..7] of TColor
                         = ($000000,    // Black
        $0000FF,                        // Red
        $00FFFF,                        // Yellow
        $00FF00,                        // Green
        $FFFF00,                        // Cyan
        $FF0000,                        // Blue
        $FF00FF,                        // Magenta
        $FFFFFF                         // White
        );

type

    /// TRainbowDrawer implements optimized rainbow gradient with color caching.
    TRainbowDrawer = class(TInterfacedObject, IRainbowDrawer)
    private
        FRainbowColors, FPureColorsArray: TColorDynArray;  // Pre-calculated colors for each X position
        FCanvas: TCanvas;               // Drawing owner Canvas
        FRect: TRect;                   // Current rectangle bounds
        FPureZoneWidth: Integer; // Width of pure color zones for mouse selection
        FPureZonesCount: Integer;
        FAlign: TAlign; // Aligment of RainbowRect (alLeft, top, right or alBottom)

        /// Generates rainbow color array for specified rectangle.
        procedure GenerateRainbowArray(const ARect: TRect);
        /// Blends two colors with interpolation factor T [0.0, 1.0].
        function Blend(C1, C2: TColor; T: Double): TColor;
        function GetRainbowWidth: integer;
        procedure SetRainbowWidth(const Value: integer);
        function GetPureColors(AIndex: integer): TColor;
        procedure SetPureColors(AIndex: integer; const Value:
            TColor);
        procedure GeneratePureColorArray;
    public
        /// Creates rainbow drawer and initializes color array for ARect.
        constructor Create(const ARect: TRect; ACanvas: TCanvas;
            Align: TAlign);
        /// Renders gradient using pre-calculated colors.
        procedure Draw(Canvas: TCanvas; const ARect: TRect);
        /// Returns color at specified index from pre-calculated rainbow array.
        function GetColor(AIndex: Integer): TColor;
        class procedure Line(ACanvas: TCanvas; A, B: TPoint; AColor:
            TColor =
            C_Color_Error; APenWidth: Integer = 1);
        class function ColorFromPos(ACanvas: TCanvas; APos: TPoint):
            TColor;

        /// Returns Length of RainbowColors array.
        property RainbowWidth: integer read GetRainbowWidth write
            SetRainbowWidth;
        property PureColorZoneWidth: integer read FPureZoneWidth write
            FPureZoneWidth;
        property PureColors[AIndex: integer]: TColor read
        GetPureColors write SetPureColors;

    end;

function InIndexColorArray(AIndex: Integer; ColorDynArray:
    TColorDynArray): Boolean;

implementation

function InIndexColorArray(AIndex: Integer; ColorDynArray:
    TColorDynArray): Boolean;
begin
    Result := (AIndex >= Low(ColorDynArray))
        and (AIndex <= High(ColorDynArray));
end;

function TRainbowDrawer.Blend(C1, C2: TColor; T: Double): TColor;
var
    R1, G1, B1, R2, G2, B2: Integer;
begin
    R1 := GetRValue(C1);
    G1 := GetGValue(C1);
    B1 := GetBValue(C1);
    R2 := GetRValue(C2);
    G2 := GetGValue(C2);
    B2 := GetBValue(C2);
    Result := RGB(Round(R1 + (R2 - R1) * T), Round(G1 + (G2 - G1) *
        T), Round(B1
        + (B2 - B1) * T));
end;

procedure TRainbowDrawer.GenerateRainbowArray(const ARect: TRect);
var
    W, X                 : Integer;
    Ratio                : Double;
    ZonesCount, ZoneIdx  : Integer;
    PureZoneStart, PureZoneEnd: Integer;
    GradientStart, GradientEnd: Integer;
    GradientWidth        : Integer;
    InPureZone           : Boolean;
    CurrentZoneIdx       : Integer;
    AColor               : TColor;
    PixelInSegment       : Integer;
begin
    FRect := ARect;
    W := ARect.Right - ARect.Left;

    if W > 0 then begin
        SetLength(FRainbowColors, W);

        GradientWidth := (W - (FPureZonesCount * FPureZoneWidth)) div
            (FPureZonesCount - 1);
        if GradientWidth < 1 then GradientWidth := 0;
        ZonesCount := FPureZonesCount * 2 - 1;
        // === MAIN LOOP: iterate through ALL pixels sequentially ===
        X := 0;
        while X < W do begin
            InPureZone := False;
            CurrentZoneIdx := -1;

            // Check if current X falls within any pure color zone
            ZoneIdx := Low(FPureColorsArray);
            while (ZoneIdx < FPureZonesCount) and (InPureZone = False)
                do begin
                // Calculate pure zone boundaries for this ZoneIdx
                PureZoneStart := ZoneIdx * (PureColorZoneWidth +
                    GradientWidth);
                PureZoneEnd := PureZoneStart + PureColorZoneWidth;

                if (X >= PureZoneStart) and (X < PureZoneEnd) = True
                    then begin
                    InPureZone := True;
                    CurrentZoneIdx := ZoneIdx;
                end;
                Inc(ZoneIdx);
            end;

            if (InPureZone = True) and (CurrentZoneIdx >= 0) then begin
                // === PURE ZONE INTERRUPTION: use pure color ===
                FRainbowColors[X] := PureColors[CurrentZoneIdx];
            end else begin
                // === GRADIENT CALCULATION: interpolate between colors ===
                // Find which gradient segment X belongs to
                ZoneIdx := Low(FPureColorsArray);
                while (ZoneIdx < FPureZonesCount - 1) and (InPureZone
                    = False) do begin
                    GradientStart := ZoneIdx * (PureColorZoneWidth +
                        GradientWidth) + PureColorZoneWidth;
                    GradientEnd := GradientStart + GradientWidth;

                    if (X >= GradientStart) and (X < GradientEnd) then
                        begin
                        // Calculate position within this gradient segment
                        PixelInSegment := X - GradientStart;

                        // Calculate interpolation ratio [0.0, 1.0]
                        Ratio := IfThen(GradientWidth > 0,
                            PixelInSegment / GradientWidth, 0.0);

                        // Blend between current and next pure color
                        AColor := Blend(PureColors[ZoneIdx],
                            PureColors[ZoneIdx + 1], Ratio);
                        FRainbowColors[X] := AColor;
                        InPureZone := True; // Mark as processed
                    end;
                    Inc(ZoneIdx);
                end;

                // Fill remaining pixels (if any) with last color (white)
                if (InPureZone = False) then begin
                    FRainbowColors[X] :=
                        PureColors[High(FPureColorsArray)];
                end;
            end;

            Inc(X);
        end;
    end else begin
        SetLength(FRainbowColors, 0);
    end;
end;                                    //proc

constructor TRainbowDrawer.Create(const ARect: TRect; ACanvas:
    TCanvas; Align: TAlign);
begin
    inherited Create;
    FCanvas := ACanvas;
    FAlign := Align;
    GeneratePureColorArray;
    FPureZonesCount := High(FPureColorsArray) - Low(FPureColorsArray)
        + 1;
    FPureZoneWidth := IfThen((RectWidth(ARect) div FPureZonesCount) >
        2, Min(RectHeight(ARect) div 2,
        100), 1);                       // Default: RectHeight
    GenerateRainbowArray(ARect);
end;

procedure TRainbowDrawer.Draw(Canvas: TCanvas; const ARect: TRect);
var
    Bmp                  : TBitmap;
    W, H, X, Y           : Integer;
    FirstRow, CurrentRow : PByteArray;
    C                    : TColor;
    ArrayIndex           : Integer;
begin
    W := ARect.Right - ARect.Left;
    H := ARect.Bottom - ARect.Top;
    // Regenerate array if size changed
    if (W <> Length(FRainbowColors)) then
        GenerateRainbowArray(ARect);

    // Validate drawing area bounds
    if (W > 0) and (H > 0) then begin
        Bmp := TBitmap.Create;
        try
            Bmp.Width := W;
            Bmp.Height := H;
            Bmp.PixelFormat := pf24bit;

            // === OPTIMIZATION: Copy pre-calculated colors to first ScanLine ===
            FirstRow := Bmp.ScanLine[0];
            X := 0;
            while X < W do begin
                ArrayIndex := X; // ARect.Left is 0 relative to array
                if (ArrayIndex >= 0) and (ArrayIndex <
                    Length(FRainbowColors)) =
                    True then begin
                    C := FRainbowColors[ArrayIndex];
                    FirstRow[X * 3 + 0] := GetBValue(C);
                    FirstRow[X * 3 + 1] := GetGValue(C);
                    FirstRow[X * 3 + 2] := GetRValue(C);
                end;
                Inc(X);
            end;

            // === Copy first ScanLine to all remaining rows ===
            Y := 1;
            while Y < H do begin
                CurrentRow := Bmp.ScanLine[Y];
                Move(FirstRow^, CurrentRow^, W * 3);
                Inc(Y);
            end;

            // Blit completed bitmap to target canvas
            Canvas.CopyRect(ARect, Bmp.Canvas, Rect(0, 0, W, H));
        finally
            Bmp.Free;
        end;
    end;                                //if W&H>0
end;

function TRainbowDrawer.GetColor(AIndex: Integer): TColor;
begin
    Result := C_Color_Error;
    // Convert absolute index to array-relative index
    // Validate array bounds
    if InBound(AIndex, 0, Length(FRainbowColors) - 1) then begin
        Result := FRainbowColors[AIndex];
    end;
end;

class procedure TRainbowDrawer.Line(ACanvas: TCanvas; A, B: TPoint;
    AColor:
    TColor; APenWidth: Integer);
begin
    if Assigned(ACanvas) then
        with ACanvas do begin
            Pen.Color := AColor;
            Pen.Width := APenWidth;
            Brush.Color := AColor;
            MoveTo(A.X, A.Y);
            LineTo(B.X, B.Y);
        end;                            //if Assigned (ACanvas) with
end;

class function TRainbowDrawer.ColorFromPos(ACanvas: TCanvas; APos:
    TPoint): TColor;
begin
    if Assigned(ACanvas) then
        Result := ACanvas.Pixels[APos.X, APos.Y]
    else
        Result := C_Color_Error;
end;

function TRainbowDrawer.GetRainbowWidth: integer;
begin
    Result := Length(FRainbowColors);
end;

procedure TRainbowDrawer.SetRainbowWidth(const Value: integer);
begin
    if Value <> Length(FRainbowColors) then
        GenerateRainbowArray(Rect(FRect.Left, FRect.Top, FRect.Left +
            Value, FRect.Bottom));
end;

function TRainbowDrawer.GetPureColors(AIndex: integer):
    TColor;
begin
    if InIndexColorArray(AIndex, FPureColorsArray) then
        Result := FPureColorsArray[AIndex]
    else Result := C_Color_Error;
end;

procedure TRainbowDrawer.SetPureColors(AIndex: integer;
    const Value: TColor);
begin
    if InIndexColorArray(AIndex, FPureColorsArray) then
        FPureColorsArray[AIndex] := Value;
end;

procedure TRainbowDrawer.GeneratePureColorArray;
var
    i                    : Integer;
begin
    SetLength(FPureColorsArray, Length(C_PureColorsArray));
    for i := Low(C_PureColorsArray) to High(C_PureColorsArray) do begin
        FPureColorsArray[i] := C_PureColorsArray[i];
    end;
end;

initialization

finalization

end.

