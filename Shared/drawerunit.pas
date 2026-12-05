unit DrawerUnit;
   /// <summary>
   ///   Handles all drawing operations on canvas.
   ///   Supports grid, nodes, rulers, and mouse cursor.
   /// </summary>
interface

uses
    agg_fpimage,
    agg_LCL,
    Classes,
    Graphics,
    InterfacesUnit,
    Types,
    TypesUnit,
    Utils;//JPEG;

type

    /// <summary>
    ///   Implementation of IDrawer.
    /// </summary>

    { TDrawer }

    TDrawer = class(TInterfacedObject, IDrawer)
    private
        FAggCanvas: TAggLCLCanvas;
        FWidth:     integer;
        FHeight:    integer;
        APenStyle:  TPenStyle;            // = psSolid;
        APenMode:   TPenMode;             // = pmCopy);
        procedure SetPenMode(AValue: TPenMode);
        procedure SetPenStyle(AValue: TPenStyle);
        procedure EnsureSize(AWidth, AHeight: integer);
        procedure SetPen(AColor: TColor; AWidth: integer);
        procedure SetBrush(AColor: TColor);
        procedure BlitTo(ACanvas: TCanvas);
    public
        constructor Create(AWidth: integer = 800; AHeight: integer = 600);
        destructor Destroy; override;

        class function GetStandartDrawState(AColor: TColor = clBlack;
            AWidth: integer = 1; AStyle: TLineStyle = lsSolid): TDrawState;
        ///   Converts TLineStyle to TPenStyle.
        class function DrawStateToPenStyle(
            const ADrawState: TDrawState): TPenStyle;
        class function DrawStateToPenMode(
            const ADrawState: TDrawState): TPenMode;

        procedure Clear(ACanvas: TCanvas; AColor: TColor);
        procedure Flush(ACanvas: TCanvas);

        procedure DrawLine(ACanvas: TCanvas; X1, Y1, X2, Y2: integer;
            AColor: TColor = C_Color_Default; AWidth: integer = 1); overload;
        procedure DrawLine(ACanvas: TCanvas; A, B: TPoint;
            const AState: TDrawState); overload;

        procedure DrawRect(ACanvas: TCanvas; ARect: TRect;
            const AState: TDrawState);

        procedure DrawCircle(ACanvas: TCanvas; const APoint: TPoint;
            AColor: TColor = C_Color_Default; AWidth: integer = 1); overload;
        procedure DrawCircle(ACanvas: TCanvas; ARect: TRect;
            const AState: TDrawState); overload;

        procedure DrawGrid(ACanvas: TCanvas; const ARect: TRect;
            const AOrigin: TPoint; AGridStep: TPoint);
        procedure DrawRuler(ACanvas: TCanvas; const ARect: TRect;
            AHorizontal: boolean; AOffset: integer = 0);
        procedure DrawMouse(ACanvas: TCanvas; const AMouse: TPoint;
            AColor: TColor = C_Color_Cursor);

        procedure DrawPreviewLine(ACanvas: TCanvas; A, B: TPoint;
            AColor: TColor = clBlack);
        procedure DrawPreviewCircle(ACanvas: TCanvas; ARect: TRect;
            AColor: TColor = clBlack);
        procedure DrawPreviewRect(ACanvas: TCanvas; ARect: TRect;
            AColor: TColor = clBlack);

        procedure DrawEraser(ACanvas: TCanvas; Center: TPoint;
            Radius: integer; ABackColor: TColor);

        property PenStyle: TPenStyle read APenStyle write SetPenStyle;
        property PenMode: TPenMode read APenMode write SetPenMode;

    end;

var
    AppDrawer: IDrawer;

implementation

uses
    SysUtils;

procedure TDrawer.SetPenMode(AValue: TPenMode);
begin
    if APenMode <> AValue then
        APenMode := AValue;
end;

procedure TDrawer.SetPenStyle(AValue: TPenStyle);
begin
    if APenStyle <> AValue then
        APenStyle := AValue;
end;

procedure TDrawer.EnsureSize(AWidth, AHeight: integer);
begin
    if AWidth <= 0 then AWidth   := 1;
    if AHeight <= 0 then AHeight := 1;

    if (FWidth <> AWidth) or (FHeight <> AHeight) then begin
        FWidth  := AWidth;
        FHeight := AHeight;
        if FAggCanvas.Image <> nil then
            FAggCanvas.Image.SetSize(AWidth, AHeight);
    end;
end;

procedure TDrawer.SetPen(AColor: TColor; AWidth: integer);
begin
    FAggCanvas.Pen.Color := AColor;
    FAggCanvas.Pen.Width := AWidth;
end;

procedure TDrawer.SetBrush(AColor: TColor);
begin
    FAggCanvas.Brush.Color := AColor;
end;

procedure TDrawer.BlitTo(ACanvas: TCanvas);
var
    Bmp: TBitmap;
begin
    if (FAggCanvas <> nil) and (FAggCanvas.Image <> nil) and
        (FAggCanvas.Image is TAggLCLImage) then begin
        Bmp := CreateBitmapFromFPImage(FAggCanvas.Image);
        try
            ACanvas.Draw(0, 0, Bmp);
        finally
            Bmp.Free;
        end;
    end;//if
