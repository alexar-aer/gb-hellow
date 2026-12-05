unit NodeUnit;
   /// <summary>
   ///   Manages collection of screen nodes.
   ///   Add Handled-based access.
   ///   Implements INode interface.
   /// </summary>

{$mode delphi}{$H+}

interface

uses
    BucketGridUnit,
    Classes,
//    DrawerUnit,
    Graphics,
    InterfacesUnit,
    LoggerUnit,
//    MassiveUnit,
    PointUnit,
    SysUtils,
    Types,
    TypesUnit,
    Utils;

type

    TNode = class(TInterfacedObject, INode)
    private
        FBuckets: IBucketGrid;
        FNodes:   TList;
        FCurrentIndex: TNodeIndex;
        FCurrentHandle: TScreenPointHandle;

        function GetCount: integer;
        function FindNodeByHandle(AHandle: TScreenPointHandle): TNodeIndex;
        procedure DeselectAll(AValue: TScreenPointState);

        function GetCurrentHandle: TScreenPointHandle;
        function GetCurrentIndex: TNodeIndex;
        function GetPositions(AIndex: TNodeIndex): TPoint;
        function GetWidths(AIndex: TNodeIndex): TScreenPointWidth;

        procedure NodeInfo(AMsg: string = ''; AIndex: integer = -1);
        procedure NodeLog(AMsg: string = ''; AIndex: integer = -1);
        procedure NodeDebug(AMsg: string = ''; AIndex: integer = -1);

        procedure SetPositions(AIndex: TNodeIndex; const AValue: TPoint);

        function GetNode(AIndex: TNodeIndex): PScreenPoint;
        procedure SetNode(AIndex: TNodeIndex; const Value: PScreenPoint);
        function GetColors(AIndex: TNodeIndex): TColor;
        procedure SetColors(AIndex: TNodeIndex; const Value: TColor);
        procedure SetWidths(AIndex: TNodeIndex; const AValue: TScreenPointWidth);
        function GetStates(AIndex: TNodeIndex): TScreenPointState;
        procedure SetStates(AIndex: TNodeIndex; const Value: TScreenPointState);
    public
        constructor Create;
        destructor Destroy; override;

        function InIndex(const AIndex: TNodeIndex): boolean;

        function Add(APoint: TPoint): TNodeIndex;
        function Delete(const AIndex: TNodeIndex): boolean;
        function NearPointIndex(const APoint: TPoint;
            PointThresholdSquare: integer): TNodeIndex;
        function HandleIndex(AHandle: TScreenPointHandle = -1): TNodeIndex;
        procedure SetState(const AIndex: TNodeIndex; const AValue: TScreenPointState);
        procedure Draw;

        property Count: integer read GetCount;
        property CurrentHandle: TScreenPointHandle read GetCurrentHandle;
        property CurrentIndex: TNodeIndex read GetCurrentIndex;

        property Nodes[AIndex: TNodeIndex]: PScreenPoint read GetNode write SetNode;
            default;
        property Colors[AIndex: TNodeIndex]: TColor read GetColors write SetColors;
        property Widths[AIndex: TNodeIndex]: TScreenPointWidth
            read GetWidths write SetWidths;
        property Positions[AIndex: TNodeIndex]: TPoint
            read GetPositions write SetPositions;
        property States[AIndex: TNodeIndex]: TScreenPointState
            read GetStates write SetStates;
    end;

function IfThen(What: boolean; IfTrue: PScreenPoint;
    IfFalse: PScreenPoint = nil): PScreenPoint; overload;

implementation

function IfThen(What: boolean; IfTrue: PScreenPoint;
    IfFalse: PScreenPoint = nil): PScreenPoint;
begin
    if What then
        Result := IfTrue
    else
        Result := IfFalse;
end;

{ TNode }

constructor TNode.Create;
begin
    inherited Create;
    FNodes   := TList.Create;
    FCurrentHandle := C_FakeHandle;
    FCurrentIndex := C_FakeIndex;
    FBuckets := TBucketGrid.Create(C_NEAR_THRESHOLD * 2, -1000,
        1000, -1000, 1000);
end;

destructor TNode.Destroy;
var
    PNode: PScreenPoint;
begin
    while FNodes.Count > 0 do begin
        PNode := FNodes[0];
        if PNode <> nil then
            Dispose(PNode);
        FNodes.Delete(0);
    end;
    FNodes.Free;
    if FBuckets <> nil then
        FBuckets.Clear;
    if AppLogger <> nil then
        AppLogger.Debug('TNode Destroyed');
    inherited;
end;

function TNode.GetCount: integer;
begin
    if FNodes = nil then
        Result := 0
    else
        Result := FNodes.Count;
end;

function TNode.InIndex(const AIndex: TNodeIndex): boolean;
begin
    Result := (FNodes <> nil) and (AIndex >= 0) and (AIndex < FNodes.Count);
