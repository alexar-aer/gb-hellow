unit uMonitorPanel;

interface

uses
  Windows, Messages, SysUtils, Classes, Graphics, Controls, Forms, StdCtrls, ExtCtrls;

type
  TMonitorItemType = (mitProgress, mitGauge, mitStatus);

  TMonitorItem = record
    Caption: string;
    Value: Double; // 0..100 для прогресс/статуса, 0..Max для шкалы
    MaxValue: Double;
    ItemType: TMonitorItemType;
    StatusColor: TColor; // для mitStatus: OK/Warning/Error
  end;

  TMonitorPanel = class(TScrollBox)
  private
    FItems: array of TMonitorItem;
    FLayoutTop: Integer;
    procedure LayoutItems;
    function CreateLabel(const ACaption: string; ATop: Integer): TLabel;
    function CreateControl(ATop: Integer): TControl;
  protected
    procedure Resize; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure AddProgress(const ACaption: string);
    procedure AddGauge(const ACaption: string; AMax: Double);
    procedure AddStatus(const ACaption: string);
    procedure SetValue(Index: Integer; AValue: Double);
    procedure SetStatusColor(Index: Integer; AColor: TColor);
    procedure RefreshDisplay;
  end;

procedure Register;

implementation

constructor TMonitorPanel.Create(AOwner: TComponent);
begin
  inherited;
  FLayoutTop := 10;
  BorderStyle := bsNone;
  AutoScroll := True;
end;

procedure TMonitorPanel.Resize;
begin
  inherited;
  LayoutItems;
end;

function TMonitorPanel.CreateLabel(const ACaption: string; ATop: Integer): TLabel;
var
  L: TLabel;
begin
  L := TLabel.Create(Self);
  L.Parent := Self;
  L.Caption := ACaption;
  L.Left := 10;
  L.Top := ATop;
  L.Width := 200;
  Result := L;
end;

function TMonitorPanel.CreateControl(ATop: Integer): TControl;
var
  P: TProgressBar;
  G: TPaintBox;
  S: TPaintBox;
begin
  Result := nil;
  case FItems[High(FItems)].ItemType of
    mitProgress:
      begin
        P := TProgressBar.Create(Self);
        P.Parent := Self;
        P.Left := 220;
        P.Top := ATop + 2;
        P.Width := 300;
        P.Height := 20;
        P.Min := 0;
        P.Max := 100;
        P.Position := Round(FItems[High(FItems)].Value);
        Result := P;
      end;
    mitGauge:
      begin
        G := TPaintBox.Create(Self);
        G.Parent := Self;
        G.Left := 220;
        G.Top := ATop;
        G.Width := 250;
        G.Height := 60;
        G.Tag := High(FItems);
        G.OnPaint := PaintGauge;
        Result := G;
      end;
    mitStatus:
      begin
        S := TPaintBox.Create(Self);
        S.Parent := Self;
        S.Left := 220;
        S.Top := ATop + 4;
        S.Width := 80;
        S.Height := 24;
        S.Tag := High(FItems);
        S.OnPaint := PaintStatus;
        Result := S;
      end;
  end;
end;

procedure TMonitorPanel.LayoutItems;
var
  I, TopPos: Integer;
  L: TLabel;
  C: TControl;
begin
  TopPos := 10;
  for I := 0 to High(FItems) do
  begin
    L := CreateLabel(FItems[I].Caption, TopPos);
    C := CreateControl(TopPos);
    if C <> nil then
      TopPos := C.Top + C.Height + 10
    else
      TopPos := TopPos + 30;
  end;
  VertScrollBar.Range := TopPos + 20;
end;

procedure TMonitorPanel.AddProgress(const ACaption: string);
var
  I: Integer;
begin
  I := Length(FItems);
  SetLength(FItems, I + 1);
  with FItems[I] do
  begin
    Caption := ACaption;
    ItemType := mitProgress;
    Value := 0;
    MaxValue := 100;
  end;
  LayoutItems;
end;

procedure TMonitorPanel.AddGauge(const ACaption: string; AMax: Double);
var
  I: Integer;
