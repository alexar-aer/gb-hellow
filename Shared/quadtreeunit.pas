unit QuadTreeUnit;

interface

uses
    Classes,  // Для TList
    Graphics, // Для TColor
    SysUtils, // Для MaxInt
    Types,    // Для TPoint
    TypesUnit,
    Utils;

type
    // Квадрант (северо-запад, северо-восток, юго-запад, юго-восток)
    TQuadIndex = (qiNW, qiNE, qiSW, qiSE);

    // Узел QuadTree
    PQuadTreeNode = ^TQuadTreeNode;

    TQuadTreeNode = record
        ABounds:   TRect; // Границы узла
        Points:    TScreenPointsArray;
        // Точки в этом узле (если лист)
        Children:  array[TQuadIndex] of PQuadTreeNode;
        // Дочерние узлы (если не лист)
        IsLeaf:    boolean;
        // Является ли узел листом (содержит Points)
        NodeDepth: integer;
    end;

    // --- Класс QuadTree ---
    TQuadTree = class
    private
        FRoot:     PQuadTreeNode;
        FMaxPointsPerNode: integer;
        FMaxDepth: integer;
        procedure Subdivide(Node: PQuadTreeNode; Depth: integer);
        function GetQuadIndex(const Point: TPoint;
            const NodeBounds: TRect): TQuadIndex;
        procedure InsertInternal(Node: PQuadTreeNode; const Point: TScreenPoint;
            Depth: integer);
        procedure QueryRangeInternal(Node: PQuadTreeNode; const Range: TRect;
            Results: TList);
        procedure ClearNode(Node: PQuadTreeNode);
    public
        constructor Create(MaxPointsPerNode: integer = 10; MaxDepth: integer = 10);
        destructor Destroy; override;

        procedure Insert(const Point: TScreenPoint);
        /// QueryRange - return list of Handles
        procedure QueryRange(const Range: TRect; Results: TList);
        procedure Clear;
        property Root: PQuadTreeNode read FRoot;
    end;

implementation

// --- Реализация TQuadTree ---

constructor TQuadTree.Create(MaxPointsPerNode: integer; MaxDepth: integer);
begin
    inherited Create;
    FMaxPointsPerNode := MaxPointsPerNode;
    FMaxDepth      := MaxDepth;
    New(FRoot);
    FRoot^.ABounds := Bounds(-1000, -1000, 1000, 1000);
    // Пример начального размера
    FRoot^.IsLeaf  := True;
    SetLength(FRoot^.Points, 0);
    FRoot^.Children[qiNW] := nil;
    FRoot^.Children[qiNE] := nil;
    FRoot^.Children[qiSW] := nil;
    FRoot^.Children[qiSE] := nil;
end;

destructor TQuadTree.Destroy;
begin
    ClearNode(FRoot);
    Dispose(FRoot);
    inherited;
end;

procedure TQuadTree.Clear;
begin
    ClearNode(FRoot);
    New(FRoot);
    FRoot^.ABounds := Bounds(-1000, -1000, 1000, 1000);
    // Пример начального размера
    FRoot^.IsLeaf  := True;
    SetLength(FRoot^.Points, 0);
    FRoot^.Children[qiNW] := nil;
    FRoot^.Children[qiNE] := nil;
    FRoot^.Children[qiSW] := nil;
    FRoot^.Children[qiSE] := nil;
end;

procedure TQuadTree.ClearNode(Node: PQuadTreeNode);
var
    Quad: TQuadIndex;
begin
    if not Node^.IsLeaf then
        for Quad := Low(TQuadIndex) to High(TQuadIndex) do
            if Assigned(Node^.Children[Quad]) then begin
                ClearNode(Node^.Children[Quad]);
                Dispose(Node^.Children[Quad]);
                Node^.Children[Quad] := nil;
            end;
    SetLength(Node^.Points, 0); // Очищаем список точек
end;

function TQuadTree.GetQuadIndex(const Point: TPoint;
    const NodeBounds: TRect): TQuadIndex;
var
    MidX, MidY: integer;
begin
    MidX := (NodeBounds.Left + NodeBounds.Right) div 2;
    MidY := (NodeBounds.Top + NodeBounds.Bottom) div 2;

    if Point.X < MidX then begin
        if Point.Y < MidY then
            Result := qiNW
        else
            Result := qiSW;
    end else if Point.Y < MidY then
        Result := qiNE
    else
        Result := qiSE;
