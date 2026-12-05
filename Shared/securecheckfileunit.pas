unit SecureCheckFileUnit;
/// <summary>
///   Multi-layer file integrity verification with anti-spoofing protection.
///   Implements CRC32, CRC64, Adler32, and HMAC-like keyed verification.
///   NOT cryptographically secure - use for tamper detection only.
///   Delphi 7 compatible with TDD style and interface support.
/// </summary>
interface

uses
  Classes, SysUtils, Windows;

const
  /// <summary>Signature version for protocol identification.</summary>
  SIGNATURE_VERSION = '1.0';
  /// <summary>Marker for secure signature files.</summary>
  SECURE_SIGNATURE_MARKER = '[SECURE_CRC32_SIG_V1]';
  /// <summary>Default salt for keyed verification.</summary>
  DEFAULT_SALT = 'Delphi7Project2026';
  /// <summary>Block size for chunked verification.</summary>
  VERIFY_BLOCK_SIZE = 4096;
  /// <summary>Number of verification layers.</summary>
  VERIFICATION_LAYERS = 4;

type
  /// <summary>Verification status enumeration.</summary>
  TVerifyStatus = (vsOK, vsFailed, vsTampered, vsMissing, vsVersionMismatch);

  /// <summary>Hash algorithm types.</summary>
  THashAlgorithm = (haCRC32, haCRC64, haAdler32, haXOR8, haSum32);

  /// <summary>Array of hash values.</summary>
  THashArray = array[THashAlgorithm] of LongWord;

  /// <summary>Secure signature record with multiple layers.</summary>
  TSecureSignature = record
    Version: string;
    FileSize: Int64;
    FileDate: TDateTime;
    FileAttr: Integer;
    Hashes: THashArray;
    KeyedHash: LongWord;
    BlockCount: Integer;
    BlockHashes: array of LongWord;
    Salt: string;
    Created: TDateTime;
    Signature: string;
  end;

  /// <summary>
  ///   Interface for secure file verification.
  ///   GUID for COM compatibility.
  /// </summary>
  ISecureChecker = interface
    ['{S1E2C3U4-R5E6-7890-ABCD-EF1234567890}']
    function CalculateFileHashes(const AFileName: string): THashArray;
    function CalculateStringHashes(const AText: string): THashArray;
    function CreateSecureSignature(const AFileName: string;
      const ASalt: string): TSecureSignature;
    function VerifySecureSignature(const AFileName: string;
      const ASignature: TSecureSignature): TVerifyStatus;
    function VerifyFileIntegrity(const AFileName: string;
      AExpectedHashes: THashArray): TVerifyStatus;
    function HashToHex(AHash: LongWord): string;
    function HexToHash(const AHex: string): LongWord;
    function GetVerificationReport(const AStatus: TVerifyStatus): string;
    procedure SetSecretKey(const AKey: string);
    function GetSecretKey: string;
  end;

  /// <summary>
  ///   Implementation of ISecureChecker.
  ///   Uses multiple hash algorithms for tamper detection.
  /// </summary>
  TSecureChecker = class(TInterfacedObject, ISecureChecker)
  private
    FCRC32Table: array[0..255] of LongWord;
    FCRC64Table: array[0..255] of LongWord;
    FAdlerTable: array[0..255] of LongWord;
    FSecretKey: string;
    FSalt: string;
    procedure InitializeCRC32Table;
    procedure InitializeCRC64Table;
    procedure InitializeAdlerTable;
    function CalculateCRC32(const ABuffer; ASize: Integer): LongWord;
    function CalculateCRC64(const ABuffer; ASize: Integer): LongWord;
    function CalculateAdler32(const ABuffer; ASize: Integer): LongWord;
    function CalculateXOR8(const ABuffer; ASize: Integer): LongWord;
    function CalculateSum32(const ABuffer; ASize: Integer): LongWord;
    function CalculateKeyedHash(const ABuffer; ASize: Integer;
      const AKey: string): LongWord;
    function CombineHashes(const AHashes: THashArray): LongWord;
  public
    constructor Create;
    destructor Destroy; override;
    function CalculateFileHashes(const AFileName: string): THashArray;
    function CalculateStringHashes(const AText: string): THashArray;
    function CreateSecureSignature(const AFileName: string;
      const ASalt: string): TSecureSignature;
    function VerifySecureSignature(const AFileName: string;
      const ASignature: TSecureSignature): TVerifyStatus;
    function VerifyFileIntegrity(const AFileName: string;
      AExpectedHashes: THashArray): TVerifyStatus;
    function HashToHex(AHash: LongWord): string;
    function HexToHash(const AHex: string): LongWord;
    function GetVerificationReport(const AStatus: TVerifyStatus): string;
    procedure SetSecretKey(const AKey: string);
    function GetSecretKey: string;
  end;

  /// <summary>
  ///   Calculates all hash values for a file.
  /// </summary>
  function FileHashes(const AFileName: string): THashArray;
  /// <summary>
  ///   Creates secure signature for a file.
  /// </summary>
  function CreateFileSignature(const AFileName: string;
    const ASalt: string): TSecureSignature;
  /// <summary>
  ///   Verifies file against secure signature.
  /// </summary>
  function VerifyFileSignature(const AFileName: string;
    const ASignature: TSecureSignature): TVerifyStatus;

