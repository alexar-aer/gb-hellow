unit ConfigUnit;
   /// <summary>
   ///   Manages application configuration and global state.
   ///   Implements IConfig interface for dependency injection.
   ///   Integrates with LoggerUnit for operation logging.
   /// </summary>
interface

uses
    Classes,
    DrawerUnit,
    Graphics,
    InterfacesUnit,
    LoggerUnit,
    NodeUnit,
    pointunit,
//    QuadTreeUnit,
    Types,
    TypesUnit,
    Utils;

type
    /// <summary>
    ///   Implementation of IConfig.
    /// </summary>

    { TConfig }

    TConfig = class(TInterfacedObject, IConfig)
    private
        FGlobalState: TGlobalState;
        FGridStep:   TPoint;
        FMouse:      TPoint;
        FLastMouse:  TPoint;
        FShiftState: TShiftState;
        FDrawRect:   TRect;
        FViewRect:   TRect;
        FCanvas:     TCanvas;
        FNodes:      INode;
        FDrawer:     IDrawer;
        FNeedRedraw: boolean;
        FTransformer: IPointTransformer;
        FLogEnabled: boolean;
        function GetDrawRect: TRect;
        function GetViewRect: TRect;
        procedure LogOperation(const Msg: string);
        procedure InfoOperation(const Msg: string);
        function GetMouse: TPoint;
        function GetGlobalState: TGlobalState;
        /// Interface getters
        function GetNodes: INode;
        function GetDrawer: IDrawer;

        procedure SetGridStep(AValue: TPoint);
        procedure SetMouse(const Value: TPoint);

        procedure SetGlobalState(const Value: TGlobalState);
        function GetGlobalStateS: string;
        procedure SetDrawRect(const ARect: TRect);
        procedure SetViewRect(const ARect: TRect);
    public
        constructor Create(ACanvas: TCanvas; const ADrawRect: TRect);
        destructor Destroy; override;
		function GetCanvas: TCanvas;

        procedure MouseMove(X, Y: integer; Shift: TShiftState);
        procedure MouseDown(X, Y: integer; Shift: TShiftState);
        procedure MouseUp(X, Y: integer; Shift: TShiftState);
        procedure MouseClick;
        procedure DoRedraw;
        function Status: string;

        property GlobalState: TGlobalState read GetGlobalState write SetGlobalState;
        property Mouse: TPoint read GetMouse write SetMouse;
        property Nodes: INode read GetNodes;
        property Canvas: TCanvas read GetCanvas;
        property Drawer: IDrawer read GetDrawer;
        property GridStep: TPoint read FGridStep write SetGridStep;
        property DrawRect: TRect read GetDrawRect write SetDrawRect;
        property ViewRect: TRect read GetViewRect write SetViewRect;
        property NeedRedraw: boolean read FNeedRedraw write FNeedRedraw;
    end;

implementation

{ TConfig }

constructor TConfig.Create(ACanvas: TCanvas; const ADrawRect: TRect);
begin
    inherited Create;
    FCanvas     := ACanvas;
    FDrawRect   := ADrawRect;
    FViewRect   := CenterRect(Rect(-1000, -1000, 1000, 1000), ADrawRect);
    FNodes      := TNode.Create;
    FDrawer     := TDrawer.Create;
    FTransformer := TPointTransformer.Create(FViewRect);
    FGlobalState := gsDefault;
    FGridStep   := Point(C_NEAR_THRESHOLD * 2, C_NEAR_THRESHOLD * 2);
    FMouse      := Point(0, 0);
    FLastMouse  := FMouse;
    FLogEnabled := True;
    if AppLogger <> nil then
        AppLogger.Debug('TConfig Created');
end;

destructor TConfig.Destroy;
begin
    FNodes  := nil;
    FDrawer := nil;
    FTransformer := nil;
    if AppLogger <> nil then
        AppLogger.Debug('TConfig Destroyed');
    inherited;
end;

function TConfig.GetCanvas: TCanvas;
begin
   Result := FCanvas;
end;

procedure TConfig.LogOperation(const Msg: string);
begin
    if FLogEnabled and (AppLogger <> nil) then AppLogger.Log(Msg);
end;

function TConfig.GetDrawRect: TRect;
begin
    Result := FTransformer.DrawRect;
end;

function TConfig.GetViewRect: TRect;
begin
    Result := FTransformer.ViewRect;
end;

procedure TConfig.InfoOperation(const Msg: string);
begin
    if FLogEnabled and (AppLogger <> nil) then AppLogger.Info(Msg);
end;

function TConfig.GetGlobalState: TGlobalState;
begin
    Result := FGlobalState;
