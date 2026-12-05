/// Client journal: codes, cart names, PV totals (shared)
unit uClients;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    ///2 Common uses:
    Classes,
    SysUtils,

    ///6 Project uses:
    uConsts,
    uTypes,
    uToolsNum,
    uToolsStr,
    uCalc,
    uConfig;

function CartFileName(const AClientNumber, APV100: Integer): string;
function ParseCartName(const ALine: string; out ACode, AStamp: string;
    out APV100: Integer): Boolean;

type
    TClients = class
    private
        FCodes, FYear, FMonth: TStringList;
        FJournal, FYY, FYYMM: string;
        procedure AddPV(AList: TStringList; const ACode: string;
            APV100: Integer);
        function GetPV(AList: TStringList; const ACode: string):
            Integer;
        procedure ParseLine(const ALine: string);
    public
        constructor Create(const AJournalFile: string);
        destructor Destroy; override;
        procedure Reload;
        procedure Append(const ACartFile: string;
            ARetailKZ, ABuyKZ, ARate100, ARub, APV100: Integer);
        function YearPV100(const ACode: string): Integer;
        function MonthPV100(const ACode: string): Integer;
        function InfoText(const ACode: string): string;
        function AfterSaveText(const ACode: string): string;
        property Codes: TStringList read FCodes;
    end;

implementation

function CartFileName(const AClientNumber, APV100: Integer): string;
begin
    Result := C_CART_PREFIX + LZ(AClientNumber, C_CLIENT_DIGITS) + '_'
        +
        FormatDateTime('yyyymmdd-hhnnss', Now) + '_' + LZ100(APV100) +
        '.TXT';
end;

function ParseCartName(const ALine: string; out ACode, AStamp: string;
    out APV100: Integer): Boolean;
var
    p, q                 : Integer;
    s                    : string;
begin
    Result := False;
    ACode := '';
    AStamp := '';
    APV100 := 0;
    p := Pos(C_CART_PREFIX, ALine);
    if p = 0 then Exit;
    s := Copy(ALine, p + Length(C_CART_PREFIX), MaxInt);
    if Length(s) < C_CLIENT_DIGITS + 18 then Exit;
    ACode := Copy(s, 1, C_CLIENT_DIGITS);
    AStamp := Copy(s, C_CLIENT_DIGITS + 2, 15);
    q := Pos('.', s);
    if q = 0 then q := Length(s) + 1;
    APV100 := SI100(Copy(s, C_CLIENT_DIGITS + 18, q - (C_CLIENT_DIGITS
        + 18)));
    Result := True;
end;

constructor TClients.Create(const AJournalFile: string);
begin
    inherited Create;
    FJournal := AJournalFile;
    FCodes := TStringList.Create;
    FCodes.Sorted := True;
    FCodes.Duplicates := dupIgnore;
    FYear := TStringList.Create;
    FMonth := TStringList.Create;
    Reload;
end;

destructor TClients.Destroy;
begin
    FMonth.Free;
    FYear.Free;
    FCodes.Free;
    inherited Destroy;
end;

procedure TClients.AddPV(AList: TStringList; const ACode: string;
    APV100: Integer);
var
    i                    : Integer;
begin
    i := AList.IndexOfName(ACode);
    if i < 0 then AList.Add(ACode + '=' + IntToStr(APV100))
    else AList[i] := ACode + '=' +
        IntToStr(SI0(AList.ValueFromIndex[i]) + APV100);
end;

function TClients.GetPV(AList: TStringList; const ACode: string):
    Integer;
var
    i                    : Integer;
begin
    i := AList.IndexOfName(ACode);
    if i < 0 then Result := 0 else
        Result := SI0(AList.ValueFromIndex[i]);
end;

procedure TClients.ParseLine(const ALine: string);
var
    code, stamp          : string;
    pv                   : Integer;
begin
    if not ParseCartName(ALine, code, stamp, pv) then Exit;
    FCodes.Add(code);
    if Copy(stamp, 1, 4) = FYY then AddPV(FYear, code, pv);
    if Copy(stamp, 1, 6) = FYYMM then AddPV(FMonth, code, pv);
end;

procedure TClients.Reload;
var
    sl                   : TStringList;
    i                    : Integer;
begin
    FCodes.Clear;
    FYear.Clear;
    FMonth.Clear;
    FYY := FormatDateTime('yyyy', Now);
    FYYMM := FormatDateTime('yyyymm', Now);
    if not FileExists(FJournal) then Exit;
    sl := TStringList.Create;
    try
        sl.LoadFromFile(FJournal);
        for i := 0 to sl.Count - 1 do ParseLine(sl[i]);
    finally
        sl.Free;
    end;
end;

procedure TClients.Append(const ACartFile: string;
    ARetailKZ, ABuyKZ, ARate100, ARub, APV100: Integer);
var
    sl                   : TStringList;
    line                 : string;
begin
    line := ExtractFileName(ACartFile) + CSV_SEPARATOR +
        'RetailKZ=' + LZ(ARetailKZ, 1) + CSV_SEPARATOR +
        'BuyKZ=' + LZ(ABuyKZ, 1) + CSV_SEPARATOR +
        '@' + LZ100(ARate100) + C_TG + CSV_SEPARATOR +
        'RUB=' + LZ(ARub, 1) + CSV_SEPARATOR +
        'PV=' + LZ100(APV100);
    sl := TStringList.Create;
    try
        if FileExists(FJournal) then sl.LoadFromFile(FJournal);
        sl.Add(line);
        sl.SaveToFile(FJournal);
    finally
        sl.Free;
    end;
    ParseLine(line);
end;

function TClients.YearPV100(const ACode: string): Integer;
begin
    Result := GetPV(FYear, ACode);
end;

function TClients.MonthPV100(const ACode: string): Integer;
begin
    Result := GetPV(FMonth, ACode);
end;

function TClients.InfoText(const ACode: string): string;
var
    y, m                 : Integer;
begin
    y := YearPV100(ACode);
    m := MonthPV100(ACode);
    if y = 0 then
        Result := LZ(SI0(ACode), 1) + ': ' + C_RENEW + ' ' +
            C_RENEW_ARTICLE +
            ' ' + C_FOR + ' ' + TENGE(C_RENEW_KZ) + ' (' +
            RUR(ConvertToRub(C_RENEW_KZ, Config.RatePer10000)) + ') !'
    else if m = 0 then Result := 'PV 0,00'
    else Result := 'PV ' + LZ100(m) + ' / ' + C_YEAR + ' ' + LZ100(y);
end;

function TClients.AfterSaveText(const ACode: string): string;
begin
    Result := C_CLIENT + ' ' + LZ(SI0(ACode), 1) + ': PV ' + C_MONTH +
        ' ' +
        LZ100(MonthPV100(ACode)) + ' / ' + C_YEAR + ' ' +
        LZ100(YearPV100(ACode));
end;

end.