end;

procedure TQuadTree.Subdivide(Node: PQuadTreeNode; Depth: integer);
var
    MidX, MidY: integer;
    Quad: TQuadIndex;
    ChildBounds: TRect;
begin
    MidX := (Node^.ABounds.Left + Node^.ABounds.Right) div 2;
    MidY := (Node^.ABounds.Top + Node^.ABounds.Bottom) div 2;

    for Quad := Low(TQuadIndex) to High(TQuadIndex) do begin
        New(Node^.Children[Quad]);
        case Quad of
            qiNW:
                ChildBounds :=
                    Bounds(Node^.ABounds.Left, Node^.ABounds.Top, MidX, MidY);
            qiNE:
                ChildBounds :=
                    Bounds(MidX, Node^.ABounds.Top, Node^.ABounds.Right, MidY);
            qiSW:
                ChildBounds :=
                    Bounds(Node^.ABounds.Left, MidY, MidX, Node^.ABounds.Bottom);
        else//qiSE:
            ChildBounds     :=
                Bounds(MidX, MidY, Node^.ABounds.Right, Node^.ABounds.Bottom);
        end;
        Node^.Children[Quad]^.ABounds := ChildBounds;
        Node^.Children[Quad]^.IsLeaf := True;
        SetLength(Node^.Children[Quad]^.Points, 0);
        Node^.Children[Quad]^.Children[qiNW] := nil;
        Node^.Children[Quad]^.Children[qiNE] := nil;
        Node^.Children[Quad]^.Children[qiSW] := nil;
        Node^.Children[Quad]^.Children[qiSE] := nil;
    end;
    Node^.NodeDepth := Depth;
    Node^.IsLeaf := False;
end;

procedure TQuadTree.InsertInternal(Node: PQuadTreeNode; const Point: TScreenPoint;
    Depth: integer);
var
    QuadIndex: TQuadIndex;
    i: integer;
begin
    if PtInRect(Node^.ABounds, Point.Position) then
        if Node^.IsLeaf then begin
            if (Length(Node^.Points) < FMaxPointsPerNode) or
                (Depth >= FMaxDepth) then begin
                SetLength(Node^.Points, Length(Node^.Points) + 1);
                Node^.Points[High(Node^.Points)] := Point;
                Node^.NodeDepth := Depth;
            end else begin
                Subdivide(Node, Depth);
                // Перемещаем точки из листа в дочерние узлы
                for i := 0 to High(Node^.Points) do
                    InsertInternal(Node, Node^.Points[i],
                        Depth)// Рекурсивно вставляем старые точки
                ;
                SetLength(Node^.Points, 0); // Очищаем лист
                // Теперь вставляем новую точку
                InsertInternal(Node, Point, Depth + 1);
            end;
        end else begin
            QuadIndex := GetQuadIndex(Point.Position, Node^.ABounds);
            InsertInternal(Node^.Children[QuadIndex], Point,
                Depth + 1);
        end;//else if Node^.IsLeaf
    // Если точка не входит в границы узла, она не вставляется
end;

procedure TQuadTree.Insert(const Point: TScreenPoint);
begin
    InsertInternal(FRoot, Point, 0);
end;

procedure TQuadTree.QueryRangeInternal(Node: PQuadTreeNode;
    const Range: TRect; Results: TList);
var
    i:    integer;
    Quad: TQuadIndex;
    PHandle: PScreenPointHandle;
begin
    if not ((Range.Right < Node^.ABounds.Left) or
        (Range.Left > Node^.ABounds.Right) or (Range.Bottom < Node^.ABounds.Top) or
        (Range.Top > Node^.ABounds.Bottom)) then
        // Пересекаются?
        if Node^.IsLeaf then begin
            for i := 0 to High(Node^.Points) do
                if PtInRect(Range, Node^.Points[i].Position) then begin
                    New(PHandle);
                    PHandle^ := Node^.Points[i].Handle;
                    Results.Add(PHandle);
                end;//if PtInRectEx
        end else
            for Quad := Low(TQuadIndex) to High(TQuadIndex) do
                QueryRangeInternal(Node^.Children[Quad],
                    Range, Results);
end;

procedure TQuadTree.QueryRange(const Range: TRect; Results: TList);
begin
    Results.Clear; // Очищаем список перед запросом
    QueryRangeInternal(FRoot, Range, Results);
end;

end.
