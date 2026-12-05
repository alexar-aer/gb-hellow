unit uDiagramEditor;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, ExtCtrls, StdCtrls;

type
  TShapeKind = (skRectangle, skEllipse, skLine, skText);

  TDiagramShape = class
  private
    FKind: TShapeKind;
    FLeft, FTop, FWidth, FHeight: Integer;
    FCaption: string;
    FFillColor: TColor;
    FLineColor: TColor;
    FActive: Boolean;
  public
    constructor Create(AKind: TShapeKind);
    procedure Draw(ACanvas: TCanvas);
    function HitTest(X, Y: Integer): Boolean;
    property Kind: TShapeKind read FKind;
    property Left: Integer read FLeft write FLeft;
    property Top: Integer read FTop write FTop;
    property Width: Integer read FWidth write FWidth;
    property Height: Integer read FHeight write FHeight;
    property Caption: string read FCaption write FCaption;
    property FillColor: TColor read FFillColor write FFillColor;
    property LineColor: TColor read FLineColor write FLineColor;
    property Active: Boolean read FActive write FActive;
  end;

  TDiagramEditor = class(TScrollBox)
  private
    FShapes: array of TDiagramShape;
    FDragShape: TDiagramShape;
    FDragOffsetX, FDragOffsetY: Integer;
    procedure DoDraw;
    procedure LayoutScroll;
  protected
    procedure Paint; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure MouseMove(Shift: TShiftState; X, Y: Integer); override;
    procedure MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure AddRectangle(ALeft, ATop, AWidth, AHeight: Integer; const ACaption: string);
    procedure AddEllipse(ALeft, ATop, AWidth, AHeight: Integer; const ACaption: string);
    procedure AddLine(X1, Y1, X2, Y2: Integer);
    procedure AddText(ALeft, ATop: Integer; const ACaption: string);
    procedure ClearAll;
    procedure ExportToBitmap(ABitmap: TBitmap);
    property Shapes[Index: Integer]: TDiagramShape read GetShape;
  end;

function GetShape: TDiagramShape; forward; // заглушка, см. реализацию ниже

procedure Register;

implementation

constructor TDiagramShape.Create(AKind: TShapeKind);
begin
  inherited Create;
  FKind := AKind;
  FLeft := 0; FTop := 0;
  FWidth := 100; FHeight := 60;
  FCaption := '';
  FFillColor := clWhite;
  FLineColor := clBlack;
  FActive := False;
end;

procedure TDiagramShape.Draw(ACanvas: TCanvas);
var
  R: TRect;
begin
  R := Rect(FLeft, FTop, FLeft + FWidth, FTop + FHeight);

  ACanvas.Brush.Color := FFillColor;
  ACanvas.Pen.Color := FLineColor;
  ACanvas.Pen.Width := 2;

  case FKind of
    skRectangle:
      if FActive then
        ACanvas.FrameRect(R)
      else
        ACanvas.Rectangle(R);
    skEllipse:
      if FActive then
        ACanvas.FrameRect(R)
      else
        ACanvas.Ellipse(R);
    skLine:
      begin
        ACanvas.MoveTo(FLeft, FTop);
        ACanvas.LineTo(FLeft + FWidth, FTop + FHeight); // ширина/высота трактуем как дельты
      end;
    skText:
      begin
        ACanvas.TextRect(R, FLeft, FTop, FCaption);
      end;
  end;

  if (FKind in [skRectangle, skEllipse]) and (FCaption <> '') then
    ACanvas.TextOut(FLeft + 4, FTop + 4, FCaption);
end;

function TDiagramShape.HitTest(X, Y: Integer): Boolean;
var
  R: TRect;
begin
  R := Rect(FLeft, FTop, FLeft + FWidth, FTop + FHeight);
  Result := PtInRect(R, Point(X, Y));
end;

constructor TDiagramEditor.Create(AOwner: TComponent);
begin
  inherited;
  BorderStyle := bsNone;
  AutoScroll := True;
  Color := clBtnFace;
end;

destructor TDiagramEditor.Destroy;
var
  I: Integer;
begin
  for I := 0 to High(FShapes) do
    FShapes[I].Free;
  inherited;
end;

procedure TDiagramEditor.LayoutScroll;
var
  I: Integer;
  Right, Bottom: Integer;
begin
  Right := 0; Bottom := 0;
  for I := 0 to High(FShapes) do
  begin
    if FShapes[I].Left + FShapes[I].Width > Right then
      Right := FShapes[I].Left + FShapes[I].Width;
    if FShapes[I].Top + FShapes[I].Height > Bottom then
      Bottom := FShapes[I].Top + FShapes[I].Height;
  end;
  VertScrollBar.Range := Bottom + 40;
  HorzScrollBar.Range := Right + 40;
end;

procedure TDiagramEditor.DoDraw;
var
  I: Integer;