end;

constructor TDrawer.Create(AWidth: integer = 800; AHeight: integer = 600);
begin
    inherited Create;
    FAggCanvas := TAggLCLCanvas.Create;
    FWidth     := AWidth;
    FHeight    := AHeight;
end;

destructor TDrawer.Destroy;
begin
    FAggCanvas.Free;
    inherited Destroy;
end;

{ TDrawer }

procedure TDrawer.DrawLine(ACanvas: TCanvas; X1, Y1, X2, Y2: integer;
    AColor: TColor = C_Color_Default; AWidth: integer = 1);
begin
    if ACanvas <> nil then  begin
        EnsureSize(ACanvas.Width, ACanvas.Height);
        SetPen(AColor, AWidth);
        SetBrush(AColor);
        FAggCanvas.AggLine(X1, Y1, X2, Y2);
    end;                                //if ACAnvas <> nil
end;                                    //proc

procedure TDrawer.DrawGrid(ACanvas: TCanvas; const ARect: TRect;
    const AOrigin: TPoint; AGridStep: TPoint);
var
    X, Y, StartX, StartY: integer;
begin
    if (ACanvas <> nil) then  begin
        EnsureSize(ACanvas.Width, ACanvas.Height);
        SetPen(C_Color_Grid, 1);
        SetBrush(C_Color_Grid);

        SetPenStyle(psDot);
        SetPenMode(pmCopy);

        if AGridStep.X > 0 then begin
            //Vertical lines
            StartX := AOrigin.X mod AGridStep.X;
            if StartX < 0 then
                Inc(StartX, AGridStep.X);
            X := ARect.Left + StartX;
            while X <= ARect.Right do begin
                FAggCanvas.AggLine(X, ARect.Top, X, ARect.Bottom);
                Inc(X, AGridStep.X);
            end;
        end;//Vertical lines

        if AGridStep.Y > 0 then begin
            //Horizontal lines
            StartY := AOrigin.Y mod AGridStep.Y;
            if StartY < 0 then
                Inc(StartY, AGridStep.Y);
            Y := ARect.Top + StartY;
            while Y <= ARect.Bottom do begin
                FAggCanvas.AggLine(ARect.Left, Y, ARect.Right, Y);
                Inc(Y, AGridStep.Y);
            end;
        end;//Horizontal lines

    end;    //if (ACanvas <> nil)
end;                                    //proc DrawGrid

procedure TDrawer.DrawRuler(ACanvas: TCanvas; const ARect: TRect;
    AHorizontal: boolean; AOffset: integer = 0);
var
    I: integer;
begin
    if ACanvas <> nil then begin
        EnsureSize(ACanvas.Width, ACanvas.Height);
        SetPen(clBlack, 1);
        SetBrush(clBtnFace);
        FAggCanvas.Font.Color     := clBlack;
        FAggCanvas.Font.AggHeight := 9;

        if AHorizontal then begin
            FAggCanvas.AggRectangle(ARect.Left, ARect.Top,
                ARect.Right, ARect.Top + C_RULER_SIZE);

            //Steps Bold every 50px, Smaller every 10px
            for I := ARect.Left to ARect.Right do
                if (I mod C_RULER_TICK_BOLD) = 0 then begin
                    FAggCanvas.AggLine(I, ARect.Top, I, ARect.Top + 10);
                    FAggCanvas.AggTextOut(I + 2, ARect.Top + 2, LZ(I - AOffset));

                end else if (I mod C_RULER_TICK_EVERY) = 0 then
                    FAggCanvas.AggLine(I, ARect.Top, I, ARect.Top + 5)//if mod 50 = 0
             //for i
            ;//else if
        end else begin    //if AHorizontal
            FAggCanvas.AggRectangle(ARect.Left, ARect.Top,
                ARect.Left + C_RULER_SIZE, ARect.Bottom);

            //Steps Bold every 50px, Smaller every 10px
            for I := ARect.Top to ARect.Bottom do
                if (I mod C_RULER_TICK_BOLD) = 0 then begin
                    FAggCanvas.AggLine(ARect.Left, I, ARect.Left + 10, I);
                    FAggCanvas.AggTextOut(ARect.Left + 2, I + 2, LZ(I - AOffset));
                end else if (I mod C_RULER_TICK_EVERY) = 0 then
                    FAggCanvas.AggLine(ARect.Left, I, ARect.Left + 5, I);
        end;//else if AHorizontal
    end;                            //if ACanvas <> nil
end;                                    //proc

procedure TDrawer.DrawMouse(ACanvas: TCanvas; const AMouse: TPoint; AColor: TColor);
begin
    EnsureSize(ACanvas.Width, ACanvas.Height);
    SetPenStyle(psSolid);
    SetPenMode(pmXOR);
    SetPen(AColor, 1);
    SetBrush(AColor);
    FAggCanvas.AggLine(AMouse.X - 10, AMouse.Y, AMouse.X + 10,
        AMouse.Y);
    FAggCanvas.AggLine(AMouse.X, AMouse.Y - 10, AMouse.X, AMouse.Y + 10);
