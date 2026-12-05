unit uTests;

interface

uses
  TypesUnit, TestFramework, uInterfaces, uLogger, uLicense, uCrypto;

type
  /// <summary>
  /// Test case for Logger functionality.
  /// </summary>
  TestLogger = class(TTestCase)
  published
    procedure TestLoggerCreation;
    procedure TestLogEnabled;
    procedure TestPathValidation;
  end;

  /// <summary>
  /// Test case for License validation.
  /// </summary>
  TestLicense = class(TTestCase)
  published
    procedure TestLicenseValid;
    procedure TestLicenseClear;
  end;

  /// <summary>
  /// Test case for Crypto operations.
  /// </summary>
  TestCrypto = class(TTestCase)
  published
    procedure TestEncryption;
    procedure TestBufferEncryption;
  end;

implementation

procedure TestLogger.TestLoggerCreation;
var
  L: ILogger;
begin
  L := TLogger.Create;
  Check(L <> nil);
end;

procedure TestLogger.TestLogEnabled;
var
  L: ILogger;
begin
  L := TLogger.Create;
  Check(L.IsEnabled = True);
end;

procedure TestLogger.TestPathValidation;
var
  L: TLogger;
begin
  L := TLogger.Create;
  Check(L.ValidatePath('test.log') = True);
  Check(L.ValidatePath('../system.log') = False);
end;

procedure TestLicense.TestLicenseValid;
var
  LM: ILicenseManager;
begin
  // Placeholder for actual mock implementation
    LM := TLicenseManager.Create(GetDEMORutoken(C_DEMO_LICENSE));
Check(LM.Validate = True);
end;

procedure TestLicense.TestLicenseClear;
var
  LM: TLicenseManager;
begin
  LM := TLicenseManager.Create(nil);
  LM.Validate;
  LM.ClearLicenseData;
  Check(LM.Validate = False);
end;

procedure TestCrypto.TestEncryption;
var
  C: ICryptoManager;
  Data: string;
  Encrypted: string;
begin
  C := TCryptoManager.Create;
  Data := 'TestData';
  Encrypted := C.EncryptData(Data);
  Check(Length(Encrypted) = Length(Data));
  Check(Encrypted <> Data);
end;

procedure TestCrypto.TestBufferEncryption;
var
  C: ICryptoManager;
  Buf: array[0..10] of Char;
  Encrypted: string;
begin
  C := TCryptoManager.Create;
  StrPCopy(Buf, 'Test');
  Encrypted := C.EncryptBuffer(Buf, 4);
  Check(Length(Encrypted) = 4);
end;

initialization
  RegisterTest(TestLogger.Suite);
  RegisterTest(TestLicense.Suite);
  RegisterTest(TestCrypto.Suite);

end.