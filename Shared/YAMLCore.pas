unit YAMLCore;
/// <summary>
///   Core YAML data management logic.
///   Implements IYAMLData interface.
///   Delphi 7 compatible with English comments and compliance rules.
/// </summary>
interface

uses
    Classes,
    SysUtils,
    Graphics,
    Types,
    CommonTypes,
    YAMLTypes,
    YAMLParsers;

type
    /// <summary>Implements YAML data storage and retrieval.</summary>
    TYAMLCore = class(TInterfacedObject, IYAMLData)
    private
        FData: TYAMLDataArray;
        function GetCount: Integer;
        function GetKey(Index: Integer): string;
        function GetValue(Index: Integer): string;
        procedure InternalClear;
        function FindIndexByKey(const AKey: string): Integer;
    public
        /// <summary>Constructor.</summary>
        constructor Create;
        /// <summary>Destructor.</summary>
        destructor Destroy; override;

        /// <summary>Number of loaded records.</summary>
        property Count: Integer read GetCount;
        /// <summary>Access keys by index.</summary>
        property Keys[Index: Integer]: string read GetKey;
        /// <summary>Access values by index.</summary>
        property Values[Index: Integer]: string read GetValue;

        /// <summary>Load data from a YAML-like file.</summary>
        procedure LoadFromFile(const FileName: string);
        /// <summary>Save data to a YAML-like file.</summary>
        procedure SaveToFile(const FileName: string);
        /// <summary>Clear all stored data.</summary>
        procedure Clear;

        // --- Getters for primitives ---
        function GetInteger(const AKey: string; ADefault: Integer):
            Integer;
        function GetFloat(const AKey: string; ADefault: Double):
            Double;
        function GetString(const AKey: string; ADefault: string):
            string;
        function GetBoolean(const AKey: string; ADefault: Boolean):
            Boolean;
        function GetColor(const AKey: string; ADefault: TColor):
            TColor;
        function GetPoint(const AKey: string; ADefault: TPoint):
            TPoint;
        function GetRect(const AKey: string; ADefault: TRect): TRect;

        // --- Setters for primitives ---
        procedure SetInteger(const AKey: string; Value: Integer);
        procedure SetFloat(const AKey: string; Value: Double);
        procedure SetString(const AKey: string; const Value: string);
        procedure SetBoolean(const AKey: string; Value: Boolean);
        procedure SetColor(const AKey: string; Value: TColor);
        procedure SetPoint(const AKey: string; Value: TPoint);
        procedure SetRect(const AKey: string; Value: TRect);

        // --- Getters/Setters for dynamic arrays ---
        procedure GetIntegerArray(const AKey: string; out AArray:
            TIntegerDynArray; out ACount: Integer);
        procedure SetIntegerArray(const AKey: string; const AArray:
            TIntegerDynArray; ACount: Integer);
        procedure GetStringArray(const AKey: string; out AArray:
            TStringDynArray; out ACount: Integer);
        procedure SetStringArray(const AKey: string; const AArray:
            TStringDynArray; ACount: Integer);
        procedure GetColorArray(const AKey: string; out AArray:
            TColorDynArray; out ACount: Integer);
        procedure SetColorArray(const AKey: string; const AArray:
            TColorDynArray; ACount: Integer);
        procedure GetPointArray(const AKey: string; out AArray:
            TPointDynArray; out ACount: Integer);
        procedure SetPointArray(const AKey: string; const AArray:
            TPointDynArray; ACount: Integer);
    end;

    /// <summary>DUnit-compatible test stub.</summary>
procedure TestYAMLCore;

implementation

constructor TYAMLCore.Create;
begin
    inherited Create;
    InternalClear;
end;

destructor TYAMLCore.Destroy;
begin
    InternalClear;
    inherited Destroy;
end;

procedure TYAMLCore.InternalClear;
begin
    SetLength(FData, 0);
end;

function TYAMLCore.GetCount: Integer;
begin
    Result := Length(FData);
end;

