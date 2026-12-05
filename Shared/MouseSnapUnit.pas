unit MouseSnapUnit;

interface
uses Types,
    TypesUnit,
    Utils,
    SysUtils,
    Classes,
    InterfacesUnit;

type
    /// <summary>
      ///   Mouse snapping manager.
      /// </summary>
    TMouseSnapManager = class
    private
        FSnapTreshold, FGrid: TPoint;
        FCallback: IMouseSnapCallback;
        FMode: TSnapMode;
        FEnabled: Boolean;
        FStartPoint: TPoint;
        function GetSnapTreshold: TPoint;
        procedure SetSnapTreshold(const Value: TPoint);
        function GetGrid: TPoint;
        procedure SetGrid(const Value: TPoint);
    public
        constructor Create(AMode: TSnapMode = smNoSnap; AEnabled: Boolean
            = True);
        function ModeToStr(const AMode: TSnapMode): string;
        function ApplySnap(const APoint, AStartPoint: TPoint): TPoint;
        function SnapToGrid(const APoint: TPoint): TPoint;
        function SnapToAxis(const APoint, AStartPoint: TPoint):
            TPoint;
        function GetStartPoint: TPoint;
        procedure SetStartPoint(const Value: TPoint);

        procedure SetCallback(ACallback: IMouseSnapCallback);

        property Mode: TSnapMode read FMode write FMode;
        property Enabled: Boolean read FEnabled write FEnabled;
        property StartPoint: TPoint read GetStartPoint write
            SetStartPoint;
        property Grid: TPoint read GetGrid write SetGrid;
        property SnapTreshold: TPoint read GetSnapTreshold write
            SetSnapTreshold;
    end;

    /// <summary>
    ///   Simple grid-based callback implementation.
    /// </summary>
    TGridSnapCallback = class(TInterfacedObject, IMouseSnapCallback)
    private
        FStartPoint: TPoint;
    public
        constructor Create(AStartPoint: TPoint);
        function SnapCoordinates(const APoint: TPoint): TPoint;
        function ModeToStr(AMode: TSnapMode): string;
        procedure SetStartPoint(AStartPoint: TPoint);
        function GetStartPoint: TPoint;
        property StartPoint: TPoint read GetStartPoint write
            SetStartPoint;
    end;
implementation

{ TMouseSnapManager }

function TMouseSnapManager.ApplySnap(const APoint, AStartPoint:
    TPoint): TPoint;
begin
    Result := APoint;
    if FEnabled then
        case FMode of
            smGrid: Result := SnapToGrid(APoint);
            smAxis: Result := SnapToAxis(APoint, AStartPoint);
            else                        //smCustom:
                if FCallback <> nil then
                    Result := FCallback.SnapCoordinates(APoint);
        end;                            //case FMode
end;

constructor TMouseSnapManager.Create(
    AMode: TSnapMode = smNoSnap;
    AEnabled: Boolean = True);
begin
    inherited Create;
    FEnabled := AEnabled;
    FMode := AMode;
    FGrid := FakePoint(C_NEAR_THRESHOLD shl 1);
    FSnapTreshold := FakePoint(C_NEAR_THRESHOLD);
    FCallback := nil;
end;                                    //construct

function TMouseSnapManager.GetGrid: TPoint;
begin
    Result := FGrid;
end;

function TMouseSnapManager.GetSnapTreshold: TPoint;
begin
    Result := FSnapTreshold;
end;

function TMouseSnapManager.GetStartPoint: TPoint;
begin
    Result := FStartPoint;
end;

function TMouseSnapManager.ModeToStr(const AMode: TSnapMode):
    string;
begin
    case AMode of
        smNoSnap: Result := 'SnapOff';

        smGrid: Result := 'Snap to GRID';

        smAxis: Result := 'Snap to near axis';
        else                            // smCustom:
            Result := 'Custom snapping';
            if FCallback <> nil then
                Result := FCallback.ModeToStr(AMode);
    end;                                //case
end;

procedure TMouseSnapManager.SetCallback(ACallback:
    IMouseSnapCallback);
begin
    FCallback := ACallback;
    if FCallback <> nil then FMode := smCustom;
end;

procedure TMouseSnapManager.SetGrid(const Value: TPoint);
begin
    FGrid := Value;
end;

procedure TMouseSnapManager.SetSnapTreshold(const Value: TPoint);
begin
    FSnapTreshold := Value;
end;

procedure TMouseSnapManager.SetStartPoint(const Value: TPoint);
begin
    FStartPoint := Value;
end;

function TMouseSnapManager.SnapToAxis(const APoint, AStartPoint:
    TPoint): TPoint;
begin
    //Snapping to near Axis was set by AStartPoint
    Result := APoint;
    if Abs(APoint.X - AStartPoint.X) < Abs(APoint.Y - AStartPoint.Y)
        then begin                          //snap to axis Y
        Result.X := AStartPoint.X;
    end else begin                      //snap to axis X
        Result.Y := AStartPoint.Y;
    end;                                //else if Abs(DistX)>Abs(DistY)
end;

function TMouseSnapManager.SnapToGrid(const APoint: TPoint): TPoint;
begin
    Result := RoundToGrid(APoint, FGrid);
end;

{ TGridSnapCallback }

constructor TGridSnapCallback.Create(AStartPoint: TPoint);
begin
    FStartPoint := AStartPoint;
end;

function TGridSnapCallback.GetStartPoint: TPoint;
begin
    Result := FStartPoint;
end;

function TGridSnapCallback.ModeToStr(AMode: TSnapMode): string;
begin
    Result := 'GRID' + LZ(Ord(AMode)) + '_' + Pos2Str(FStartPoint, 1, 'x');
end;

procedure TGridSnapCallback.SetStartPoint(AStartPoint: TPoint);
begin
    FStartPoint := AStartPoint;
end;

function TGridSnapCallback.SnapCoordinates(const APoint: TPoint):
    TPoint;
begin
    Result := RoundToGrid(APoint, FStartPoint);
end;

end.