begin
  with Canvas do
  begin
    Brush.Color := Color;
    FillRect(ClientRect);
  end;
  for I := 0 to High(FShapes) do
    FShapes[I].Draw(Canvas);
end;

procedure TDiagramEditor.Paint;
begin
  DoDraw;
end;

procedure TDiagramEditor.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  I, BestIdx: Integer;
  Found: Boolean;
begin
  if Button <> mbLeft then Exit;

  // снимаем активность со всех
  for I := 0 to High(FShapes) do
    FShapes[I].Active := False;

  Found := False;
  BestIdx := -1;

  // ищем фигуру под курсором (с конца, чтобы верхние перекрывали нижние)
  for I := High(FShapes) downto 0 do
    if FShapes[I].HitTest(X, Y) then
    begin
      BestIdx := I;
      Found := True;
      Break;
    end;

  FDragShape := nil;
  if Found then
  begin
    FDragShape := FShapes[BestIdx];
    FDragShape.Active := True;
    FDragOffsetX := X - FDragShape.Left;
    FDragOffsetY := Y - FDragShape.Top;
  end;

  Invalidate;
end;

procedure TDiagramEditor.MouseMove(Shift: TShiftState; X, Y: Integer);
begin
  if FDragShape = nil then Exit;
  FDragShape.Left := X - FDragOffsetX;
  FDragShape.Top := Y - FDragOffsetY;
  LayoutScroll;
  Invalidate;
end;

procedure TDiagramEditor.MouseUp(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  FDragShape := nil;
end;

procedure TDiagramEditor.AddRectangle(ALeft, ATop, AWidth, AHeight: Integer; const ACaption: string);
var
  I: Integer;
begin
  I := Length(FShapes);
  SetLength(FShapes, I + 1);
  FShapes[I] := TDiagramShape.Create(skRectangle);
  with FShapes[I] do
  begin
    Left := ALeft; Top := ATop;
    Width := AWidth; Height := AHeight;
    Caption := ACaption;
    FillColor := clWhite;
    LineColor := clNavy;
  end;
  LayoutScroll;
  Invalidate;
end;

procedure TDiagramEditor.AddEllipse(ALeft, ATop, AWidth, AHeight: Integer; const ACaption: string);
var
  I: Integer;
begin
  I := Length(FShapes);
  SetLength(FShapes, I + 1);
  FShapes[I] := TDiagramShape.Create(skEllipse);
  with FShapes[I] do
  begin
    Left := ALeft; Top := ATop;
    Width := AWidth; Height := AHeight;
    Caption := ACaption;
    FillColor := clWhite;
    LineColor := clMaroon;
  end;
  LayoutScroll;
  Invalidate;
end;

procedure TDiagramEditor.AddLine(X1, Y1, X2, Y2: Integer);
var
  I: Integer;
begin
  I := Length(FShapes);
  SetLength(FShapes, I + 1);
  FShapes[I] := TDiagramShape.Create(skLine);
  with FShapes[I] do
  begin
    Left := X1; Top := Y1;
    Width := X2 - X1; Height := Y2 - Y1;
    FillColor := clNone;
    LineColor := clGray;
  end;
  LayoutScroll;
  Invalidate;
end;

procedure TDiagramEditor.AddText(ALeft, ATop: Integer; const ACaption: string);
var
  I: Integer;
begin
  I := Length(FShapes);
  SetLength(FShapes, I + 1);
  FShapes[I] := TDiagramShape.Create(skText);
  with FShapes[I] do
  begin
    Left := ALeft; Top := ATop;
    Width := 150; Height := 40;
    Caption := ACaption;
    FillColor := clNone;
    LineColor := clBlack;
  end;
  LayoutScroll;
  Invalidate;
end;

procedure TDiagramEditor.ClearAll;
var
  I: Integer;
begin
  for I := 0 to High(FShapes) do
    FShapes[I].Free;
  SetLength(FShapes, 0);
  LayoutScroll;
  Invalidate;
end;

procedure TDiagramEditor.ExportToBitmap(ABitmap: TBitmap);
var
  W, H, I: Integer;
begin
  W := 0; H := 0;
  // вычисляем реальный размер холста
  for I := 0 to High(FShapes) do
  begin
    if FShapes[I].Left + FShapes[I].Width > W then
      W := FShapes[I].Left + FShapes[I].Width;
    if FShapes[I].Top + FShapes[I].Height > H then
      H := FShapes[I].Top + FShapes[I].Height;
  end;
  if W = 0 then W := Width;
  if H = 0 then H := Height;

  ABitmap.Width := W + 20;
  ABitmap.Height := H + 20;
  ABitmap.Canvas.Brush.Color := clWhite;
  ABitmap.Canvas.FillRect(Rect(0, 0, ABitmap.Width, ABitmap.Height));

  for I := 0 to High(FShapes) do
    FShapes[I].Draw(ABitmap.Canvas);
end;

procedure Register;
begin
  RegisterComponents('Samples', [TDiagramEditor]);
end;

end.
