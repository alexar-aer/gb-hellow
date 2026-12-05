unit CheckFileUnit;
/// <summary>
///   Provides CRC32 calculation for files and strings.
///   Supports electronic signature verification for file integrity.
///   Works with both text and binary files.
///   Delphi 7 compatible with TDD style and interface support.
/// </summary>

interface

uses
    Classes,
    SysUtils,
    Windows;

const
  /// <summary>CRC32 polynomial table.</summary>
    CRC32_POLY = $EDB88320;
  /// <summary>Initial CRC32 value.</summary>
    CRC32_INIT = $FFFFFFFF;
  /// <summary>Default buffer size for file reading.</summary>
    CRC_BUFFER_SIZE = 8192;
  /// <summary>Electronic signature marker.</summary>
    SIGNATURE_MARKER = '[CRC32_SIG]';

type
  /// <summary>CRC32 hash as LongWord.</summary>
    TCRC32Hash = LongWord;

  /// <summary>Electronic signature record.</summary>
    TElectronicSignature = record
        CRC32: TCRC32Hash;
        FileSize: Int64;
        FileDate: TDateTime;
        Signature: string;
    end;

  /// <summary>
  ///   Interface for CRC32 operations.
  ///   GUID for COM compatibility.
  /// </summary>
    ICRC32Checker = interface
        ['{C1A2B3C4-D5E6-7890-ABCD-EF1234567890}']
        function CalculateFileCRC(const AFileName: string):
            TCRC32Hash;
        function CalculateStringCRC(const AText: string): TCRC32Hash;
        function CalculateBufferCRC(const ABuffer; ASize:
            Integer): TCRC32Hash;
        function VerifyFileSignature(const AFileName: string;
            AExpectedCRC: TCRC32Hash): Boolean;
        function CreateElectronicSignature(const AFileName:
            string): TElectronicSignature;
        function VerifyElectronicSignature(const AFileName:
            string; const ASignature: TElectronicSignature): Boolean;
        function CRC32ToHex(ACRC: TCRC32Hash): string;
        function HexToCRC32(const AHex: string): TCRC32Hash;
    end;

  /// <summary>
  ///   Implementation of ICRC32Checker.
  ///   Uses lookup table for fast CRC32 calculation.
  /// </summary>
    TCRC32Checker = class(TInterfacedObject, ICRC32Checker)
    private
        FCRC32Table: array[0..255] of LongWord;
        procedure InitializeCRCTable;
        function UpdateCRC32(ACRC: TCRC32Hash; const ABuffer;
            ASize: Integer): TCRC32Hash;
    public
        constructor Create;
        function CalculateFileCRC(const AFileName: string):
            TCRC32Hash;
        function CalculateStringCRC(const AText: string): TCRC32Hash;
        function CalculateBufferCRC(const ABuffer; ASize:
            Integer): TCRC32Hash;
        function VerifyFileSignature(const AFileName: string;
            AExpectedCRC: TCRC32Hash): Boolean;
        function CreateElectronicSignature(const AFileName:
            string): TElectronicSignature;
        function VerifyElectronicSignature(const AFileName:
            string; const ASignature: TElectronicSignature): Boolean;
        function CRC32ToHex(ACRC: TCRC32Hash): string;
        function HexToCRC32(const AHex: string): TCRC32Hash;
    end;

  /// <summary>
  ///   Calculates CRC32 for a file.
  /// </summary>
function FileCRC32(const AFileName: string): TCRC32Hash;
  /// <summary>
  ///   Calculates CRC32 for a string.
  /// </summary>

function StringCRC32(const AText: string): TCRC32Hash;
  /// <summary>
  ///   Verifies file integrity against expected CRC32.
  /// </summary>

function VerifyFileIntegrity(const AFileName: string;
    AExpectedCRC: TCRC32Hash): Boolean;

var
  /// <summary>Global CRC32 checker instance.</summary>
    CRC32Checker: ICRC32Checker;

implementation

{ TCRC32Checker }

constructor TCRC32Checker.Create;
begin
    inherited Create;
    InitializeCRCTable; //CRCTAble generator
end;

procedure TCRC32Checker.InitializeCRCTable;
var
    i, j: Integer;
    CRC: LongWord;
begin
    for i := 0 to High(FCRC32Table) do begin
        CRC := i;
        for j := 0 to 8 do begin
            if (CRC and 1) = 1 then
                CRC := (CRC shr 1) xor CRC32_POLY
            else
                CRC := CRC shr 1;
        end;//for j
        FCRC32Table[i] := CRC;
    end;//for i
end;

