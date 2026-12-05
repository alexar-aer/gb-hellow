unit LoggerUnit;
   /// <summary>
   ///   Handles application logging and CLI argument parsing.
   ///   Supports --logoff, -l, -v, --verbose, --debug, --backup --backupsys.
   ///   Supports log truncation with --maxlength, --mindate.
   /// </summary>

interface

{$mode delphi}{$H+}
uses
    Classes,
    InterfacesUnit,
    SysUtils,
    TypesUnit,
    Windows;

const
    CBackupFolder: string     = 'LOG_BACKUP';
    CDefaultLogFile: string   = 'application.log';
    CDefaultDebugFile: string = 'appdebug.log';
    CDefaultMaxLines: integer = 10000;
    CPacker7ZipExe: string    = 'C:\Program Files\7-Zip\7z.exe';

type
        { TLogger }

        /// <summary>
        ///   Implementation of ILogger.
        /// </summary>
    TLogger = class(TInterfacedObject, ILogger)
    private
        FLogLevel:  integer; // 0 - def log, 1 -debug, 2-verbose, 3...
        FVerbose:   boolean; // Verbose mode: all messages writes into LOGfile
        FEnabled:   boolean; // Log enabled
        FDebugMode: boolean; // DEBUGModeEnabled
        FMinDate:   TDateTime; // Early date of current Log records
        FMinYear, FMinMonth, FMinDay: word;

        FLogFile:    string; // file for save Logs
        FDebugFile:  string; // file for save DEBUG
        FLogList:    TStringList; // strings of Log and Info strings
        FDebugList:  TStringList; // strings of debug messages
        FLogStrings: string; // LastLogs for external purpose log lists
        FDebugStrings: string; // LastDebugs for external purpose debug lists
        FLength:     integer; // Count of logged events
        FMaxLength:  integer; // max length in lines
        FBackupMode: TBackupMode;
        //NoBackup, Backup7ZIP, BackupOS (System packer)
        FTruncateMethod: TTruncateMode; // tmTodayOnly default
        FClearSensitiveOnFlush: boolean; // Clearing logs before save to disk

        function GetDebugStrings: string;
        function GetLogLevel: integer;
        function GetLogStrings: string;
        function GetMinDate: TDateTime;
        procedure ParseCLI;
        procedure SetLogLevel(AValue: integer);
        procedure SetMinDate(AValue: TDateTime);
        function GetBackupFolder(const AParam: string): string;

        function TruncateMethodStr(const AMethod: TTruncateMode): string;
        function CompressWith7Zip(const ASourceFile, ADestFile: string;
            AutoDateSuffix: boolean = True): boolean;
        function CompressWithWindows(const ASourceFile, ADestFile: string;
            AutoDateSuffix: boolean = True): boolean;
        function GetDebugFileName: string;
        function GetLogFileName: string;
        procedure SetDebugFileName(AValue: string);
        procedure SetLogFileName(AValue: string);
        procedure InternalLog(const Msg: string);
        procedure InternalDebug(const Msg: string);
        function LogLineValide(const Msg: string; PassChars: integer = 0): boolean;
        function IsDebug: boolean;
        function IsEnabled: boolean;
        function IsVerbose: boolean;
        procedure SetEnabled(const AEnabled: boolean);
        procedure SetDebugMode(const AEnabled: boolean);
        procedure SetVerbose(const AEnabled: boolean);
    public
        constructor Create;
        destructor Destroy; override;
        procedure Log(const Msg: string; const Level: integer = 0);
        // standart operation
        procedure Info(const Msg: string); // verbose infomation
        procedure Debug(const Msg: string); // debug info

        class procedure WriteToFile(const AList: TStringList; const AFileName: string);
        procedure Flush; // Immediate drop log and debug strings
        procedure BackupLogs(BackupFolder: string = ''); // ZIP-logs
        procedure ClearSensitiveData; //Clear all secrets from LOGs
        procedure ClearLogStrings; //Clear Last Messages String
        class function ParseTruncateMethod(const AStr: string): TTruncateMode;
        procedure TruncateLogs(TruncateMode: TTruncateMode = tmTodayOnly);
        //truncate old data

        property Enabled: boolean read IsEnabled write FEnabled;
        property DebugMode: boolean read IsDebug write FDebugMode;
        property Verbose: boolean read IsVerbose write FVerbose;
        property LogLevel: integer read GetLogLevel write SetLogLevel;
        property LogFileName: string read FLogFile write SetLogFileName;
        property DebugFileName: string read FDebugFile write SetDebugFileName;
        property MinLogData: TDateTime read GetMinDate write SetMinDate;

        property LogStrings: string read GetLogStrings;
        property DebugStrings: string read GetDebugStrings;

    end;

function GetTruncateModeString(AMethod: TTruncateMode): string;

function GetBackupModeString(AMode: TBackupMode): string;

function GetTimeStamp(ADate: TDateTime): string;

function MaskSensitiveData(const ALine: string): string;

