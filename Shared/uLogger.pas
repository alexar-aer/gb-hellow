unit uLogger;

interface

uses
  Classes, SysUtils, uInterfaces;

type
  /// <summary>
  /// Concrete implementation of ILogger.
  /// </summary>
  TLogger = class(TInterfacedObject, ILogger)
  private
    FEnabled: Boolean;
    FVerbose: Boolean;
    FLogPath: string;
    FDebugPath: string;
    FLogFile: TextFile;
    FDebugFile: TextFile;
    FFileInitialized: Boolean;
    /// <summary>
    /// Parses command line parameters for configuration.
    /// </summary>
    procedure ParseCLI;
    /// <summary> Validates log path to prevent directory traversal. </summary>
    function ValidatePath(const Path: string): Boolean;
    /// <summary> Internal write method to file with append mode. </summary>
    procedure WriteToFile(var F: TextFile; const Path, Msg: string);
    /// <summary>Initializes log files for better performance. </summary>
    procedure InitFiles;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Log(const Msg: string);
    procedure Debug(const Msg: string);
    function IsEnabled: Boolean;
    procedure ClearSensitiveData;
  end;

var
  AppLogger: ILogger;

implementation

constructor TLogger.Create;
begin
  inherited Create;
  FEnabled := True;
  FVerbose := False;
  FLogPath := 'application.log';
  FDebugPath := 'debug.log';
  FFileInitialized := False;
  ParseCLI;
  InitFiles;
end;

destructor TLogger.Destroy;
begin
  if FFileInitialized = True then
  begin
    if FEnabled = True then
      CloseFile(FLogFile);
    if FVerbose = True then
      CloseFile(FDebugFile);
  end;
  inherited Destroy;
end;

procedure TLogger.ParseCLI;
var
  i: Integer;
  Param: string;
begin
  i := 1;
  while i <= ParamCount do
  begin
    Param := ParamStr(i);
    if Param = '--logoff' then
      FEnabled := False;
    if Param = '-v' then
      FVerbose := True;
    if Param = '--verbose' then
      FVerbose := True;
    if Param = '-l' then
      if i < ParamCount then
        FLogPath := ParamStr(i + 1);
    if Param = '--debug' then
      if i < ParamCount then
        FDebugPath := ParamStr(i + 1);
    Inc(i);
  end;
end;

function TLogger.ValidatePath(const Path: string): Boolean;
var
  CleanPath: string;
begin
  Result := False;
  // Prevent directory traversal attacks
  if Pos('..', Path) > 0 then
    Exit;
  CleanPath := ExtractFilePath(Path);
  // Only allow current directory or subdirectories
  if CleanPath = '' then
    Result := True
  else
    if Pos(ExtractFilePath(ParamStr(0)), CleanPath) = 1 then
      Result := True;
end;

procedure TLogger.InitFiles;
begin
  FFileInitialized := False;
  if FEnabled = True then
  begin
    if ValidatePath(FLogPath) = True then
    begin
      AssignFile(FLogFile, FLogPath);
      if FileExists(FLogPath) = True then
        Append(FLogFile)
      else
        Rewrite(FLogFile);
      FFileInitialized := True;
    end;
  end;
  if FVerbose = True then
  begin
    if ValidatePath(FDebugPath) = True then
    begin
      AssignFile(FDebugFile, FDebugPath);
      if FileExists(FDebugPath) = True then
        Append(FDebugFile)
      else
        Rewrite(FDebugFile);
      FFileInitialized := True;
    end;
  end;
end;

procedure TLogger.WriteToFile(var F: TextFile; const Path, Msg: string);
begin
  try
    if FFileInitialized = False then
      InitFiles;
    if FFileInitialized = True then
    begin
      Writeln(F, DateTimeToStr(Now) + ' : ' + Msg);
      Flush(F);
    end;
  except
    // Silent fail to prevent crashes
  end;
end;

procedure TLogger.Log(const Msg: string);
begin
  if FEnabled = True then
    WriteToFile(FLogFile, FLogPath, Msg);
end;

procedure TLogger.Debug(const Msg: string);
begin
  if FVerbose = True then
    WriteToFile(FDebugFile, FDebugPath, Msg);
end;

function TLogger.IsEnabled: Boolean;
begin
  Result := FEnabled;
end;

procedure TLogger.ClearSensitiveData;
begin
  FLogPath := '';
  FDebugPath := '';
end;

initialization
    AppLogger := TLogger.Create;


finalization
    AppLogger := nil;
end.