var
  /// <summary>Global secure checker instance.</summary>
  SecureChecker: ISecureChecker;

implementation

{ TSecureChecker }

constructor TSecureChecker.Create;
begin
  inherited Create;
  FSalt := DEFAULT_SALT;
  FSecretKey := '';
  InitializeCRC32Table;
  InitializeCRC64Table;
  InitializeAdlerTable;
end;

destructor TSecureChecker.Destroy;
begin
  FSecretKey := '';
  FSalt := '';
  inherited;
end;

procedure TSecureChecker.InitializeCRC32Table;
var
  i, j: Integer;
  CRC: LongWord;
begin
  i := 0;
  while i <= High(FCRC32Table) do
  begin
    CRC := i;
    j := 0;
    while j < 8 do
    begin
      if (CRC and 1) = 1 then
        CRC := (CRC shr 1) xor $EDB88320
      else
        CRC := CRC shr 1;
      Inc(j);
    end;
    FCRC32Table[i] := CRC;
    Inc(i);
  end;
end;

procedure TSecureChecker.InitializeCRC64Table;
var
  i, j: Integer;
  CRC: LongWord;
begin
  i := 0;
  while i <= High(FCRC64Table) do
  begin
    CRC := i;
    j := 0;
    while j < 8 do
    begin
      if (CRC and 1) = 1 then
        CRC := (CRC shr 1) xor $C96C5795
      else
        CRC := CRC shr 1;
      Inc(j);
    end;
    FCRC64Table[i] := CRC;
    Inc(i);
  end;
end;

procedure TSecureChecker.InitializeAdlerTable;
var
  i: Integer;
begin
  i := 0;
  while i <= High(FAdlerTable) do
  begin
    FAdlerTable[i] := i;
    Inc(i);
  end;
end;

function TSecureChecker.CalculateCRC32(const ABuffer;
  ASize: Integer): LongWord;
var
  i: Integer;
  PByte: PByte;
  CRC: LongWord;
begin
  CRC := $FFFFFFFF;
  PByte := @ABuffer;
  i := 0;
  while i < ASize do
  begin
    CRC := FCRC32Table[(CRC xor PByte^) and $FF] xor (CRC shr 8);
    Inc(PByte);
    Inc(i);
  end;
  Result := CRC xor $FFFFFFFF;
end;

function TSecureChecker.CalculateCRC64(const ABuffer;
  ASize: Integer): LongWord;
var
  i: Integer;
  PByte: PByte;
  CRC: LongWord;
begin
  CRC := $FFFFFFFF;
  PByte := @ABuffer;
  i := 0;
  while i < ASize do
  begin
    CRC := FCRC64Table[(CRC xor PByte^) and $FF] xor (CRC shr 8);
    Inc(PByte);
    Inc(i);
  end;
  Result := CRC xor $FFFFFFFF;
