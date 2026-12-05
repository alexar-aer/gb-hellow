unit uGraphD2D;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms,
  Direct2D, D2D1;

type
  TFuncPoint = record
    X: Double;   // значение по оси X (математическое)
    Y: Double;   // значение по оси Y (математическое)
  end;

  TFormGraph = class(TForm)
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure FormPaint(Sender: TObject);
    procedure FormResize(Sender: TObject);
    procedure FormMouseDown(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
    procedure FormMouseMove(Sender: TObject; Shift: TShiftState;
      X, Y: Integer);
    procedure FormMouseUp(Sender: TObject; Button: TMouseButton;
      Shift: TShiftState; X, Y: Integer);
  private
    FD2DCanvas: TDirect2DCanvas;
    FPoints: array of TFuncPoint;
    FXMin, FXMax, FYMin, FYMax: Double;
    FDragX, FDragY: Integer;
    FDragging: Boolean;

    function  WorldToScreen(X, Y: Double): TPoint;
    function  ScreenToWorld(P: TPoint): TFuncPoint;
    procedure GeneratePoints;
    procedure RecalcBounds;
    procedure DrawGraph;
    procedure EnsureCanvas;
  public
    property D2DCanvas: TDirect2DCanvas read FD2DCanvas;
  end;

var
  FormGraph: TFormGraph;

implementation

{$R *.dfm}

// ── Создание формы ──────────────────────────────────────────────

procedure TFormGraph.FormCreate(Sender: TObject);
begin
  Caption := 'График функции на Direct2D';
  Color := clWindow;
  DoubleBuffered := True;
  FDragging := False;
  GeneratePoints;       // заполняем массив точек
  RecalcBounds;         // вычисляем диапазоны осей
end;

procedure TFormGraph.FormDestroy(Sender: TObject);
begin
  FD2DCanvas.Free;
end;

// ── Генерация точек функции ─────────────────────────────────────
// В примере: y = sin(x) * exp(-x/8), x от 0 до 20
// Замените формулу или грузите точки из файла — структура не изменится.

procedure TFormGraph.GeneratePoints;
const
  N = 200;
var
  I: Integer;
  X, Y: Double;
begin
  SetLength(FPoints, N);
  for I := 0 to N - 1 do
  begin
    X := 20.0 * I / (N - 1);
    Y := Sin(X) * Exp(-X / 8);
    FPoints[I].X := X;
    FPoints[I].Y := Y;
  end;
end;

// ── Вычисление границ по осям ────────────────────────────────────

procedure TFormGraph.RecalcBounds;
var
  I: Integer;
begin
  if Length(FPoints) = 0 then Exit;
  FXMin := FPoints[0].X;  FXMax := FPoints[0].X;
  FYMin := FPoints[0].Y;  FYMax := FPoints[0].Y;
  for I := 1 to High(FPoints) do
  begin
    if FPoints[I].X < FXMin then FXMin := FPoints[I].X;
    if FPoints[I].X > FXMax then FXMax := FPoints[I].X;
    if FPoints[I].Y < FYMin then FYMin := FPoints[I].Y;
    if FPoints[I].Y > FYMax then FYMax := FPoints[I].Y;
  end;
  // небольшие отступы, чтобы график не прилипал к краям
  FYMin := FYMin - 0.1 * Abs(FYMin) - 0.05;
  FYMax := FYMax + 0.1 * Abs(FYMax) + 0.05;
  FXMin := FXMin - 0.02 * (FXMax - FXMin);
  FXMax := FXMax + 0.02 * (FXMax - FXMin);
end;

// ── Преобразование координат ────────────────────────────────────

function TFormGraph.WorldToScreen(X, Y: Double): TPoint;
var
  W, H: Double;
  Px, Py: Double;
begin
  W := ClientWidth;
  H := ClientHeight;

  // область отрисовки с отступами для подписей
  Px := 50 + (W - 70) * (X - FXMin) / (FXMax - FXMin);
  Py := (H - 30) - (H - 60) * (Y - FYMin) / (FYMax - FYMin);

  Result := Point(Round(Px), Round(Py));
end;

function TFormGraph.ScreenToWorld(P: TPoint): TFuncPoint;
var
  W, H: Double;
begin
  W := ClientWidth;
  H := ClientHeight;
  Result.X := FXMin + (P.X - 50) / (W - 70) * (FXMax - FXMin);
  Result.Y := FYMin + ((H - 30) - P.Y) / (H - 60) * (FYMax - FYMin);
end;

// ── Создание Direct2D-канвы ─────────────────────────────────────

procedure TFormGraph.EnsureCanvas;
begin
  if FD2DCanvas = nil then
    FD2DCanvas := TDirect2DCanvas.Create(Self, ClientRect);
end;

// ── Основная отрисовка ──────────────────────────────────────────

procedure TFormGraph.FormPaint(Sender: TObject);
begin
  DrawGraph;
end;

procedure TFormGraph.DrawGraph;
var
  I: Integer;
  P: TPoint;
  R: TRect;
  StepX, StepY: Double;
  GridX, GridY: Double;
  Lbl: string;
begin
  EnsureCanvas;
  if FD2DCanvas = nil then Exit;

  // ── Фон ───────────────────────────────────────────────────────
  FD2DCanvas.Brush.Color := clWindow;
  FD2DCanvas.FillRect(ClientRect);

  FD2DCanvas.BeginDraw;
  try
    // ── Сетка ────────────────────────────────────────────────────
    FD2DCanvas.Pen.Color := RGB(235, 235, 235);
    FD2DCanvas.Pen.Width := 1;

    StepX := (FXMax - FXMin) / 10;
    GridX := FXMin;
    while GridX <= FXMax do
    begin
      P := WorldToScreen(GridX, FYMin);
      FD2DCanvas.MoveTo(P.X, 5);
      FD2DCanvas.LineTo(P.X, ClientHeight - 25);
      GridX := GridX + StepX;
    end;

    StepY := (FYMax - FYMin) / 8;
    GridY := FYMin;
    while GridY <= FYMax do
    begin
      P := WorldToScreen(FXMin, GridY);
      FD2DCanvas.MoveTo(45, P.Y);
      FD2DCanvas.LineTo(ClientWidth - 15, P.Y);
      GridY := GridY + StepY;
    end;

    // ── Оси ──────────────────────────────────────────────────────
    FD2DCanvas.Pen.Color := clGray;
    FD2DCanvas.Pen.Width := 2;

    // ось X (на уровне Y=0, если попадает в диапазон)
    if (0 >= FYMin) and (0 <= FYMax) then
    begin
      P := WorldToScreen(FXMin, 0);
      FD2DCanvas.MoveTo(P.X, P.Y);
      P := WorldToScreen(FXMax, 0);
      FD2DCanvas.LineTo(P.X, P.Y);
    end;

    // ось Y (на уровне X=0, если попадает в диапазон)
    if (0 >= FXMin) and (0 <= FXMax) then
    begin
      P := WorldToScreen(0, FYMin);
      FD2DCanvas.MoveTo(P.X, P.Y);
      P := WorldToScreen(0, FYMax);
      FD2DCanvas.LineTo(P.X, P.Y);
    end;

    // ── Подписи делений ─────────────────────────────────────────
    FD2DCanvas.Font.Name := 'Segoe UI';
    FD2DCanvas.Font.Size := 9;
    FD2DCanvas.Font.Color := clGrayText;

    GridX := FXMin;
    while GridX <= FXMax do
    begin
      P := WorldToScreen(GridX, FYMin);
      Lbl := FormatFloat('0.0', GridX);
      R := Rect(P.X - 25, ClientHeight - 22, P.X + 25, ClientHeight - 8);
      FD2DCanvas.TextRect(R, Lbl, [tfCenter]);
      GridX := GridX + StepX;
    end;

    GridY := FYMin;
    while GridY <= FYMax do
    begin
      P := WorldToScreen(FXMin, GridY);
      Lbl := FormatFloat('0.00', GridY);
      R := Rect(5, P.Y - 8, 42, P.Y + 8);
      FD2DCanvas.TextRect(R, Lbl, [tfRight]);
      GridY := GridY + StepY;
    end;

    // ── Кривая функции ──────────────────────────────────────────
    if Length(FPoints) >= 2 then
    begin
      FD2DCanvas.Pen.Color := RGB(0, 120, 215);  // синий
      FD2DCanvas.Pen.Width := 3;

      P := WorldToScreen(FPoints[0].X, FPoints[0].Y);
      FD2DCanvas.MoveTo(P.X, P.Y);
      for I := 1 to High(FPoints) do
      begin
        P := WorldToScreen(FPoints[I].X, FPoints[I].Y);
        FD2DCanvas.LineTo(P.X, P.Y);
      end;

      // ── Точки-маркеры ──────────────────────────────────────────
      FD2DCanvas.Brush.Color := RGB(0, 120, 215);
      for I := 0 to High(FPoints) do
      begin
        P := WorldToScreen(FPoints[I].X, FPoints[I].Y);
        FD2DCanvas.Ellipse(P.X - 2, P.Y - 2, P.X + 2, P.Y + 2);
      end;
    end;

    // ── Заголовок ────────────────────────────────────────────────
    FD2DCanvas.Font.Size := 12;
    FD2DCanvas.Font.Color := clWindowText;
    FD2DCanvas.TextOut(55, 8, 'y = sin(x) · exp(−x/8)');

  finally
    FD2DCanvas.EndDraw;
  end;
end;

// ── Обработка изменения размера ────────────────────────────────

procedure TFormGraph.FormResize(Sender: TObject);
begin
  if FD2DCanvas <> nil then
    FD2DCanvas.Resize(ClientRect);
  Invalidate;
end;

// ── Перетаскивание для перемещения по графику (зум-имитация) ────

procedure TFormGraph.FormMouseDown(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  if Button = mbLeft then
  begin
    FDragging := True;
    FDragX := X;
    FDragY := Y;
  end;
end;

procedure TFormGraph.FormMouseMove(Sender: TObject; Shift: TShiftState;
  X, Y: Integer);
var
  Dx, Dy: Double;
  WRange, HRange: Double;
begin
  if not FDragging then Exit;

  WRange := FXMax - FXMin;
  HRange := FYMax - FYMin;

  Dx := (X - FDragX) / (ClientWidth - 70) * WRange;
  Dy := (Y - FDragY) / (ClientHeight - 60) * HRange;

  // смещаем окно просмотра (инвертируем, чтобы dragged «вправо» = смотреть «влево»)
  FXMin := FXMin - Dx;  FXMax := FXMax - Dx;
  FYMin := FYMin + Dy;  FYMax := FYMax + Dy;

  FDragX := X;
  FDragY := Y;
  Invalidate;
end;

procedure TFormGraph.FormMouseUp(Sender: TObject; Button: TMouseButton;
  Shift: TShiftState; X, Y: Integer);
begin
  FDragging := False;
end;

end.
