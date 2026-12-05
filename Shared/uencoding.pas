/// Encoding detection + conversion to ANSI-1251 (shared)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uEncoding;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}

interface

uses
    Classes,
    SysUtils,
{$IFDEF MSWINDOWS}
    Windows,
{$ENDIF}
    uSrcTypes;

function LoadRaw(const AFileName: string): TByteArray;
function DetectEncoding(const B: TByteArray): TEncKind;
function WideToCP1251(const W: widestring; out ALosses: integer):
    string;
function Utf8ToWide(const S: string): widestring;
function ToCP1251(const B: TByteArray; AEnc: TEncKind; out ALosses:
    integer): string;
function AnsiOut(const S: string): string;  /// UTF-8 литерал -> CP1251

function DosToAnsi(const S: string): string;
function AnsiToDos(const S: string): string;
function FileLineToUI(const S: string; AEnc: TEncKind): string;
procedure Msg(const S, Val: string);
procedure SetupConsole(CodePage: cardinal = 1251);

implementation

const
    C_OEM                : array[$80..$FF] of word = ( /// OEM-866 $80..$FF -> Unicode
        $0410, $0411, $0412, $0413, $0414, $0415, $0416, $0417,
        $0418, $0419, $041A, $041B, $041C, $041D, $041E, $041F,
        $0420, $0421, $0422, $0423, $0424, $0425, $0426, $0427,
        $0428, $0429, $042A, $042B, $042C, $042D, $042E, $042F,
        $0430, $0431, $0432, $0433, $0434, $0435, $0436, $0437,
        $0438, $0439, $043A, $043B, $043C, $043D, $043E, $043F,
        $2591, $2592, $2593, $2502, $2524, $2561, $2562, $2556,
        $2555, $2563, $2551, $2557, $255D, $255C, $255B, $2510,
        $2514, $2534, $252C, $251C, $2500, $253C, $255E, $255F,
        $255A, $2554, $2569, $2566, $2560, $2550, $256C, $2567,
        $2568, $2564, $2565, $2559, $2558, $2552, $2553, $256B,
        $256A, $2518, $250C, $2588, $2584, $258C, $2590, $2580,
        $0440, $0441, $0442, $0443, $0444, $0445, $0446, $0447,
        $0448, $0449, $044A, $044B, $044C, $044D, $044E, $044F,
        $0401, $0451, $0404, $0454, $0407, $0457, $040E, $045E,
        $00B0, $2219, $00B7, $221A, $2116, $00A4, $25A0, $00A0);

function UniTo1251(W: word): integer;
begin
    if W <= $7F then Result := W else
        case W of
            $0410..$043F: Result := $C0 + (W - $0410);
            $0440..$044F: Result := $F0 + (W - $0440);
            $0401: Result := $A8;
            $0451: Result := $B8;
            $0402: Result := $80;
            $0403: Result := $81;
            $0404: Result := $AA;
            $0405: Result := $BD;
            $0406: Result := $B2;
            $0407: Result := $AF;
            $0408: Result := $A3;
            $0409: Result := $8A;
            $040A: Result := $8C;
            $040B: Result := $8E;
            $040C: Result := $8D;
            $040E: Result := $A1;
            $040F: Result := $8F;
            $0452: Result := $90;
            $0453: Result := $83;
            $0454: Result := $BA;
            $0455: Result := $BE;
            $0456: Result := $B3;
            $0457: Result := $BF;
            $0458: Result := $BC;
            $0459: Result := $9A;
            $045A: Result := $9C;
            $045B: Result := $9E;
            $045C: Result := $9D;
            $045E: Result := $A2;
            $045F: Result := $9F;
            $0490: Result := $A5;
            $0491: Result := $B4;
            $2116: Result := $B9;
            $20AC: Result := $88;
            $2026: Result := $85;
            $2020: Result := $86;
            $2021: Result := $87;
            $2030: Result := $89;
            $2039: Result := $8B;
            $203A: Result := $9B;
            $2018: Result := $91;
            $2019: Result := $92;
            $201C: Result := $93;
            $201D: Result := $94;
            $201E: Result := $84;
            $2022: Result := $95;
            $2013: Result := $96;
            $2014: Result := $97;
            $2122: Result := $99;
            $2219: Result := $B7;
            $00A0: Result := $A0;
            $00A4: Result := $A4;
            $00A6: Result := $A6;
            $00A7: Result := $A7;
            $00A9: Result := $A9;
            $00AB: Result := $AB;
            $00AC: Result := $AC;
            $00AD: Result := $AD;
            $00AE: Result := $AE;
            $00B0: Result := $B0;
            $00B1: Result := $B1;
            $00B5: Result := $B5;
            $00B6: Result := $B6;
            $00B7: Result := $B7;
            $00BB: Result := $BB;
            /// псевдографика -> ASCII, чтобы рамки не терялись
            $2500, $2501: Result := Ord('-');
            $2502, $2503, $2551: Result := Ord('|');
            $2550: Result := Ord('=');
            $250C, $2510, $2514, $2518, $251C, $2524, $252C, $2534,
                $253C,
                $2554, $2557, $255A, $255D, $2560, $2563, $2566,
                $2569, $256C:
                Result := Ord('+');
            $2588, $2584, $2580, $258C, $2590, $25A0: Result :=
                Ord('#');
            $2591, $2592, $2593: Result := Ord(':');
            else
                Result := -1;
        end;
