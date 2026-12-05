unit BucketGridUnit;
   /// <summary>
   ///   TBucketGrid: Spatial hash grid for fast near-point queries.
   ///   Divides virtual space into uniform buckets for O(1) average lookup.
   ///   Complements TQuadTree for uniform point distributions.
   ///   Delphi 7 compatible with IMassive interface support.
   /// </summary>

{$mode delphi}{$H+}

interface

uses
    Classes,
    InterfacesUnit,
//    MassiveUnit,
    Types,
    TypesUnit,
    Utils;

type
    TBucketGrid = class(TInterfacedObject, IBucketGrid)
    private
        FBuckets:     TStringList;
        FHandleList:  THandleArray;   // кэш всех хэндлов для Rebuild
        FBucketSize:  integer;
        FWorkingArea: TRect;
        FUpdating:    boolean;
        FTotalPoints: integer;
        function CoordToKey(const ACoord: TPoint): string;
        function GetBucket(const ACoord: TPoint): THandleArray;
        procedure SetBucket(const ACoord: TPoint;
            const AHandles: THandleArray);
        function GetBucketCount: integer;
        function GetBucketSize: integer;
        procedure SetBucketSize(AValue: integer);
        function KeyToCoord(const AKey: string): TPoint;
        function PositionToCoord(const APos: TPoint): TPoint;
        function RemoveByHandle(AHandle: TScreenPointHandle): boolean;
    public
        constructor Create(ABucketSize: integer = C_BucketDefaultSize;
            AMinX: integer = -1000; AMaxX: integer = 1000;
            AMinY: integer = -1000; AMaxY: integer = 1000);
        destructor Destroy; override;

        function AddPoint(const APoint: TScreenPoint): boolean;
        function RemovePoint(const APoint: TScreenPoint): boolean;
        function UpdatePoint(const APoint: TScreenPoint): boolean;

        function QueryNear(const ACenter: TPoint;
            const ARadius: integer): THandleArray;
        function QueryRect(const ARect: TRect): THandleArray;

        function SerializePoint(const APoint: TScreenPoint): string;
        function GetBucketString(const ABuckets: THandleArray): string;

        procedure Clear;
        procedure Rebuild;
        procedure UpdateStart;
        procedure UpdateEnd;

        property BucketCount: integer read GetBucketCount;
        property BucketSize: integer read GetBucketSize write SetBucketSize;
    end;

function PointToBucketCoord(const APoint: TPoint; ABucketSize: integer): TPoint;
function GetNeighborCoords(const ACenter: TPoint; ARadiusBuckets: word): TPointArray;
function ParseBucket(AValue: string): THandleArray;

implementation

uses
    //StrUtils,
    SysUtils;

    { TBucketGrid }

constructor TBucketGrid.Create(ABucketSize: integer;
    AMinX, AMaxX, AMinY, AMaxY: integer);
begin
    inherited Create;
    FBuckets     := TStringList.Create;
    FBuckets.Sorted := True;
    FBuckets.Duplicates := dupIgnore;
    FBucketSize  := IfThen(ABucketSize > 0, ABucketSize, C_BucketDefaultSize);
    FWorkingArea.Left := AMinX;
    FWorkingArea.Right := AMaxX;
    FWorkingArea.Top := AMinY;
    FWorkingArea.Bottom := AMaxY;
    FUpdating    := False;
    FTotalPoints := 0;
    SetLength(FHandleList, 0);
end;

destructor TBucketGrid.Destroy;
begin
    Clear;
    FBuckets.Free;
    inherited;
end;

function TBucketGrid.CoordToKey(const ACoord: TPoint): string;
begin
    Result := Pos2Str(ACoord, 8, 'x');
end;

function TBucketGrid.KeyToCoord(const AKey: string): TPoint;
var
    Parts: TStringList;
begin
    Parts := TStringList.Create;
    try
        Parts.Delimiter := 'x';
        Parts.DelimitedText := AKey;
        if Parts.Count >= 2 then begin
            Result.X := StrToIntDef(Parts[0], 0);
            Result.Y := StrToIntDef(Parts[1], 0);
        end else
            Result   := Point(0, 0);
    finally
        Parts.Free;
    end;
