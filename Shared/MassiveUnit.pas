unit MassiveUnit;
   /// <summary>
   ///   IMassive: Generic interface for dynamic array operations.
   ///   Supports ForEach, Sort, Copy, Extract, Serialize, Deserialize.
   ///   Uses callback functions for type-safe operations.
   ///   Delphi 7 compatible with TDD style and English comments.
   /// </summary>

{$mode delphi}{$H+}

interface

uses
    Classes,
    InterfacesUnit,
    SysUtils,
    TypesUnit,
    Utils;

const
    C_SerializeIntWidth = 3;

type
    TBaseMassive = class(TInterfacedObject, IMassive)
    private
        FData: TList;
        FOwnsObjects: boolean;
        function GetCount: integer;
        function GetItem(AIndex: integer): Pointer;
        procedure SetItem(AIndex: integer; AValue: Pointer);
        procedure QuickSort(ALow, AHigh: integer; ACompare: TCallbackCompare);
    protected
        function CreateInstance: IMassive; virtual;
        procedure FreeElement(AValue: Pointer); virtual;
        function CloneElement(AValue: Pointer): Pointer; virtual;
    public
        constructor Create(AOwnsObjects: boolean = False);
        destructor Destroy; override;

        function InIndex(AIndex: integer): boolean;
        function Add(AValue: Pointer): integer;
        function Insert(AIndex: integer; AValue: Pointer): boolean;
        function Delete(AIndex: integer): boolean;

        procedure ForEach(ACallback: TCallbackForEach);
        procedure Sort(ACompare: TCallbackCompare);
        function Copy(AIndex: integer): IMassive;
        function Extract(AStartIndex, AEndIndex: integer): IMassive;
        function Exchange(AIndex1, AIndex2: integer): boolean;

        function Serialize(ACallback: TCallbackToString;
            ASeparator: string = ','): string;
        function Deserialize(const AStr: string; ASeparator: string;
            ACallbackCreate: TCallbackCreateElement): boolean;

        procedure Clear;
        property Count: integer read GetCount;
        property Items[AIndex: integer]: Pointer read GetItem write SetItem;
        property OwnsObjects: boolean read FOwnsObjects write FOwnsObjects;
    end;

    TIntegerMassive = class(TBaseMassive)
    private
        function GetInteger(AIndex: integer): integer;
        procedure SetInteger(AIndex: integer; AValue: integer);
        function InternalLZ(AData: Pointer): string;
        function InternalStr2Int(const AStr: string): Pointer;
    public
        function AddInteger(AValue: integer): integer;
        procedure ForEachInt(ACallback: TCallbackForEach);
        function SerializeInt(ASeparator: string = ','): string;
        function DeserializeInt(const AStr: string;
            ASeparator: string = ','): boolean;
        property Integers[AIndex: integer]: integer read GetInteger write SetInteger;
            default;
    end;

    TRealMassive = class(TBaseMassive)
    private
        function GetReal(AIndex: integer): double;
        procedure SetReal(AIndex: integer; AValue: double);
        function InternalLZ(AData: Pointer): string;
        function InternalStr2Real(const AStr: string): Pointer;
    public
        function AddReal(AValue: double): integer;
        procedure ForEachReal(ACallback: TCallbackForEach);
        function SerializeReal(ASeparator: string = ','): string;
        function DeserializeReal(const AStr: string;
            ASeparator: string = ','): boolean;
        property Reals[AIndex: integer]: double read GetReal write SetReal; default;
    end;

    TStringMassive = class(TBaseMassive)
    private
        function GetString(AIndex: integer): string;
        procedure SetString(AIndex: integer; const AValue: string);
        function InternalStrToString(AData: Pointer): string;
        function InternalCreateStr(const AStr: string): Pointer;
    protected
        procedure FreeElement(AValue: Pointer); override;
        function CloneElement(AValue: Pointer): Pointer; override;
    public
        function AddString(const AValue: string): integer;
        procedure ForEachStr(ACallback: TCallbackForEach);
        function SerializeStr(ASeparator: string = ','): string;
        function DeserializeStr(const AStr: string;
            ASeparator: string = ','): boolean;
        property Strings[AIndex: integer]: string read GetString write SetString;
            default;
    end;

    TExampleRecord = record
        ID:    integer;
        Name:  string;
        Value: double;
    end;
    PExampleRecord = ^TExampleRecord;

    TRecordMassive = class(TBaseMassive)
    private
        function GetRecord(AIndex: integer): PExampleRecord;
        procedure SetRecord(AIndex: integer; const AValue: PExampleRecord);
        function InternalRecToString(AData: Pointer): string;
        function InternalCreateRec(const AStr: string): Pointer;
    protected
        procedure FreeElement(AValue: Pointer); override;
        function CloneElement(AValue: Pointer): Pointer; override;
    public
        function AddRecord(const AValue: TExampleRecord): integer;
        procedure ForEachRec(ACallback: TCallbackForEach);
        function SerializeRec(ASeparator: string = ','): string;
        function DeserializeRec(const AStr: string;
            ASeparator: string = ','): boolean;
        property Records[AIndex: integer]: PExampleRecord
            read GetRecord write SetRecord; default;
    end;

