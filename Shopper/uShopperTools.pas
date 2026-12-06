/// Shopper config + file helpers (paths come from uWebExport)
unit uShopperTools;
interface
uses
    Windows,
    SysUtils,
    Classes,
    IniFiles,
    uWebExport;
type
    TShopperConfig = record
        Ip: string;
        Port: Integer;
        Root: string;
        PricesDir: string;
        ImagesDir: string;
        CartsDir: string;
        CommentsDir: string;
        WebDir: string;
    end;
function AppRoot: string;
function LoadShopperConfig(const ARoot: string): TShopperConfig;
function ReadFileRaw(const APath: string): AnsiString;
procedure WriteFileAtomic(const APath: string; const AData:
    AnsiString);
function FileETag(const APath: string): string;
function DirSignature(const ADir, AMask: string): string;
function SafeId(const S: string): string;
function SafeFile(const S: string): string;
function NowIso: string;
implementation

function AppRoot: string;
begin
    Result := ExtractFilePath(ParamStr(0));
end;

function LoadShopperConfig(const ARoot: string): TShopperConfig;
var
    ini                  : TIniFile;
begin
    Result.Root := ARoot;
    Result.PricesDir := PricesDir; /// ..\prices (готовит AmwayShop)
    Result.ImagesDir := SharedImagesDir; /// ..\AmwayShop\Images
    Result.CartsDir := CartsDir;        /// ..\carts
    Result.CommentsDir := SharedCommentsDir;
    Result.WebDir := ARoot + 'web\';
    ini := TIniFile.Create(ARoot + 'shopper.ini');
    try
        Result.Ip := ini.ReadString('Server', 'IP', '127.0.0.1');
        Result.Port := ini.ReadInteger('Server', 'Port', 3000);
        ini.WriteString('Server', 'IP', Result.Ip);
        ini.WriteInteger('Server', 'Port', Result.Port);
    finally
        ini.Free;
    end;
    ForceDirectories(Result.WebDir);
    ForceDirectories(Result.CartsDir);
end;

function ReadFileRaw(const APath: string): AnsiString;
var
    fs                   : TFileStream;
begin
    Result := '';
    if not FileExists(APath) then Exit;
    fs := TFileStream.Create(APath, fmOpenRead or fmShareDenyNone);
    try
        if fs.Size > 0 then begin
            SetLength(Result, fs.Size);
            fs.ReadBuffer(Result[1], fs.Size);
        end;
    finally
        fs.Free;
    end;
end;

procedure WriteFileAtomic(const APath: string; const AData:
    AnsiString);
var
    fs                   : TFileStream;
    tmp                  : string;
begin
    tmp := APath + '.tmp';
    fs := TFileStream.Create(tmp, fmCreate);
    try
        if Length(AData) > 0 then
            fs.WriteBuffer(AData[1], Length(AData));
    finally
        fs.Free;
    end;
    if not MoveFileEx(PChar(tmp), PChar(APath),
        MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then
        DeleteFile(PChar(tmp));
end;

function FileETag(const APath: string): string;
var
    sr                   : TSearchRec;
begin
    Result := '';
    if FindFirst(APath, faAnyFile, sr) = 0 then begin
        Result := '"' + IntToStr(sr.Size) + '-' + IntToStr(sr.Time) +
            '"';
        FindClose(sr);
    end;
end;

function DirSignature(const ADir, AMask: string): string;
var
    sr                   : TSearchRec;
begin
    Result := '';
    if FindFirst(ADir + AMask, faAnyFile, sr) = 0 then begin
        repeat
            if (sr.Attr and faDirectory) = 0 then
                Result := Result + sr.Name + ':' + IntToStr(sr.Size)
                    + ':' + IntToStr(sr.Time) + ';';
        until FindNext(sr) <> 0;
        FindClose(sr);
    end;
end;

function SafeId(const S: string): string;
var
    i                    : Integer;
begin
    Result := '';
    for i := 1 to Length(S) do begin
        if S[i] in ['a'..'z', 'A'..'Z', '0'..'9', '_', '-'] then
            Result := Result + S[i];
        if Length(Result) >= 40 then Break;
    end;
end;

function SafeFile(const S: string): string;
var
    i                    : Integer;
begin
    Result := '';
    for i := 1 to Length(S) do begin
        if S[i] in ['a'..'z', 'A'..'Z', '0'..'9', '_', '-', '.'] then
            Result := Result + S[i];
        if Length(Result) >= 60 then Break;
    end;
    if (Pos('..', Result) > 0) or (Result = '') then Result := '';
    while (Result <> '') and (Result[1] = '.') do
        Delete(Result, 1, 1);
end;

function NowIso: string;
begin
    Result := FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', Now);
end;
end.