function TYAMLCore.GetKey(Index: Integer): string;
begin
    Result := '';
    if (Index >= Low(FData)) and (Index <= High(FData)) then
        Result := FData[Index].Key;
end;

function TYAMLCore.GetValue(Index: Integer): string;
begin
    Result := '';
    if (Index >= Low(FData)) and (Index <= High(FData)) then
        Result := FData[Index].Value;
end;

function TYAMLCore.FindIndexByKey(const AKey: string): Integer;
var
    i                    : Integer;
begin
    Result := -1;
    i := Low(FData);
    while i <= High(FData) do begin
        if FData[i].Key = AKey then begin
            Result := i;
            i := High(FData) + 1;       // Exit loop
        end;
        Inc(i);
    end;
end;

// --- Primitives ---

function TYAMLCore.GetInteger(const AKey: string; ADefault: Integer):
    Integer;
var
    Idx                  : Integer;
    S                    : string;
begin
    Result := ADefault;
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then begin
        S := GetValue(Idx);
        Result := TYAMLParsers.ParseInteger(S, ADefault);
    end;
end;

function TYAMLCore.GetFloat(const AKey: string; ADefault: Double):
    Double;
var
    Idx                  : Integer;
    S                    : string;
begin
    Result := ADefault;
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then begin
        S := GetValue(Idx);
        Result := TYAMLParsers.ParseFloat(S, ADefault);
    end;
end;

function TYAMLCore.GetString(const AKey: string; ADefault: string):
    string;
var
    Idx                  : Integer;
begin
    Result := ADefault;
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then
        Result := GetValue(Idx);
end;

function TYAMLCore.GetBoolean(const AKey: string; ADefault: Boolean):
    Boolean;
var
    Idx                  : Integer;
    S                    : string;
begin
    Result := ADefault;
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then begin
        S := GetValue(Idx);
        Result := TYAMLParsers.ParseBoolean(S, ADefault);
    end;
end;

function TYAMLCore.GetColor(const AKey: string; ADefault: TColor):
    TColor;
var
    Idx                  : Integer;
    S                    : string;
begin
    Result := ADefault;
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then begin
        S := GetValue(Idx);
        Result := TYAMLParsers.ParseColor(S, ADefault);
    end;
end;

function TYAMLCore.GetPoint(const AKey: string; ADefault: TPoint):
    TPoint;
var
    Idx                  : Integer;
    S                    : string;
begin
    Result := ADefault;
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then begin
        S := GetValue(Idx);
        Result := TYAMLParsers.ParsePoint(S, ADefault);
    end;
end;

function TYAMLCore.GetRect(const AKey: string; ADefault: TRect):
    TRect;
var
    Idx                  : Integer;
    S                    : string;
begin
    Result := ADefault;
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then begin
        S := GetValue(Idx);
        Result := TYAMLParsers.ParseRect(S, ADefault);
    end;
end;

// --- Arrays ---

procedure TYAMLCore.GetIntegerArray(const AKey: string; out AArray:
    TIntegerDynArray; out ACount: Integer);
var
    Idx                  : Integer;
    S                    : string;
begin
    ACount := 0;
    SetLength(AArray, 0);
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then begin
        S := GetValue(Idx);
        TYAMLParsers.ParseIntegerArray(S, AArray, ACount);
    end;
end;

procedure TYAMLCore.SetIntegerArray(const AKey: string; const AArray:
    TIntegerDynArray; ACount: Integer);
var
    Idx                  : Integer;
    S                    : string;
begin
    S := TYAMLParsers.SerializeIntegerArray(AArray, ACount);
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then
        FData[Idx].Value := S
    else begin
        Idx := Length(FData);
        SetLength(FData, Idx + 1);
        FData[Idx].Key := AKey;
        FData[Idx].Value := S;
    end;
end;

procedure TYAMLCore.GetStringArray(const AKey: string; out AArray:
    TStringDynArray; out ACount: Integer);
var
    Idx                  : Integer;
    S                    : string;
