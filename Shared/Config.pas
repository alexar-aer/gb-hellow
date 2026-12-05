unit Config;

interface

uses
    Types,
    TypesUnit,
    Classes,
    NodeUnit,
    PointUnit, // Подключаем PointUnit в interface для TQuadTree
    Utils, // Подключаем Utils для TState, TScreenPoint, TScreenPointHandle
    Graphics;

type
    TGlobalState = (gsERROR, gsDefault, gsPanning, gsMoving,
        gsNeedRedraw);

    TConfig = class
    private
        FLastMouse: TPoint;
        FMouse: TPoint;             //Mouse coords
        FGlobalState: TGlobalState; //Global program state
        FShiftState: TShiftState; //Shift buttons state
        FLastKey: Word;    // Last pressed key
        FGridStep: TPoint; //Grid step by X and Y
        FGridPointSize: Integer; // Size of grid-items
        FDrawRect: TRect; //screen drawing rectangle
        FViewRect: TRect; //virtual visible rectangle
        FCanvas: TCanvas; //Screen draw canvas
        FStringsLog: TStrings;
        FOrigin: TPoint; //LOG-strings
        procedure SetMouse(const Value: TPoint);
        function GetGlobalStateS: string;
        procedure SetDrawRect(ARect: TRect);
        procedure SetOrigin(const Value: TPoint);
    public
        Nodes: TNode;

        constructor Create(ACanvas: TCanvas; ADrawRect:
            TRect; ALog: TStrings);
        destructor Destroy; override;

        procedure DoRedraw;

        function Status: string;
        function Log(Msg: string = ''): string;
        procedure MouseDown(X, Y: Integer; Shift: TShiftState);
        // Button: TMouseButton);
        procedure MouseUp(X, Y: Integer; Shift: TShiftState);
        //Button: TMouseButton);
        procedure MouseClick;
        procedure MouseDblClick;

        property Canvas: TCanvas read FCanvas;
        property Mouse: TPoint read FMouse write SetMouse;
        property ShiftState: TShiftState read FShiftState
            write FShiftState;
        property LastKey: Word read FLastKey write FLastKey;
        property LastMouse: TPoint read FLastMouse;
        property Origin: TPoint read FOrigin write SetOrigin;
        property DrawRect: TRect read FDrawRect write SetDrawRect;
        property ViewRect: TRect read FViewRect;
        property GridStep: TPoint read FGridStep;
        property GridPointSize: Integer read FGridPointSize;
        property GlobalState: TGlobalState read FGlobalState;
        property GlobalStateS: string read GetGlobalStateS;
    end;                                //class TConfig

implementation

uses
    Drawings;

{ TConfig }

constructor TConfig.Create;
begin
    inherited Create;
    FCanvas := ACanvas;
    FStringsLOG := ALog;
    FGridStep := Point(C_NEAR_THRESHOLD * 2, C_NEAR_THRESHOLD * 2);
    FGridPointSize := 1;
    FDrawRect := ADrawRect;
    FViewRect := CenterRect(Rect(-1000, -1000, 1000, 1000),
        FDrawRect);
    FOrigin := FViewRect.TopLeft;
    FMouse := Point(0, 0);
    FLastMouse := FMouse;
    Nodes := TNode.Create;
    if Nodes <> nil then begin // Добавляем точку отсчёта "центральную точку"
        Nodes.Add(Point(0, 0));
        FGlobalState := gsDefault;
    end
    else
        FGlobalState := gsERROR;

end;

destructor TConfig.Destroy;
begin
    Nodes.Free;
    inherited;
end;

procedure TConfig.DoRedraw;
begin
    if Canvas <> nil then begin
        DrawGrid(Self);
        DrawRuler(Self);
        DrawNodes(Self);
    end;                                //if Canvas <> nil
end;


function TConfig.GetGlobalStateS: string;
begin
    Result := 'E';
    case FGlobalState of
        gsDefault:
            Result := 'D';
        gsMoving:
            Result := 'M';
        gsPanning:
            Result := 'P';
        gsNeedRedraw:
            Result := 'R';
    end;//case GlobalState
end;

function TConfig.Log(Msg: string): string;
begin
    if Assigned(FStringsLog) then
        Result := LZ(FStringsLog.Add('' + Msg + '_' + Status));
end;

procedure TConfig.MouseClick;
var
    Num: Integer;
begin
    Log('Click');
    Num := Nodes.NearPointIndex(Mouse);
    if Num = -1 then begin
        //AddNewPoint
        Nodes.Add(Mouse);
    end
    else
        Nodes.States[Num] := stSelect;
end;

procedure TConfig.MouseDblClick;
begin
    Log('DblClick');
end;

procedure TConfig.MouseDown(X, Y: Integer; Shift: TShiftState);
//  Button: TMouseButton);
begin
    FShiftState := Shift;
    SetMouse(Point(X, Y));
end;

procedure TConfig.MouseUp(X, Y: Integer; Shift: TShiftState);
//  Button: TMouseButton);
begin
    SetMouse(Point(X, Y));
    FShiftState := Shift;
end;

procedure TConfig.SetDrawRect(ARect: TRect);
begin
    FDrawRect := ARect;
    FViewRect := CenterRect(ViewRect, DrawRect);
    FOrigin := FViewRect.TopLeft;
end;

procedure TConfig.SetMouse(const Value: TPoint);
begin
    if (FGlobalState = gsPanning) then begin
    //mouse panning
        FGlobalState := gsPanning;
        FOrigin := TranslatePoint(FLastMouse, FMouse);
        FLastMouse := FMouse;

        FMouse := Value;//PointToGrid(Value, GridStep);
        DoRedraw;
    end
    else begin//if ssLeft
        FLastMouse := FMouse;
        FMouse := Value;//PointToGrid(Value, GridStep);
//        DoRedraw;
    end;//else if
end;

procedure TConfig.SetOrigin(const Value: TPoint);
begin
    if PointsEqual(FOrigin, Value) = False then begin
        FOrigin := Value;
//        FGlobalState := gsNeedRedraw;
    end;//if
end;

function TConfig.Status: string;
begin
    Result := 'St=' + GlobalStateS;
    Result := Result + LZ(Nodes.LastNodeIndex);
    Result := Result + ' Nodes: ' + LZ(Nodes.Count);
    Result := Result + ' Origin ' + Pos2Str(Origin);
    Result := Result + ' Mouse ' + Pos2Str(TranslatePoint(Mouse,Origin));
    Result := Result + ' LastMouse ' + Pos2Str(LastMouse);
    Result := Result + ' Draw:' + Pos2Str(DrawRect.TopLeft,
        3, ',') + ',' + Pos2Str(DrawRect.BottomRight, 3, ',');
    Result := Result + ' View:' + Pos2Str(ViewRect.TopLeft,
        3, ',') + ',' + Pos2Str(ViewRect.BottomRight, 3, ',');
    Result := Result + ' SHIFT: ' + IfThen(ssLeft in
        ShiftState, 'L', '') + IfThen(ssRight in ShiftState,
        'R', '') + IfThen(ssMiddle in ShiftState, 'M', '') +
        IfThen(ssShift in ShiftState, 'Shift', '') + IfThen(ssAlt
        in ShiftState, 'Alt', '') + IfThen(ssCtrl in
        ShiftState, 'Ctrl', '') + IfThen(ssDouble in
        ShiftState, 'Double', '') + '';

end;

end.

