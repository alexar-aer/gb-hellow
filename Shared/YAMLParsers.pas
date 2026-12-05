unit YAMLParsers;
/// <summary>
///   Parser functions for YAML value strings.
///   Delphi 7 compatible with English comments and compliance rules.
/// </summary>
interface

uses
    Classes,
    SysUtils,
    Graphics,
    Types,
    CommonTypes,
    YAMLTypes;

type
    /// <summary>Static class for parsing serialized strings.</summary>
    TYAMLParsers = class
    private
        /// <summary>Safe wrapper for StringToColor with default fallback.</summary>
        class function SafeStringToColor(const S: string; ADefault:
            TColor): TColor;
    public
        class function ParseInteger(const S: string; ADefault:
            Integer): Integer;
        class function ParseFloat(const S: string; ADefault: Double):
            Double;
        class function ParseBoolean(const S: string; ADefault:
            Boolean): Boolean;
        class function ParseColor(const S: string; ADefault: TColor):
            TColor;
        class function ParsePoint(const S: string; ADefault: TPoint):
            TPoint;
        class function ParseRect(const S: string; ADefault: TRect):
            TRect;

        class procedure ParseIntegerArray(const S: string; out AArray:
            TIntegerDynArray; out ACount: Integer);
        class procedure ParseStringArray(const S: string; out AArray:
            TStringDynArray; out ACount: Integer);
        class procedure ParseColorArray(const S: string; out AArray:
            TColorDynArray; out ACount: Integer);
        class procedure ParsePointArray(const S: string; out AArray:
            TPointDynArray; out ACount: Integer);

        class function SerializeInteger(Value: Integer): string;
        class function SerializeFloat(Value: Double): string;
        class function SerializeBoolean(Value: Boolean): string;
        class function SerializeColor(Value: TColor): string;
        class function SerializePoint(Value: TPoint): string;
        class function SerializeRect(Value: TRect): string;

        class function SerializeIntegerArray(const AArray: array of
            Integer; ACount: Integer): string;
        class function SerializeStringArray(const AArray: array of
            string; ACount: Integer): string;
        class function SerializeColorArray(const AArray: array of
            TColor; ACount: Integer): string;
        class function SerializePointArray(const AArray: array of
            TPoint; ACount: Integer): string;
    end;

implementation

class function TYAMLParsers.SafeStringToColor(const S: string;
    ADefault: TColor): TColor;
begin
    try
        Result := StringToColor(Trim(S));
    except
        Result := ADefault;
    end;
end;

class function TYAMLParsers.ParseInteger(const S: string; ADefault:
    Integer): Integer;
begin
    Result := StrToIntDef(Trim(S), ADefault);
end;

class function TYAMLParsers.ParseFloat(const S: string; ADefault:
    Double): Double;
begin
    Result := StrToFloatDef(Trim(S), ADefault);
end;

class function TYAMLParsers.ParseBoolean(const S: string; ADefault:
    Boolean): Boolean;
var
    LowerS               : string;
begin
    LowerS := LowerCase(Trim(S));
    if LowerS = 'true' then Result := True
    else if LowerS = 'false' then Result := False
    else Result := ADefault;
end;

class function TYAMLParsers.ParseColor(const S: string; ADefault:
    TColor): TColor;
begin
    Result := SafeStringToColor(S, ADefault);
end;

class function TYAMLParsers.ParsePoint(const S: string; ADefault:
    TPoint): TPoint;
var
    Parts                : TStringList;
    TempX, TempY         : Integer;
begin
    Result := ADefault;
    if (Length(S) >= 2) and (S[1] = '(') and (S[Length(S)] = ')') then
        begin
        Parts := TStringList.Create;
        try
            Parts.Delimiter := ',';
            Parts.QuoteChar := #0; // Disable quote handling (D7 replacement for StrictDelimiter)
            Parts.DelimitedText := Copy(S, 2, Length(S) - 2);
            if Parts.Count = 2 then begin
                TempX := StrToIntDef(Trim(Parts[0]), ADefault.X);
                TempY := StrToIntDef(Trim(Parts[1]), ADefault.Y);
                Result := Point(TempX, TempY);
            end;
        finally
            Parts.Free;
        end;
    end;
