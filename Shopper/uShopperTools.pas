/// Common utilities: config, files, safe names
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ShopperProject v. 2026.12.05.1                                //
//      Copyright (C) 2026 Home Computers Inc.                        //
//      _140 lines, _10 procs, __ consts, _1 types, __ globals.       //
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uShopperTools;

interface

uses
    Windows,
    SysUtils,
    Classes,
    IniFiles;

type
    TShopperConfig = record
        Ip          : string;
        Port        : Integer;
        Root        : string;
        PricesDir   : string;
        ImagesDir   : string;
        CartsDir    : string;
        CommentsDir : string;
        WebDir      : string;
    end;

/// 2 Config
function AppRoot: string;
function LoadShopperConfig(const ARoot: string): TShopperConfig;

/// 4 Files
function ReadFileRaw(const APath: string): AnsiString;
procedure WriteFileAtomic(const APath: string; const AData: AnsiString);
function FileETag(const APath: string): string;
function DirSignature(const ADir, AMask: string): string;

/// 4 Strings
function SafeId(const S: string): string;
function SafeFile(const S: string): string;
function UrlDecode(const S: string): string;
function NowIso: string;

implementation // ==== ==== ==== ==== IMPLEMENTATION ==== ==== ==== ====

function AppRoot: string;
begin
    Result := ExtractFilePath(ParamStr(0));
end;                                    //func

function LoadShopperConfig(const ARoot: string): TShopperConfig;
var
    ini                  : TIniFile;
begin
    Result.Root := ARoot;
    ini := TIniFile.Create(ARoot + 'shopper.ini');
    try
        Result.Ip   := ini.ReadString('Server', 'IP', '127.0.0.1');
        Result.Port := ini.ReadInteger('Server', 'Port', 3000);

        Result.PricesDir   := ARoot + ini.ReadString('Paths', 'Prices',   'prices')   + '\';
        Result.ImagesDir   := ARoot + ini.ReadString('Paths', 'Images',   'images')   + '\';
        Result.CartsDir    := ARoot + ini.ReadString('Paths', 'Carts',    'carts')    + '\';
        Result.CommentsDir := ARoot + ini.ReadString('Paths', 'Comments', 'comments') + '\';
        Result.WebDir      := ARoot + ini.ReadString('Paths', 'Web',      'web')      + '\';

        /// Persist working values back (shopper.ini is the source of truth)
        ini.WriteString('Server', 'IP', Result.Ip);
        ini.WriteInteger('Server', 'Port', Result.Port);
    finally
        ini.Free;
    end;

    ForceDirectories(Result.PricesDir);
    ForceDirectories(Result.ImagesDir);
    ForceDirectories(Result.CartsDir);
    ForceDirectories(Result.CommentsDir);
    ForceDirectories(Result.WebDir);
end;                                    //func

// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====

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
end;                                    //func

procedure WriteFileAtomic(const APath: string; const AData: AnsiString);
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
    /// Atomic replace: readers never see a half-written cart
    if not MoveFileEx(PChar(tmp), PChar(APath),
        MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then
        DeleteFile(PChar(tmp));
end;                                    //proc

function FileETag(const APath: string): string;
var
    sr                   : TSearchRec;
begin
    Result := '';
    if FindFirst(APath, faAnyFile, sr) = 0 then begin
        Result := '"' + IntToStr(sr.Size) + '-' + IntToStr(sr.Time) + '"';
        FindClose(sr);
    end;
end;                                    //func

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
end;                                    //func

// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====

function SafeId(const S: string): string;
var
    i                    : Integer;
    c                    : Char;
begin
    Result := '';
    for i := 1 to Length(S) do begin
        c := S[i];
        if c in ['a'..'z', 'A'..'Z', '0'..'9', '_', '-'] then
            Result := Result + c;
        if Length(Result) >= 40 then Break;
    end;
end;                                    //func

function SafeFile(const S: string): string;
var
    i                    : Integer;
    c                    : Char;
begin
    Result := '';
    for i := 1 to Length(S) do begin
        c := S[i];
        if c in ['a'..'z', 'A'..'Z', '0'..'9', '_', '-', '.'] then
            Result := Result + c;
        if Length(Result) >= 60 then Break;
    end;
    /// Block traversal and hidden files
    if (Pos('..', Result) > 0) or (Result = '') then
        Result := '';
    while (Result <> '') and (Result[1] = '.') do
        Delete(Result, 1, 1);
end;                                    //func

function UrlDecode(const S: string): string;
var
    i                    : Integer;
begin
    Result := '';
    i := 1;
    while i <= Length(S) do begin
        if (S[i] = '%') and (i + 2 <= Length(S)) then begin
            Result := Result + Chr(StrToIntDef('$' + Copy(S, i + 1, 2), 32));
            Inc(i, 3);
        end else if S[i] = '+' then begin
            Result := Result + ' ';
            Inc(i);
        end else begin
            Result := Result + S[i];
            Inc(i);
        end;
    end;
end;                                    //func

function NowIso: string;
begin
    Result := FormatDateTime('yyyy-mm-dd"T"hh:nn:ss', Now);
end;                                    //func

end. // ==== ==== ==== ==== ==== ==== ==== END. ==== ==== ==== ==== ====