end;

function TConfig.GetGlobalStateS: string;
begin
    case FGlobalState of
        gsDefault: Result := 'NORMAL';
        //gsError, gsDefault, gsPanning, gsMoving, gsNeedRedraw
        gsPanning: Result := 'PANNING';
        gsMoving: Result := 'MOVING';
        gsNeedRedraw: Result := 'NEED_REDRAW';
    else
        Result := 'CONFIG_GLOBAL_ERROR';
    end;//else case
end;    //func GetGlobalStateS

procedure TConfig.SetDrawRect(const ARect: TRect);
begin
    FTransformer.SetDrawRect(ARect);
    FTransformer.SetViewRect(CenterRect(FViewRect, ARect));
end;

procedure TConfig.SetViewRect(const ARect: TRect);
begin
    FTransformer.SetViewRect(ARect);
end;

procedure TConfig.SetGlobalState(const Value: TGlobalState);
begin
    if FGlobalState <> Value then begin
        FGlobalState := Value;
        LogOperation('GlobalState changed to ' + GetGlobalStateS);
    end;
end;

function TConfig.GetMouse: TPoint;
begin
    Result := FMouse;
end;

procedure TConfig.SetMouse(const Value: TPoint);
begin
    FLastMouse := FMouse;
    FMouse     := FTransformer.ScreenToVirtual(Value);
    Drawer.DrawMouse(FCanvas, FLastMouse);// = hide mouse
    Drawer.DrawMouse(FCanvas, FMouse);
end;

procedure TConfig.SetGridStep(AValue: TPoint);
begin
    if not SameValue(FGridStep, AValue) then begin
        FGridStep := AValue;
        SetGlobalState(gsNeedRedraw);
    end;//if not SameValue
end;

function TConfig.GetNodes: INode;
begin
    Result := FNodes;
end;

function TConfig.GetDrawer: IDrawer;
begin
    Result := FDrawer;
end;

procedure TConfig.MouseDown(X, Y: integer; Shift: TShiftState);
begin
    FShiftState := Shift;
    SetMouse(Point(X, Y));
    LogOperation('MouseDown at ' + Pos2Str(FMouse));
end;

procedure TConfig.MouseMove(X, Y: integer; Shift: TShiftState);
begin
    FShiftState := Shift;
    SetMouse(Point(X, Y));
    //InfoOperation('MouseMove to ' + Pos2Str(FMouse));
    FNeedRedraw := True;
end;

procedure TConfig.MouseUp(X, Y: integer; Shift: TShiftState);
begin
    SetMouse(Point(X, Y));
    FShiftState := Shift;
    LogOperation('MouseUp at ' + Pos2Str(FMouse));
end;

procedure TConfig.MouseClick;
var
    NearIdx: integer;
begin
    NearIdx := FNodes.NearPointIndex(FMouse, C_NEAR_TRESSHOLD_SQUARE);
    if NearIdx = -1 then LogOperation('MouseClick at: ' + Pos2Str(
            FMouse) + ' NewNode: ' + LZ(FNodes.Add(FMouse)))
    else begin
        FNodes.SetState(NearIdx, stSelect);
        LogOperation('MouseClick at: ' + Pos2Str(FMouse) + ' NearPoint: ' + LZ(NearIdx));
    end;
end;

procedure TConfig.DoRedraw;
var
    i:     integer;
    PNode: PScreenPoint;
    ScreenPt: TPoint;
begin
    if FNeedRedraw and (FCanvas <> nil) then begin
        FDrawer.Clear(FCanvas, C_COLOR_BACKGROUND);

        FDrawer.DrawGrid(FCanvas, FDrawRect, FViewRect.TopLeft, FGridStep);
        FDrawer.DrawRuler(FCanvas, FDrawRect, True);
        FDrawer.DrawRuler(FCanvas, FDrawRect, False);

        for i := 0 to FNodes.Count - 1 do begin
            PNode := FNodes[i];
            if PNode <> nil then
                if FTransformer.PointVisible(PNode^.Position) then begin
                    ScreenPt := FTransformer.VirtualToScreen(PNode^.Position);
                    FDrawer.DrawCircle(FCanvas, ScreenPt,
                        GetScreenColor(PNode), PNode^.Width);
                end;
        end;//for i
        FDrawer.DrawMouse(FCanvas, FMouse, clWhite);
        FDrawer.Flush(FCanvas);
        FNeedRedraw := False;
    end;    // if FCanvas <> nil
end;

function TConfig.Status: string;
begin
    Result := Pos2Str(FMouse);
end;

end.
