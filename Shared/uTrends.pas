unit uTrends;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, ExtCtrls;

type
  TDataPoint = record
    X: Double;
    Y: Double;
  end;

  TTrendChart = class(TGraphicControl)
  private
    FBackBuffer: TBitmap;
    FData: array of TDataPoint;
    FMinY, FMaxY: Double;
    FShowGrid: Boolean;
    procedure UpdateExtents;
    procedure DrawAxes(ACanvas: TCanvas);
    procedure DrawGrid(ACanvas: TCanvas);
    procedure DrawTrend(ACanvas: TCanvas);
  protected
    procedure Paint; override;
    procedure Resize; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure AddPoint(X, Y: Double);
    procedure ClearPoints;
    property ShowGrid: Boolean read FShowGrid write FShowGrid default True;
  published
    property Align;
    property Color default clWhite;
    property ParentColor;
  end;

procedure Register;

implementation

constructor TTrendChart.Create(AOwner: TComponent);
begin
  inherited;
  FBackBuffer := TBitmap.Create;
  FBackBuffer.PixelFormat := pf24bit;
  Width := 400;
  Height := 300;
  Color := clWhite;
  ShowGrid := True;
end;

destructor TTrendChart.Destroy;
begin
  FBackBuffer.Free;
  inherited;
end;

procedure TTrendChart.Resize;
begin
  inherited;
  if (Width > 0) and (Height > 0) then
  begin
    FBackBuffer.Width := Width;
    FBackBuffer.Height := Height;
  end;
end;

procedure TTrendChart.AddPoint(X, Y: Double);
var
  I: Integer;
begin
  I := Length(FData);
  SetLength(FData, I + 1);
  FData[I].X := X;
  FData[I].Y := Y;
  UpdateExtents;
  Invalidate;
end;

procedure TTrendChart.ClearPoints;
begin
  SetLength(FData, 0);
  FMinY := 0;
  FMaxY := 0;
  Invalidate;
end;

procedure TTrendChart.UpdateExtents;
var
  I: Integer;
begin
  if Length(FData) = 0 then Exit;
  FMinY := FData[0].Y;
  FMaxY := FData[0].Y;
  for I := 1 to High(FData) do
  begin
    if FData[I].Y < FMinY then FMinY := FData[I].Y;
    if FData[I].Y > FMaxY then FMaxY := FData[I].Y;
  end;
  // небольшой запас
  if FMaxY = FMinY then
  begin
    FMaxY := FMinY + 1;
    FMinY := FMinY - 1;
  end
  else
  begin
    var Range := (FMaxY - FMinY) * 0.1;
    FMaxY := FMaxY + Range;
    FMinY := FMinY - Range;
  end;
end;

procedure TTrendChart.DrawAxes(ACanvas: TCanvas);
var
  LeftMargin, TopMargin, RightMargin, BottomMargin: Integer;
  X0, Y0: Integer;
begin
  LeftMargin := 50;
  TopMargin := 20;
  RightMargin := 20;
  BottomMargin := 40;

  X0 := LeftMargin;
  Y0 := Height - BottomMargin;

  ACanvas.Pen.Color := clBlack;
  ACanvas.Pen.Width := 1;

  // горизонтальная ось
  ACanvas.MoveTo(X0, Y0);
  ACanvas.LineTo(Width - RightMargin, Y0);

  // вертикальная ось
  ACanvas.MoveTo(X0, TopMargin);
  ACanvas.LineTo(X0, Y0);
end;

procedure TTrendChart.DrawGrid(ACanvas: TCanvas);
var
  I, X, Y: Integer;
  CountY: Integer;
  StepY: Double;
  LeftMargin, TopMargin, RightMargin, BottomMargin: Integer;
begin
  if not FShowGrid then Exit;

  LeftMargin := 50;
  TopMargin := 20;
  RightMargin := 20;
  BottomMargin := 40;

  CountY := 5;
  StepY := (FMaxY - FMinY) / CountY;

  ACanvas.Pen.Color := clSilver;
  ACanvas.Pen.Width := 1;

  for I := 0 to CountY do
  begin
    Y := TopMargin + Round(((CountY - I) / CountY) * (Height - TopMargin - BottomMargin));
    ACanvas.MoveTo(LeftMargin, Y);
    ACanvas.LineTo(Width - RightMargin, Y);
  end;
end;

procedure TTrendChart.DrawTrend(ACanvas: TCanvas);
var
  I, X1, Y1, X2, Y2: Integer;
  LeftMargin, TopMargin, RightMargin, BottomMargin: Integer;
  RangeX, RangeY: Double;
begin
  if Length(FData) < 2 then Exit;

  LeftMargin := 50;
  TopMargin := 20;
  RightMargin := 20;
  BottomMargin := 40;

  RangeX := FData[High(FData)].X - FData[0].X;
  RangeY := FMaxY - FMinY;

  ACanvas.Pen.Color := clBlue;
  ACanvas.Pen.Width := 2;

  X1 := LeftMargin + Round((FData[0].X - FData[0].X) / RangeX * (Width - LeftMargin - RightMargin));
  Y1 := TopMargin + Round((FMaxY - FData[0].Y) / RangeY * (Height - TopMargin - BottomMargin));

  for I := 1 to High(FData) do
  begin
    X2 := LeftMargin + Round((FData[I].X - FData[0].X) / RangeX * (Width - LeftMargin - RightMargin));
    Y2 := TopMargin + Round((FMaxY - FData[I].Y) / RangeY * (Height - TopMargin - BottomMargin));

    ACanvas.MoveTo(X1, Y1);
    ACanvas.LineTo(X2, Y2);

    X1 := X2;
    Y1 := Y2;
  end;
end;

procedure TTrendChart.Paint;
begin
  with FBackBuffer.Canvas do
  begin
    Brush.Color := ParentColor ? Color : Color;
    FillRect(Rect(0, 0, Width, Height));
    if ShowGrid then DrawGrid(Self);
    DrawAxes(Self);
    DrawTrend(Self);
  end;
  Canvas.Draw(0, 0, FBackBuffer);
end;

procedure Register;
begin
  RegisterComponents('Samples', [TTrendChart]);
end;

end.
