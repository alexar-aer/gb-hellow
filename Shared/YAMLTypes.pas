unit YAMLTypes;
/// <summary>
///   Shared types for YAML serialization module.
///   Delphi 7 compatible with English comments and compliance rules.
/// </summary>
interface

uses
    Graphics,
    interfacesunit,
    Types,
    CommonTypes;

type
    /// <summary>Record to store a single key-value pair.</summary>
    TYAMLDataRecord = record
        Key: string;
        Value: string;
    end;

    /// <summary>Dynamic array of records.</summary>
    TYAMLDataArray = array of TYAMLDataRecord;

    /// <summary>Interface for YAML data storage.</summary>
    IYAMLData = interface
        [IYAMLData_GUID]
        function GetCount: Integer;
        function GetKey(Index: Integer): string;
        function GetValue(Index: Integer): string;

        procedure LoadFromFile(const FileName: string);
        procedure SaveToFile(const FileName: string);
        procedure Clear;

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

        procedure SetInteger(const AKey: string; Value: Integer);
        procedure SetFloat(const AKey: string; Value: Double);
        procedure SetString(const AKey: string; const Value: string);
        procedure SetBoolean(const AKey: string; Value: Boolean);
        procedure SetColor(const AKey: string; Value: TColor);
        procedure SetPoint(const AKey: string; Value: TPoint);
        procedure SetRect(const AKey: string; Value: TRect);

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

    /// <summary>Helper record for array serialization.</summary>
    TYAMLArrayHelper = record
        // Placeholder for future complex array logic if needed
    end;

implementation

end.

