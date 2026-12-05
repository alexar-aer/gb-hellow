unit CheckFileConsts;
/// <summary>
///   Electronic signature constants for library files.
///   Regenerate these values when source files change.
///   Use VerifyLibraryIntegrity() to check file integrity.
/// </summary>
interface

uses
  CheckFileUnit;

const
  /// <summary>Signature marker for all library files.</summary>
  LIB_SIGNATURE_MARKER = '[CRC32_SIG]';
  
  /// <summary>
  ///   Main library file signature.
  ///   Update after each build: CRC32Checker.CalculateFileCRC('Library.dll')
  /// </summary>
  LIB_MAIN_FILE_SIGNATURE = '[CRC32_SIG]00000000';
  LIB_MAIN_FILE_CRC32 = $00000000;
  LIB_MAIN_FILE_SIZE = 0;
  
  /// <summary>
  ///   Configuration file signature.
  ///   Update after config changes: CRC32Checker.CalculateFileCRC('config.ini')
  /// </summary>
  LIB_CONFIG_FILE_SIGNATURE = '[CRC32_SIG]00000000';
  LIB_CONFIG_FILE_CRC32 = $00000000;
  
  /// <summary>
  ///   Data file signature.
  ///   Update after data changes: CRC32Checker.CalculateFileCRC('data.dat')
  /// </summary>
  LIB_DATA_FILE_SIGNATURE = '[CRC32_SIG]00000000';
  LIB_DATA_FILE_CRC32 = $00000000;

  /// <summary>
  ///   Verification result messages.
  /// </summary>
  MSG_INTEGRITY_OK = 'File integrity verified successfully';
  MSG_INTEGRITY_FAIL = 'File integrity check failed - file may be corrupted';
  MSG_INTEGRITY_MISSING = 'File not found';

type
  /// <summary>
  ///   Library file integrity status.
  /// </summary>
  TIntegrityStatus = (isOK, isFailed, isMissing);

  /// <summary>
  ///   Verifies library file integrity against stored signatures.
  /// </summary>
  function VerifyLibraryIntegrity(const AFileName: string;
    AExpectedCRC: TCRC32Hash): TIntegrityStatus;
  /// <summary>
  ///   Generates signature constant for a file.
  ///   Use output in CheckFileConsts.pas CONST section.
  /// </summary>
  function GenerateSignatureConstant(const AFileName: string;
    const AConstName: string): string;

implementation

function VerifyLibraryIntegrity(const AFileName: string;
  AExpectedCRC: TCRC32Hash): TIntegrityStatus;
begin
  if not FileExists(AFileName) then
    Result := isMissing
  else if VerifyFileIntegrity(AFileName, AExpectedCRC) then
    Result := isOK
  else
    Result := isFailed;
end;

function GenerateSignatureConstant(const AFileName: string;
  const AConstName: string): string;
var
  CRC: TCRC32Hash;
  Sig: TElectronicSignature;
begin
  Sig := CRC32Checker.CreateElectronicSignature(AFileName);
  CRC := Sig.CRC32;
  Result := '  ' + AConstName + '_SIGNATURE = ''' + 
            LIB_SIGNATURE_MARKER + CRC32Checker.CRC32ToHex(CRC) + ''';' + #13#10 +
            '  ' + AConstName + '_CRC32 = $' + 
            CRC32Checker.CRC32ToHex(CRC) + ';' + #13#10 +
            '  ' + AConstName + '_SIZE = ' + 
            IntToStr(Sig.FileSize) + ';';
end;

end.