end;

class function TYAMLParsers.ParseRect(const S: string; ADefault:
    TRect): TRect;
var
    Parts                : TStringList;
    TempL, TempT, TempR, TempB: Integer;
begin
    Result := ADefault;
    if (Length(S) >= 2) and (S[1] = '(') and (S[Length(S)] = ')') then
        begin
        Parts := TStringList.Create;
        try
            Parts.Delimiter := ',';
            Parts.QuoteChar := #0; // Disable quote handling (D7 replacement for StrictDelimiter)
            Parts.DelimitedText := Copy(S, 2, Length(S) - 2);
            if Parts.Count = 4 then begin
                TempL := StrToIntDef(Trim(Parts[0]), ADefault.Left);
                TempT := StrToIntDef(Trim(Parts[1]), ADefault.Top);
                TempR := StrToIntDef(Trim(Parts[2]), ADefault.Right);
                TempB := StrToIntDef(Trim(Parts[3]), ADefault.Bottom);
                Result := Rect(TempL, TempT, TempR, TempB);
            end;
        finally
            Parts.Free;
        end;
    end;
end;

class procedure TYAMLParsers.ParseIntegerArray(const S: string; out
    AArray: TIntegerDynArray; out ACount: Integer);
var
    Parts                : TStringList;
    TempArr              : TIntegerDynArray;
    i                    : Integer;
begin
    ACount := 0;
    SetLength(AArray, 0);
    Parts := TStringList.Create;
    try
        Parts.Delimiter := ',';
        Parts.QuoteChar := #0; // Disable quote handling (D7 replacement for StrictDelimiter)
        Parts.DelimitedText := Trim(S);
        ACount := Parts.Count;
        SetLength(TempArr, ACount);
        i := 0;
        while i < ACount do begin
            TempArr[i] := ParseInteger(Parts[i], 0);
            Inc(i);
        end;
        AArray := TempArr;
    finally
        Parts.Free;
    end;
end;

class procedure TYAMLParsers.ParseStringArray(const S: string; out
    AArray: TStringDynArray; out ACount: Integer);
var
    Parts                : TStringList;
    TempArr              : TStringDynArray;
    i                    : Integer;
begin
    ACount := 0;
    SetLength(AArray, 0);
    Parts := TStringList.Create;
    try
        Parts.Delimiter := ',';
        Parts.QuoteChar := #0; // Disable quote handling (D7 replacement for StrictDelimiter)
        Parts.DelimitedText := Trim(S);
        ACount := Parts.Count;
        SetLength(TempArr, ACount);
        i := 0;
        while i < ACount do begin
            TempArr[i] := Trim(Parts[i]);
            Inc(i);
        end;
        AArray := TempArr;
    finally
        Parts.Free;
    end;
end;

class procedure TYAMLParsers.ParseColorArray(const S: string; out
    AArray: TColorDynArray; out ACount: Integer);
var
    Parts                : TStringList;
    TempArr              : TColorDynArray;
    i                    : Integer;
begin
    ACount := 0;
    SetLength(AArray, 0);
    Parts := TStringList.Create;
    try
        Parts.Delimiter := ',';
        Parts.QuoteChar := #0; // Disable quote handling (D7 replacement for StrictDelimiter)
        Parts.DelimitedText := Trim(S);
        ACount := Parts.Count;
        SetLength(TempArr, ACount);
        i := 0;
        while i < ACount do begin
            TempArr[i] := ParseColor(Parts[i], clBlack);
            Inc(i);
        end;
        AArray := TempArr;
    finally
        Parts.Free;
    end;
end;

