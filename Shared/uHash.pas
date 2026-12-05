/// Hashing: FNV-1a for cache, SHA-256/HMAC for API (shared)
unit uHash;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
{$Q-}{$R-}   /// SHA-256 требует арифметику по модулю 2^32
interface
uses
    Classes, SysUtils;

type
    TByteArr = array of Byte;
    TSha256 = array[0..31] of Byte;

function Utf8Bytes(const S: string): TByteArr;
function Hash32(const S: string): Cardinal;
function HashHex(const S: string): string;
procedure Sha256Bytes(const B: TByteArr; out D: TSha256);
function Sha256Hex(const S: string): string;
function HmacSha256Hex(const AData, AKey: string): string;

implementation

const
    C_K: array[0..63] of Cardinal = (
        $428a2f98, $71374491, $b5c0fbcf, $e9b5dba5, $3956c25b, $59f111f1, $923f82a4, $ab1c5ed5,
        $d807aa98, $12835b01, $243185be, $550c7dc3, $72be5d74, $80deb1fe, $9bdc06a7, $c19bf174,
        $e49b69c1, $efbe4786, $0fc19dc6, $240ca1cc, $2de92c6f, $4a7484aa, $5cb0a9dc, $76f988da,
        $983e5152, $a831c66d, $b00327c8, $bf597fc7, $c6e00bf3, $d5a79147, $06ca6351, $14292967,
        $27b70a85, $2e1b2138, $4d2c6dfc, $53380d13, $650a7354, $766a0abb, $81c2c92e, $92722c85,
        $a2bfe8a1, $a81a664b, $c24b8b70, $c76c51a3, $d192e819, $d6990624, $f40e3585, $106aa070,
        $19a4c116, $1e376c08, $2748774c, $34b0bcb5, $391c0cb3, $4ed8aa4a, $5b9cca4f, $682e6ff3,
        $748f82ee, $78a5636f, $84c87814, $8cc70208, $90befffa, $a4506ceb, $bef9a3f7, $c67178f2);

function Utf8Bytes(const S: string): TByteArr;
var
    src                  : string;
    i                    : Integer;
begin
{$IFDEF FPC}
    src := S;                          /// LCL/FPC строки уже UTF-8
{$ELSE}
    src := UTF8Encode(WideString(S));  /// D7: ANSI -> UTF-8
{$ENDIF}
    SetLength(Result, Length(src));
    for i := 1 to Length(src) do Result[i - 1] := Byte(Ord(src[i]));
end;

function Hash32(const S: string): Cardinal;
var
    b                    : TByteArr;
    i                    : Integer;
begin
    Result := 2166136261;
    b := Utf8Bytes(S);
    for i := 0 to High(b) do begin
        Result := Result xor b[i];
        Result := Result * 16777619;
    end;
end;

function HashHex(const S: string): string;
begin
    Result := IntToHex(Hash32(S), 8);
end;

function RotR(X: Cardinal; N: Byte): Cardinal;
begin
    Result := (X shr N) or (X shl (32 - N));
end;

procedure Sha256Bytes(const B: TByteArr; out D: TSha256);
var
    H                    : array[0..7] of Cardinal;
    W                    : array[0..63] of Cardinal;
    msg                  : TByteArr;
    i, j, n, blocks, bl  : Integer;
    a, b1, c, d1, e, f, g, h1, t1, t2, s0, s1, mj, ch: Cardinal;
begin
    H[0] := $6a09e667; H[1] := $bb67ae85; H[2] := $3c6ef372; H[3] := $a54ff53a;
    H[4] := $510e527f; H[5] := $9b05688c; H[6] := $1f83d9ab; H[7] := $5be0cd19;
    n := Length(B);
    blocks := (n + 9 + 63) div 64;
    SetLength(msg, blocks * 64);
    for i := 0 to n - 1 do msg[i] := B[i];
    msg[n] := $80;
    bl := n * 8;
    for i := 0 to 7 do msg[blocks * 64 - 1 - i] := Byte(bl shr (8 * i));
    for j := 0 to blocks - 1 do begin
        for i := 0 to 15 do
            W[i] := (Cardinal(msg[j * 64 + i * 4]) shl 24) or
                (Cardinal(msg[j * 64 + i * 4 + 1]) shl 16) or
                (Cardinal(msg[j * 64 + i * 4 + 2]) shl 8) or
                Cardinal(msg[j * 64 + i * 4 + 3]);
        for i := 16 to 63 do begin
            s0 := RotR(W[i - 15], 7) xor RotR(W[i - 15], 18) xor (W[i - 15] shr 3);
            s1 := RotR(W[i - 2], 17) xor RotR(W[i - 2], 19) xor (W[i - 2] shr 10);
            W[i] := W[i - 16] + s0 + W[i - 7] + s1;
        end;
        a := H[0]; b1 := H[1]; c := H[2]; d1 := H[3];
        e := H[4]; f := H[5]; g := H[6]; h1 := H[7];
        for i := 0 to 63 do begin
            s1 := RotR(e, 6) xor RotR(e, 11) xor RotR(e, 25);
            ch := (e and f) xor ((not e) and g);
            t1 := h1 + s1 + ch + C_K[i] + W[i];
            s0 := RotR(a, 2) xor RotR(a, 13) xor RotR(a, 22);
            mj := (a and b1) xor (a and c) xor (b1 and c);
            t2 := s0 + mj;
            h1 := g; g := f; f := e; e := d1 + t1;
            d1 := c; c := b1; b1 := a; a := t1 + t2;
        end;
        H[0] := H[0] + a;  H[1] := H[1] + b1; H[2] := H[2] + c;  H[3] := H[3] + d1;
        H[4] := H[4] + e;  H[5] := H[5] + f;  H[6] := H[6] + g;  H[7] := H[7] + h1;
    end;
    for i := 0 to 7 do begin
        D[i * 4] := Byte(H[i] shr 24);
        D[i * 4 + 1] := Byte(H[i] shr 16);
        D[i * 4 + 2] := Byte(H[i] shr 8);
        D[i * 4 + 3] := Byte(H[i]);
    end;
end;

function DigestHex(const D: TSha256): string;
var
    i                    : Integer;
begin
    Result := '';
    for i := 0 to 31 do Result := Result + IntToHex(D[i], 2);
end;

function Sha256Hex(const S: string): string;
var
    D                    : TSha256;
begin
    Sha256Bytes(Utf8Bytes(S), D);
    Result := DigestHex(D);
end;

function HmacSha256Hex(const AData, AKey: string): string;
var
    kb, key, ip, op, inner, outer: TByteArr;
    D                    : TSha256;
    i, n                 : Integer;
begin
    kb := Utf8Bytes(AKey);
    SetLength(key, 64);
    if Length(kb) > 64 then begin
        Sha256Bytes(kb, D);
        for i := 0 to 31 do key[i] := D[i];
    end else
        for i := 0 to High(kb) do key[i] := kb[i];
    SetLength(ip, 64);
    SetLength(op, 64);
    for i := 0 to 63 do begin
        ip[i] := key[i] xor $36;
        op[i] := key[i] xor $5C;
    end;
    kb := Utf8Bytes(AData);
    n := Length(kb);
    SetLength(inner, 64 + n);
    for i := 0 to 63 do inner[i] := ip[i];
    for i := 0 to n - 1 do inner[64 + i] := kb[i];
    Sha256Bytes(inner, D);
    SetLength(outer, 96);
    for i := 0 to 63 do outer[i] := op[i];
    for i := 0 to 31 do outer[64 + i] := D[i];
    Sha256Bytes(outer, D);
    Result := DigestHex(D);
end;

end.