end;

function WideToCP1251(const W: widestring; out ALosses: integer):
    string;
var
    i, c                 : integer;
begin
    ALosses := 0;
    SetLength(Result, Length(W));
    for i := 1 to Length(W) do begin
        c := UniTo1251(Ord(W[i]));
        if c < 0 then begin
            c := Ord('?');
            Inc(ALosses);
        end;
        Result[i] := char(c);
    end;
end;

function Utf8ToWide(const S: string): widestring;
var
    i, k, j, n, cp       : integer;
    b                    : byte;
    ok                   : boolean;
begin
    SetLength(Result, Length(S));
    k := 0;
    i := 1;
    while i <= Length(S) do begin
        b := Ord(S[i]);
        if b < $80 then begin
            cp := b;
            n := 0;
        end else if (b and $E0) = $C0 then begin
            cp := b and $1F;
            n := 1;
        end else if (b and $F0) = $E0 then begin
            cp := b and $0F;
            n := 2;
        end else if (b and $F8) = $F0 then begin
            cp := b and $07;
            n := 3;
        end else begin
            cp := Ord('?');
            n := 0;
        end;
        ok := (i + n <= Length(S));
        if ok then
            for j := 1 to n do
                if (Ord(S[i + j]) and $C0) <> $80 then ok := False;
        if ok and (n > 0) then begin
            for j := 1 to n do
                cp := (cp shl 6) or (Ord(S[i + j]) and $3F);
            Inc(i, n);
        end else if n > 0 then cp := Ord('?'); //Exclamation mark
        if cp > $FFFF then cp := Ord('?'); //...
        Inc(k);
        Result[k] := widechar(cp);
        Inc(i);
    end;
    SetLength(Result, k);
end;

function LoadRaw(const AFileName: string): TByteArray;
var
    fs                   : TFileStream;
begin
    Result := nil;
    if not FileExists(AFileName) then Exit;
    fs := TFileStream.Create(AFileName, fmOpenRead or
        fmShareDenyWrite);
    try
        SetLength(Result, fs.Size);
        if fs.Size > 0 then fs.ReadBuffer(Result[0], fs.Size);
    finally
        fs.Free;
    end;
end;

function DetectEncoding(const B: TByteArray): TEncKind;
var
    i, j, n, len, hi, c1251, c866, seq: integer;
    ok                   : boolean;
begin
    Result := ekANSI1251;
    n := Length(B);
    if (n >= 3) and (B[0] = $EF) and (B[1] = $BB)
        and (B[2] = $BF) then
        Result := (ekUTF8BOM)
    else if (n >= 2) and (B[0] = $FF) and (B[1] = $FE) then
        Result := (ekUTF16LE)
    else if (n >= 2) and (B[0] = $FE) and (B[1] = $FF) then
        Result := (ekUTF16BE)
    else begin
        ok := True;
        seq := 0;
        i := 0;
        while i < n do begin
            if B[i] < $80 then begin
                Inc(i);
                Continue;
            end;
            if (B[i] and $E0) = $C0 then len := 1
            else if (B[i] and $F0) = $E0 then len := 2
            else if (B[i] and $F8) = $F0 then len := 3
            else begin
                ok := False;
                Break;
            end;
            if i + len >= n then begin
                ok := False;
                Break;
            end;
            for j := 1 to len do
                if (B[i + j] and $C0) <> $80 then ok := False;
            if not ok then Break;
            Inc(seq);
            Inc(i, len + 1);
        end;
        if ok then begin
            if seq > 0 then Result := (ekUTF8)
            else
                Result := (ekASCII);
        end;
        if Result = ekANSI1251 then begin
            hi := 0;
            c1251 := 0;
            c866 := 0;
            for i := 0 to n - 1 do begin
                if B[i] >= $80 then Inc(hi);
                if B[i] >= $C0 then Inc(c1251);
                if (B[i] = $A8) or (B[i] = $B8) then Inc(c1251);
                if (B[i] >= $80) and (B[i] <= $AF) then Inc(c866, 2);
                if (B[i] >= $B0) and (B[i] <= $DF) then Inc(c866);
                if (B[i] = $F0) or (B[i] = $F1) then Inc(c866);
            end;
            if hi = 0 then
                Result := (ekASCII)
            else if c866 > c1251 then
                Result := ekOEM866;
        end;                            //if Result = ekANSI1251;
    end;                                //
