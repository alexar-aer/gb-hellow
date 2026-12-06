/// Work root discovery + folder bootstrap + per-module logs (shared)
unit uWorkDirs;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    Classes,
    SysUtils,
    uConsts,
    uConfig,
    uPaths,
    uSrcTools;

/// 2 Root: подъём вверх, пока не встретится папка AmwayShop
function FindRoot(const AStartDir: string): string;
function WorkRoot: string;
function BaseGoods: string;

/// 6 Directories (все от Root)
function DirImages: string;
function DirComments: string;
function DirCarts: string;
function DirPrices: string;
function DirLogs: string;
function DirWeb: string;

/// 2 Bootstrap
procedure EnsureWorkDirs(const AStartDir: string);
procedure ResetWorkRoot;

/// 2 Logs
function LogFile(const AModule: string): string;
procedure AppendLog(const AModule, S: string);
procedure LogValue(const AModule, S, AValue: string); overload;
procedure LogValue(const AModule, S: string; AValue: Int64); overload;

implementation
var
    FRoot                : string = '';

function FindRoot(const AStartDir: string): string;
var
    cur, cand            : string;
begin
    cur := IncludeTrailingPathDelimiter(ExpandFileName(AStartDir));
    while cur <> '' do begin
        if SameText(ExtractFilePath(
            ExcludeTrailingPathDelimiter(cur)), C_FOLDER_ROOT) then
                begin
            Result := cur;
            Exit;
        end;                            //if cur is AmwayShop
        cand := cur + C_FOLDER_ROOT;
        if DirectoryExists(cand) then begin
            Result := IncludeTrailingPathDelimiter(cand);
            Exit;
        end;                            //if ..\AmwayShop
        if ExcludeTrailingPathDelimiter(cur) =
            ExpandFileName(cur) then Break; /// дошли до корня диска
        cur := IncludeTrailingPathDelimiter(
            ExpandFileName(ExcludeTrailingPathDelimiter(cur)));
    end;                                //while
    Result := IncludeTrailingPathDelimiter(ExpandFileName(AStartDir));
end;                                    //func

function BaseGoods: string;
begin
  if (Pos(':', Config.FileName) > 0) or (Copy(Config.FileName, 1, 2) = '\\') then
    Result := Config.FileName
  else
    Result := Config.PathBase + Config.FileName;
end;

function WorkRoot: string;
begin
    if FRoot = '' then
        FRoot := FindRoot(ExtractFilePath(ParamStr(0)));
    Result := FRoot;
end;                                    //func

procedure ResetWorkRoot;
begin
    FRoot := '';
end;                                    //proc

function DirImages: string;
begin
    Result := IncludeTrailingPathDelimiter(WorkRoot +
        C_FOLDER_IMAGES);
end;

function DirComments: string;
begin
    Result := IncludeTrailingPathDelimiter(WorkRoot +
        C_FOLDER_COMMENTS);
end;

function DirCarts: string;
begin
    Result := IncludeTrailingPathDelimiter(WorkRoot + C_FOLDER_CARTS);
end;

function DirPrices: string;
begin
    Result := IncludeTrailingPathDelimiter(WorkRoot +
        C_FOLDER_PRICES);
end;

function DirLogs: string;
begin
    Result := IncludeTrailingPathDelimiter(WorkRoot + C_FOLDER_TOOLS +
        DirSep + C_FOLDER_LOGS);
end;

function DirWeb: string;
begin
    Result := IncludeTrailingPathDelimiter(WorkRoot + C_FOLDER_WEB);
end;

procedure EnsureWorkDirs(const AStartDir: string);
begin
    FRoot := FindRoot(AStartDir);
    ForceDirectories(DirImages);
    ForceDirectories(DirComments);
    ForceDirectories(DirCarts);
    ForceDirectories(DirPrices);
    ForceDirectories(DirLogs);
    ForceDirectories(DirWeb);
end;                                    //proc

function LogFile(const AModule: string): string;
begin
    Result := DirLogs + AModule + '.log';
end;                                    //func

procedure AppendLog(const AModule, S: string);
var
    sl                   : TStringList;
begin
    sl := TStringList.Create;
    try
        if FileExists(LogFile(AModule)) then
            sl.LoadFromFile(LogFile(AModule));
        sl.Add(FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + '  ' + S);
        while sl.Count > 2000 do sl.Delete(0); /// ротация
        sl.SaveToFile(LogFile(AModule));
    finally
        sl.Free;
    end;
end;                                    //proc

procedure LogValue(const AModule, S, AValue: string); overload;
begin
    AppendLog(AModule, 'Value "' + S + '"="' + AValue + '"');
end;

procedure LogValue(const AModule, S: string; AValue: Int64); overload;
begin
    AppendLog(AModule, 'Value: "' + S + '"="' + LZ(AValue) + '"');
end;
end.

