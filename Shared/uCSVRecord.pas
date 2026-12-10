/// Implements thread-safe CSV record: fixed columns + Key=Value in COMMENT
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//                                                                    //
//      ShopperProject v. 2026.12.11.1                                //
//                                                                    //
//      Copyright (C) 2026 Home Computres Inc.                        //
//                                                                    //
//      460 lines, _28 procs, __ consts, __ types, __1 globals,       //
//      __3 uses.                                                     //
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uCSVRecord;

interface

uses
    /// Common uses: 2
    Classes,
    SysUtils,

    /// Project uses: 2
    uConst,
    uToolsStr;

/// AKV layout: [0..8] = fixed columns COL_GROUP..COL_COMMENT,
///             [9..]  = 'Key=Value' rows (exported inside COMMENT).
/// Thread safety: one global RW-lock (many readers / one writer) guards
/// every call; access AKV contents only through this unit's API.
/// Values must not contain CSV_SEPARATOR (format has no escaping).

/// 2 CSV exchange
procedure CSVToList(const ALine: string; AKV: TStringList);
function ListToCSV(AKV: TStringList): string;

/// 4 Key getters
function GetKeyStr(AKV: TStringList; const AKey: Integer;
    const ADefault: string = C_SPACE): string; overload;
function GetKeyStr(AKV: TStringList; const AKey: string;
    const ADefault: string = C_SPACE): string; overload;
function GetKeyInt(AKV: TStringList; const AKey: string;
    const ADefault: TValue = C_DEFAULT): TValue; overload;
function GetKeyInt(AKV: TStringList; const AKey: Integer;
    const ADefault: TValue = C_DEFAULT): TValue; overload;

/// 4 Key setters (replace existing 'Key=' row, else append)
procedure SetKeyStr(AKV: TStringList; const AKey: Integer;
    AValue: string); overload;
procedure SetKeyStr(AKV: TStringList; const AKey: string;
    AValue: string); overload;
procedure SetKeyInt(AKV: TStringList; const AKey: Integer;
    const AValue: TValue); overload;
procedure SetKeyInt(AKV: TStringList; const AKey: string;
    const AValue: TValue); overload;

/// 1 Key removal
function DeleteKey(AKV: TStringList; const AKey: string): Boolean;

implementation // ==== ==== ==== ==== IMPLEMENTATION ==== ==== ==== ====

var
    Lock                 : TMultiReadExclusiveWriteSynchronizer;

    // ==== internal cores: call only under Lock ====

procedure InternalEnsureColumns(AKV: TStringList);
begin
    while AKV.Count < CSV_FIELDS_COUNT do
        AKV.Add('');
end;                                    //proc

function FindKey(AKV: TStringList; const AKey: string): Integer;
var
    k                    : string;
    s                    : string;
    i                    : Integer;
    p                    : Integer;
begin
    Result := C_DEFAULT;
    k := AnsiLowerCase(Trim(AKey));
    if k = '' then Exit;
    for i := 0 to AKV.Count - 1 do begin
        s := AKV[i];
        p := Pos('=', s);
        if (p > 1) and AnsiSameText(Trim(Copy(s, 1, p - 1)), k) then
            begin
            Result := i;
            Exit;
        end;
    end;                                //for i
end;                                    //func

function KeyRawValue(AKV: TStringList; const AKey: string): string;
var
    idx                  : Integer;
    s                    : string;
begin
    Result := '';
    idx := FindKey(AKV, AKey);
    if idx >= 0 then begin
        s := AKV[idx];
        Result := Copy(s, Pos('=', s) + 1, MaxInt);
    end;                                //if idx >= 0
end;                                    //func

function KeyStrDef(AKV: TStringList; const AKey, ADefault: string):
    string;
begin
    Result := KeyRawValue(AKV, AKey);
    if Trim(Result) = '' then Result := ADefault;
end;                                    //func

function KeyIntDef(AKV: TStringList; const AKey: string;
    const ADefault: TValue): TValue;
begin
    Result := StrToInt64Def(Trim(KeyRawValue(AKV, AKey)), ADefault);
end;                                    //func

function KeyN100Def(AKV: TStringList; const AKey: string;
    const ADefault: TValue): TValue;
begin
    Result := StrToN100Def(KeyRawValue(AKV, AKey), ADefault);
end;                                    //func

procedure SetKeyValue(AKV: TStringList; const AKey, AValue: string);
var
    k                    : string;
    idx                  : Integer;
begin
    if AKV = nil then Exit;
    k := Trim(AKey);
    if k = '' then Exit;
    InternalEnsureColumns(AKV);
    idx := FindKey(AKV, k);
    if idx >= 0 then
        AKV[idx] := k + '=' + AValue
    else
        AKV.Add(k + '=' + AValue);
end;                                    //proc

// ==== ==== ==== ==== CSV exchange ==== ==== ==== ====