end;

function ToCP1251(const B: TByteArray; AEnc: TEncKind; out ALosses:
    integer): string;
var
    i, k, start          : integer;
    W                    : widestring;
    S                    : string;
begin
    ALosses := 0;
    case AEnc of
        ekUTF16LE, ekUTF16BE: begin
                SetLength(W, (Length(B) - 2) div 2);
                for i := 1 to Length(W) do
                    if AEnc = ekUTF16LE then
                        W[i] := widechar(B[2 + (i - 1) * 2] or (B[3 +
                            (i - 1) * 2] shl 8))
                    else
                        W[i] := widechar(B[3 + (i - 1) * 2] or (B[2 +
                            (i - 1) * 2] shl 8));
                Result := WideToCP1251(W, ALosses);
            end;
        ekUTF8, ekUTF8BOM: begin
                start := 0;
                if AEnc = ekUTF8BOM then start := 3;
                SetLength(S, Length(B) - start);
                for i := 1 to Length(S) do
                    S[i] := char(B[start + i - 1]);
                Result := WideToCP1251(Utf8ToWide(S), ALosses);
            end;
        ekOEM866: begin
                SetLength(W, Length(B));
                k := 0;
                for i := 0 to High(B) do begin
                    Inc(k);
                    if B[i] < $80 then W[k] := widechar(B[i])
                    else
                        W[k] := widechar(C_OEM[B[i]]);
                end;
                Result := WideToCP1251(W, ALosses);
            end;
        else begin
                SetLength(Result, Length(B));
                for i := 1 to Length(B) do
                    Result[i] := char(B[i - 1]);
            end;
    end;
end;

function AnsiOut(const S: string): string;
var
    loss                 : integer;
begin
    Result := WideToCP1251(Utf8ToWide(S), loss);
end;

function DosToAnsi(const S: string): string;
var
    i, c                 : integer;
begin
    SetLength(Result, Length(S));
    for i := 1 to Length(S) do
        if Ord(S[i]) < $80 then
            Result[i] := S[i]
        else begin
            c := UniTo1251(C_OEM[Ord(S[i])]);
            if c < 0 then c := Ord('?');
            Result[i] := char(c);
        end;
end;

function AnsiToDos(const S: string): string;
begin
{$IFDEF MSWINDOWS}
    if S <> '' then begin
        SetLength(Result, Length(S));
        CharToOemBuff(PChar(S), PChar(Result), Length(S));
    end else
{$ENDIF}
        Result := S;
end;

function FileLineToUI(const S: string; AEnc: TEncKind): string;
begin
    Result := S;
    case AEnc of
        ekOEM866: Result := DosToAnsi(S);
        else                            // ekUTF8, feANSI: Result := S;
            Result := S;
    end;
{$IFDEF FPC}
    /// LCL expects UTF-8: convert ANSI-1251 / OEM result to UTF-8
    if AEnc <> ekUTF8 then
        Result := UTF8Encode(WideString(Result));
{$ELSE}
    /// D7 expects ANSI-1251: convert UTF-8 source to ANSI
    if AEnc = ekUTF8 then
        Result := ansistring(UTF8Decode(Result));
{$ENDIF}
end;

procedure Msg(const S, Val: string);
begin
    Write(S + '=');
    WriteLn(Val);
end;

procedure SetupConsole(CodePage: cardinal);
begin
{$IFDEF MSWINDOWS}
    Windows.SetConsoleOutputCP(CodePage);
    Windows.SetConsoleCP(CodePage);
{$ENDIF}
end;

end.