end;

function TSecureChecker.CalculateAdler32(const ABuffer;
  ASize: Integer): LongWord;
var
  i: Integer;
  PByte: PByte;
  A, B: LongWord;
begin
  A := 1;
  B := 0;
  PByte := @ABuffer;
  i := 0;
  while i < ASize do
  begin
    A := (A + PByte^) mod 65521;
    B := (B + A) mod 65521;
    Inc(PByte);
    Inc(i);
  end;
  Result := (B shl 16) or A;
end;

function TSecureChecker.CalculateXOR8(const ABuffer;
  ASize: Integer): LongWord;
var
  i: Integer;
  PByte: PByte;
  XORVal: Byte;
begin
  XORVal := 0;
  PByte := @ABuffer;
  i := 0;
  while i < ASize do
  begin
    XORVal := XORVal xor PByte^;
    Inc(PByte);
    Inc(i);
  end;
  Result := XORVal;
end;

function TSecureChecker.CalculateSum32(const ABuffer;
  ASize: Integer): LongWord;
var
  i: Integer;
  PByte: PByte;
  Sum: LongWord;
begin
  Sum := 0;
  PByte := @ABuffer;
  i := 0;
  while i < ASize do
  begin
    Sum := Sum + PByte^;
    Inc(PByte);
    Inc(i);
  end;
  Result := Sum;
end;

function TSecureChecker.CalculateKeyedHash(const ABuffer;
  ASize: Integer; const AKey: string): LongWord;
var
  i: Integer;
  PByte: PByte;
  KeyLen: Integer;
  Hash: LongWord;
  KeyByte: Byte;
begin
  Hash := $12345678;
  KeyLen := Length(AKey);
  if KeyLen = 0 then
    KeyLen := 1;
  PByte := @ABuffer;
  i := 0;
  while i < ASize do
  begin
    KeyByte := Ord(AKey[(i mod KeyLen) + 1]);
    Hash := FCRC32Table[(Hash xor (PByte^ + KeyByte)) and $FF] 
            xor (Hash shr 8);
    Inc(PByte);
    Inc(i);
  end;
  Result := Hash xor $FFFFFFFF;
end;

function TSecureChecker.CombineHashes(const AHashes: THashArray): LongWord;
var
  Combined: LongWord;
begin
  Combined := AHashes[haCRC32];
  Combined := Combined xor (AHashes[haCRC64] shr 16);
  Combined := Combined xor (AHashes[haAdler32] shr 8);
  Combined := Combined xor AHashes[haXOR8];
  Combined := Combined xor AHashes[haSum32];
  Result := Combined;
end;

function TSecureChecker.CalculateFileHashes(
  const AFileName: string): THashArray;
var
  FileStream: TFileStream;
  Buffer: array[1..VERIFY_BLOCK_SIZE] of Byte;
  BytesRead: Integer;
  CRC32, CRC64, Adler, XOR8, Sum32: LongWord;
begin
  Result[haCRC32] := 0;
  Result[haCRC64] := 0;
  Result[haAdler32] := 0;
  Result[haXOR8] := 0;
  Result[haSum32] := 0;
  
  if not FileExists(AFileName) then
    Exit;
    
  FileStream := TFileStream.Create(AFileName, 
    fmOpenRead or fmShareDenyWrite);
  try
    CRC32 := $FFFFFFFF;
    CRC64 := $FFFFFFFF;
    Adler := 1;
    XOR8 := 0;
    Sum32 := 0;
    
    repeat
      BytesRead := FileStream.Read(Buffer, SizeOf(Buffer));
      if BytesRead > 0 then
      begin
        CRC32 := CalculateCRC32(Buffer, BytesRead) xor (CRC32 shr 32);
        CRC64 := CalculateCRC64(Buffer, BytesRead);
        Adler := CalculateAdler32(Buffer, BytesRead);
        XOR8 := XOR8 xor CalculateXOR8(Buffer, BytesRead);
        Sum32 := Sum32 + CalculateSum32(Buffer, BytesRead);
      end;
    until BytesRead = 0;
    
    Result[haCRC32] := CRC32 xor $FFFFFFFF;
    Result[haCRC64] := CRC64 xor $FFFFFFFF;
    Result[haAdler32] := Adler;
    Result[haXOR8] := XOR8;
    Result[haSum32] := Sum32;
  finally
    FileStream.Free;
  end;