begin
    ACount := 0;
    SetLength(AArray, 0);
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then begin
        S := GetValue(Idx);
        TYAMLParsers.ParseStringArray(S, AArray, ACount);
    end;
end;

procedure TYAMLCore.SetStringArray(const AKey: string; const AArray:
    TStringDynArray; ACount: Integer);
var
    Idx                  : Integer;
    S                    : string;
begin
    S := TYAMLParsers.SerializeStringArray(AArray, ACount);
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then
        FData[Idx].Value := S
    else begin
        Idx := Length(FData);
        SetLength(FData, Idx + 1);
        FData[Idx].Key := AKey;
        FData[Idx].Value := S;
    end;
end;

procedure TYAMLCore.GetColorArray(const AKey: string; out AArray:
    TColorDynArray; out ACount: Integer);
var
    Idx                  : Integer;
    S                    : string;
begin
    ACount := 0;
    SetLength(AArray, 0);
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then begin
        S := GetValue(Idx);
        TYAMLParsers.ParseColorArray(S, AArray, ACount);
    end;
end;

procedure TYAMLCore.SetColorArray(const AKey: string; const AArray:
    TColorDynArray; ACount: Integer);
var
    Idx                  : Integer;
    S                    : string;
begin
    S := TYAMLParsers.SerializeColorArray(AArray, ACount);
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then
        FData[Idx].Value := S
    else begin
        Idx := Length(FData);
        SetLength(FData, Idx + 1);
        FData[Idx].Key := AKey;
        FData[Idx].Value := S;
    end;
end;

procedure TYAMLCore.GetPointArray(const AKey: string; out AArray:
    TPointDynArray; out ACount: Integer);
var
    Idx                  : Integer;
    S                    : string;
begin
    ACount := 0;
    SetLength(AArray, 0);
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then begin
        S := GetValue(Idx);
        TYAMLParsers.ParsePointArray(S, AArray, ACount);
    end;
end;

procedure TYAMLCore.SetPointArray(const AKey: string; const AArray:
    TPointDynArray; ACount: Integer);
var
    Idx                  : Integer;
    S                    : string;
begin
    S := TYAMLParsers.SerializePointArray(AArray, ACount);
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then
        FData[Idx].Value := S
    else begin
        Idx := Length(FData);
        SetLength(FData, Idx + 1);
        FData[Idx].Key := AKey;
        FData[Idx].Value := S;
    end;
end;

// --- Setters for primitives ---

procedure TYAMLCore.SetInteger(const AKey: string; Value: Integer);
var
    Idx                  : Integer;
begin
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then
        FData[Idx].Value := TYAMLParsers.SerializeInteger(Value)
    else begin
        Idx := Length(FData);
        SetLength(FData, Idx + 1);
        FData[Idx].Key := AKey;
        FData[Idx].Value := TYAMLParsers.SerializeInteger(Value);
    end;
end;

procedure TYAMLCore.SetFloat(const AKey: string; Value: Double);
var
    Idx                  : Integer;
begin
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then
        FData[Idx].Value := TYAMLParsers.SerializeFloat(Value)
    else begin
        Idx := Length(FData);
        SetLength(FData, Idx + 1);
        FData[Idx].Key := AKey;
        FData[Idx].Value := TYAMLParsers.SerializeFloat(Value);
    end;
end;

procedure TYAMLCore.SetString(const AKey: string; const Value:
    string);
var
    Idx                  : Integer;
begin
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then
        FData[Idx].Value := Value
    else begin
        Idx := Length(FData);
        SetLength(FData, Idx + 1);
        FData[Idx].Key := AKey;
        FData[Idx].Value := Value;
    end;
end;

procedure TYAMLCore.SetBoolean(const AKey: string; Value: Boolean);
var
    Idx                  : Integer;
begin
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then
        FData[Idx].Value := TYAMLParsers.SerializeBoolean(Value)
    else begin
        Idx := Length(FData);
        SetLength(FData, Idx + 1);
        FData[Idx].Key := AKey;
        FData[Idx].Value := TYAMLParsers.SerializeBoolean(Value);
    end;