function MaskPhoneNumbers(const ALine: string): string;

function MaskIPAddresses(const ALine: string): string;

function MaskEmailAddresses(const ALine: string): string;

var
    AppLogger: ILogger;

implementation

uses
    Utils;

function GetTruncateModeString(AMethod: TTruncateMode): string;
begin
    case AMethod of
        //    TTruncateMode = (tmTodayOnly,
        tmByDate:
            Result := 'BYDATE';
        tmByLines:
            Result := 'BYLINES';
        tmBySize:
            Result := 'BYSIZE';
    else
        Result     := 'TODAYONLY';
    end; //case AMethod
end;     //func

function GetBackupModeString(AMode: TBackupMode): string;
begin
    case AMode of
        bmNoBackup:
            Result := 'NOBACKUP';
        bmBackup7ZIP:
            Result := 'BACKUP_7ZIP';

    else //bmBackupSystem
        Result := 'BACKUP_SYSTEM';
    end; //case AMethod
end; //func

function GetTimeStamp(ADate: TDateTime): string;
begin
    Result := FormatDateTime('YYYYMMDD-HHNNSS', ADate);
end;

function MaskSensitiveData(const ALine: string): string;
    /// <summary>
    /// Remove from test string all sensitive strings
    /// e.g. passwords, secrets, API-tokens, etc.
    /// </summary>
var
    Patterns: array[0..9] of string;
    Replacements: array[0..9] of string;
    i:      integer;
    PosIdx: integer;
    EndPos: integer;
    BeforeMask, AfterMask: string;
    MaskValue: string;
