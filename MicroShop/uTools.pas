/// MicroShop project tools
unit uTools;

interface

uses
    SysUtils,
    Classes,
    uConsts,
    uTypes;

function LZ(const V: Integer; Width: Integer = 2): string;
function SI0(const S: string; DefVal: Integer = 0): Integer;
function SI100(const S: string; MaxDecimals: Integer = 2): Integer;
function LZ100(const V: Integer): string;
function IfThen(const What: Boolean; const IfTrue,
    IfFalse: Integer): Integer; overload;
function IfThen(const What: Boolean; const IfTrue: string;
    const IfFalse: string = ''): string; overload;

function UrlEncode(const S: string): string;
function UrlDecode(const S: string): string;
procedure SplitCSV(const S: string; OutList: TStrings;
    const Sep: string = CSV_SEPARATOR);

function GetEmptyCartTotal: TCartTotal;
function GetFinYearStart(D: TDateTime): TDateTime;

function LogDate: string; overload;
function LogDate(const DT: TDateTime): string; overload;
function YMDToDateDef(const YMD: string; const Def: TDateTime):
    TDateTime;
function LogFilePath: string;
procedure WriteLog(const S: string);
procedure Error(const S: string);
procedure Debug(const S: string); overload;
procedure Debug(const S: string; const AValue: TValue); overload;
procedure Info(const S: string);

/// Find codes in DynArrays and return first index else = C_DEFAULT
function IndexOf(Arr: TCartsTotalDynArray; Entity:
    TClientCode): Integer; overload;
function IndexOf(Arr: TGoodsItemDynArray; Entity: TArticule):
    Integer; overload;
function IndexOf(Arr: TProductGroupDynArray; Entity: string):
    Integer; overload;
function IndexOf(Arr: TCartGroupDynArray; Entity:
    TClientCode): Integer; overload;
implementation
uses
    DateUtils;
var
    FLogInitialized      : Boolean;
    FLogPath             : string = '';
    FStartDate           : TDateTime;

function LZ(const V: Integer; Width: Integer): string;
begin
    Result := IntToStr(V);
    while Length(Result) < Width do Result := '0' + Result;
end;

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

function LZ100(const V: Integer): string;
begin
    Result := LZ(V div 100) + ',' + LZ(V mod 100);
end;

function IfThen(const What: Boolean; const IfTrue,
    IfFalse: Integer): Integer; overload;
begin
    if What then Result := IfTrue else Result := IfFalse;
end;

function IfThen(const What: Boolean; const IfTrue: string;
    const IfFalse: string = ''): string; overload;
begin
    if What then Result := IfTrue else Result := IfFalse;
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
    const Sep: string = CSV_SEPARATOR);
var
    i, start             : Integer;
begin
    OutList.Clear;
    start := 1;
    for i := 1 to Length(S) do begin
        if Pos(S[i], Sep) > 0 then begin
            OutList.Add(Copy(S, start, i - start));
            start := i + 1;
        end;
    end;
    OutList.Add(Copy(S, start, Length(S) - start + 1));
end;

function GetEmptyCartTotal: TCartTotal;
begin
    with Result do begin
        IsRegistered := True;
        ClientCode := '';
        CartFileName := '';
        Names := C_ZERO;
        Quantity := C_ZERO;
        PriceRetail := C_ZERO;
        PriceBuy := C_ZERO;
        Wholesale100 := C_ZERO;
        PackValue100 := C_ZERO;
        Rate10000 := C_ZERO;
        Weight100 := C_ZERO;
        Delivery := C_ZERO;
        CartDate := Now;
    end;                                //with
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
        Y := Si0(copy(YMD, 1, 4), Y);
        M := Si0(copy(YMD, 5, 2), M);
        D := Si0(copy(YMD, 7, 2), D);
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

procedure WriteLog(const S: string);
var
    f                    : TextFile;
    line                 : string;
begin
    if FLogInitialized then begin
        line := LogDate + ' ' + S;
        AssignFile(f, LogFilePath);
        if FileExists(LogFilePath) then Append(f) else Rewrite(f);
        try
            Writeln(f, line);
        finally
            CloseFile(f);
        end;
    end;                                //if
end;                                    //proc

procedure Error(const S: string);
begin
    if C_LOG_LEVEL >= C_LOG_ERROR then
        WriteLog('ERROR: ' + S);
end;

procedure Debug(const S: string);
begin
    if C_LOG_LEVEL >= C_LOG_DEBUG then
        WriteLog('DEBUG: ' + S);
end;

procedure Debug(const S: string; const AValue: TValue);
begin
    Debug(S + '=' + LZ(AValue, C_CLIENT_DIGITS));
end;

procedure Info(const S: string);
begin
    if C_LOG_LEVEL >= C_LOG_INFO then
        WriteLog(' INFO: ' + S);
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
        if SameText(Arr[i].Name, Entity) then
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

// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
initialization
    if not FLogInitialized then begin
        FStartDate := Now;
        Info('LOGLEVEL @' + LZ(C_LOG_LEVEL, 0) + ' started in: ' +
            LogFilePath);
        FLogInitialized := True;
    end else
        Error('Log recreating attempting!');
finalization
    Info('LOG closed.');
    FLogInitialized := False;
end.

