unit SecureCheckFileConsts;
/// <summary>
///   Secure signature constants for library integrity verification.
///   Multi-layer hashes make tampering significantly harder.
///   Regenerate when source files change.
/// </summary>
interface

uses
  SecureCheckFileUnit;

const
  /// <summary>Secure signature marker.</summary>
  SECURE_LIB_SIGNATURE_MARKER = '[SECURE_CRC32_SIG_V1]';
  
  /// <summary>Main library file multi-layer signature.</summary>
  LIB_MAIN_VERSION = '1.0';
  LIB_MAIN_CRC32 = $00000000;
  LIB_MAIN_CRC64 = $00000000;
  LIB_MAIN_ADLER32 = $00000000;
  LIB_MAIN_XOR8 = $00;
  LIB_MAIN_SUM32 = $00000000;
  LIB_MAIN_KEYED_HASH = $00000000;
  LIB_MAIN_SIZE = 0;
  LIB_MAIN_SALT = 'LibrarySalt2026';
  
  /// <summary>Configuration file signature.</summary>
  LIB_CONFIG_VERSION = '1.0';
  LIB_CONFIG_CRC32 = $00000000;
  LIB_CONFIG_CRC64 = $00000000;
  LIB_CONFIG_ADLER32 = $00000000;
  LIB_CONFIG_SIZE = 0;
  LIB_CONFIG_SALT = 'ConfigSalt2026';

type
  /// <summary>Secure verification result.</summary>
  TSecureVerifyResult = record
    Status: TVerifyStatus;
    Report: string;
    FailedLayer: THashAlgorithm;
  end;

  /// <summary>
  ///   Verifies library file with multi-layer security.
  /// </summary>
  function VerifyLibrarySecure(const AFileName: string;
    const AExpectedSig: TSecureSignature): TSecureVerifyResult;
  /// <summary>
  ///   Generates secure signature constant for a file.
  /// </summary>
  function GenerateSecureSignatureConstant(const AFileName: string;
    const AConstName: string; const ASalt: string): string;

implementation

function VerifyLibrarySecure(const AFileName: string;
  const AExpectedSig: TSecureSignature): TSecureVerifyResult;
var
  Status: TVerifyStatus;
begin
  Result.FailedLayer := haCRC32;
  Status := VerifyFileSignature(AFileName, AExpectedSig);
  Result.Status := Status;
  Result.Report := SecureChecker.GetVerificationReport(Status);
  
  if Status <> vsOK then
  begin
    // Determine which layer failed
    if not FileExists(AFileName) then
      Result.FailedLayer := haCRC32
    else if FileSizeByName(AFileName) <> AExpectedSig.FileSize then
      Result.FailedLayer := haCRC32
    else
    begin
      // Check hash layers
      // Implementation detail for debugging
    end;
  end;
end;

function GenerateSecureSignatureConstant(const AFileName: string;
  const AConstName: string; const ASalt: string): string;
var
  Sig: TSecureSignature;
begin
  Sig := SecureChecker.CreateSecureSignature(AFileName, ASalt);
  Result := '  ' + AConstName + '_VERSION = ''' + Sig.Version + ''';' + #13#10 +
            '  ' + AConstName + '_CRC32 = $' + 
            SecureChecker.HashToHex(Sig.Hashes[haCRC32]) + ';' + #13#10 +
            '  ' + AConstName + '_CRC64 = $' + 
            SecureChecker.HashToHex(Sig.Hashes[haCRC64]) + ';' + #13#10 +
            '  ' + AConstName + '_ADLER32 = $' + 
            SecureChecker.HashToHex(Sig.Hashes[haAdler32]) + ';' + #13#10 +
            '  ' + AConstName + '_KEYED_HASH = $' + 
            SecureChecker.HashToHex(Sig.KeyedHash) + ';' + #13#10 +
            '  ' + AConstName + '_SIZE = ' + 
            IntToStr(Sig.FileSize) + ';' + #13#10 +
            '  ' + AConstName + '_SALT = ''' + ASalt + ''';';
end;

end.