function CompareIntegers(A, B: integer): TCompareResult;
function CompareReals(A, B: double; AEpsilon: double = 0.0001): TCompareResult;
function CompareStrings(const A, B: string;
    ACaseSensitive: boolean = False): TCompareResult;

implementation

{ TBaseMassive }

constructor TBaseMassive.Create(AOwnsObjects: boolean);
begin
    inherited Create;
    FData := TList.Create;
    FOwnsObjects := AOwnsObjects;
end;

destructor TBaseMassive.Destroy;
begin
    Clear;
    FData.Free;
    inherited;
end;

function TBaseMassive.GetCount: integer;
begin
    Result := FData.Count;
end;

function TBaseMassive.GetItem(AIndex: integer): Pointer;
begin
    Result     := nil;
    if InIndex(AIndex) then
        Result := FData[AIndex];
end;

procedure TBaseMassive.SetItem(AIndex: integer; AValue: Pointer);
begin
    if InIndex(AIndex) then begin
        if FOwnsObjects and (FData[AIndex] <> nil) then
            FreeElement(FData[AIndex]);
        FData[AIndex] := AValue;
    end;
end;

function TBaseMassive.InIndex(AIndex: integer): boolean;
begin
    Result := (FData <> nil) and (AIndex >= 0) and (AIndex < FData.Count);
end;

function TBaseMassive.Add(AValue: Pointer): integer;
begin
    Result     := -1;
    if FData <> nil then
        Result := FData.Add(AValue);
end;

function TBaseMassive.Insert(AIndex: integer; AValue: Pointer): boolean;
begin
    Result := False;
    if (FData <> nil) and InIndex(AIndex) then begin
        FData.Insert(AIndex, AValue);
        Result := True;
    end;
end;

function TBaseMassive.Delete(AIndex: integer): boolean;
var
    PValue: Pointer;
begin
    Result := False;
    if InIndex(AIndex) then begin
        PValue := FData[AIndex];
        FData.Delete(AIndex);
        if FOwnsObjects and (PValue <> nil) then
            FreeElement(PValue);
        Result := True;
    end;
end;

procedure TBaseMassive.Clear;
var
    i: integer;
begin
    if FOwnsObjects then begin
        i := 0;
        while i < FData.Count do begin
            if FData[i] <> nil then
                FreeElement(FData[i]);
            Inc(i);
        end;
    end;
    FData.Clear;
end;

procedure TBaseMassive.ForEach(ACallback: TCallbackForEach);
var
    i: integer;
begin
    if Assigned(ACallback) and (FData <> nil) then
        for i := 0 to FData.Count - 1 do
            ACallback(i, FData[i]);
end;

procedure TBaseMassive.QuickSort(ALow, AHigh: integer; ACompare: TCallbackCompare);
var
    i, j, PivotIdx: integer;
