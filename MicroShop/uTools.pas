/// MicroShop project tools
unit uTools;

interface

uses
    SysUtils,
    Classes,
    uConsts,
    uTypes;

function Max(A, B: TValue): TValue;
function Min(A, B: TValue): TValue;
function LZ(const V: TValue; Width: Integer = 2): string; overload;
function LZ(const V: string; Width: Integer = 2): string; overload;
function SI0(const S: string; DefVal: Integer = 0): Integer;
function SI100(const S: string; MaxDecimals: Integer = 2): Integer;
function LZ100(const V: TValue; const DecSep: string =
    C_DECIMAL_SEP): string;
function MaxSymbols(const S: string; const Count: Integer = 80):
    string;
function TrimComment(const line: string): string;
function IfThen(const What: Boolean; const IfTrue,
    IfFalse: Integer): Integer; overload;
function IfThen(const What: Boolean; const IfTrue: string;
    const IfFalse: string = ''): string; overload;
function DoBounds(const V, A, B: TValue): TValue;

function UrlEncode(const S: string): string;
function UrlDecode(const S: string): string;
procedure SplitCSV(const S: string; OutList: TStrings;
    const Sep: TCharSet = [CSV_SEPARATOR]);

function GetEmptyCartTotal: TCartTotal;
function GetEmptyCartGroup: TCartGroup;
function GetFinYearStart(D: TDateTime): TDateTime;

function LogDate: string; overload;
function LogDate(const DT: TDateTime): string; overload;
function YMDToDateDef(const YMD: string; const Def: TDateTime):
    TDateTime;
function LogFilePath: string;
function WriteLog(const S: string; const LogLevel: Integer =
    C_LOG_INFO): string;
function Error(const S: string): string;
function Debug(const S: string): string; overload;
function Debug(const S: string; const AValue: TValue): string;
overload;
function Info(const S: string): string;

/// Find codes in DynArrays and return first index else = C_DEFAULT
function IndexOf(Arr: TCartsTotalDynArray; Entity:
    TClientCode): Integer; overload;
function IndexOf(Arr: TGoodsItemDynArray; Entity: TArticule):
    Integer; overload;
function IndexOf(Arr: TProductGroupDynArray; Entity: string):
    Integer; overload;
function IndexOf(Arr: TCartGroupDynArray; Entity:
    TClientCode): Integer; overload;

function InIndex(const AIndex: Integer; Arr: TIntegerDynArray):
    Boolean; overload;
function InIndex(const AIndex: Integer; Arr: TGoodsItemDynArray):
    Boolean; overload;
function InIndex(const AIndex: Integer; Arr: TCartGroupDynArray):
    Boolean; overload;
function InIndex(const AIndex: Integer; Arr: TProductGroupDynArray):
    Boolean; overload;
function InIndex(const AIndex: Integer; Arr: TStringListDynArray):
    Boolean; overload;
function InIndex(const AIndex: Integer; Arr: TStringList):
    Boolean; overload;

function LogException(E: Exception; const AWhere: string;
    const ALevel: Integer = C_LOG_CRITICAL): string;
procedure InstallCriticalFilter;
implementation
uses
    Windows,
    DateUtils;
type
    /// CHG: D7 не объ€вл€ет PExceptionPointers Ч свой аналог
    PExcPtrs = ^TExcPtrs;
    TExcPtrs = record
        ExceptionRecord: PExceptionRecord;
        ContextRecord: Pointer;
    end;
var
    FLogInitialized      : Boolean;
    FLogPath             : string = '';
    FStartDate           : TDateTime;

function Max(A, B: TValue): TValue;
begin
    if A > B then Result := A else Result := B;
end;

function Min(A, B: TValue): TValue;
begin
    if A < B then Result := A else Result := B;
end;

function LZ(const V: TValue; Width: Integer): string;
begin
    if V < 0 then
        Result := '-' + LZ(-V, Max(Width - 1, 1))
    else begin
        Result := IntToStr(V);
        while Length(Result) < Width do Result := '0' + Result;
    end;                                //else if V < 0
end;                                    //func

