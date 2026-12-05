unit TestCheckFileUnit;
/// <summary>
///   DUnit tests for CheckFileUnit.
///   Verifies CRC32 calculation and signature verification.
/// </summary>
interface

uses
  TestFramework, CheckFileUnit, Classes, SysUtils;

type
  /// <summary>Test suite for TCRC32Checker.</summary>
  TestTCRC32Checker = class(TTestCase)
  private
    FChecker: ICRC32Checker;
    FTestFile: string;
    FTestContent: string;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
    procedure CreateTestFile;
    procedure DeleteTestFile;
  published
    procedure TestCreateChecker;
    procedure TestStringCRC32;
    procedure TestFileCRC32;
    procedure TestBufferCRC32;
    procedure TestCRC32ToHex;
    procedure TestHexToCRC32;
    procedure TestVerifyFileSignature;
    procedure TestElectronicSignature;
    procedure TestFileIntegrity;
    procedure TestEmptyString;
    procedure TestNonExistentFile;
  end;

implementation

{ TestTCRC32Checker }

procedure TestTCRC32Checker.SetUp;
begin
  inherited;
  FChecker := TCRC32Checker.Create;
  FTestContent := 'Test content for CRC32 calculation';
  FTestFile := ExtractFilePath(ParamStr(0)) + 'test_crc32.tmp';
  CreateTestFile;
end;

procedure TestTCRC32Checker.TearDown;
begin
  DeleteTestFile;
  FChecker := nil;
  inherited;
end;

procedure TestTCRC32Checker.CreateTestFile;
var
  SL: TStringList;
begin
  SL := TStringList.Create;
  try
    SL.Text := FTestContent;
    SL.SaveToFile(FTestFile);
  finally
    SL.Free;
  end;
end;

procedure TestTCRC32Checker.DeleteTestFile;
begin
  if FileExists(FTestFile) then
    DeleteFile(FTestFile);
end;

procedure TestTCRC32Checker.TestCreateChecker;
begin
  CheckNotNull(FChecker, 'Checker should be created');
end;

procedure TestTCRC32Checker.TestStringCRC32;
var
  CRC1, CRC2: TCRC32Hash;
begin
  CRC1 := FChecker.CalculateStringCRC(FTestContent);
  CRC2 := FChecker.CalculateStringCRC(FTestContent);
  CheckEquals(CRC1, CRC2, 'Same string should produce same CRC');
  CRC2 := FChecker.CalculateStringCRC('Different content');
  CheckTrue(CRC1 <> CRC2, 'Different strings should produce different CRC');
end;

procedure TestTCRC32Checker.TestFileCRC32;
var
  CRC1, CRC2: TCRC32Hash;
begin
  CRC1 := FChecker.CalculateFileCRC(FTestFile);
  CRC2 := FChecker.CalculateFileCRC(FTestFile);
  CheckEquals(CRC1, CRC2, 'Same file should produce same CRC');
  CheckTrue(CRC1 <> 0, 'File CRC should not be zero');
end;

procedure TestTCRC32Checker.TestBufferCRC32;
var
  Buffer: array[1..10] of Byte;
  CRC1, CRC2: TCRC32Hash;
  i: Integer;
begin
  i := 1;
  while i <= 10 do
  begin
    Buffer[i] := i;
    Inc(i);
  end;
  CRC1 := FChecker.CalculateBufferCRC(Buffer, SizeOf(Buffer));
  CRC2 := FChecker.CalculateBufferCRC(Buffer, SizeOf(Buffer));
  CheckEquals(CRC1, CRC2, 'Same buffer should produce same CRC');
end;

procedure TestTCRC32Checker.TestCRC32ToHex;
var
  CRC: TCRC32Hash;
  HexStr: string;
begin
  CRC := $12345678;
  HexStr := FChecker.CRC32ToHex(CRC);
  CheckEquals(8, Length(HexStr), 'Hex string should be 8 characters');
  CheckTrue(HexStr = '12345678', 'Hex conversion should be correct');
end;

procedure TestTCRC32Checker.TestHexToCRC32;
var
  CRC: TCRC32Hash;
  HexStr: string;
begin
  HexStr := '12345678';
  CRC := FChecker.HexToCRC32(HexStr);
  CheckEquals($12345678, CRC, 'Hex to CRC conversion should be correct');
end;

procedure TestTCRC32Checker.TestVerifyFileSignature;
var
  CRC: TCRC32Hash;
  Valid, Invalid: Boolean;
begin
  CRC := FChecker.CalculateFileCRC(FTestFile);
  Valid := FChecker.VerifyFileSignature(FTestFile, CRC);
  CheckTrue(Valid, 'Valid CRC should verify successfully');
  Invalid := FChecker.VerifyFileSignature(FTestFile, CRC + 1);
  CheckTrue(not Invalid, 'Invalid CRC should fail verification');
end;

procedure TestTCRC32Checker.TestElectronicSignature;
var
  Sig1, Sig2: TElectronicSignature;
  Valid: Boolean;
begin
  Sig1 := FChecker.CreateElectronicSignature(FTestFile);
  Sig2 := FChecker.CreateElectronicSignature(FTestFile);
  CheckEquals(Sig1.CRC32, Sig2.CRC32, 'Signatures should match');
  CheckEquals(Sig1.FileSize, Sig2.FileSize, 'File sizes should match');
  Valid := FChecker.VerifyElectronicSignature(FTestFile, Sig1);
  CheckTrue(Valid, 'Signature verification should succeed');
end;

procedure TestTCRC32Checker.TestFileIntegrity;
var
  CRC: TCRC32Hash;
  Valid: Boolean;
begin
  CRC := FChecker.CalculateFileCRC(FTestFile);
  Valid := VerifyFileIntegrity(FTestFile, CRC);
  CheckTrue(Valid, 'File integrity check should pass');
end;

procedure TestTCRC32Checker.TestEmptyString;
var
  CRC: TCRC32Hash;
begin
  CRC := FChecker.CalculateStringCRC('');
  CheckTrue(CRC <> 0, 'Empty string CRC should not be zero');
end;

procedure TestTCRC32Checker.TestNonExistentFile;
var
  CRC: TCRC32Hash;
begin
  CRC := FChecker.CalculateFileCRC('nonexistent_file.xyz');
  CheckEquals(0, CRC, 'Non-existent file should return 0');
end;

initialization
  RegisterTest(TestTCRC32Checker.Suite);
end.