begin
    if Assigned(ACompare) and (ALow < AHigh) then begin
        i := ALow;
        j := AHigh;
        PivotIdx := (ALow + AHigh) shr 1;
        while i <= j do begin
            while (i < AHigh) and (ACompare(i, PivotIdx) = crLess) do
                Inc(i);
            while (j > ALow) and (ACompare(PivotIdx, j) = crGreater) do
                Dec(j);
            if i <= j then begin
                Exchange(i, j);
                { Отслеживаем перемещение опорного элемента }
                if PivotIdx = i then
                    PivotIdx := j
                else if PivotIdx = j then
                    PivotIdx := i;
                Inc(i);
                Dec(j);
            end;
        end;
        if ALow < j then
            QuickSort(ALow, j, ACompare);
        if i < AHigh then
            QuickSort(i, AHigh, ACompare);
    end;
end;

procedure TBaseMassive.Sort(ACompare: TCallbackCompare);
begin
    if Assigned(ACompare) and (FData.Count > 1) then
        QuickSort(0, FData.Count - 1, ACompare);
end;

function TBaseMassive.Copy(AIndex: integer): IMassive;
begin
    Result := CreateInstance;
    if InIndex(AIndex) then
        Result.Add(CloneElement(FData[AIndex]));
end;

function TBaseMassive.Extract(AStartIndex, AEndIndex: integer): IMassive;
var
    i: integer;
begin
    Result := CreateInstance;
    if (FData <> nil) and InIndex(AStartIndex) and InIndex(AEndIndex) and
        (AStartIndex <= AEndIndex) then
        for i := AStartIndex to AEndIndex do
            Result.Add(CloneElement(FData[i]));
end;

function TBaseMassive.Serialize(ACallback: TCallbackToString;
    ASeparator: string): string;
var
    i: integer;
    S: string;
begin
    Result := '';
    if Assigned(ACallback) and (FData <> nil) and (FData.Count > 0) then
        for i := 0 to FData.Count - 1 do begin
            S := ACallback(FData[i]);
            if i > 0 then
                Result := Result + ASeparator;
            Result := Result + S;
        end;
end;

function TBaseMassive.Deserialize(const AStr: string; ASeparator: string;
    ACallbackCreate: TCallbackCreateElement): boolean;
var
    Parts: TStringList;
    i:     integer;
begin
    Result := False;
    if Assigned(ACallbackCreate) and (AStr <> '') then begin
        Parts := TStringList.Create;
        try
            Parts.Delimiter := ASeparator[1];
            Parts.DelimitedText := AStr;
            for i := 0 to Parts.Count - 1 do
                Add(ACallbackCreate(Parts[i]));
            Result := True;
        finally
            Parts.Free;
        end;
    end;
end;

function TBaseMassive.CreateInstance: IMassive;
begin
    Result := TBaseMassive.Create(FOwnsObjects);
end;

procedure TBaseMassive.FreeElement(AValue: Pointer);
begin
    { FreeAndNil не принимает Pointer — используем TObject.Free }
    if AValue <> nil then
        TObject(AValue).Free;
end;

function TBaseMassive.CloneElement(AValue: Pointer): Pointer;
begin
    Result := AValue;
end;

function TBaseMassive.Exchange(AIndex1, AIndex2: integer): boolean;
var
    AValue: Pointer;
begin
    if InIndex(AIndex1) and InIndex(AIndex2) then begin
        AValue := FData[AIndex1];
        FData[AIndex1] := FData[AIndex2];
        FData[AIndex2] := AValue;
        Result := True;
    end else
        Result := False;
end;

{ TIntegerMassive }

function TIntegerMassive.GetInteger(AIndex: integer): integer;
begin
    Result     := 0;
    if InIndex(AIndex) then
        Result := integer(FData[AIndex]);
end;

procedure TIntegerMassive.SetInteger(AIndex: integer; AValue: integer);
begin
    if InIndex(AIndex) then
        FData[AIndex] := Pointer(AValue);
end;

