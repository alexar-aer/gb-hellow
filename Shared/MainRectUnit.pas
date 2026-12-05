unit MainRectUnit;

interface

uses
    Classes,
    Types;

type
    TMainRect = class
    private
        function GetSize: TPoint;
        procedure SetSizeInternal(const Value: TPoint);
        function GetCenter: TPoint;
        procedure SetCenter(const Value: TPoint);
    protected
        FRect: TRect;
    public
        constructor Create(const ARect: TRect); overload;
        constructor Create(const x1, y1, x2, y2: integer); overload;
        constructor Create(const AWidth, AHeight: integer); overload;

        function Union(const ARect: TRect): TRect;
        function Cross(const ARect: TRect): TRect;

        class function Width(const ARect: TRect): Integer; overload;
        function Width: integer; overload;
        procedure SetWidth(AWidth: integer); overload;
        class function Height(const ARect: TRect): Integer; overload;
        function Height: Integer; overload;
        procedure SetHeight(AHeight: Integer); overload;
        procedure SetSize(const AWidth, AHeight: integer);

        class function ShapeRect(ARect: TRect; dx, dy: integer): TRect;
        class function ShrinkRect(ARect: TRect; dx, dy: integer): TRect;
        procedure Shape(dx, dy: integer); overload;
        procedure Shape(Delta: TPoint); overload;
        procedure Shrink(dx, dy: integer); overload;
        procedure Shrink(Delta: TPoint); overload;
        procedure Move(dx, dy: integer); overload;
        procedure Move(Delta: TPoint); overload;

        property R: TRect read FRect write FRect;
        property Left: Integer read FRect.Left write FRect.Left;
        property Top: Integer read FRect.Top write FRect.Top;
        property Right: Integer read FRect.Right write FRect.Right;
        property Bottom: Integer read FRect.Bottom write FRect.Bottom;
        property TopLeft: TPoint read FRect.TopLeft write FRect.TopLeft;
        property BottomRight: TPoint read FRect.BottomRight write FRect.BottomRight;
        property Size: TPoint read GetSize write SetSizeInternal;
        property Center: TPoint read GetCenter write SetCenter;
    end;

implementation

{ TMyRect = class }

class function TMainRect.ShrinkRect(ARect: TRect; dx, dy: integer): TRect;
begin
    Result := TMainRect.ShapeRect(ARect, -dx, -dy);
end;

class function TMainRect.ShapeRect(ARect: TRect; dx, dy: integer): TRect;
begin
    with Result do begin
        Left := ARect.Left - dx;
        Right := ARect.Right + dx;
        Top := ARect.Top - dy;
        Bottom := ARect.Bottom + dy;
        if Right < Left then
            Right := Left;
        if Bottom < Top then
            Bottom := Top;
    end;                                //with Result
end;

function TMainRect.Union(const ARect: TRect): TRect;
begin
    UnionRect(Result, FRect, ARect);
end;

constructor TMainRect.Create(const ARect: TRect);
begin
    FRect := ARect;
end;

constructor TMainRect.Create(const x1, y1, x2, y2: integer);
begin
    with FRect do begin
        Left := x1;
        Top := y1;
        Right := x2;
        Bottom := y2;
    end;                                //with FRect
end;

constructor TMainRect.Create(const AWidth, AHeight: integer);
begin
    with FRect do begin
        Left := 0;
        Top := 0;
        Right := AWidth;
        Bottom := AHeight;
    end;                                //with FRect
end;

function TMainRect.Cross(const ARect: TRect): TRect;
begin
    IntersectRect(Result, FRect, ARect);
end;

class function TMainRect.Height(const ARect: TRect): Integer;
begin
    Result := ARect.Bottom - ARect.Top;
end;

function TMainRect.Height: Integer;
begin
    Result := FRect.Bottom - FRect.Top;
end;

class function TMainRect.Width(const ARect: TRect): Integer;
begin
    Result := ARect.Right - ARect.Left;
end;

function TMainRect.Width: integer;
begin
    Result := FRect.Right - FRect.Left;
end;

function TMainRect.GetSize: TPoint;
begin
    with Result do begin
        X := Width;
        Y := Height;
    end;
end;

procedure TMainRect.SetSizeInternal(const Value: TPoint);
begin
    SetSize(Value.X, Value.Y);
end;

procedure TMainRect.SetWidth(AWidth: integer);
begin
    Right := Left + AWidth;
    if Right < Left then
        Right := Left;
end;

procedure TMainRect.SetHeight(AHeight: Integer);
begin
    Bottom := Top + AHeight;
    if Bottom < Top then
        Bottom := Top;
end;

procedure TMainRect.Move(Delta: TPoint);
begin
    Move(Delta.X, Delta.Y);
end;

procedure TMainRect.Move(dx, dy: integer);
begin
    OffsetRect(FRect, dx, dy);
end;

procedure TMainRect.Shape(Delta: TPoint);
begin
    Shape(Delta.X, Delta.Y);
end;

procedure TMainRect.Shape(dx, dy: integer);
begin
    FRect := TMainRect.ShapeRect(FRect, dx, dy);
end;

procedure TMainRect.Shrink(dx, dy: integer);
begin
    FRect := TMainRect.ShrinkRect(FRect, dx, dy);
end;

procedure TMainRect.Shrink(Delta: TPoint);
begin
    Shrink(Delta.X, Delta.Y);
end;

function TMainRect.GetCenter: TPoint;
begin
    Result := CenterPoint(FRect);
end;

procedure TMainRect.SetCenter(const Value: TPoint);
var
    W, H: integer;
begin
    W := Width;
    H := Height;
    with FRect do begin
        Left := Value.X - W div 2;
        Right := Left + W;
        Top := Value.Y - H div 2;
        Bottom := Top + H;
    end;//with
end;

procedure TMainRect.SetSize(const AWidth, AHeight: integer);
begin
   SetWidth(AWidth);
   SetHeight(AHeight);
end;

end.