function LZ(const V: string; Width: Integer = 2): string;
begin
    if (Length(V) > 0) and (V[1] = '-') then
        Result := '-' + LZ(Copy(V, 2, MaxInt), Width)
    else begin
        Result := Trim(V);
        while Length(Result) < Width do Result := '0' + Result;
    end;                                //else if V < 0
end;                                    //func

function SI0(const S: string; DefVal: Integer): Integer;
var
    i, code              : Integer;
    t                    : string;
begin
    t := '';
    for i := 1 to Length(S) do
        if S[i] in ['0'..'9'] then t := t + S[i];
    if t = '' then Result := DefVal
    else begin
        Val(t, Result, code);
        if code <> 0 then Result := DefVal;
    end;
end;

function SI100(const S: string; MaxDecimals: Integer): Integer;
var
    i, code, DecCount    : Integer;
    t                    : string;
    SeenDot              : Boolean;
begin
    Result := 0;
    t := '';
    DecCount := 0;
    SeenDot := False;
    i := 1;
    while (i <= Length(S)) and (DecCount < MaxDecimals) do begin
        if S[i] in ['0'..'9'] then begin
            t := t + S[i];
            if SeenDot then Inc(DecCount);
        end else if S[i] in C_DecimalSeparators then SeenDot := True;
        Inc(i);
    end;
    while DecCount < MaxDecimals do begin
        t := t + '0';
        Inc(DecCount);
    end;
    if t <> '' then begin
        Val(t, Result, code);
        if code <> 0 then Result := 0;
    end;
end;

function LZ100(const V: TValue; const DecSep: string =
    C_DECIMAL_SEP): string;
begin
    Result := LZ(V div 100) + DecSep + LZ(V mod 100);
end;

function MaxSymbols(const S: string; const Count: Integer = 80):
    string;
begin
    if Count < 0 then
        Result := Copy(S, Max(Length(S) + Count, 1), -Count)
    else Result := Copy(S, 1, Count);
end;                                    //func

function TrimComment(const line: string): string;
var
    p                    : integer;
begin
    p := Pos(C_COMMENT, line);
    if p > 0 then
        Result := Copy(line, 1, p - 1)
    else
        Result := Trim(line);
end;

function IfThen(const What: Boolean; const IfTrue,
    IfFalse: Integer): Integer;
begin
    if What then Result := IfTrue else Result := IfFalse;
end;

function IfThen(const What: Boolean; const IfTrue: string;
    const IfFalse: string = ''): string;
begin
    if What then Result := IfTrue else Result := IfFalse;
end;

function DoBounds(const V, A, B: TValue): TValue;
begin                                   ///Return A<=V<=B
    Result := Max(Min(V, B), A);
end;

function UrlEncode(const S: string): string;
var
    i                    : Integer;
    c                    : Char;
begin
    Result := '';
    for i := 1 to Length(S) do begin
        c := S[i];
        if c in ['A'..'Z', 'a'..'z', '0'..'9', '-', '_', '.', '~']
            then
            Result := Result + c
        else if c = ' ' then Result := Result + '+'
        else Result := Result + '%' + IntToHex(Ord(c), 2);
    end;
end;

function UrlDecode(const S: string): string;
var
    i, h1, h2            : Integer;
begin
    Result := '';
    i := 1;
    while i <= Length(S) do begin
        if (S[i] = '%') and (i + 2 <= Length(S)) then begin
            h1 := StrToIntDef('$' + S[i + 1], -1);
            h2 := StrToIntDef('$' + S[i + 2], -1);
            if (h1 >= 0) and (h2 >= 0) then begin
                Result := Result + Chr(h1 * 16 + h2);
                Inc(i, 3);
                Continue;
            end;
        end;
        if S[i] = '+' then Result := Result + ' ' else
            Result := Result + S[i];
        Inc(i);
    end;
end;

procedure SplitCSV(const S: string; OutList: TStrings;
    const Sep: TCharSet = [CSV_SEPARATOR]);
var
    i, start             : Integer;
begin
    OutList.Clear;
    start := 1;
    for i := 1 to Length(S) do begin
        if (S[i] in Sep) then begin
            OutList.Add(Copy(S, start, i - start));
            start := i + 1;
        end;
    end;
    // add tail of S
    OutList.Add(Copy(S, start, MaxInt));