end;

function TBucketGrid.PositionToCoord(const APos: TPoint): TPoint;
begin
    Result := PointToBucketCoord(APos, FBucketSize);
end;

function TBucketGrid.GetBucket(const ACoord: TPoint): THandleArray;
var
    Key, Value: string;
    Index:      integer;
begin
    Result := nil;
    Key    := CoordToKey(ACoord);
    if FBuckets.Find(Key, Index) then begin
        Value      := FBuckets.ValueFromIndex[Index];
        if Value <> '' then
            Result := ParseBucket(Value);
    end;
end;

procedure TBucketGrid.SetBucket(const ACoord: TPoint; const AHandles: THandleArray);
var
    Key, Value: string;
    i, Idx:     integer;
begin
    Key := CoordToKey(ACoord);
    if Length(AHandles) > 0 then begin
        Value := '';
        for i := 0 to High(AHandles) do begin
            if i > 0 then
                Value := Value + ',';
            Value     := Value + LZ(AHandles[i], 8);
        end;
        FBuckets.Values[Key] := Value;
    end else begin
        Idx := FBuckets.IndexOfName(Key);
        if Idx >= 0 then
            FBuckets.Delete(Idx);
    end;
end;

function TBucketGrid.GetBucketCount: integer;
begin
    Result := FBuckets.Count;
end;

function TBucketGrid.GetBucketSize: integer;
begin
    Result := FBucketSize;
end;

procedure TBucketGrid.SetBucketSize(AValue: integer);
begin
    if (AValue > 0) and (FBucketSize <> AValue) then begin
        FBucketSize := AValue;
        Rebuild;
    end;
end;

function TBucketGrid.AddPoint(const APoint: TScreenPoint): boolean;
var
    Coord:  TPoint;
    Bucket: THandleArray;
    i:      integer;
    Found:  boolean;
begin
    Result := False;
    if not PtInRect(FWorkingArea, APoint.Position) then
        Exit;

    Coord  := PositionToCoord(APoint.Position);
    Bucket := GetBucket(Coord);

    // Проверка на дубликат
    Found := False;
    for i := 0 to High(Bucket) do
        if Bucket[i] = APoint.Handle then begin
            Found := True;
            Break;
        end;

    if not Found then begin
        SetLength(Bucket, Length(Bucket) + 1);
        Bucket[High(Bucket)] := APoint.Handle;
        SetBucket(Coord, Bucket);
        Inc(FTotalPoints);
        Result := True;
    end;
end;

function TBucketGrid.RemovePoint(const APoint: TScreenPoint): boolean;
var
    Coord:  TPoint;
    Bucket: THandleArray;
    i, j:   integer;
    Found:  boolean;
begin
    Result := False;
    Coord  := PositionToCoord(APoint.Position);
    Bucket := GetBucket(Coord);

    Found := False;
    for i := 0 to High(Bucket) do
        if Bucket[i] = APoint.Handle then begin
            Found := True;
            // Сдвигаем оставшиеся элементы
            for j := i to High(Bucket) - 1 do
                Bucket[j] := Bucket[j + 1];
            SetLength(Bucket, Length(Bucket) - 1);
            Break;
        end;

    if Found then begin
        if Length(Bucket) = 0 then begin
            // Удаляем пустой бакет целиком
            i := FBuckets.IndexOfName(CoordToKey(Coord));
            if i >= 0 then
                FBuckets.Delete(i);
        end else
            SetBucket(Coord, Bucket);
        Dec(FTotalPoints);
        Result := True;
    end;
end;

function TBucketGrid.RemoveByHandle(AHandle: TScreenPointHandle): boolean;
var
    i, j, k: integer;
    Key:     string;
    Bucket:  THandleArray;
    Found:   boolean;