begin
    Result      := ALine;
    // Паттерны для поиска чувствительных данных
    Patterns[0] := 'password=';
    Patterns[1] := 'passwd=';
    Patterns[2] := 'pwd=';
    Patterns[3] := 'token=';
    Patterns[4] := 'api_key=';
    Patterns[5] := 'apikey=';
    Patterns[6] := 'secret=';
    Patterns[7] := 'auth=';
    Patterns[8] := 'credit_card=';
    Patterns[9] := 'ssn=';

    Replacements[0] := '[MASKED_PASSWORD]';
    Replacements[1] := '[MASKED_PASSWORD]';
    Replacements[2] := '[MASKED_PASSWORD]';
    Replacements[3] := '[MASKED_TOKEN]';
    Replacements[4] := '[MASKED_API_KEY]';
    Replacements[5] := '[MASKED_API_KEY]';
    Replacements[6] := '[MASKED_SECRET]';
    Replacements[7] := '[MASKED_AUTH]';
    Replacements[8] := '[MASKED_CC]';
    Replacements[9] := '[MASKED_SSN]';

    i := 0;
    while i <= High(Patterns) do begin
        PosIdx := Pos(LowerCase(Patterns[i]), LowerCase(Result));
        while PosIdx > 0 do begin
            BeforeMask := Copy(Result, 1, PosIdx + Length(Patterns[i]) - 1);
            AfterMask  := Copy(Result, PosIdx + Length(Patterns[i]), MaxInt);
            // Находим конец значения (пробел, &, ", ', конец строки)
            EndPos     := 1;
            while (EndPos <= Length(AfterMask)) and (AfterMask[EndPos] <> ' ') and
                (AfterMask[EndPos] <> '&') and (AfterMask[EndPos] <> '"') and
                (AfterMask[EndPos] <> '''') and (AfterMask[EndPos] <> #13) and
                (AfterMask[EndPos] <> #10) do
                Inc(EndPos);
            MaskValue := Replacements[i];
            Result    := BeforeMask + MaskValue + Copy(AfterMask, EndPos, MaxInt);
            PosIdx    := Pos(LowerCase(Patterns[i]), LowerCase(Result));
        end;
        Inc(i);
    end;
    // Маскировка email адресов
    Result := MaskEmailAddresses(Result);
    // Маскировка IP адресов
    Result := MaskIPAddresses(Result);
    // Маскировка номеров телефонов
    Result := MaskPhoneNumbers(Result);
end;

function MaskEmailAddresses(const ALine: string): string;
var
    AtPos: integer;
    DotPos: integer;
    StartPos: integer;
    EndPos: integer;
    Email: string;
    MaskedEmail: string;
    i: integer;
begin
    Result := ALine;
    i      := 1;
    while i <= Length(Result) do begin
        // Поиск @ символа
        AtPos := PosEx('@', Result, i);
        if AtPos = 0 then
            Break;
        // Находим начало email
        StartPos := AtPos - 1;
        while (StartPos > 0) and (Result[StartPos] <> ' ') and
            (Result[StartPos] <> '<') and (Result[StartPos] <> '>') and
            (Result[StartPos] <> ',') do
            Dec(StartPos);
        Inc(StartPos);
        // Находим конец email
        EndPos := AtPos + 1;
        while (EndPos <= Length(Result)) and (Result[EndPos] <> ' ') and
            (Result[EndPos] <> '>') and (Result[EndPos] <> ',') and
            (Result[EndPos] <> '''') and (Result[EndPos] <> '"') do
            Inc(EndPos);
        Dec(EndPos);
        // Проверяем что есть точка после @
        DotPos := PosEx('.', Result, AtPos);
        if (DotPos > 0) and (DotPos < EndPos) then begin
            Email  := Copy(Result, StartPos, EndPos - StartPos + 1);
            MaskedEmail := Copy(Email, 1, 2) + '***@***' +
                Copy(Email, Length(Email) - 2, 3);
            Result := Copy(Result, 1, StartPos - 1) + MaskedEmail +
                Copy(Result, EndPos + 1, MaxInt);
            i      := StartPos + Length(MaskedEmail);
        end else
            i      := AtPos + 1;
    end;
end;

function MaskIPAddresses(const ALine: string): string;
var
    i:      integer;
    //    NumCount             : integer;
    DotCount: integer;
    StartPos: integer;
    EndPos: integer;
    IP:     string;
    MaskedIP: string;
    IsDigit: boolean;
begin
    Result := ALine;
    i      := 1;
    while i <= Length(Result) do begin
        // Поиск начала IP адреса (цифра)
        IsDigit := (Result[i] >= '0') and (Result[i] <= '9');
        if IsDigit = True then begin
            StartPos := i;
            //            NumCount := 0;
            DotCount := 0;
            EndPos   := i;
            // Проверяем формат IP (4 группы цифр разделённых точками)
            while (EndPos <= Length(Result)) and (DotCount < 4) do begin
                IsDigit := (Result[EndPos] >= '0') and (Result[EndPos] <= '9');
                if IsDigit = True then Inc(EndPos)//                    Inc(NumCount);
                else if (Result[EndPos] = '.') and (DotCount < 3) then begin
                    Inc(DotCount);
                    Inc(EndPos);
                    //                    NumCount := 0;
                end else
                    Break;
            end;
            // Если нашли 3 точки и формат похож на IP
            if DotCount = 3 then begin
                Dec(EndPos);
                IP     := Copy(Result, StartPos, EndPos - StartPos + 1);
                MaskedIP := Copy(IP, 1, 3) + '.***.***.' + Copy(IP, Length(IP) - 2, 3);
                Result := Copy(Result, 1, StartPos - 1) + MaskedIP +
                    Copy(Result, EndPos + 1, MaxInt);
                i      := StartPos + Length(MaskedIP);
            end else
                Inc(i);
        end else
            Inc(i);
    end;
end;

function MaskPhoneNumbers(const ALine: string): string;
var
    i:      integer;
    StartPos: integer;
    EndPos: integer;
    Phone:  string;
    MaskedPhone: string;
    DigitCount: integer;
    IsDigitOrPlus: boolean;
begin
    Result := ALine;
    i      := 1;
    while i <= Length(Result) do begin
        // Поиск начала номера (+ или цифра)
        IsDigitOrPlus := ((Result[i] >= '0') and (Result[i] <= '9')) or
            (Result[i] = '+');
        if IsDigitOrPlus = True then begin
            StartPos   := i;
            DigitCount := 0;
            EndPos     := i;
            // Считаем цифры (игнорируя -, (), пробелы)
            while (EndPos <= Length(Result)) and (DigitCount < 15) do
                if (Result[EndPos] >= '0') and (Result[EndPos] <= '9') then begin
                    Inc(DigitCount);
                    Inc(EndPos);
                end else if (Result[EndPos] = '-') or (Result[EndPos] = ' ') or
                    (Result[EndPos] = '(') or (Result[EndPos] = ')') or
                    (Result[EndPos] = '+') then
                    Inc(EndPos)
                else
                    Break;
            // Если нашли достаточно цифр для номера телефона
            if DigitCount >= 10 then begin
                Dec(EndPos);
                Phone  := Copy(Result, StartPos, EndPos - StartPos + 1);
                MaskedPhone :=
                    Copy(Phone, 1, 3) + '-***-' + Copy(Phone, Length(Phone) - 3, 4);
                Result := Copy(Result, 1, StartPos - 1) + MaskedPhone +
                    Copy(Result, EndPos + 1, MaxInt);
                i      := StartPos + Length(MaskedPhone);
            end else
                Inc(i);
        end else
            Inc(i);
    end; //while i<Len(Result)
end; //func

   { TLogger }

constructor TLogger.Create;
begin
    inherited Create;
    FLogList    := TStringList.Create;
    FDebugList  := TStringList.Create;
    FEnabled    := True;
    FDebugMode  := False;
    FVerbose    := False;
    FClearSensitiveOnFlush := True;
    FLogFile    := CDefaultLogFile;
    FDebugFile  := CDefaultDebugFile;
    FMaxLength  := CDefaultMaxLines;
    FLength     := 0;
    SetMinDate(Now() - 86400); //Default, yesterday log records truncates
    FLogLevel   := 0; {Default Log level, 1-DEBUG, 2-Verbose}
    FBackupMode := bmNoBackup;
    FTruncateMethod := tmTodayOnly;
    ParseCLI;
end;

destructor TLogger.Destroy;
begin
    if FLength > 0 then
        Flush;
    FLogList.Free;
    FDebugList.Free;
    inherited;
end;

function TLogger.GetLogLevel: integer;
begin
    Result := FLogLevel;
end;

function TLogger.GetDebugStrings: string;
begin
    Result := FDebugStrings;
end;

function TLogger.GetLogStrings: string;
begin
    Result := FLogStrings;
end;

function TLogger.GetMinDate: TDateTime;
begin
    Result := FMinDate;
end;

procedure TLogger.SetLogLevel(AValue: integer);
begin
    if FLogLevel <> AValue then begin
        FLogLevel      := AValue;
        if FLogLevel > 1 {DEBUG} then
            FDebugMode := True;
        if FLogLevel > 2 {VERBOSE} then
            FVerbose   := True;
    end;
end;

procedure TLogger.SetMinDate(AValue: TDateTime);
begin
    FMinDate := AValue;
    DecodeDate(FMinDate, FMinYear, FMinMonth, FMinDay);
end;

class procedure TLogger.WriteToFile(const AList: TStringList; const AFileName: string);
begin
    if (AList <> nil) and (AList.Count > 0) then
        AList.SaveToFile(AFileName); //if AList<> nil
end; //proc

procedure TLogger.Info(const Msg: string);
begin
    if FEnabled and FVerbose then
        InternalLog(GetTimeStamp(Now) + ' [INFO] ' + Msg); //if FEnabled
end;

procedure TLogger.Log(const Msg: string; const Level: integer = 0);
begin
    if FEnabled and (Level <= FLogLevel) then
        InternalLog(GetTimeStamp(Now) + ' [LOG] ' + Msg);
end;

procedure TLogger.Debug(const Msg: string);
var
    S: string;
begin
    if FEnabled and (FDebugMode or FVerbose) then begin
        S := GetTimeStamp(Now) + ' [DEBUG] ' + Msg;
        InternalDebug(S);
        if FVerbose then
            InternalLog(Msg); //if FVerbose
    end; //if FEnabled
end;

function TLogger.IsEnabled: boolean;
begin
    Result := FEnabled;
end;

function TLogger.IsVerbose: boolean;
begin
    Result := FVerbose;
end;

function TLogger.IsDebug: boolean;
begin
    Result := FDebugMode;
end;

procedure TLogger.Flush;
   ///<summary>
   /// Backup LogList and DebugList in temporary file,
   /// Clean Log and Debug from sensitive data,
   /// Check OldLog for maximum lines, crop OldLog+NewLog's up to FMaxLength
   /// Save to disk files and clear both.
   /// Delete backup temporary's.
   ///</summary>
var
    BackupListFileName: string;
    BackupLinesCount: integer;
    OldLogListCount: integer;
    CleanLinesCount: integer;
    FlushLogLinesCount: integer;
    Results: string;

    // Near procedures: Backup/Clean/Delete OldLOG lines/Flush AList

    function InIndexList(AList: TStringList; Index: integer): boolean;
    begin
        Result := (AList <> nil) and (Index >= 0) and (Index < AList.Count);
    end; //func

    procedure CopyStringList(DestList, SourceList: TStringList;
        StartPos: integer = 0; EndPos: integer = -1);
    var
        Idx, LastIdx: integer;
    begin
        if (SourceList <> nil) and (DestList <> nil) and
            (InIndexList(SourceList, StartPos)) then begin
            LastIdx := EndPos;

            if LastIdx = -1 then LastIdx := SourceList.Count - 1;
            for Idx := StartPos to LastIdx do
                DestList.Add(SourceList[Idx]); //for Idx
        end; //if
    end; //proc

    procedure ListBackup(AList: TStringList);
    begin
        BackupListFileName := GetTimeStamp(Now) + '_FLUSH.LOG';
        BackupLinesCount   := AList.Count;
        AList.SaveToFile(BackupListFileName);
    end; //local proc

    procedure ListClean(AList: TStringList);
    var
        Idx: integer;
        CleanLine: string;
        CleanList: TStringList;
    begin
        CleanList := TStringList.Create;
        try
            if AList.Count > 0 then begin
                for Idx := 0 to AList.Count - 1 do begin
                    CleanLine := MaskSensitiveData(AList[Idx]);
                    if LogLineValide(CleanLine) then
                        CleanList.Add(CleanLine); //if CleanLine Valide
                end; //for Idx
                CleanLinesCount := CleanList.Count;
            end; //if Count > 0
            AList.Clear;
            if CleanLinesCount > 0 then
                AList.AddStrings(CleanList);
        finally
            CleanList.Free;
        end; //try finally CleanList
    end; //local proc ListClean

    procedure ListFlushAndClear(AList: TStringList; AListFileName: string);
    ///<summary>
    /// Check OldLog AListFileName (for FMaxLength) and add lines from AList
    /// Crop OldLog+AList, upto FMaxLength
    /// Save to AListFileName and Clear AList.
    ///</summary>
    var
        FlushList:    TStringList;
        i, StartLine: integer;
    begin
        FlushList := TStringList.Create;
        try
            if FileExists(AListFileName) then begin
                FlushList.LoadFromFile(AListFileName);
                OldLogListCount := FlushList.Count;
                //check how many lines we leave in LogFile
                StartLine := FlushList.Count + AList.Count - FMaxLength;
                if StartLine > 0 then
                    for i := 1 to StartLine do
                        FlushList.Delete(0); //crop first StartLine lines

                FlushList.AddStrings(AList);
                FlushList.SaveToFile(AListFileName);

            end else begin // OldLog not Exists
                StartLine := AList.Count - FMaxLength;
                if StartLine <= 0 then // save all lines
                    AList.SaveToFile(AListFileName)
                else begin // get only last (FMaxLength - Count) lines
                    CopyStringList(FlushList, AList, StartLine, -1);
                    FlushList.SaveToFile(AListFileName);
                end; //else if StartLine < 0
            end; //else if OldLogExists
            FlushLogLinesCount := FlushList.Count;
        finally

            AList.Clear;
            FlushList.Free;
        end; //finally try
    end; //local proc

begin //procedure TLogger.Flush
    Results := '';
    if (FEnabled) and (FLength > 0) then begin
        OldLogListCount := FLogList.Count;

        ListBackup(FLogList);
        if FClearSensitiveOnFlush then ListClean(FLogList);
        ListFlushAndClear(FLogList, FLogFile);
        SysUtils.DeleteFile(BackupListFileName);
        Results := Results + 'Flush Log: source: ' + LZ(OldLogListCount) +
            ' / ' + LZ(FlushLogLinesCount) + ' flushed lines ';
        Results := Results + 'clean:' + LZ(CleanLinesCount) + ' lines ';
        Results := Results + 'backup' + LZ(BackupLinesCount) + ' lines ';

        if FDebugMode then begin
            ListBackup(FDebugList);
            if FClearSensitiveOnFlush then ListClean(FDebugList);
            ListFlushAndClear(FDebugList, FDebugFile);
            SysUtils.DeleteFile(BackupListFileName);
        end; //if FDebugMode

        FLength     := 0;
             //Clear last messages for external purpose
        FLogStrings := '';
        FDebugStrings := '';
    end; //if
end; //procedure TLogger.Flush

procedure TLogger.BackupLogs(BackupFolder: string);
var
    Folder:     string;
    BackupFile: string;
    //  TimeStamp: string;
    Success:    boolean;
begin
    if (FEnabled) and (FBackupMode <> bmNoBackup) then begin
        Folder     := GetBackupFolder(BackupFolder);
        BackupFile := Folder + '\logs_' + GetTimeStamp(Now) + '.zip';
        Success    := False;
        if FBackupMode = bmBackup7ZIP then
            Success := CompressWith7Zip(FLogFile, BackupFile)
        else if FBackupMode = bmBackupSystem then
            Success := CompressWithWindows(FLogFile, BackupFile);
        if Success = True then
            Log('Backup created: ' + BackupFile)
        else
            Log('Backup failed or disabled');
    end else //if FEnabled
        Debug('BACKUP-OFF!');
end; //proc

procedure TLogger.ClearSensitiveData;
var
    i:    integer;
    Line: string;
    CleanedLine: string;
begin
    if FEnabled = True then begin
        // Очистка чувствительных данных в логах
        i := 0;
        while i < FLogList.Count do begin
            Line := FLogList[i];
            CleanedLine := MaskSensitiveData(Line);
            if CleanedLine <> Line then
                FLogList[i] := CleanedLine;
            Inc(i);
        end;
        i := 0;
        while i < FDebugList.Count do begin
            Line := FDebugList[i];
            CleanedLine := MaskSensitiveData(Line);
            if CleanedLine <> Line then
                FDebugList[i] := CleanedLine;
            Inc(i);
        end;
        Info('Sensitive data cleared from logs');
    end else //if FEnabled
        Info('No Sensitive data in logs.');
end;

function TLogger.CompressWith7Zip(const ASourceFile, ADestFile: string;
    AutoDateSuffix: boolean): boolean;
var
    StartupInfo: TStartupInfo;
    ProcessInfo: TProcessInformation;
    CmdLine:     string;
    ExitCode:    DWORD;
begin
    Result   := False;
    StartupInfo.dwX := 0;
    ProcessInfo.dwThreadId := 0;
    ExitCode := 0;
    FillChar(StartupInfo, SizeOf(StartupInfo), 0);
    FillChar(ProcessInfo, SizeOf(ProcessInfo), 0);
    StartupInfo.cb := SizeOf(StartupInfo);
    CmdLine  := CPacker7ZipExe + ' a "' + ADestFile +
        IfThen(AutoDateSuffix, '_' + GetTimeStamp(Now), '') + '.7z" "' +
        ASourceFile + '"';
    if CreateProcess(nil, PChar(CmdLine), nil, nil, False, CREATE_NO_WINDOW,
        nil, nil, StartupInfo, ProcessInfo) = True then begin
        WaitForSingleObject(ProcessInfo.hProcess, INFINITE);
        GetExitCodeProcess(ProcessInfo.hProcess, ExitCode);
        CloseHandle(ProcessInfo.hProcess);
        CloseHandle(ProcessInfo.hThread);
        Result := (ExitCode = 0);
    end else //if CreateProcess CmdLine
        Debug('Backup failed with CmdLine: ' + CmdLine);
    if Result then
        Log('Backup success to: ' + ADestFile)
    else
        Debug('Backup failed with CmdLine: ' + CmdLine);
end; //proc

function TLogger.CompressWithWindows(const ASourceFile, ADestFile: string;
    AutoDateSuffix: boolean): boolean;
var
    SourceFile, DestFile: string;
    SourceStream, DestStream: TFileStream;
    Buffer: array[1..4096] of byte;
    BytesRead, TotalBytes: integer;
begin
    Result    := False;
    Buffer[1] := 0;
    try
        SourceFile := ASourceFile;
        DestFile := ADestFile + IfThen(AutoDateSuffix, '_' + GetTimeStamp(Now), '');
        if FileExists(SourceFile) = True then begin
            SourceStream   := TFileStream.Create(SourceFile, fmOpenRead);
            try
                DestStream := TFileStream.Create(DestFile, fmCreate);
                try
                    TotalBytes := 0;
                    BytesRead :=
                        SourceStream.Read(Buffer, SizeOf(Buffer));
                    while BytesRead > 0 do begin
                        DestStream.Write(Buffer, BytesRead);
                        TotalBytes := TotalBytes + BytesRead;
                        BytesRead  :=
                            SourceStream.Read(Buffer, SizeOf(Buffer));
                    end; //while SourceStream.BytesRead > 0
                    Result := (TotalBytes > 0);
                finally
                    DestStream.Free;
                end; //finally try DestStream.Writes
            finally
                SourceStream.Free;
            end;     //finally try DestStream.Create
        end; //if FileExsists(SourceFile)
    except
        Result := False;
    end; //except try SourceStream.Create
end;     //proc

function TLogger.GetDebugFileName: string;
begin
    Result := FDebugFile;
end;

function TLogger.GetLogFileName: string;
begin
    Result := FLogFile;
end;

procedure TLogger.SetDebugFileName(AValue: string);
begin
    Flush;
    FDebugFile := AValue;
end;

procedure TLogger.SetLogFileName(AValue: string);
begin
    Flush;
    FLogFile := AValue;
end;

procedure TLogger.InternalLog(const Msg: string);
begin
    FLogList.Add(Msg);
    FLogStrings := Msg; //Copy Msg into External LogString application
    Inc(FLength);
    FLogStrings := FLogStrings + #13#10 + '#' + LZ(FLength) + ' ' + Msg;
    if FLength >= FMaxLength then
        Flush;
end;

procedure TLogger.InternalDebug(const Msg: string);
begin
    FDebugList.Add(Msg);
    FDebugStrings := Msg;
    Inc(FLength);
    FDebugStrings := FDebugStrings + #13#10 + '#' + LZ(FLength) + ' ' + Msg;
    if FLength >= FMaxLength then
        Flush;
end;

function TLogger.LogLineValide(const Msg: string; PassChars: integer = 0): boolean;
begin
    if Length(Msg) >= 8 + PassChars then begin
        // Извлекаем компоненты
        Result := FMinYear <= StrToIntDef(Copy(Msg, PassChars + 1, 4), 0);
        Result := Result and (FMinMonth <= StrToIntDef(
            Copy(Msg, PassChars + 5, 2), 0));
        Result := Result and (FMinDay <= StrToIntDef(Copy(Msg, PassChars + 7, 2), 0));
    end else //if Length(Msg) >= 8
        Result := True;
end;

function TLogger.GetBackupFolder(const AParam: string): string;
begin
    if AParam = '' then
        Result := ExtractFilePath(ParamStr(0)) + CBackupFolder
    else
        Result := AParam;
    if not DirectoryExists(Result) then
        CreateDir(Result);
end;

class function TLogger.ParseTruncateMethod(const AStr: string): TTruncateMode;
begin
    Result     := tmTodayOnly;
    if UpperCase(AStr) = 'BYDATE' then
        Result := tmByDate
    else if UpperCase(AStr) = 'BYLINES' then
        Result := tmByLines
    else if UpperCase(AStr) = 'BYSIZE' then
        Result := tmBySize;
end;

function TLogger.TruncateMethodStr(const AMethod: TTruncateMode): string;
begin
    case AMethod of
        tmByDate:
            Result := 'BYDATE';
        tmByLines:
            Result := 'BYLINES';
        tmBySize:
            Result := 'BYSIZE';
    else
        Result     := 'TODAY'; //tmTodayOnly;
    end;
end;

procedure TLogger.TruncateLogs(TruncateMode: TTruncateMode = tmTodayOnly);
var
    i: integer;
    LineDate: TDateTime;
    LineCount: integer;
    KeepCount: integer;
    ShouldDelete: boolean;

    function GetLogListLength: integer;
    var
        CalcInd: integer;
    begin
        Result      := 0;
        for CalcInd := 0 to FLogList.Count - 1 do
            Result  := Result + Length(FLogList[CalcInd]);
    end;

begin
    if FEnabled then begin
        if TruncateMode = tmTodayOnly then begin
            i := 0;
            while i < FLogList.Count do begin
                ShouldDelete := False;
                if TryStrToDate(Copy(FLogList[i], 1, 10), LineDate) = True then
                    if LineDate < Date then
                        ShouldDelete := True;
                if ShouldDelete then
                    FLogList.Delete(i)
                else
                    Inc(i);
            end;
        end else if TruncateMode = tmByDate then begin
            i := 0;
            while i < FLogList.Count do begin
                ShouldDelete := False;
                if TryStrToDate(Copy(FLogList[i], 1, 10), LineDate) = True then
                    if LineDate < FMinDate then
                        ShouldDelete := True;
                if ShouldDelete then
                    FLogList.Delete(i)
                else
                    Inc(i);
            end;
        end else if TruncateMode = tmByLines then begin
            LineCount := FLogList.Count;
            KeepCount := FMaxLength;
            while LineCount > KeepCount do begin
                FLogList.Delete(0);
                LineCount := FLogList.Count;
            end;
        end else if TruncateMode = tmBySize then
            while GetLogListLength > (FMaxLength * 100) do
                FLogList.Delete(0);
        Info('Logs truncated by method: ' + TruncateMethodStr(TruncateMode));
    end; //if FEnabled
end;     //proc

procedure TLogger.ParseCLI;

    function ExtractValue(const ACurrentArg: string; var AIndex: integer;
        out AValue: string): boolean;
    var
        EqPos: integer;
    begin
        Result := True;
        EqPos  := Pos('=', ACurrentArg);
        if EqPos > 0 then
            // Формат: --param=value
            AValue := Copy(ACurrentArg, EqPos + 1, MaxInt)
        else if AIndex + 1 <= ParamCount then begin
            // Формат: --param value
            AValue := ParamStr(AIndex + 1);
            Inc(AIndex);
        end else begin
            Result := False;
            AValue := '';
        end;
    end;

var
    i:     integer;
    Arg, Lower: string;
    Value: string;
    Y, M, D: word;
begin
    i := 1;
    while i <= ParamCount do begin
        Arg   := ParamStr(i);
        Lower := LowerCase(Arg);

        // Флаги без значения

        if (Lower = '--logoff') or (Lower = '-l') then
            FEnabled := False

        else if (Lower = '-v') or (Lower = '--verbose') then begin
            FVerbose      := True;
            if FLogLevel < 2 then
                FLogLevel := 2;
        end else if Lower = '--debug' then begin
            FDebugMode    := True;
            if FLogLevel < 1 then
                FLogLevel := 1;
        end else if Lower = '--backup' then
            FBackupMode := bmBackup7ZIP

        else if Lower = '--backupsys' then
            FBackupMode := bmBackupSystem

        // Параметры со значением

        else if Lower = '--maxlength' then begin
            if ExtractValue(Arg, i, Value) then begin
                FMaxLength     := StrToIntDef(Value, CDefaultMaxLines);
                if FMaxLength < 1 then
                    FMaxLength := CDefaultMaxLines;
            end;
        end else if Lower = '--mindate' then
            if ExtractValue(Arg, i, Value) then begin
                // Ожидаем формат YYYYMMDD или YYYY-MM-DD
                Value := StringReplace(Value, '-', '', [rfReplaceAll]);
                if Length(Value) = 8 then begin
                    Y := StrToIntDef(Copy(Value, 1, 4), 2000);
                    M := StrToIntDef(Copy(Value, 5, 2), 1);
                    D := StrToIntDef(Copy(Value, 7, 2), 1);
                    try
                        SetMinDate(EncodeDate(Y, M, D));
                    except
                        // Некорректная дата — игнорируем
                    end;
                end;
            end;

        Inc(i);
    end; // while I <= ParamCount
end;

procedure TLogger.ClearLogStrings;
begin
    //Clears last cached messages for external purpose
    FLogStrings   := '';
    FDebugStrings := '';
end;

procedure TLogger.SetDebugMode(const AEnabled: boolean);
begin
    FDebugMode := AEnabled;
end;

procedure TLogger.SetEnabled(const AEnabled: boolean);
begin
    FEnabled := AEnabled;
end;

procedure TLogger.SetVerbose(const AEnabled: boolean);
begin
    FVerbose := AEnabled;
end;

initialization
    AppLogger := TLogger.Create;

finalization
    //    AppLogger := nil;
    (* 7Zip
    7-Zip 24.08 (x64) : Copyright (c) 1999-2024 Igor Pavlov : 2024-08-11

    Usage: 7z <command> [<switches>...] <archive_name> [<file_names>...] [@listfile]

    <Commands>
      a : Add files to archive
      b : Benchmark
      d : Delete files from archive
      e : Extract files from archive (without using directory names)
      h : Calculate hash values for files
      i : Show information about supported formats
      l : List contents of archive
      rn : Rename files in archive
      t : Test integrity of archive
      u : Update files to archive
      x : eXtract files with full paths

    <Switches>
      -- : Stop switches and @listfile parsing
      -ai[r[-|0]][m[-|2]][w[-]]{@listfile|!wildcard} : Include archives
      -ax[r[-|0]][m[-|2]][w[-]]{@listfile|!wildcard} : eXclude archives
      -ao{a|s|t|u} : set Overwrite mode
      -an : disable archive_name field
      -bb[0-3] : set output log level
      -bd : disable progress indicator
      -bs{o|e|p}{0|1|2} : set output stream for output/error/progress line
      -bt : show execution time statistics
      -i[r[-|0]][m[-|2]][w[-]]{@listfile|!wildcard} : Include filenames
      -m{Parameters} : set compression Method
        -mmt[N] : set number of CPU threads
        -mx[N] : set compression level: -mx1 (fastest) ... -mx9 (ultra)
      -o{Directory} : set Output directory
      -p{Password} : set Password
      -r[-|0] : Recurse subdirectories for name search
      -sa{a|e|s} : set Archive name mode
      -scc{UTF-8|WIN|DOS} : set charset for console input/output
      -scs{UTF-8|UTF-16LE|UTF-16BE|WIN|DOS|{id}} : set charset for list files
      -scrc[CRC32|CRC64|SHA256|SHA1|XXH64|*] : set hash function for x, e, h commands
      -sdel : delete files after compression
      -seml[.] : send archive by email
      -sfx[{name}] : Create SFX archive
      -si[{name}] : read data from stdin
      -slp : set Large Pages mode
      -slt : show technical information for l (List) command
      -snh : store hard links as links
      -snl : store symbolic links as links
      -sni : store NT security information
      -sns[-] : store NTFS alternate streams
      -so : write data to stdout
      -spd : disable wildcard matching for file names
      -spe : eliminate duplication of root folder for extract command
      -spf[2] : use fully qualified file paths
      -ssc[-] : set sensitive case mode
      -sse : stop archive creating, if it can't open some input file
      -ssp : do not change Last Access Time of source files while archiving
      -ssw : compress shared files
      -stl : set archive timestamp from the most recently modified file
      -stm{HexMask} : set CPU thread affinity mask (hexadecimal number)
      -stx{Type} : exclude archive type
      -t{Type} : Set type of archive
      -u[-][p#][q#][r#][x#][y#][z#][!newArchiveName] : Update options
      -v{Size}[b|k|m|g] : Create volumes
      -w[{path}] : assign Work directory. Empty path means a temporary directory
      -x[r[-|0]][m[-|2]][w[-]]{@listfile|!wildcard} : eXclude filenames
      -y : assume Yes on all queries

    *)

    (* TAR
          tar(bsdtar): manipulate archive files
    First option must be a mode specifier:
      -c Create  -r Add/Replace  -t List  -u Update  -x Extract
    Common Options:
      -b #  Use # 512-byte records per I/O block
      -f <filename>  Location of archive (default \\.\tape0)
      -v    Verbose
      -w    Interactive
    Create: tar -c [options] [<file> | <dir> | @<archive> | -C <dir> ]
      <file>, <dir>  add these items to archive
      -z, -j, -J, --lzma  Compress archive with gzip/bzip2/xz/lzma
      --format {ustar|pax|cpio|shar}  Select archive format
      --exclude <pattern>  Skip files that match pattern
      --mtime <date>  Set modification times for added files
      --clamp-mtime   Only set modification times for files newer than --mtime
      -C <dir>  Change to <dir> before processing remaining files
      @<archive>  Add entries from <archive> to output
    List: tar -t [options] [<patterns>]
      <patterns>  If specified, list only entries that match
    Extract: tar -x [options] [<patterns>]
      <patterns>  If specified, extract only entries that match
      -k    Keep (don't overwrite) existing files
      -m    Don't restore modification times
      -O    Write entries to stdout, don't restore to disk
      -p    Restore permissions (including ACLs, owner, file flags)
    bsdtar 3.8.4 - libarchive 3.8.4 zlib/1.2.5.f-ipp cng/2.0 libb2/bundled
    *)

end.
