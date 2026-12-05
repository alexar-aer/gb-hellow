unit PointUnit;

{$IFDEF FPC}
  {$MODE Delphi}
{$ENDIF}

interface

uses
    Classes,
    Graphics,
    InterfacesUnit,
    Types,
    TypesUnit,
    Utils;

type
    // TPointTransformer = class
    //   Handles coordinate transformations between virtual and screen space.
    TPointTransformer = class(TInterfacedObject, IPointTransformer)
    private
        FViewRect: TRect;
        FDrawRect: TRect;
        function GetDrawRect: TRect;
        function GetOrigin: TPoint;
        function GetViewRect: TRect;
        procedure SetOrigin(const Value: TPoint);
        procedure SetViewRect(const Value: TRect);
        procedure SetDrawRect(const Value: TRect);
    public
        constructor Create(const AViewRect: TRect);
        function VirtualToScreen(const APoint: TPoint): TPoint;
        function ScreenToVirtual(const APoint: TPoint): TPoint;
        function PointVisible(const APoint: TPoint): boolean;

        property Origin: TPoint read GetOrigin write SetOrigin;
        property ViewRect: TRect read GetViewRect write SetViewRect;
        property DrawRect: TRect read GetDrawRect write SetDrawRect;
    end;

   //   Rounds Point value to grid X and Y step.
function RoundPointToGrid(APoint, AGrid: TPoint): TPoint;

   //   Centers ViewRect within DrawRect.
function CenterRect(const AViewRect: TRect; const ADrawRect: TRect): TRect;

   //   Translates point to Direction (+1/-1) by AOffset.
function OffsetPoint(const APoint, AOffset: TPoint; Direction: integer = 1): TPoint;

   //   Calculates squared distance between points.
function PointDistSq(const P1, P2: TPoint): integer;

   //   Return TRUE if distance P1 to P2 is less Tresshold (square).
function PointIsNear(const P1, P2: TPoint; TressholdSquare: integer): boolean;

   //   Check if A = B.
function SameValue(A, B: TPoint): boolean; overload;

   //   Check if A = B.
function SameValue(A, B: TRect): boolean; overload;

implementation

{ TPointTransformer }

constructor TPointTransformer.Create(const AViewRect: TRect);
begin
    inherited Create;
    FViewRect := AViewRect;
    FDrawRect := Rect(0, 0, RectWidth(AViewRect), RectHeight(AViewRect));
end;

function TPointTransformer.GetOrigin: TPoint;
begin
    Result := FViewRect.TopLeft;
end;

function TPointTransformer.GetDrawRect: TRect;
begin
    Result := FDrawRect;
end;

function TPointTransformer.GetViewRect: TRect;
begin
    Result := FViewRect;
end;

procedure TPointTransformer.SetOrigin(const Value: TPoint);
begin
    with FViewRect do begin
        Right  := RectWidth(FViewRect) + Value.X;
        Bottom := RectHeight(FViewRect) + Value.Y;
        Left   := Value.X;
        Top    := Value.Y;
    end;// with FViewRect
end;    //proc

procedure TPointTransformer.SetViewRect(const Value: TRect);
begin
    FViewRect := Value;
end;

procedure TPointTransformer.SetDrawRect(const Value: TRect);
begin
    FDrawRect := Value;
    SetViewRect(CenterRect(FViewRect, FDrawRect));
end;

function TPointTransformer.VirtualToScreen(const APoint: TPoint): TPoint;
begin
    Result := OffsetPoint(APoint, FViewRect.TopLeft, -1);
end;

function TPointTransformer.ScreenToVirtual(const APoint: TPoint): TPoint;
begin
    Result := OffsetPoint(APoint, FViewRect.TopLeft, +1);
end;

function TPointTransformer.PointVisible(const APoint: TPoint): boolean;
begin
    Result := PtInRect(FViewRect, APoint);
end;//func

function PointIsNear(const P1, P2: TPoint; TressholdSquare: integer): boolean;
var
    DX, DY: integer;
begin
    DX     := P1.X - P2.X;
    DY     := P1.Y - P2.Y;
    Result := (DX < C_MAXIMAL_AXES_DISTANCE) and (DY < C_MAXIMAL_AXES_DISTANCE) and
        (DX * DX + DY * DY <= TressholdSquare);
end;


function SameValue(A, B: TPoint): boolean;
begin
    Result := (A.X = B.X) and (A.Y = B.Y);
end;

function SameValue(A, B: TRect): boolean;
begin
    Result := SameValue(A.TopLeft, B.TopLeft) and
        SameValue(A.BottomRight, B.BottomRight);
end;


function CenterRect(const AViewRect: TRect; const ADrawRect: TRect): TRect;
var
    CenterView, CenterDraw: TPoint;
begin
    CenterView := CenterPoint(AViewRect);
    CenterDraw := CenterPoint(ADrawRect);
    with Result do begin
        Left   := CenterView.X - CenterDraw.X;
        Top    := CenterView.Y - CenterDraw.Y;
        Right  := Left + (ADrawRect.Right - ADrawRect.Left);
        Bottom := Top + (ADrawRect.Bottom - ADrawRect.Top);
    end;//with Result
end;    //func

function OffsetPoint(const APoint, AOffset: TPoint; Direction: integer = 1): TPoint;
begin
    Result.X := APoint.X + Direction * AOffset.X;
    Result.Y := APoint.Y + Direction * AOffset.Y;
end;

function PointDistSq(const P1, P2: TPoint): integer;
var
    DX, DY: integer;
begin
    DX := P1.X - P2.X;
    DY := P1.Y - P2.Y;

    Result := IfThen((DX < C_MAXIMAL_AXES_DISTANCE) and
        (DY < C_MAXIMAL_AXES_DISTANCE), DX * DX + DY * DY, -1);
end;//func

function RoundPointToGrid(APoint, AGrid: TPoint): TPoint;
begin
    Result.X := RoundToGrid(APoint.X, AGrid.X);
    Result.Y := RoundToGrid(APoint.Y, AGrid.Y);
end;//func

end.
