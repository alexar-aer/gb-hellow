unit Drawings;

interface

uses
    Types,
    TypesUnit,
    Utils,
    Graphics,
    Config;

type
    TDrawState = record
        Color: TColor;
        Width: Integer;
        PenStyle: TPenStyle;
        PenMode: TPenMode;
    end;

function GetStandartDrawState(AColor: TColor = clBlack; AWidth: Integer
    = 1;
    APenStyle: TPenStyle = psSolid; APenMode: TPenMode = pmCopy):
        TDrawState;

function GetDrawState(PNode: PScreenPoint): TDrawState;

procedure DrawLine(AConfig: TConfig; A, B: TPoint; DrawState:
    TDrawState);

procedure DrawCircle(AConfig: TConfig; Center: TPoint; Radius:
    Integer;
    DrawState: TDrawState);

// NODES DRAWINGS

procedure DrawGrid(AConfig: TConfig);

procedure DrawHorizRuler(AConfig: TConfig; ACanvas: TCanvas; DeltaX:
    Integer);

procedure DrawVertRuler(AConfig: TConfig; ACanvas: TCanvas; DeltaY:
    Integer);

procedure DrawRuler(AConfig: TConfig);

procedure DrawNodes(AConfig: TConfig);

procedure DrawMouse(AConfig: TConfig; ShowCross: Boolean = True);

procedure HideMouse(AConfig: TConfig);

implementation

uses
    PointUnit;

function GetStandartDrawState;
begin
    with Result do begin
        Color := AColor;
        Width := AWidth;
        PenStyle := APenStyle;
        PenMode := APenMode;
    end;                                //with Result
end;                                    //func GetStandartDrawState

function GetDrawState(PNode: PScreenPoint): TDrawState;
begin
    if PNode <> nil then
        with PNode^ do begin
            with Result do begin
                Color := GetScreenColor(PNode);
                Width := PNode^.Width;
                PenStyle := psSolid;
                PenMode := pmCopy;
            end;                        //with Result
        end;                            //if <> nil then with PNode

end;                                    //func

procedure DrawLine;
begin
    if (AConfig <> nil) and Assigned(AConfig.Canvas) then begin
        with AConfig.Canvas do begin
            Pen.Color := DrawState.Color;
            Pen.Width := DrawState.Width;
            Pen.Style := DrawState.PenStyle;
            Pen.Mode := DrawState.PenMode;
            MoveTo(A.X, A.Y);
            LineTo(B.X, B.Y);
        end;                            //with ACanvas
    end;                                //if ACanvas <> nil
end;                                    //proc DrawLine

procedure DrawCircle;
begin
    if (AConfig <> nil) and Assigned(AConfig.Canvas) then begin
        with AConfig.Canvas do begin
            Pen.Color := DrawState.Color;
            Pen.Width := DrawState.Width;
            Pen.Style := DrawState.PenStyle;
            Pen.Mode := DrawState.PenMode;
            Ellipse(Center.X - Radius, Center.Y - Radius, Center.X +
                Radius,
                Center.Y + Radius);
        end;                            //with ACanvas
    end;                                //if ACanvas <> nil
end;                                    //proc DrawCircle

// NODES DRAWINGS

procedure DrawNodeCircle(AConfig: TConfig; PNode: PScreenPoint);
var
    DrawPoint            : TPoint;
begin
    if (PNode <> nil) and (AConfig <> nil) and Assigned(AConfig.Canvas)
        then begin
        with AConfig, AConfig.Canvas, PNode^ do begin
            Pen.Color := GetScreenColor(PNode);
            Pen.Width := Width;
            Pen.Style := psSolid;
            Pen.Mode := pmCopy;
            DrawPoint := TranslatePoint(PNode^.Position,
                ViewRect.TopLeft);
            Ellipse(DrawPoint.X - Width, DrawPoint.Y - Width,
                DrawPoint.X +
                Width, DrawPoint.Y + Width);
        end;                            //with AConfig, ACanvas, PNode^
    end; //if PNode, ACanvas,Canvas <> nil

end;                                    //proc

procedure DrawGrid(AConfig: TConfig);
var
    GridPoint, StartPoint: TPoint;
    GridWidth            : Integer;
    AColor               : TColor;