class procedure TYAMLParsers.ParsePointArray(const S: string; out
    AArray: TPointDynArray; out ACount: Integer);
var
    Parts                : TStringList;
    SubParts             : TStringList;
    TempArr              : TPointDynArray;
    i                    : Integer;
    X, Y                 : Integer;
begin
    ACount := 0;
    SetLength(AArray, 0);
    Parts := TStringList.Create;
    try
        Parts.Delimiter := ';';         // Semicolon separates points
        Parts.QuoteChar := #0; // Disable quote handling (D7 replacement for StrictDelimiter)
        Parts.DelimitedText := Trim(S);
        ACount := Parts.Count;
        SetLength(TempArr, ACount);
        i := 0;
        while i < ACount do begin
            SubParts := TStringList.Create;
            try
                SubParts.Delimiter := ',';
                SubParts.QuoteChar := #0;  // Disable quote handling (D7 replacement for StrictDelimiter)
                SubParts.DelimitedText := Trim(Parts[i]);
                if SubParts.Count = 2 then begin
                    X := StrToIntDef(Trim(SubParts[0]), 0);
                    Y := StrToIntDef(Trim(SubParts[1]), 0);
                    TempArr[i] := Point(X, Y);
                end;
            finally
                SubParts.Free;
            end;
            Inc(i);
        end;
        AArray := TempArr;
    finally
        Parts.Free;
    end;
end;

class function TYAMLParsers.SerializeInteger(Value: Integer): string;
begin
    Result := IntToStr(Value);
end;

class function TYAMLParsers.SerializeFloat(Value: Double): string;
begin
    Result := FloatToStr(Value);
end;

class function TYAMLParsers.SerializeBoolean(Value: Boolean): string;
begin
    if Value then Result := 'true' else Result := 'false';
end;

class function TYAMLParsers.SerializeColor(Value: TColor): string;
begin
    Result := ColorToString(Value);
end;

class function TYAMLParsers.SerializePoint(Value: TPoint): string;
begin
    Result := '(' + IntToStr(Value.X) + ',' + IntToStr(Value.Y) + ')';
end;

class function TYAMLParsers.SerializeRect(Value: TRect): string;
begin
    Result := '(' + IntToStr(Value.Left) + ',' + IntToStr(Value.Top) +
        ',' +
        IntToStr(Value.Right) + ',' + IntToStr(Value.Bottom) + ')';
end;

class function TYAMLParsers.SerializeIntegerArray(const AArray: array
    of Integer; ACount: Integer): string;
var
    S                    : string;
    i                    : Integer;
begin
    S := '';
    i := 0;
    while i < ACount do begin
        if i > 0 then S := S + ',';
        S := S + SerializeInteger(AArray[i]);
        Inc(i);
    end;
    Result := S;
end;

class function TYAMLParsers.SerializeStringArray(const AArray: array
    of
    string; ACount: Integer): string;
var
    S                    : string;
    i                    : Integer;
begin
    S := '';
    i := 0;
    while i < ACount do begin
        if i > 0 then S := S + ',';
        S := S + AArray[i];
        Inc(i);
    end;
    Result := S;
end;

class function TYAMLParsers.SerializeColorArray(const AArray: array of
    TColor; ACount: Integer): string;
var
    S                    : string;
    i                    : Integer;
begin
    S := '';
    i := 0;
    while i < ACount do begin
        if i > 0 then S := S + ',';
        S := S + SerializeColor(AArray[i]);
        Inc(i);
    end;
    Result := S;
end;

class function TYAMLParsers.SerializePointArray(const AArray: array of
    TPoint; ACount: Integer): string;
var
    S                    : string;
    i                    : Integer;
begin
    S := '';
    i := 0;
    while i < ACount do begin
        if i > 0 then S := S + ';';     // Semicolon separates points
        S := S + SerializePoint(AArray[i]);
        Inc(i);
    end;
    Result := S;
end;

end.