begin
    Result := False;
    i      := 0;
    while i < FBuckets.Count do begin
        Key    := FBuckets.Names[i];
        Bucket := ParseBucket(FBuckets.ValueFromIndex[i]);

        Found := False;
        for j := 0 to High(Bucket) do
            if Bucket[j] = AHandle then begin
                Found := True;
                // Сдвиг
                for k := j to High(Bucket) - 1 do
                    Bucket[k] := Bucket[k + 1];
                SetLength(Bucket, Length(Bucket) - 1);
                Break;
            end;

        if Found then begin
            if Length(Bucket) = 0 then
                FBuckets.Delete(i)
            // i не увеличиваем — элементы сдвинулись
            else begin
                SetBucket(KeyToCoord(Key), Bucket);
                Inc(i);
            end;
            Dec(FTotalPoints);
            Result := True;
            // Продолжаем искать — хэндл мог быть только в одном бакете,
            // но для надёжности пройдём до конца
        end else
            Inc(i);
    end;
end;

function TBucketGrid.UpdatePoint(const APoint: TScreenPoint): boolean;
begin
    // Удаляем хэндл из всех бакетов, затем добавляем в новой позиции
    Result     := RemoveByHandle(APoint.Handle);
    if Result then
        Result := AddPoint(APoint);
end;

function TBucketGrid.QueryNear(const ACenter: TPoint;
    const ARadius: integer): THandleArray;
var
    CenterCoord, NeighborCoord: TPoint;
    RadiusBuckets: integer;
    DX, DY, i, j: integer;
    Bucket: THandleArray;
    Found:  boolean;
begin
    Result      := nil;
    RadiusBuckets := (ARadius + FBucketSize - 1) div FBucketSize;
    CenterCoord := PositionToCoord(ACenter);

    DX := -RadiusBuckets;
    while DX <= RadiusBuckets do begin
        DY := -RadiusBuckets;
        while DY <= RadiusBuckets do begin
            NeighborCoord := Point(CenterCoord.X + DX,
                CenterCoord.Y + DY);
            Bucket := GetBucket(NeighborCoord);

            for i := 0 to High(Bucket) do begin
                // Проверка на дубликат в результате
                Found := False;
                for j := 0 to High(Result) do
                    if Result[j] = Bucket[i] then begin
                        Found := True;
                        Break;
                    end;

                if not Found then begin
                    SetLength(Result, Length(Result) + 1);
                    Result[High(Result)] := Bucket[i];
                end;
            end;

            Inc(DY);
        end;
        Inc(DX);
    end;
end;

function TBucketGrid.QueryRect(const ARect: TRect): THandleArray;
var
    MinCoord, MaxCoord, Coord: TPoint;
    X, Y, i, j: integer;
    Bucket:     THandleArray;
    Found:      boolean;
begin
    Result   := nil;
    MinCoord := PositionToCoord(Point(ARect.Left, ARect.Top));
    MaxCoord := PositionToCoord(Point(ARect.Right, ARect.Bottom));

    X := MinCoord.X;
    while X <= MaxCoord.X do begin
        Y := MinCoord.Y;
        while Y <= MaxCoord.Y do begin
            Coord  := Point(X, Y);
            Bucket := GetBucket(Coord);

            for i := 0 to High(Bucket) do begin
                Found := False;
                for j := 0 to High(Result) do
                    if Result[j] = Bucket[i] then begin
                        Found := True;
                        Break;
                    end;

                if not Found then begin
                    SetLength(Result, Length(Result) + 1);
                    Result[High(Result)] := Bucket[i];
                end;
            end;

            Inc(Y);
        end;
        Inc(X);
    end;
end;

function TBucketGrid.SerializePoint(const APoint: TScreenPoint): string;
begin
    Result := LZ(APoint.Handle, 8) + '|' + IntToStr(APoint.Position.X) +
        ',' + IntToStr(APoint.Position.Y);
end;

function TBucketGrid.GetBucketString(const ABuckets: THandleArray): string;
var
    i: integer;
begin
    Result := '';
    for i  := 0 to High(ABuckets) do begin
        if i > 0 then
            Result := Result + ',';
        Result     := Result + LZ(ABuckets[i], 8);
    end;
end;