end;

procedure TDrawer.DrawCircle(ACanvas: TCanvas; const APoint: TPoint;
    AColor: TColor = C_Color_Default; AWidth: integer = 1);
var
    R: double;
begin
    if ACanvas <> nil then begin
        EnsureSize(ACanvas.Width, ACanvas.Height);
        R := AWidth / 2.0;
        if R < 1.0 then R := 1.0;
        SetPen(AColor, AWidth);
        SetBrush(AColor);
        FAggCanvas.AggEllipse(APoint.X, APoint.Y, R, R);
    end;                                //if ACanvas <> nil
end;                                    //proc

procedure TDrawer.DrawLine(ACanvas: TCanvas; A, B: TPoint; const AState: TDrawState);
begin
    DrawLine(ACanvas, A.X, A.Y, B.X, B.Y, AState.Color, AState.Width);
end;                                    //proc

procedure TDrawer.DrawRect(ACanvas: TCanvas; ARect: TRect; const AState: TDrawState);
begin
    if ACanvas <> nil then begin
        EnsureSize(ACanvas.Width, ACanvas.Height);
        SetPen(AState.Color, AState.Width);
        SetBrush(AState.Color);
        SetPenMode(TDrawer.DrawStateToPenMode(AState));
        SetPenStyle(TDrawer.DrawStateToPenStyle(AState));
        with ARect do FAggCanvas.AggRectangle(Left, Top, Right, Bottom);
    end;                                //with if ACanvas <> nil
end;                                    //proc

procedure TDrawer.DrawCircle(ACanvas: TCanvas; ARect: TRect;
    const AState: TDrawState);
begin
    if ACanvas <> nil then with ACanvas do begin
            Pen.Color := AState.Color;
            Pen.Width := AState.Width;
            Pen.Style := TDrawer.DrawStateToPenStyle(AState);
            Pen.Mode  := TDrawer.DrawStateToPenMode(AState);
            Ellipse(ARect);
        end;                            //with if ACanvas <> nil
end;                                    //proc

procedure TDrawer.DrawPreviewLine(ACanvas: TCanvas; A, B: TPoint; AColor: TColor);
   /// Draws a dotted XOR preview line
begin
    DrawLine(ACanvas, A, B, GetStandartDrawState(AColor, 1, lsXorPreview));
    //with if ACanvas <> nil
end;                                    //proc

procedure TDrawer.DrawPreviewCircle(ACanvas: TCanvas; ARect: TRect;
    AColor: TColor = clBlack);
begin
    DrawCircle(ACanvas, ARect, GetStandartDrawState(AColor, 1, lsXorPreview));
    //with if ACanvas <> nil
end;                                    //proc

procedure TDrawer.DrawPreviewRect(ACanvas: TCanvas; ARect: TRect;
    AColor: TColor = clBlack);
begin
    DrawRect(ACanvas, ARect, GetStandartDrawState(AColor, 1, lsXorPreview));
    //with if ACanvas <> nil
end;                                    //proc

class function TDrawer.GetStandartDrawState(AColor: TColor; AWidth: integer;
    AStyle: TLineStyle): TDrawState;
begin
    with Result do begin
        Color := AColor;
        Width := AWidth;
        Style := AStyle;
        if (AStyle = lsXorPreview) or (AStyle = lsDashXorSelect) then
            Mode := dmSelect
        else
            Mode := dmDots;
    end;                                //with Result
end;                                    //func

class function TDrawer.DrawStateToPenStyle(const ADrawState: TDrawState): TPenStyle;
begin
    case ADrawState.Style of
        lsSolid: Result := psSolid;
        lsDot, lsXorPreview: Result := psDot;
        lsDash, lsDashXorSelect: Result := psDash;
    else
        Result := psClear;              //no draws
    end;                                //case
end;

procedure TDrawer.DrawEraser(ACanvas: TCanvas; Center: TPoint;
    Radius: integer; ABackColor: TColor);
begin
    if ACanvas <> nil then with ACanvas do begin
            Pen.Color   := ABackColor;
            Pen.Width   := Radius;
            Pen.Style   := psSolid;
            Pen.Mode    := pmCopy;
            Brush.Style := bsSolid;
            Brush.Color := ABackColor;
            Ellipse(ShiftPos(Center, Radius));
        end;                            //with if ACanvas <> nil
end;

class function TDrawer.DrawStateToPenMode(const ADrawState: TDrawState): TPenMode;
begin
    case ADrawState.Mode of
        dmNone: Result := pmNop;
        dmSelect: Result := pmXOR;
    else //dmEraser, dmDots, dmLines, dmCircles, dmRectangles
        Result := pmCopy;
    end;                                //case ADrawState
end;                                    //func

procedure TDrawer.Clear(ACanvas: TCanvas; AColor: TColor);
begin
    EnsureSize(ACanvas.Width, ACanvas.Height);
    FAggCanvas.AggClearAll(LCLToAggColor(AColor));
end;

procedure TDrawer.Flush(ACanvas: TCanvas);
begin
    BlitTo(ACanvas);
end;

end.