begin
    if (AConfig <> nil) and Assigned(AConfig.Canvas) then
        with AConfig do begin
            Canvas.Brush.Color := C_Color_Disabled;
            Canvas.FillRect(DrawRect);
            GridPoint := PointToGrid(ViewRect.BottomRight, GridStep);
            StartPoint := GridPoint;
            while GridPoint.Y > ViewRect.Top do begin
                GridPoint.X := StartPoint.X;
                while GridPoint.X > ViewRect.Left do begin
                    if (GridPoint.X = 0) and (GridPoint.Y = 0) then
                        AColor := C_Color_Drag
                    else
                        AColor := C_Color_Grid;
                    if (Abs(GridPoint.X) mod (GridStep.X *
                        GRID_THICK_FACTOR)) +
                        (Abs(GridPoint.Y) mod (GridStep.Y *
                            GRID_THICK_FACTOR)) = 0 then
                        GridWidth := 2 * GridPointSize
                    else
                        GridWidth := GridPointSize;
                    //Canvas.TextOut(GridPoint.X-Origin.X, GridPoint.Y-Origin.Y, Pos2Str(GridPoint,1));
                    DrawCircle(AConfig, TranslatePoint(GridPoint,
                        -Origin.X, -
                        Origin.Y), GridWidth,
                            GetStandartDrawState(AColor));
                    Dec(GridPoint.X, GridStep.X);
                end;                    //while i
                Dec(GridPoint.Y, GridStep.Y);
            end;                        //while j
        end;                            //if AConfig <> nil
end;                                    //proc

procedure DrawHorizRuler(AConfig: TConfig; ACanvas: TCanvas; DeltaX:
    Integer);
var
    i                    : Integer;
begin
    if Assigned(ACanvas) then
        with AConfig, ACanvas do begin
            Brush.Color := clAppWorkSpace;
            FillRect(ClipRect);
            Font.Color := clDefault;
            i := RoundToGrid(ViewRect.Left, GridStep.X);
            while i < ViewRect.Right do begin
                TextOut(i + DeltaX + Origin.X, 0, LZ(i));

                Inc(i, GridStep.X);
            end;                        //while i
            Font.Color := clHighlightText;
            TextOut(Mouse.X + DeltaX + 2, 0, LZ(Mouse.X + Origin.X));

            Pen.Color := clWhite;
            Pen.Mode := pmXOR;
            MoveTo(Mouse.X + DeltaX, ClipRect.Top);
            LineTo(Mouse.X + DeltaX, ClipRect.Bottom);
            Pen.Mode := pmCopy;
        end;                            //with if ACanvas <> nil
end;

procedure DrawVertRuler(AConfig: TConfig; ACanvas: TCanvas; DeltaY:
    Integer);
begin
    if Assigned(ACanvas) then
        with AConfig, ACanvas do begin
            Brush.Color := clAppWorkSpace;
            FillRect(ClipRect);

            Font.Color := clHighlightText;
            TextOut(0, Mouse.Y + DeltaY - TextHeight('0') - 2,
                LZ(Mouse.Y + Origin.Y));

            Pen.Color := clWhite;
            Pen.Mode := pmXOR;
            MoveTo(ClipRect.Left, Mouse.Y + DeltaY);
            LineTo(ClipRect.Right, Mouse.Y + DeltaY);
            Pen.Mode := pmCopy;
        end;                            //with if ACanvas <> nil

end;

procedure DrawRuler(AConfig: TConfig);
var
    i, j, h, w           : Integer;
begin
    if (AConfig <> nil) and Assigned(AConfig.Canvas) then begin
        with AConfig, AConfig.Canvas do begin
            Pen.Color := C_Color_Default;
            Pen.Style := psSolid;
            Pen.Mode := pmCopy;
            h := TextHeight('000');
            w := TextWidth('000');
            i := 0; //RoundToGrid(ViewRect.Left, GridStep.X);
            j := 0; //RoundToGrid(ViewRect.Top, GridStep.Y);
            //Draw horizontal ruler
            while i < DrawRect.Right do begin
                TextOut(i, j, LZ(i + Origin.X));
                Inc(i, GridStep.X);
            end;                        //while i
            //Draw vertical ruler
            i := 0; //RoundToGrid(ViewRect.Left, GridStep.X);
            while j < DrawRect.Bottom do begin
                TextOut(i + w, j + h, LZ(j + Origin.Y));
                Inc(j, GridStep.Y);
            end;                        //while j
        end;                            //with AConfig, Canvas
    end;                                //if AConfig <> nil
end;                                    //proc DrawRuler

procedure DrawNodes(AConfig: TConfig);
var
    i                    : Integer;
    PNode                : PScreenPoint;
begin
    if (AConfig <> nil) and (AConfig.Nodes <> nil) and
        (AConfig.Nodes.Count > 0) then begin
        for i := 0 to AConfig.Nodes.Count - 1 do begin
            PNode := AConfig.Nodes[i];
            if (PNode <> nil) and PtInRect(AConfig.ViewRect,
                PNode^.Position) then begin
                DrawNodeCircle(AConfig, PNode);
            end;                        //if <> nil
        end;                            //for i
    end; //if AConfig <> nil then with AConfig
end;                                    //proc

procedure DrawMouse(AConfig: TConfig; ShowCross: Boolean = True);
//var
//    i, j: Integer;
begin
    if AConfig <> nil then begin

    end;                                //if AConfig <> nil
end;                                    //proc

procedure HideMouse;
begin
    //    DrawMouse(AConfig, False);
end;                                    //proc

end.