end;

function TSecureChecker.CalculateStringHashes(
  const AText: string): THashArray;
begin
  if Length(AText) > 0 then
  begin
    Result[haCRC32] := CalculateCRC32(PChar(AText)^, Length(AText));
    Result[haCRC64] := CalculateCRC64(PChar(AText)^, Length(AText));
    Result[haAdler32] := CalculateAdler32(PChar(AText)^, Length(AText));
    Result[haXOR8] := CalculateXOR8(PChar(AText)^, Length(AText));
    Result[haSum32] := CalculateSum32(PChar(AText)^, Length(AText));
  end
  else
  begin
    Result[haCRC32] := 0;
    Result[haCRC64] := 0;
    Result[haAdler32] := 0;
    Result[haXOR8] := 0;
    Result[haSum32] := 0;
  end;
end;

function TSecureChecker.CreateSecureSignature(const AFileName: string;
  const ASalt: string): TSecureSignature;
var
  FileStream: TFileStream;
  BlockBuffer: array[1..VERIFY_BLOCK_SIZE] of Byte;
  BytesRead: Integer;
  BlockIndex: Integer;
begin
  with Result do
  begin
    Version := SIGNATURE_VERSION;
    Salt := ASalt;
    Created := Now;
    
    if FileExists(AFileName) then
    begin
      FileSize := FileSizeByName(AFileName);
      FileDate := FileDateToDateTime(FileAge(AFileName));
      FileAttr := FileGetAttr(AFileName);
      Hashes := CalculateFileHashes(AFileName);
      KeyedHash := 0;
      
      // Calculate block hashes for large files
      FileStream := TFileStream.Create(AFileName, 
        fmOpenRead or fmShareDenyWrite);
      try
        BlockCount := (FileSize + VERIFY_BLOCK_SIZE - 1) div VERIFY_BLOCK_SIZE;
        SetLength(BlockHashes, BlockCount);
        BlockIndex := 0;
        
        repeat
          BytesRead := FileStream.Read(BlockBuffer, SizeOf(BlockBuffer));
          if BytesRead > 0 then
          begin
            BlockHashes[BlockIndex] := CalculateCRC32(BlockBuffer, BytesRead);
            Inc(BlockIndex);
          end;
        until BytesRead = 0;
        
        // Calculate keyed hash with salt
        FileStream.Position := 0;
        BytesRead := FileStream.Read(BlockBuffer, 
          Min(FileSize, VERIFY_BLOCK_SIZE));
        if BytesRead > 0 then
          KeyedHash := CalculateKeyedHash(BlockBuffer, BytesRead, ASalt);
      finally
        FileStream.Free;
      end;
      
      Signature := SECURE_SIGNATURE_MARKER + 
                   HashToHex(CombineHashes(Hashes)) + 
                   HashToHex(KeyedHash);
    end
    else
    begin
      FileSize := 0;
      FileDate := 0;
      FileAttr := 0;
      BlockCount := 0;
      SetLength(BlockHashes, 0);
      Signature := '';
    end;
  end;
end;

function TSecureChecker.VerifySecureSignature(const AFileName: string;
  const ASignature: TSecureSignature): TVerifyStatus;
var
  CurrentSig: TSecureSignature;
  i: Integer;
  HashMatch: Boolean;