end;                                    //proc

function GetEmptyCartTotal: TCartTotal;
begin
    with Result do begin
        IsRegistered := True;
        ClientCode := '';
        CartFileName := '';
        CartDate := Now;
        ClientOrder := C_ZERO;
        Names := C_ZERO;
        Quantity := C_ZERO;
        PriceRetail := C_ZERO;
        PriceBuy := C_ZERO;
        Wholesale100 := C_ZERO;
        PackValue100 := C_ZERO;
        Rate10000 := C_ZERO;
        Weight100 := C_ZERO;
        Delivery := C_ZERO;
    end;                                //with
end;

function GetEmptyCartGroup: TCartGroup;
begin
    with Result do begin
        ClientCode := '';
        Expanded := False;
        CartIdx := C_DEFAULT;
    end;
end;

function GetFinYearStart(D: TDateTime): TDateTime;
var
    Y, M, Day            : Word;
begin
    DecodeDate(D, Y, M, Day);
    if M >= 9 then Result := EncodeDate(Y, 9, 1)
    else Result := EncodeDate(Y - 1, 9, 1);
end;

function LogDate: string;
begin
    Result := FormatDateTime(C_YMD_FORMAT, Now);
end;

function LogDate(const DT: TDateTime): string;
begin
    Result := FormatDateTime(C_YMD_FORMAT, DT);
end;

function YMDToDateDef(const YMD: string; const Def: TDateTime):
    TDateTime;
var
    Y, M, D              : Word;
begin
    Result := Def;
    DecodeDate(Result, Y, M, D);

    if Length(YMD) >= 8 then begin
        Y := DoBounds(Si0(copy(YMD, 1, 4), Y), 2000, 2099);
        M := DoBounds(Si0(copy(YMD, 5, 2), M), 1, 12);
        D := DoBounds(Si0(copy(YMD, 7, 2), D),
            1, DayOf(EndOfAMonth(Y, M)));
        Result := EncodeDate(Y, M, D);
    end;
end;

function LogFilePath: string;
var
    root                 : string;
begin
    if FLogPath = '' then begin
        root := ExtractFilePath(ParamStr(0)) + C_FOLDER_ROOT
            + C_DIR_SEP + C_FOLDER_LOGS + C_DIR_SEP;
        ForceDirectories(root);
        FLogPath := root + C_LOG_PREFIX + LogDate(FStartDate) +
            C_LOG_EXT;
    end;
    Result := FLogPath;
end;                                    //func

function WriteLog(const S: string; const LogLevel: Integer =
    C_LOG_INFO): string;
var
    f                    : TextFile;
begin
    if ((LogLevel <= C_LOG_LEVEL) or (LogLevel <= C_LOG_ERROR))
        and FLogInitialized then begin
        try
            AssignFile(f, LogFilePath);
            if FileExists(LogFilePath) then Append(f) else Rewrite(f);
            try
                Writeln(f, LogDate + C_SPACE + S);
            finally
                CloseFile(f);
            end;
        except
        end;
    end;                                //if
end;                                    //proc

function Error(const S: string): string;
begin
    if C_LOG_LEVEL >= C_LOG_ERROR then
        Result := WriteLog('ERROR: ' + S, C_LOG_ERROR);
end;

function Debug(const S: string): string;
begin
    if C_LOG_LEVEL >= C_LOG_DEBUG then
        Result := WriteLog('DEBUG: ' + S, C_LOG_DEBUG);
end;

function Debug(const S: string; const AValue: TValue): string;
begin
    Result := Debug(S + '=' + LZ(AValue, C_CLIENT_DIGITS));
end;

function Info(const S: string): string;
begin
    if C_LOG_LEVEL >= C_LOG_INFO then
        Result := WriteLog(' INFO: ' + S, C_LOG_INFO);
end;

/// Find codes in DynArrays and return first index else = C_DEFAULT

function IndexOf(Arr: TCartsTotalDynArray; Entity:
    TClientCode): Integer; overload;
var
    i                    : Integer;