procedure TBucketGrid.Clear;
begin
    FBuckets.Clear;
    SetLength(FHandleList, 0);
    FTotalPoints := 0;
end;

procedure TBucketGrid.Rebuild;
var
    i, h:     integer;
    OldSize:  integer;
    OldValues: TStringList;
    Key:      string;
    Bucket:   THandleArray;
    Coord:    TPoint;
    Handle:   TScreenPointHandle;
    NewCoord: TPoint;
    NewBucket: THandleArray;
begin
    // Сохраняем старые данные
    OldValues   := TStringList.Create;
    try
        OldValues.Assign(FBuckets);
        OldSize := FBucketSize;
        FBuckets.Clear;
        FTotalPoints := 0;

        // Перебираем все бакеты и перераспределяем
        for i := 0 to OldValues.Count - 1 do begin
            Key    := OldValues.Names[i];
            Bucket := ParseBucket(OldValues.ValueFromIndex[i]);
            // Извлекаем координаты из ключа и пересчитываем
            Coord  := KeyToCoord(Key);
            // Перебираем все хэндлы в старом бакете
            for h := 0 to High(Bucket) do begin
                Handle     := Bucket[h];
                // Вычисляем старую позицию (приблизительно — центр бакета)
                // В реальном проекте позиции хранятся в TNode
                // Здесь просто пересоздаём бакеты с новым размером
                // по тем же координатам
                NewCoord.X := (Coord.X * OldSize) div FBucketSize;
                NewCoord.Y := (Coord.Y * OldSize) div FBucketSize;
                NewBucket  := GetBucket(NewCoord);
                SetLength(NewBucket, Length(NewBucket) + 1);
                NewBucket[High(NewBucket)] := Handle;
                SetBucket(NewCoord, NewBucket);
                Inc(FTotalPoints);
            end;
        end;
    finally
        OldValues.Free;
    end;
end;

procedure TBucketGrid.UpdateStart;
begin
    FUpdating := True;
end;

procedure TBucketGrid.UpdateEnd;
begin
    FUpdating := False;
end;

{ Helper Functions }

function PointToBucketCoord(const APoint: TPoint; ABucketSize: integer): TPoint;
begin
    if ABucketSize <= 0 then
        ABucketSize := C_BucketDefaultSize;
    // Floor-деление для корректной работы с отрицательными координатами
    Result.X := APoint.X div ABucketSize;
    if (APoint.X < 0) and (APoint.X mod ABucketSize <> 0) then
        Dec(Result.X);
    Result.Y := APoint.Y div ABucketSize;
    if (APoint.Y < 0) and (APoint.Y mod ABucketSize <> 0) then
        Dec(Result.Y);
end;

function GetNeighborCoords(const ACenter: TPoint; ARadiusBuckets: word): TPointArray;
var
    DX, DY, StartY, StepY, Count, Idx: integer;
begin
    Result := nil;
    StepY  := (ARadiusBuckets shl 1) + 1;
    Count  := StepY * StepY;
    SetLength(Result, Count); //Set maximum size
    Idx    := 0;
    DX     := ACenter.X - ARadiusBuckets;
    StartY := ACenter.Y - ARadiusBuckets;
    while DX <= ACenter.X + ARadiusBuckets do begin
        for DY := StartY to ACenter.Y + ARadiusBuckets do begin
            Result[Idx] := Point(DX, DY);
            Inc(Idx);
        end;
        Inc(DX);
    end;
    SetLength(Result, Idx);
    // обрезаем до реально заполненного
end;

function ParseBucket(AValue: string): THandleArray;
var
    Index:    integer;
    AStrList: TStringList;
begin
    Result   := nil;
    AStrList := TStringList.Create;
    try
        AStrList.Delimiter := ',';
        AStrList.CommaText := AValue;
        if AStrList.Count > 0 then begin
            SetLength(Result, AStrList.Count);
            for Index := 0 to AStrList.Count - 1 do
                Result[Index] := StrToIntDef(AStrList[Index], -1);
        end;
    finally
        AStrList.Free;
    end;
end;

end.