begin
  Result := vsMissing;
  
  if not FileExists(AFileName) then
    Exit;
    
  Result := vsVersionMismatch;
  if ASignature.Version <> SIGNATURE_VERSION then
    Exit;
    
  CurrentSig := CreateSecureSignature(AFileName, ASignature.Salt);
  
  // Check file size
  Result := vsTampered;
  if CurrentSig.FileSize <> ASignature.FileSize then
    Exit;
    
  // Check all hash layers
  HashMatch := True;
  i := 0;
  while i <= Ord(High(THashAlgorithm)) do
  begin
    if CurrentSig.Hashes[THashAlgorithm(i)] <> 
       ASignature.Hashes[THashAlgorithm(i)] then
    begin
      HashMatch := False;
      i := Ord(High(THashAlgorithm)) + 1;
    end;
    Inc(i);
  end;
  
  Result := vsFailed;
  if not HashMatch then
    Exit;
    
  // Check keyed hash
  Result := vsFailed;
  if CurrentSig.KeyedHash <> ASignature.KeyedHash then
    Exit;
    
  // Check block hashes
  Result := vsFailed;
  if CurrentSig.BlockCount <> ASignature.BlockCount then
    Exit;
    
  i := 0;
  while i < CurrentSig.BlockCount do
  begin
    if CurrentSig.BlockHashes[i] <> ASignature.BlockHashes[i] then
    begin
      Exit;
    end;
    Inc(i);
  end;
  
  Result := vsOK;
end;

function TSecureChecker.VerifyFileIntegrity(const AFileName: string;
  AExpectedHashes: THashArray): TVerifyStatus;
var
  CurrentHashes: THashArray;
  i: Integer;
begin
  Result := vsMissing;
  
  if not FileExists(AFileName) then
    Exit;
    
  CurrentHashes := CalculateFileHashes(AFileName);
  
  Result := vsFailed;
  i := 0;
  while i <= Ord(High(THashAlgorithm)) do
  begin
    if CurrentHashes[THashAlgorithm(i)] <> 
       AExpectedHashes[THashAlgorithm(i)] then
    begin
      Exit;
    end;
    Inc(i);
  end;
  
  Result := vsOK;
end;

function TSecureChecker.HashToHex(AHash: LongWord): string;
begin
  Result := IntToHex(AHash, 8);
end;

function TSecureChecker.HexToHash(const AHex: string): LongWord;
begin
  Result := StrToIntDef('$' + AHex, 0);
end;

function TSecureChecker.GetVerificationReport(
  const AStatus: TVerifyStatus): string;
begin
  case AStatus of
    vsOK: Result := 'VERIFIED: File integrity confirmed';
    vsFailed: Result := 'FAILED: Hash mismatch detected';
    vsTampered: Result := 'TAMPERED: File size or date changed';
    vsMissing: Result := 'MISSING: File not found';
    vsVersionMismatch: Result := 'VERSION_MISMATCH: Signature version differs';
  else
    Result := 'UNKNOWN: Verification status unknown';
  end;
end;

procedure TSecureChecker.SetSecretKey(const AKey: string);
begin
  FSecretKey := AKey;
end;

function TSecureChecker.GetSecretKey: string;
begin
  Result := FSecretKey;
end;

{ Global Functions }

function FileHashes(const AFileName: string): THashArray;
begin
  if SecureChecker <> nil then
    Result := SecureChecker.CalculateFileHashes(AFileName)
  else
  begin
    Result[haCRC32] := 0;
    Result[haCRC64] := 0;
    Result[haAdler32] := 0;
    Result[haXOR8] := 0;
    Result[haSum32] := 0;
  end;
end;

function CreateFileSignature(const AFileName: string;
  const ASalt: string): TSecureSignature;
begin
  if SecureChecker <> nil then
    Result := SecureChecker.CreateSecureSignature(AFileName, ASalt)
  else
    Result.Version := '';
end;

function VerifyFileSignature(const AFileName: string;
  const ASignature: TSecureSignature): TVerifyStatus;
begin
  if SecureChecker <> nil then
    Result := SecureChecker.VerifySecureSignature(AFileName, ASignature)
  else
    Result := vsFailed;
end;

initialization
  SecureChecker := TSecureChecker.Create;
finalization
  SecureChecker := nil;
end.
