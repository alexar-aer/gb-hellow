/// Encoding / console helpers (shared, MSWINDOWS-guarded)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uToolsSys;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    SysUtils,
{$IFDEF MSWINDOWS}
    Windows,
{$ENDIF}
    uTypes;

function DosToAnsi(const S: string): string;
function AnsiToDos(const S: string): string;
function FileLineToUI(const S: string; AEnc: TFileEnc): string;
procedure Msg(const S, Val: string);
procedure SetupConsole(CodePage: Cardinal = 1251);

implementation

function DosToAnsi(const S: string): string;
begin
{$IFDEF MSWINDOWS}
    if S <> '' then begin
        SetLength(Result, Length(S));
        OemToCharBuff(PChar(S), PChar(Result), Length(S));
    end else
{$ENDIF}
        Result := S;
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

function FileLineToUI(const S: string; AEnc: TFileEnc): string;
begin
    Result := S;
    case AEnc of
        feOEM: Result := DosToAnsi(S);
        feUTF8: Result := S;
        feANSI: Result := S;
    end;
{$IFDEF FPC}
    /// LCL expects UTF-8: convert ANSI-1251 / OEM result to UTF-8
    if AEnc <> feUTF8 then
        Result := UTF8Encode(WideString(Result));
{$ELSE}
    /// D7 expects ANSI-1251: convert UTF-8 source to ANSI
    if AEnc = feUTF8 then
        Result := AnsiString(UTF8Decode(Result));
{$ENDIF}
end;

procedure Msg(const S, Val: string);
begin
    Write(S + '=');
    WriteLn(Val);
end;

procedure SetupConsole(CodePage: Cardinal);
begin
{$IFDEF MSWINDOWS}
    Windows.SetConsoleOutputCP(CodePage);
    Windows.SetConsoleCP(CodePage);
{$ENDIF}
end;

end.