end;

procedure TYAMLCore.SetColor(const AKey: string; Value: TColor);
var
    Idx                  : Integer;
begin
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then
        FData[Idx].Value := TYAMLParsers.SerializeColor(Value)
    else begin
        Idx := Length(FData);
        SetLength(FData, Idx + 1);
        FData[Idx].Key := AKey;
        FData[Idx].Value := TYAMLParsers.SerializeColor(Value);
    end;
end;

procedure TYAMLCore.SetPoint(const AKey: string; Value: TPoint);
var
    Idx                  : Integer;
begin
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then
        FData[Idx].Value := TYAMLParsers.SerializePoint(Value)
    else begin
        Idx := Length(FData);
        SetLength(FData, Idx + 1);
        FData[Idx].Key := AKey;
        FData[Idx].Value := TYAMLParsers.SerializePoint(Value);
    end;
end;

procedure TYAMLCore.SetRect(const AKey: string; Value: TRect);
var
    Idx                  : Integer;
begin
    Idx := FindIndexByKey(AKey);
    if Idx >= 0 then
        FData[Idx].Value := TYAMLParsers.SerializeRect(Value)
    else begin
        Idx := Length(FData);
        SetLength(FData, Idx + 1);
        FData[Idx].Key := AKey;
        FData[Idx].Value := TYAMLParsers.SerializeRect(Value);
    end;
end;

// --- Load/Save ---

procedure TYAMLCore.LoadFromFile(const FileName: string);
var
    Lines                : TStringList;
    i                    : Integer;
    Line                 : string;
    SepPos               : Integer;
    Key, Value           : string;
    NewIdx               : Integer;
begin
    if not FileExists(FileName) then Exit;
    InternalClear;
    Lines := TStringList.Create;
    try
        Lines.LoadFromFile(FileName);
        i := 0;
        while i < Lines.Count do begin
            Line := Trim(Lines[i]);
            if (Line <> '') and (Line[1] <> '#') then begin
                SepPos := Pos(':', Line);
                if SepPos > 0 then begin
                    Key := Trim(Copy(Line, 1, SepPos - 1));
                    Value := Trim(Copy(Line, SepPos + 1, MaxInt));
                    NewIdx := Length(FData);
                    SetLength(FData, NewIdx + 1);
                    FData[NewIdx].Key := Key;
                    FData[NewIdx].Value := Value;
                end;
            end;
            Inc(i);
        end;
    finally
        Lines.Free;
    end;
end;

procedure TYAMLCore.SaveToFile(const FileName: string);
var
    Lines                : TStringList;
    i                    : Integer;
    S                    : string;
begin
    Lines := TStringList.Create;
    try
        i := 0;
        while i < Length(FData) do begin
            S := GetKey(i) + ': ' + GetValue(i);
            Lines.Add(S);
            Inc(i);
        end;
        Lines.SaveToFile(FileName);
    finally
        Lines.Free;
    end;
end;

procedure TYAMLCore.Clear;
begin
    InternalClear;
end;

procedure TestYAMLCore;
var
    YAML                 : IYAMLData;
    Arr                  : TColorDynArray;
    Cnt                  : Integer;
begin
    // DUnit-style smoke test
    YAML := TYAMLCore.Create;
    try
        // Test primitive
        YAML.SetInteger('test_int', 42);
        if YAML.GetInteger('test_int', 0) <> 42 then
            raise Exception.Create('GetInteger failed');

        // Test array
        SetLength(Arr, 2);
        Arr[0] := clRed;
        Arr[1] := clBlue;
        YAML.SetColorArray('test_colors', Arr, 2);
        YAML.GetColorArray('test_colors', Arr, Cnt);
        if (Cnt <> 2) or (Arr[0] <> clRed) or (Arr[1] <> clBlue) then
            raise Exception.Create('GetColorArray failed');
    except
        raise;
    end;
end;

end.

