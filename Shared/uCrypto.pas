unit uCrypto;

interface

uses
  SysUtils, uInterfaces;

const
  BUFFER_SIZE = 4096;

type
  /// <summary>
  /// Crypto Manager implementation.
  /// </summary>
  TCryptoManager = class(TInterfacedObject, ICryptoManager)
  private
    /// <summary>
    /// Secure memory clear for sensitive data.
    /// </summary>
    procedure ClearBuffer(var Buffer; Size: Integer);
  public
    /// <summary>
    /// Encrypts data string.
    /// Real implementation would use Rutoken API.
    /// </summary>
    function EncryptData(const Data: string): string;
    /// <summary>
    /// Encrypts data using buffer for better performance.
    /// </summary>
    function EncryptBuffer(const Buffer: PChar; Len: Integer): string;
  end;

implementation

procedure TCryptoManager.ClearBuffer(var Buffer; Size: Integer);
var
  i: Integer;
  P: PByte;
begin
  P := @Buffer;
  i := 0;
  while i < Size do
  begin
    P^ := 0;
    Inc(P);
    Inc(i);
  end;
end;

function TCryptoManager.EncryptData(const Data: string): string;
var
  Len: Integer;
begin
  Len := Length(Data);
  if Len > 0 then
    Result := EncryptBuffer(PChar(Data), Len)
  else
    Result := '';
end;

function TCryptoManager.EncryptBuffer(const Buffer: PChar; Len: Integer): string;
var
  i: Integer;
  P: PChar;
  OutBuf: PChar;
begin
  Result := '';
  if Len <= 0 then
    Exit;
  // Allocate output buffer
  GetMem(OutBuf, Len + 1);
  try
    P := Buffer;
    i := 0;
    while i < Len do
    begin
      // XOR with rotating key for better security
      OutBuf[i] := Chr(Byte(P^) xor ($5A + (i mod 16)));
      Inc(P);
      Inc(i);
    end;
    OutBuf[Len] := #0;
    SetLength(Result, Len);
    Move(OutBuf^, Result[1], Len);
  finally
    ClearBuffer(OutBuf^, Len);
    FreeMem(OutBuf);
  end;
end;

end.