begin
  I := Length(FItems);
  SetLength(FItems, I + 1);
  with FItems[I] do
  begin
    Caption := ACaption;
    ItemType := mitGauge;
    Value := 0;
    MaxValue := AMax;
  end;
  LayoutItems;
end;

procedure TMonitorPanel.AddStatus(const ACaption: string);
var
  I: Integer;
begin
  I := Length(FItems);
  SetLength(FItems, I + 1);
  with FItems[I] do
  begin
    Caption := ACaption;
    ItemType := mitStatus;
    Value := 0;
    MaxValue := 100;
    StatusColor := clGray;
  end;
  LayoutItems;
end;

procedure TMonitorPanel.SetValue(Index: Integer; AValue: Double);
begin
  if (Index >= 0) and (Index <= High(FItems)) then
  begin
    FItems[Index].Value := AValue;
    RefreshDisplay;
  end;
end;

procedure TMonitorPanel.SetStatusColor(Index: Integer; AColor: TColor);
begin
  if (Index >= 0) and (Index <= High(FItems)) and (FItems[Index].ItemType = mitStatus) then
  begin
    FItems[Index].StatusColor := AColor;
    RefreshDisplay;
  end;
end;

procedure TMonitorPanel.RefreshDisplay;
var
  I: Integer;
  P: TProgressBar;
  PB: TPaintBox;
begin
  for I := 0 to High(FItems) do
    case FItems[I].ItemType of
      mitProgress:
        begin
          P := Self.Controls[I * 2 + 1] as TProgressBar; // упрощённо: порядок важен
          P.Position := Round(FItems[I].Value);
        end;
      mitGauge, mitStatus:
        begin
          PB := Self.Controls[I * 2 + 1] as TPaintBox;
          PB.Invalidate;
        end;
    end;
end;

procedure TMonitorPanel.PaintGauge(Sender: TObject);
var
  PB: TPaintBox;
  Idx: Integer;
  CenterX, CenterY, Radius, Angle: Integer;
  StartAngle, SweepAngle: Integer;
begin
  PB := Sender as TPaintBox;
  Idx := PB.Tag;
  with PB.Canvas do
  begin
    Brush.Color := clWhite;
    FillRect(ClientRect);
    CenterX := PB.Width div 2;
    CenterY := PB.Height div 2;
    Radius := PB.Height div 2 - 4;
    StartAngle := -135; // -135..+135 примерно 270 градусов
    SweepAngle := 270;
    Angle := Round(StartAngle + SweepAngle * FItems[Idx].Value / FItems[Idx].MaxValue);
    Pen.Color := clBlack;
    Pen.Width := 2;
    Arc(CenterX - Radius, CenterY - Radius, CenterX + Radius, CenterY + Radius,
      CenterX, CenterY, CenterX, CenterY);
    Pen.Color := clBlue;
    Pen.Width := 3;
    MoveTo(CenterX, CenterY);
    LineTo(CenterX + Round(Radius * Cos(DegToRad(Angle))),
      CenterY - Round(Radius * Sin(DegToRad(Angle))));
  end;
end;

procedure TMonitorPanel.PaintStatus(Sender: TObject);
var
  PB: TPaintBox;
  Idx: Integer;
begin
  PB := Sender as TPaintBox;
  Idx := PB.Tag;
  with PB.Canvas do
  begin
    Brush.Color := FItems[Idx].StatusColor;
    Pen.Color := clBlack;
    Rectangle(0, 0, PB.Width, PB.Height);
  end;
end;

procedure TMonitorPanel.PaintStatus(Sender: TObject);
var
  PB: TPaintBox;
  Idx: Integer;
begin
  PB := Sender as TPaintBox;
  Idx := PB.Tag;
  with PB.Canvas do
  begin
    Brush.Color := FItems[Idx].StatusColor;
    Pen.Color := clBlack;
    Rectangle(1, 1, PB.Width - 1, PB.Height - 1);
  end;
end;

procedure Register;
begin
  RegisterComponents('Samples', [TMonitorPanel]);
end;

end.