end;

procedure TNode.DeselectAll(AValue: TScreenPointState);
var
    i:     integer;
    PNode: PScreenPoint;
begin
    if (FNodes <> nil) and (FNodes.Count > 0) then
        for i := 0 to FNodes.Count - 1 do begin
            PNode := FNodes[i];
            if (PNode <> nil) and (PNode^.State = AValue) then
                PNode^.State := stDefault;
        end;
    NodeInfo('TNode.DeselectAll');
end;

function TNode.Add(APoint: TPoint): TNodeIndex;
var
    ANode: PScreenPoint;
    SP:    TScreenPoint;
begin
    Result := C_FakeIndex;
    if FNodes <> nil then begin
        New(ANode);
        if ANode <> nil then
            with ANode^ do begin
                Position := APoint;
                State    := stDefault;
                Width    := 1;
                Handle   := GetScreenPointHandle;
                Result   := FNodes.Add(ANode);
                FCurrentHandle := Handle;
                FCurrentIndex := Result;

                // Добавляем в бакет-сетку
                if FBuckets <> nil then begin
                    SP := ANode^;
                    FBuckets.AddPoint(SP);
                end;

                if AppLogger <> nil then
                    AppLogger.Log('Node Pos:(' + Pos2Str(Position) +
                        ') is added at Index: ' + LZ(Result) +
                        ' Handle: ' + LZ(Handle));
            end;
    end;
end;

function TNode.Delete(const AIndex: TNodeIndex): boolean;
var
    ANode: PScreenPoint;
    SP:    TScreenPoint;
begin
    Result := False;
    if (AIndex <> C_FakeIndex) and InIndex(AIndex) then begin
        ANode := FNodes[AIndex];
        if ANode <> nil then begin
            // Удаляем из бакет-сетки
            if FBuckets <> nil then begin
                SP := ANode^;
                FBuckets.RemovePoint(SP);
            end;
            Dispose(ANode);
        end;
        FNodes.Delete(AIndex);
        Result := True;
    end;
end;

function TNode.NearPointIndex(const APoint: TPoint;
    PointThresholdSquare: integer): TNodeIndex;
var
    Idx:   integer;
    PNode: PScreenPoint;
begin
    Result := C_FakeIndex;
    Idx    := 0;
    while (Result = C_FakeIndex) and (Idx < FNodes.Count) do begin
        PNode      := FNodes[Idx];
        if (PNode <> nil) and (PointDistSq(APoint, PNode^.Position) <=
            PointThresholdSquare) then
            Result := Idx;
        Inc(Idx);
    end;
end;

function TNode.HandleIndex(AHandle: TScreenPointHandle): TNodeIndex;
var
    i:     integer;
    PNode: PScreenPoint;
begin
    if AHandle = C_FakeHandle then
        Result := FCurrentIndex
    else begin
        Result := C_FakeIndex;
        if FNodes.Count > 0 then begin
            i := 0;
            while (Result = C_FakeIndex) and (i < FNodes.Count) do begin
                PNode      := FNodes[i];
                if (PNode <> nil) and (PNode^.Handle = AHandle) then
                    Result := i;
                Inc(i);
            end;
        end;
    end;
end;

procedure TNode.SetState(const AIndex: TNodeIndex; const AValue: TScreenPointState);
var
    PNode: PScreenPoint;
begin
    if InIndex(AIndex) then begin
        PNode := FNodes[AIndex];
        if PNode <> nil then begin
            if AValue = stSelect then
                DeselectAll(AValue);
            PNode^.State := AValue;
        end;
    end;
end;

function TNode.GetCurrentHandle: TScreenPointHandle;
begin
    Result := FCurrentHandle;
end;

function TNode.GetCurrentIndex: TNodeIndex;
begin
    Result := FCurrentIndex;
end;

procedure TNode.NodeDebug(AMsg: string; AIndex: integer);
begin
    if AppLogger <> nil then begin
        if AMsg = '' then
            AMsg := 'NodeDebug(%d)';
        AppLogger.Debug(Format(AMsg, [AIndex]));
    end;
end;

procedure TNode.NodeInfo(AMsg: string; AIndex: integer);
begin
    if AppLogger <> nil then begin
        if AMsg = '' then
            AMsg := 'NodeInfo(%d)';
        AppLogger.Info(Format(AMsg, [AIndex]));
    end;
end;

procedure TNode.NodeLog(AMsg: string; AIndex: integer);
begin
    if AppLogger <> nil then begin
        if AMsg = '' then
            AMsg := 'NodeLOG(%d)';
        AppLogger.Log(Format(AMsg, [AIndex]));
    end;
end;

function TNode.GetPositions(AIndex: TNodeIndex): TPoint;
var
    PNode: PScreenPoint;
