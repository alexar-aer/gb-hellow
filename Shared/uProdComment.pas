/// Implements COMMENT column storage: Key=Value read/write, Rub refresh
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.07                                       //
//      Copyright (C) 2026 Home Computres Inc.                          //
// Stats: lines=88 code=64 procs=4
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uProdComment;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    /// Common uses:
    SysUtils,
    Classes,

    /// Project uses:
    uConsts,
    uTypes,
    uToolsNum,
    uToolsStr,
    uCalc;

function GetCommentValue(const AComment, AKey: string): string; //func
function GetCommentInt(const AComment, AKey: string;
    ADef: Integer): Integer;            //func
procedure SetCommentValue(var AComment: string; const AKey,
    AVal: string);                      //proc
procedure RefreshRubComment(var AProd: TProduct); //proc

implementation

function SameKey(const AItem, AKey: string): Boolean; //func
var
    p                    : Integer;
begin
    p := Pos('=', AItem);
    Result := (p > 0) and (LowerCase(Trim(Copy(AItem, 1, p - 1))) =
        LowerCase(Trim(AKey)));
end;                                    //func

function GetCommentValue(const AComment, AKey: string): string; //func
var
    parts                : TStringList;
    i                    : Integer;
begin
    Result := '';
    parts := TStringList.Create;
    try
        Explode(AComment, parts, C_X_SEPARATOR);
        for i := 0 to parts.Count - 1 do
            if SameKey(Trim(parts[i]), AKey) then begin
                Result := Trim(Copy(Trim(parts[i]),
                    Pos('=', Trim(parts[i])) + 1, MaxInt));
                Exit;
            end;                        //if key
    finally
        parts.Free;
    end;
end;                                    //func

function GetCommentInt(const AComment, AKey: string;
    ADef: Integer): Integer;            //func
var
    v                    : string;
begin
    v := GetCommentValue(AComment, AKey);
    if v = '' then Result := ADef
    else Result := SI0(v);
end;                                    //func

procedure SetCommentValue(var AComment: string; const AKey,
    AVal: string);                      //proc
var
    parts                : TStringList;
    i, p                 : Integer;
    found                : Boolean;
    item                 : string;
begin
    parts := TStringList.Create;
    try
        found := False;
        if AComment <> '' then Explode(AComment, parts, C_X_SEPARATOR);
        for i := 0 to parts.Count - 1 do begin
            item := Trim(parts[i]);
            p := Pos('=', item);
            if SameKey(item, AKey) then begin
                parts[i] := AKey + '=' + AVal;
                found := True;
            end else
                parts[i] := item;
        end;                            //for parts
        if not found then parts.Add(AKey + '=' + AVal);
        AComment := '';
        for i := 0 to parts.Count - 1 do
            if Trim(parts[i]) <> '' then
                if AComment = '' then AComment := parts[i]
                else AComment := AComment + C_X_SEPARATOR + parts[i];
    finally
        parts.Free;
    end;
end;                                    //proc

procedure RefreshRubComment(var AProd: TProduct); //proc
var
    rate                 : Integer;
begin
    rate := Config.RatePer10000 * (100 + Config.FeeComission) div 100;
    SetCommentValue(AProd.Comment, C_X_RATE, IntToStr(rate));
    SetCommentValue(AProd.Comment, C_X_RUBRETAIL,
        IntToStr(ConvertToRub(AProd.PriceRetail, rate)));
    SetCommentValue(AProd.Comment, C_X_RUBBUY,
        IntToStr(ConvertToRub(AProd.PriceBuy, rate)));
    SetCommentValue(AProd.Comment, C_X_RUBWHOLESALE,
        IntToStr(ConvertToRub(AProd.PriceWholesale100, rate) div
            100));
end;                                    //proc

initialization
finalization
end. // ==== END ====