begin
    Result := C_DEFAULT;
    i := 0;
    while (Result = C_DEFAULT) and (i < Length(Arr)) do begin
        if SameText(Arr[i].ClientCode, Entity) then
            Result := i
        else
            Inc(i);
    end;                                //while
end;                                    //func

function IndexOf(Arr: TGoodsItemDynArray; Entity: TArticule):
    Integer; overload;
var
    i                    : Integer;
begin
    Result := C_DEFAULT;
    i := 0;
    while (Result = C_DEFAULT) and (i < Length(Arr)) do begin
        if SameText(Arr[i].Articule, Entity) then
            Result := i
        else
            Inc(i);
    end;                                //while
end;                                    //func

function IndexOf(Arr: TProductGroupDynArray; Entity: string):
    Integer; overload;
var
    i                    : Integer;
begin
    Result := C_DEFAULT;
    i := 0;
    while (Result = C_DEFAULT) and (i < Length(Arr)) do begin
        if SameText(Arr[i].Group, Entity) then
            Result := i
        else
            Inc(i);
    end;                                //while
end;                                    //func

function IndexOf(Arr: TCartGroupDynArray; Entity:
    TClientCode): Integer; overload;
var
    i                    : Integer;
begin
    Result := C_DEFAULT;
    i := 0;
    while (Result = C_DEFAULT) and (i < Length(Arr)) do begin
        if SameText(Arr[i].ClientCode, Entity) then
            Result := i
        else
            Inc(i);
    end;                                //while
end;                                    //func

function InIndex(const AIndex: Integer; Arr: TIntegerDynArray):
    Boolean; overload;
begin
    Result := (AIndex >= 0) and (AIndex < Length(Arr));
end;

function InIndex(const AIndex: Integer; Arr: TGoodsItemDynArray):
    Boolean; overload;
begin
    Result := (AIndex >= 0) and (AIndex < Length(Arr));
end;

function InIndex(const AIndex: Integer; Arr: TCartGroupDynArray):
    Boolean;
begin
    Result := (AIndex >= 0) and (AIndex < Length(Arr));
end;

function InIndex(const AIndex: Integer; Arr: TProductGroupDynArray):
    Boolean; overload;
begin
    Result := (AIndex >= 0) and (AIndex < Length(Arr));
end;

function InIndex(const AIndex: Integer; Arr: TStringListDynArray):
    Boolean;
begin
    Result := (AIndex >= 0) and (AIndex < Length(Arr));
end;

function InIndex(const AIndex: Integer; Arr: TStringList):
    Boolean; overload;
begin
    Result := (Arr <> nil) and (AIndex >= 0) and (AIndex < Arr.Count);
end;

function LogException(E: Exception; const AWhere: string;
    const ALevel: Integer = C_LOG_CRITICAL): string;
begin
    Result := WriteLog(AWhere + ' ' + E.ClassName + ': ' + E.Message
        + ' @' + IntToHex(Cardinal(ExceptAddr), 8), ALevel);
end;

/// Last-chance SEH-фильтр: то, что не поймал ни один try/except
/// (финализаци€, чужие потоки). ѕишет Critical и тихо завершает процесс.

function CriticalFilter(P: PExcPtrs): Longint; stdcall;
begin
    try
        WriteLog('CRITICAL SEH code=' +
            IntToHex(Cardinal(P^.ExceptionRecord^.ExceptionCode), 8) +
            ' addr=' +
            IntToHex(Cardinal(P^.ExceptionRecord^.ExceptionAddress),
            8),
            C_LOG_CRITICAL);
    except
    end;
    Result := EXCEPTION_EXECUTE_HANDLER;
end;                                    //func

procedure InstallCriticalFilter;
begin
    SetUnhandledExceptionFilter(@CriticalFilter);
end;                                    //proc

// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
initialization
    if not FLogInitialized then begin
        FStartDate := Now;
        Info('LOGLEVEL @' + LZ(C_LOG_LEVEL, 0) + ' started in: ' +
            LogFilePath);
        FLogInitialized := True;
        InstallCriticalFilter;
    end else
        Error('Log recreating attempting!');

finalization
    try
        Info('LOG closed.');
    except
    end;
    FLogInitialized := False;
end.