function TIntegerMassive.AddInteger(AValue: integer): integer;
begin
    Result := Add(Pointer(AValue));
end;

procedure TIntegerMassive.ForEachInt(ACallback: TCallbackForEach);
begin
    ForEach(ACallback);
end;

function TIntegerMassive.InternalLZ(AData: Pointer): string;
begin
    Result := LZ(integer(AData), C_SerializeIntWidth);
end;

function TIntegerMassive.InternalStr2Int(const AStr: string): Pointer;
begin
    Result := Pointer(StrToIntDef(AStr, 0));
end;

function TIntegerMassive.SerializeInt(ASeparator: string): string;
begin
    Result := Serialize(InternalLZ, ASeparator);
end;

function TIntegerMassive.DeserializeInt(const AStr: string;
    ASeparator: string): boolean;
begin
    Result := Deserialize(AStr, ASeparator, InternalStr2Int);
end;

{ TRealMassive }

function TRealMassive.GetReal(AIndex: integer): double;
var
    PVal: ^double;
begin
    Result := 0;
    if InIndex(AIndex) then begin
        PVal := FData[AIndex];
        if PVal <> nil then
            Result := PVal^;
    end;
end;

procedure TRealMassive.SetReal(AIndex: integer; AValue: double);
var
    PVal: ^double;
begin
    if InIndex(AIndex) then begin
        if FData[AIndex] = nil then begin
            New(PVal);
            FData[AIndex] := PVal;
        end;
        PVal  := FData[AIndex];
        PVal^ := AValue;
    end;
end;

function TRealMassive.AddReal(AValue: double): integer;
var
    PVal: ^double;
begin
    New(PVal);
    PVal^  := AValue;
    Result := Add(PVal);
end;

procedure TRealMassive.ForEachReal(ACallback: TCallbackForEach);
begin
    ForEach(ACallback);
end;

function TRealMassive.InternalLZ(AData: Pointer): string;
var
    PVal: ^double;
begin
    PVal := AData;
    if PVal <> nil then
        Result := FloatToStr(PVal^)
    else
        Result := '0.0';
end;

function TRealMassive.InternalStr2Real(const AStr: string): Pointer;
var
    PVal: ^double;
begin
    New(PVal);
    PVal^  := StrToFloatDef(AStr, 0);
    Result := PVal;
end;

function TRealMassive.SerializeReal(ASeparator: string): string;
begin
    Result := Serialize(InternalLZ, ASeparator);
end;

function TRealMassive.DeserializeReal(const AStr: string;
    ASeparator: string): boolean;
begin
    Result := Deserialize(AStr, ASeparator, InternalStr2Real);
end;

{ TStringMassive }

function TStringMassive.GetString(AIndex: integer): string;
begin
    Result     := '';
    if InIndex(AIndex) then
        Result := string(FData[AIndex]);
end;

procedure TStringMassive.SetString(AIndex: integer; const AValue: string);
begin
    if InIndex(AIndex) then begin
        if FOwnsObjects and (FData[AIndex] <> nil) then
            FreeElement(FData[AIndex]);
        FData[AIndex] := Pointer(string(AValue));
    end;
end;

procedure TStringMassive.FreeElement(AValue: Pointer);
begin
    if AValue <> nil then
        string(AValue) := '';
end;

function TStringMassive.CloneElement(AValue: Pointer): Pointer;
begin
    if AValue <> nil then
        Result := Pointer(string(AValue))
    else
        Result := nil;
end;

function TStringMassive.AddString(const AValue: string): integer;
begin
    Result := Add(Pointer(string(AValue)));
end;

procedure TStringMassive.ForEachStr(ACallback: TCallbackForEach);
begin
    ForEach(ACallback);
end;

function TStringMassive.InternalStrToString(AData: Pointer): string;
begin
    Result := string(AData);
end;

function TStringMassive.InternalCreateStr(const AStr: string): Pointer;
begin
    Result := Pointer(string(AStr));
end;

function TStringMassive.SerializeStr(ASeparator: string): string;
begin
    Result := Serialize(InternalStrToString, ASeparator);