function TCRC32Checker.UpdateCRC32(ACRC: TCRC32Hash; const
    ABuffer; ASize: Integer): TCRC32Hash;
var
    i: Integer;
    PByte: PByte;
begin
    Result := ACRC;
    PByte := @ABuffer;
    i := 0;
    while i < ASize do begin
        Result := FCRC32Table[(Result xor PByte^) and $FF]
            xor (Result shr 8);
        Inc(PByte);
        Inc(i);
    end;
end;

function TCRC32Checker.CalculateFileCRC(const AFileName:
    string): TCRC32Hash;
var
    FileStream: TFileStream;
    Buffer: array[1..CRC_BUFFER_SIZE] of Byte;
    BytesRead: Integer;
    CRC: TCRC32Hash;
begin
    Result := 0;
    if not FileExists(AFileName) then
        Exit;
    FileStream := TFileStream.Create(AFileName, fmOpenRead
        or fmShareDenyWrite);
    try
        CRC := CRC32_INIT;
        repeat
            BytesRead := FileStream.Read(Buffer, SizeOf(Buffer));
            if BytesRead > 0 then
                CRC := UpdateCRC32(CRC, Buffer, BytesRead);
        until BytesRead = 0;
        Result := CRC xor $FFFFFFFF;
    finally
        FileStream.Free;
    end;
end;

function TCRC32Checker.CalculateStringCRC(const AText:
    string): TCRC32Hash;
var
    CRC: TCRC32Hash;
begin
    CRC := CRC32_INIT;
    if Length(AText) > 0 then
        CRC := UpdateCRC32(CRC, PChar(AText)^, Length(AText));
    Result := CRC xor $FFFFFFFF;
end;

function TCRC32Checker.CalculateBufferCRC(const ABuffer;
    ASize: Integer): TCRC32Hash;
var
    CRC: TCRC32Hash;
begin
    CRC := CRC32_INIT;
    if ASize > 0 then
        CRC := UpdateCRC32(CRC, ABuffer, ASize);
    Result := CRC xor $FFFFFFFF;
end;

function TCRC32Checker.VerifyFileSignature(const AFileName:
    string; AExpectedCRC: TCRC32Hash): Boolean;
var
    ActualCRC: TCRC32Hash;
begin
    ActualCRC := CalculateFileCRC(AFileName);
    Result := (ActualCRC = AExpectedCRC);
end;

function TCRC32Checker.CreateElectronicSignature(const
    AFileName: string): TElectronicSignature;
begin
    with Result do begin
        CRC32 := CalculateFileCRC(AFileName);
        if FileExists(AFileName) then begin
            FileSize := FileSizeByName(AFileName);
            FileDate := FileDateToDateTime(FileAge(AFileName));
        end
        else begin
            FileSize := 0;
            FileDate := 0;
        end;
        Signature := SIGNATURE_MARKER + CRC32ToHex(CRC32);
    end;
end;

function TCRC32Checker.VerifyElectronicSignature(const
    AFileName: string; const ASignature:
    TElectronicSignature): Boolean;
var
    CurrentSig: TElectronicSignature;
begin
    CurrentSig := CreateElectronicSignature(AFileName);
    Result := (CurrentSig.CRC32 = ASignature.CRC32) and (CurrentSig.FileSize
        = ASignature.FileSize);
end;

function TCRC32Checker.CRC32ToHex(ACRC: TCRC32Hash): string;
begin
    Result := IntToHex(ACRC, 8);
end;

function TCRC32Checker.HexToCRC32(const AHex: string): TCRC32Hash;
begin
    Result := StrToIntDef('$' + AHex, 0);
end;

{ Global Functions }

function FileCRC32(const AFileName: string): TCRC32Hash;
begin
    if CRC32Checker <> nil then
        Result := CRC32Checker.CalculateFileCRC(AFileName)
    else
        Result := 0;
end;

function StringCRC32(const AText: string): TCRC32Hash;
begin
    if CRC32Checker <> nil then
        Result := CRC32Checker.CalculateStringCRC(AText)
    else
        Result := 0;
end;

function VerifyFileIntegrity(const AFileName: string;
    AExpectedCRC: TCRC32Hash): Boolean;
begin
    if CRC32Checker <> nil then
        Result := CRC32Checker.VerifyFileSignature(AFileName,
            AExpectedCRC)
    else
        Result := False;
end;

{ Electronic Signature Constants }
/// <summary>
///   Store this signature in your library CONST section.
///   Regenerate when source files change.
///   Example: CMyLibrary_Signature = '[CRC32_SIG]A1B2C3D4';
/// </summary>

initialization
    CRC32Checker := TCRC32Checker.Create;

finalization
    CRC32Checker := nil;

end.