procedure CSVToList(const ALine: string; AKV: TStringList);
var
    i                    : Integer;
    start                : Integer;
begin
    if AKV = nil then Exit;
    if not Lock.BeginWrite then Exit;
    try
        AKV.Clear;
        // manual split: D7 DelimitedText also splits on spaces/quotes
        start := 1;
        for i := 1 to Length(ALine) do
            if ALine[i] = CSV_SEPARATOR then begin
                AKV.Add(Copy(ALine, start, i - start));
                start := i + 1;
            end;                        //if separator
        if start <= Length(ALine) then
            AKV.Add(Copy(ALine, start, MaxInt));
        InternalEnsureColumns(AKV);
        // beyond fixed columns keep only 'Key=Value' rows;
        // no COMMENT in source CSV => no KV rows
        for i := AKV.Count - 1 downto CSV_FIELDS_COUNT do
            if Pos('=', AKV[i]) < 2 then
                AKV.Delete(i)
            else
                AKV[i] := Trim(AKV[i]);
    finally
        Lock.EndWrite;
    end;
end;                                    //proc

function ListToCSV(AKV: TStringList): string;
var
    i                    : Integer;
    n                    : Integer;
begin
    Result := '';
    if AKV = nil then Exit;
    Lock.BeginRead;
    try
        n := AKV.Count;
        if n < CSV_FIELDS_COUNT then n := CSV_FIELDS_COUNT;
        for i := 0 to n - 1 do begin
            if i < AKV.Count then
                Result := Result + AKV[i];
            Result := Result + CSV_SEPARATOR;
        end;                            //for i
        // every field ends with CSV_SEPARATOR => mandatory trailing
        // separator present; empty COMMENT without KV gives ';;'
    finally
        Lock.EndRead;
    end;
end;                                    //func

// ==== ==== ==== ==== fixed column getters ==== ==== ==== ====

function GetColStr(AKV: TStringList; ACol: Integer): string;
begin
    Result := C_SPACE;
    if (AKV = nil) or not ColValid(ACol) then Exit;
    Lock.BeginRead;
    try
        if ACol < AKV.Count then begin
            Result := AKV[ACol];
            if Trim(Result) = '' then Result := C_SPACE;
        end;
    finally
        Lock.EndRead;
    end;
end;                                    //func

function GetColInt(AKV: TStringList; ACol: Integer): TValue;
begin
    Result := C_DEFAULT;
    if (AKV = nil) or not ColValid(ACol) then Exit;
    Lock.BeginRead;
    try
        if ACol < AKV.Count then
            Result := StrToInt64Def(Trim(AKV[ACol]), C_DEFAULT);
    finally
        Lock.EndRead;
    end;
end;                                    //func

function GetColN100(AKV: TStringList; ACol: Integer): TValue;
begin
    Result := C_NEG100;
    if (AKV = nil) or not ColValid(ACol) then Exit;
    Lock.BeginRead;
    try
        if ACol < AKV.Count then
            Result := StrToN100Def(AKV[ACol], C_NEG100);
    finally
        Lock.EndRead;
    end;
end;                                    //func

// ==== ==== ==== ==== key getters ==== ==== ==== ====

function GetKeyStr(AKV: TStringList; const AKey: string): string;
begin
    Result := C_SPACE;
    if AKV = nil then Exit;
    Lock.BeginRead;
    try
        Result := KeyStrDef(AKV, AKey, C_SPACE);
    finally
        Lock.EndRead;
    end;
end;                                    //func

function GetKeyStr(AKV: TStringList; const AKey: string;
    const ADefault: string): string;
begin
    Result := ADefault;
    if AKV = nil then Exit;
    Lock.BeginRead;
    try
        Result := KeyStrDef(AKV, AKey, ADefault);
    finally
        Lock.EndRead;
    end;
end;                                    //func

function GetKeyInt(AKV: TStringList; const AKey: string): TValue;
begin
    Result := C_DEFAULT;
    if AKV = nil then Exit;
    Lock.BeginRead;
    try
        Result := KeyIntDef(AKV, AKey, C_DEFAULT);
    finally
        Lock.EndRead;
    end;
end;                                    //func

function GetKeyInt(AKV: TStringList; const AKey: string;
    const ADefault: TValue): TValue;
begin
    Result := ADefault;
    if AKV = nil then Exit;
    Lock.BeginRead;
    try
        Result := KeyIntDef(AKV, AKey, ADefault);
    finally
        Lock.EndRead;
    end;
end;                                    //func

function GetKeyN100(AKV: TStringList; const AKey: string): TValue;
begin
    Result := C_NEG100;
    if AKV = nil then Exit;
    Lock.BeginRead;
    try
        Result := KeyN100Def(AKV, AKey, C_NEG100);
    finally
        Lock.EndRead;
    end;
end;                                    //func

function GetKeyN100(AKV: TStringList; const AKey: string;
    const ADefault: TValue): TValue;
