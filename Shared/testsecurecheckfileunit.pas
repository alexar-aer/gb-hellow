unit TestSecureCheckFileUnit;
/// <summary>
///   DUnit tests for SecureCheckFileUnit.
///   Verifies multi-layer hash calculation and signature verification.
/// </summary>
interface

uses
  TestFramework, SecureCheckFileUnit, Classes, SysUtils;

type
  /// <summary>Test suite for TSecureChecker.</summary>
  TestTSecureChecker = class(TTestCase)
  private
    FChecker: ISecureChecker;
    FTestFile: string;
    FTestContent: string;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
    procedure CreateTestFile;
    procedure DeleteTestFile;
    procedure ModifyTestFile;
  published
    procedure TestCreateChecker;
    procedure TestMultiLayerHashes;
    procedure TestHashConsistency;
    procedure TestSecureSignature;
    procedure TestSignatureVerification;
    procedure TestTamperDetection;
    procedure TestKeyedHash;
    procedure TestBlockHashes;
    procedure TestVersionMismatch;
    procedure TestMissingFile;
    procedure TestSecretKey;
  end;

implementation

{ TestTSecureChecker }

procedure TestTSecureChecker.SetUp;
begin
  inherited;
  FChecker := TSecureChecker.Create;
  FTestContent := 'Secure test content for multi-layer verification';
  FTestFile := ExtractFilePath(ParamStr(0)) + 'test_secure.tmp';
  CreateTestFile;
end;

procedure TestTSecureChecker.TearDown;
begin
  DeleteTestFile;
  FChecker := nil;
  inherited;
end;

procedure TestTSecureChecker.CreateTestFile;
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

procedure TestTSecureChecker.DeleteTestFile;
begin
  if FileExists(FTestFile) then
    DeleteFile(FTestFile);
end;

procedure TestTSecureChecker.ModifyTestFile;
var
  SL: TStringList;
begin
  SL := TStringList.Create;
  try
    SL.LoadFromFile(FTestFile);
    SL.Text := SL.Text + 'Modified content';
    SL.SaveToFile(FTestFile);
  finally
    SL.Free;
  end;
end;

procedure TestTSecureChecker.TestCreateChecker;
begin
  CheckNotNull(FChecker, 'Checker should be created');
end;

procedure TestTSecureChecker.TestMultiLayerHashes;
var
  Hashes: THashArray;
begin
  Hashes := FChecker.CalculateFileHashes(FTestFile);
  CheckTrue(Hashes[haCRC32] <> 0, 'CRC32 should not be zero');
  CheckTrue(Hashes[haCRC64] <> 0, 'CRC64 should not be zero');
  CheckTrue(Hashes[haAdler32] <> 0, 'Adler32 should not be zero');
end;

procedure TestTSecureChecker.TestHashConsistency;
var
  Hashes1, Hashes2: THashArray;
begin
  Hashes1 := FChecker.CalculateFileHashes(FTestFile);
  Hashes2 := FChecker.CalculateFileHashes(FTestFile);
  CheckEquals(Hashes1[haCRC32], Hashes2[haCRC32], 
    'CRC32 should be consistent');
  CheckEquals(Hashes1[haCRC64], Hashes2[haCRC64], 
    'CRC64 should be consistent');
  CheckEquals(Hashes1[haAdler32], Hashes2[haAdler32], 
    'Adler32 should be consistent');
end;

procedure TestTSecureChecker.TestSecureSignature;
var
  Sig: TSecureSignature;
begin
  Sig := FChecker.CreateSecureSignature(FTestFile, DEFAULT_SALT);
  CheckEquals(SIGNATURE_VERSION, Sig.Version, 'Version should match');
  CheckTrue(Sig.FileSize > 0, 'File size should be positive');
  CheckTrue(Sig.Signature <> '', 'Signature should not be empty');
end;

procedure TestTSecureChecker.TestSignatureVerification;
var
  Sig: TSecureSignature;
  Status: TVerifyStatus;
begin
  Sig := FChecker.CreateSecureSignature(FTestFile, DEFAULT_SALT);
  Status := FChecker.VerifySecureSignature(FTestFile, Sig);
  CheckEquals(Ord(vsOK), Ord(Status), 'Verification should succeed');
end;

procedure TestTSecureChecker.TestTamperDetection;
var
  Sig: TSecureSignature;
  Status: TVerifyStatus;
begin
  Sig := FChecker.CreateSecureSignature(FTestFile, DEFAULT_SALT);
  ModifyTestFile;
  Status := FChecker.VerifySecureSignature(FTestFile, Sig);
  CheckTrue((Status = vsFailed) or (Status = vsTampered), 
    'Tampering should be detected');
end;

procedure TestTSecureChecker.TestKeyedHash;
var
  Sig1, Sig2: TSecureSignature;
begin
  Sig1 := FChecker.CreateSecureSignature(FTestFile, 'Salt1');
  Sig2 := FChecker.CreateSecureSignature(FTestFile, 'Salt2');
  CheckTrue(Sig1.KeyedHash <> Sig2.KeyedHash, 
    'Different salts should produce different keyed hashes');
end;

procedure TestTSecureChecker.TestBlockHashes;
var
  Sig: TSecureSignature;
begin
  Sig := FChecker.CreateSecureSignature(FTestFile, DEFAULT_SALT);
  CheckTrue(Sig.BlockCount >= 0, 'Block count should be non-negative');
end;

procedure TestTSecureChecker.TestVersionMismatch;
var
  Sig: TSecureSignature;
  Status: TVerifyStatus;
begin
  Sig := FChecker.CreateSecureSignature(FTestFile, DEFAULT_SALT);
  Sig.Version := '0.9';
  Status := FChecker.VerifySecureSignature(FTestFile, Sig);
  CheckEquals(Ord(vsVersionMismatch), Ord(Status), 
    'Version mismatch should be detected');
end;

procedure TestTSecureChecker.TestMissingFile;
var
  Sig: TSecureSignature;
  Status: TVerifyStatus;
begin
  Sig := FChecker.CreateSecureSignature(FTestFile, DEFAULT_SALT);
  DeleteTestFile;
  Status := FChecker.VerifySecureSignature(FTestFile, Sig);
  CheckEquals(Ord(vsMissing), Ord(Status), 
    'Missing file should be detected');
end;

procedure TestTSecureChecker.TestSecretKey;
begin
  FChecker.SetSecretKey('TestKey123');
  CheckEquals('TestKey123', FChecker.GetSecretKey, 
    'Secret key should be set');
end;

initialization
  RegisterTest(TestTSecureChecker.Suite);
end.
