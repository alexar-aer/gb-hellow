/// API auth: client password hash, request/response signing (shared)
unit uApi;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    Classes,
    SysUtils,
    IniFiles,
    uConsts,
    uTypes,
    uToolsStr,
    uSrcTools,
    uConfig,
    uHash,
    uPaths;

function SecretsPath: string;
function ApiKey: string;
function ServerKey: string;
function ClientPassHash(const AClient: Int64): string;
procedure SetClientPassword(const AClient: Int64; const APassword:
    string);
function CanonicalQuery(APairs: TStringList): string;
function SignRequest(const APayload, APassHash: string): string;
function CheckRequest(const APayload, ASig, APassHash: string):
    Boolean;
function SignResponse(const ABody: string): string;
function CheckResponse(const ABody, ASig: string): Boolean;

implementation

function InternalSecretsPath: string;
var
    dir                  : string;
    i                    : Integer;
begin
    /// –учной поиск файла secrets.ini
    Result := AbsPath(C_SECRETS_FILE, Config.PathBase); /// uPaths
    if FileExists(Result) then Exit;
    /// подъЄм вверх из рабочей папки до трЄх уровней
    dir := Config.PathBase;
    for i := 1 to 3 do begin
        dir := AbsPath('..', dir);
        Result := dir + '_SECRETS' + DirSep +
            'secrets.ini';
        if FileExists(Result) then Exit;
    end;
    Result := ''; /// не найден: ApiKey='' > подписи отключены
end;

function SecretsPath: string;
begin
    Result := GetEnvironmentVariable('AMWAY_SECRETS');  /// приоритет Ч переменна€ окружени€
    if Result = '' then Result := C_SECRETS_FILE;
    if (Pos(':', Result) = 0) and (Copy(Result, 1, 2) <> '\\') then
        Result := AbsPath(Result, Config.PathBase);  /// '..\_SECRETS\...' -> полный путь
    if not FileExists(Result) then Result := InternalSecretsPath;
end;

function ApiKey: string;
var
    ini                  : TIniFile;
begin
    Result := '';
    if not FileExists(SecretsPath) then Exit;
    ini := TIniFile.Create(SecretsPath);
    try
        Result := ini.ReadString('Server', 'ApiKey', '');
    finally
        ini.Free;
    end;
end;

function ServerKey: string;
begin
    Result := C_APP_VERSION + '|' + ApiKey;
end;

function Sect(const AClient: Int64): string;
begin
    Result := LZ(AClient, C_CLIENT_DIGITS);
end;

function ClientPassHash(const AClient: Int64): string;
var
    ini                  : TIniFile;
begin
    Result := '';
    if not FileExists(SecretsPath) then Exit;
    ini := TIniFile.Create(SecretsPath);
    try
        Result := ini.ReadString(Sect(AClient), 'PassHash', '');
    finally
        ini.Free;
    end;
end;

procedure SetClientPassword(const AClient: Int64; const APassword:
    string);
var
    ini                  : TIniFile;
    salt                 : string;
begin
    salt := Sha256Hex(IntToStr(AClient) + '|' + DateTimeToStr(Now) +
        '|' + IntToStr(Random(MaxInt)));
    ini := TIniFile.Create(SecretsPath);
    try
        ini.WriteString(Sect(AClient), 'Salt', salt);
        ini.WriteString(Sect(AClient), 'PassHash', Sha256Hex(salt + '|'
            + APassword));
    finally
        ini.Free;
    end;
end;

/// сортировка по ключу, без sig Ч одинакова€ на клиенте и сервере

function CanonicalQuery(APairs: TStringList): string;
var
    sl                   : TStringList;
    i                    : Integer;
    nm                   : string;
begin
    sl := TStringList.Create;
    try
        sl.Sorted := True;
        sl.CaseSensitive := False;
        sl.Duplicates := dupIgnore;
        for i := 0 to APairs.Count - 1 do begin
            nm := LowerCase(APairs.Names[i]);
            if (nm = '') or (nm = 'sig') then Continue;
            sl.Add(nm + '=' + APairs.ValueFromIndex[i]);
        end;
        Result := '';
        for i := 0 to sl.Count - 1 do begin
            if i > 0 then Result := Result + '&';
            Result := Result + sl[i];
        end;
    finally
        sl.Free;
    end;
end;

function SignRequest(const APayload, APassHash: string): string;
begin
    Result := HmacSha256Hex(APayload, APassHash);
end;

function CheckRequest(const APayload, ASig, APassHash: string):
    Boolean;
begin
    Result := (APassHash <> '') and (ASig <> '') and
        SameText(SignRequest(APayload, APassHash), ASig);
end;

function SignResponse(const ABody: string): string;
begin
    Result := HmacSha256Hex(ABody, ServerKey);
end;

function CheckResponse(const ABody, ASig: string): Boolean;
begin
    Result := (ASig <> '') and SameText(SignResponse(ABody), ASig);
end;

end.