begin
    Result := ADefault;
    if AKV = nil then Exit;
    Lock.BeginRead;
    try
        Result := KeyN100Def(AKV, AKey, ADefault);
    finally
        Lock.EndRead;
    end;
end;                                    //func

// ==== ==== ==== ==== fixed column setters ==== ==== ==== ====

procedure SetColStr(AKV: TStringList; ACol: Integer; const AValue:
    string);
begin
    if (AKV = nil) or not ColValid(ACol) then Exit;
    if not Lock.BeginWrite then Exit;
    try
        InternalEnsureColumns(AKV);
        AKV[ACol] := AValue;
    finally
        Lock.EndWrite;
    end;
end;                                    //proc

procedure SetColInt(AKV: TStringList; ACol: Integer; const AValue:
    TValue);
begin
    SetColStr(AKV, ACol, IntToStr(AValue));
end;                                    //proc

procedure SetColN100(AKV: TStringList; ACol: Integer; const AValue:
    TValue);
begin
    SetColStr(AKV, ACol, IntToStr(AValue)); // AValue already scaled
end;                                    //proc

// ==== ==== ==== ==== key setters ==== ==== ==== ====

procedure SetKeyStr(AKV: TStringList; const AKey, AValue: string);
begin
    if not Lock.BeginWrite then Exit;
    try
        SetKeyValue(AKV, AKey, AValue);
    finally
        Lock.EndWrite;
    end;
end;                                    //proc

procedure SetKeyInt(AKV: TStringList; const AKey: string;
    const AValue: TValue);
begin
    SetKeyStr(AKV, AKey, IntToStr(AValue));
end;                                    //proc

procedure SetKeyN100(AKV: TStringList; const AKey: string;
    const AValue: TValue);
begin
    SetKeyStr(AKV, AKey, IntToStr(AValue)); // AValue already scaled
end;                                    //proc

// ==== ==== ==== ==== key removal ==== ==== ==== ====

function DeleteKey(AKV: TStringList; const AKey: string): Boolean;
var
    idx                  : Integer;
begin
    Result := False;
    if AKV = nil then Exit;
    if not Lock.BeginWrite then Exit;
    try
        idx := FindKey(AKV, AKey);
        if idx >= 0 then begin
            AKV.Delete(idx);
            Result := True;
        end;
    finally
        Lock.EndWrite;
    end;
end;                                    //func

// ==== ==== ==== ==== N100 tools ==== ==== ==== ====

function StrToN100Def(const S: string; const ADefault: TValue):
    TValue;
var
    t                    : string;
    ip                   : string;
    fp                   : string;
    p                    : Integer;
    i                    : Integer;
    iv                   : TValue;
    fv                   : TValue;
    neg                  : Boolean;
begin
    Result := ADefault;
    t := Trim(S);
    if t = '' then Exit;
    p := Pos('.', t);
    if p = 0 then p := Pos(',', t);
    if p = 0 then begin
        Result := StrToInt64Def(t, ADefault); // already scaled integer
        Exit;
    end;
    ip := Copy(t, 1, p - 1);
    fp := Copy(t, p + 1, MaxInt);
    neg := False;
    if (ip <> '') and (ip[1] = '-') then begin
        neg := True;
        Delete(ip, 1, 1);
    end else
        if (ip <> '') and (ip[1] = '+') then
        Delete(ip, 1, 1);
    if ip = '' then ip := '0';
    for i := 1 to Length(ip) do
        if not (ip[i] in ['0'..'9']) then Exit;
    if Length(fp) > 3 then fp := Copy(fp, 1, 3);
    while Length(fp) < 3 do fp := fp + '0';
    for i := 1 to 3 do
        if not (fp[i] in ['0'..'9']) then Exit;
    iv := StrToInt64Def(ip, -1);        // digits only: -1 = overflow
    if (iv < 0) or (iv > High(TValue) div 100) then Exit;
    fv := (Ord(fp[1]) - Ord('0')) * 10 + (Ord(fp[2]) - Ord('0'));
    if fp[3] >= '5' then Inc(fv); // round half up; carry via iv*100+fv
    Result := iv * 100 + fv;
    if neg then Result := -Result;
end;                                    //func

function N100ToText(const AN100: TValue): string;
var
    v                    : TValue;
    f                    : TValue;
begin
    v := Abs(AN100);
    f := v mod 100;
    Result := IntToStr(v div 100) + '.';
    if f < 10 then Result := Result + '0';
    Result := Result + IntToStr(f);
    if AN100 < 0 then Result := '-' + Result;
end;                                    //func

initialization // ==== ==== ==== ==== INITIALIZATION ==== ==== ==== ====
    Lock := TMultiReadExclusiveWriteSynchronizer.Create;

finalization //== ==== ==== ==== ====  FINALIZATION  ==== ==== ==== ====
    Lock.Free;

end. // ==== ==== ==== ==== ==== ==== ==== END. ==== ==== ==== ==== ====