begin
    Result := FakePoint;
    if InIndex(AIndex) then begin
        PNode      := FNodes[AIndex];
        if PNode <> nil then
            Result := PNode^.Position;
    end;
end;

function TNode.GetWidths(AIndex: TNodeIndex): TScreenPointWidth;
var
    PNode: PScreenPoint;
begin
    Result := C_FakeWidth;
    if InIndex(AIndex) then begin
        PNode      := FNodes[AIndex];
        if PNode <> nil then
            Result := PNode^.Width;
    end;
end;

function TNode.FindNodeByHandle(AHandle: TScreenPointHandle): TNodeIndex;
var
    i:     integer;
    PNode: PScreenPoint;
begin
    Result := C_FakeIndex;
    if FNodes.Count > 0 then begin
        i := 0;
        while (i < FNodes.Count) and (Result = C_FakeIndex) do begin
            PNode := FNodes[i];
            if PNode <> nil then
                if PNode^.Handle = AHandle then
                    Result := i;
            Inc(i);
        end;
    end;
end;

procedure TNode.SetWidths(AIndex: TNodeIndex; const AValue: TScreenPointWidth);
var
    PNode: PScreenPoint;
begin
    if InIndex(AIndex) then begin
        PNode := FNodes[AIndex];
        if PNode <> nil then
            PNode^.Width := AValue;
    end;
end;

procedure TNode.SetPositions(AIndex: TNodeIndex; const AValue: TPoint);
var
    PNode: PScreenPoint;
    SP:    TScreenPoint;
begin
    if InIndex(AIndex) then begin
        PNode := FNodes[AIndex];
        if PNode <> nil then begin
            PNode^.Position := AValue;
                // Обновляем позицию в бакет-сетке
            if FBuckets <> nil then begin
                SP := PNode^;
                // копируем всю запись (включая Handle)
                SP.Position := AValue;
                FBuckets.UpdatePoint(SP);
            end;
        end;
    end;
end;

function TNode.GetNode(AIndex: TNodeIndex): PScreenPoint;
begin
    Result     := nil;
    if InIndex(AIndex) then
        Result := FNodes[AIndex];
end;

procedure TNode.SetNode(AIndex: TNodeIndex; const Value: PScreenPoint);
var
    PNode: PScreenPoint;
begin
    if InIndex(AIndex) and (Value <> nil) then begin
        PNode := FNodes[AIndex];
        if PNode = nil then begin
            New(PNode);
            FNodes[AIndex] := PNode;
        end;
        with PNode^ do begin
            Position := Value^.Position;
            Color    := Value^.Color;
            Handle   := Value^.Handle;
            State    := Value^.State;
            Width    := Value^.Width;
        end;
    end;
end;

function TNode.GetColors(AIndex: TNodeIndex): TColor;
var
    PNode: PScreenPoint;
begin
    Result := C_Color_Default;
    if InIndex(AIndex) then begin
        PNode      := FNodes[AIndex];
        if PNode <> nil then
            Result := GetScreenColor(PNode);
    end;
end;

procedure TNode.SetColors(AIndex: TNodeIndex; const Value: TColor);
var
    PNode: PScreenPoint;
begin
    if InIndex(AIndex) then begin
        PNode := FNodes[AIndex];
        if PNode <> nil then
            SetScreenColor(PNode, Value);
    end;
end;

function TNode.GetStates(AIndex: TNodeIndex): TScreenPointState;
var
    PNode: PScreenPoint;
begin
    Result := stError;
    if InIndex(AIndex) then begin
        PNode      := FNodes[AIndex];
        if PNode <> nil then
            Result := PNode^.State;
    end;
end;

procedure TNode.SetStates(AIndex: TNodeIndex; const Value: TScreenPointState);
begin
    if InIndex(AIndex) then
        SetState(AIndex, Value);
end;

procedure TNode.Draw;
var
    i:      integer;
    PNode:  PScreenPoint;
    Color:  TColor;
    Cnv:    TCanvas;
    Drw:    IDrawer;
begin
    if (FNodes = nil) or (FNodes.Count = 0) then
        Exit;
    if Config = nil then
        Exit;

    Cnv := Config.Canvas;
    Drw := Config.Drawer;
    if (Cnv = nil) or (Drw = nil) then
        Exit;

    for i := 0 to FNodes.Count - 1 do
    begin
        PNode := FNodes[i];
        if PNode = nil then
            Continue;

        Color := GetScreenColor(PNode);
        Drw.DrawCircle(Cnv, PNode^.Position, Color, PNode^.Width);

        if (PNode^.State = stSelect) or (PNode^.State = stHover) then
            Drw.DrawCircle(Cnv, PNode^.Position, Color,
                PNode^.Width + C_CenterPointWidth);
    end;
end;


end.