end;

function TStringMassive.DeserializeStr(const AStr: string;
    ASeparator: string): boolean;
begin
    Result := Deserialize(AStr, ASeparator, InternalCreateStr);
end;

{ TRecordMassive }

function TRecordMassive.GetRecord(AIndex: integer): PExampleRecord;
begin
    Result     := nil;
    if InIndex(AIndex) then
        Result := PExampleRecord(FData[AIndex]);
end;

procedure TRecordMassive.SetRecord(AIndex: integer; const AValue: PExampleRecord);
var
    PRec: PExampleRecord;
begin
    if (AValue <> nil) and (InIndex(AIndex)) then begin
        if FData[AIndex] = nil then begin
            New(PRec);
            FData[AIndex] := PRec;
        end else
            PRec := FData[AIndex];
        PRec^.ID := AValue^.ID;
        PRec^.Name := AValue^.Name;
        PRec^.Value := AValue^.Value;

    end;
end;

procedure TRecordMassive.FreeElement(AValue: Pointer);
begin
    if AValue <> nil then
        Dispose(PExampleRecord(AValue));
end;

function TRecordMassive.CloneElement(AValue: Pointer): Pointer;
begin
    if AValue <> nil then begin
        New(Result);
        PExampleRecord(Result)^ := PExampleRecord(AValue)^;
    end else
        Result := nil;
end;

function TRecordMassive.AddRecord(const AValue: TExampleRecord): integer;
var
    PRec: PExampleRecord;
begin
    New(PRec);
    PRec^  := AValue;
    Result := Add(PRec);
end;

procedure TRecordMassive.ForEachRec(ACallback: TCallbackForEach);
begin
    ForEach(ACallback);
end;

function TRecordMassive.InternalRecToString(AData: Pointer): string;
var
    PRec: PExampleRecord;
begin
    PRec := AData;
    if PRec <> nil then
        Result := LZ(PRec^.ID, C_SerializeIntWidth) + '|' +
            PRec^.Name + '|' + FloatToStr(PRec^.Value)
    else
        Result := '';
end;

function TRecordMassive.InternalCreateRec(const AStr: string): Pointer;
var
    PRec:  PExampleRecord;
    Parts: TStringList;
begin
    Result := nil;
    Parts  := TStringList.Create;
    try
        Parts.Delimiter := '|';
        Parts.DelimitedText := AStr;
        if Parts.Count >= 3 then begin
            New(PRec);
            PRec^.ID    := StrToIntDef(Parts[0], 0);
            PRec^.Name  := Parts[1];
            PRec^.Value := StrToFloatDef(Parts[2], 0);
            Result      := PRec;
        end;
    finally
        Parts.Free;
    end;
end;

function TRecordMassive.SerializeRec(ASeparator: string): string;
begin
    Result := Serialize(InternalRecToString, ASeparator);
end;

function TRecordMassive.DeserializeRec(const AStr: string;
    ASeparator: string): boolean;
begin
    Result := Deserialize(AStr, ASeparator, InternalCreateRec);
end;

{ Helper Functions }

function CompareIntegers(A, B: integer): TCompareResult;
begin
    if A < B then
        Result := crLess
    else if A > B then
        Result := crGreater
    else
        Result := crEqual;
end;

function CompareReals(A, B: double; AEpsilon: double): TCompareResult;
var
    Diff: double;
begin
    Diff := A - B;
    if Diff < -AEpsilon then
        Result := crLess
    else if Diff > AEpsilon then
        Result := crGreater
    else
        Result := crEqual;
end;

function CompareStrings(const A, B: string; ACaseSensitive: boolean): TCompareResult;
var
    Cmp: integer;
begin
    if ACaseSensitive then
        Cmp    := AnsiCompareStr(A, B)
    else
        Cmp    := AnsiCompareText(A, B);
    if Cmp < 0 then
        Result := crLess
    else if Cmp > 0 then
        Result := crGreater
    else
        Result := crEqual;
end;

end.
