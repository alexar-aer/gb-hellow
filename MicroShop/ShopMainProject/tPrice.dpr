/// Implements price service self-test: fixture goods, RunPrice asserts
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.07                                       //
//      Copyright (C) 2026 Home Computres Inc.                          //
// Stats: lines=148 code=106 procs=6
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
program tPrice;
{$APPTYPE CONSOLE}
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
uses
  SysUtils,
  Classes,
  uConsts,
  uToolsNum,
  uToolsStr,
  uConfig,
  uSvcOut,
  uSvcPrice,
  uSvcCart in '..\..\Shared\uSvcCart.pas';

const
    C_FIXTURE_NAME       = 'tPrice_goods.csv';
    C_FIXTURE_HEADER     = 'Group;Article;Barcode;Name;PackValue100;'
        + 'PackQty;Weight;PriceBuy;PriceRetail;PriceWholesale;URL';
    C_FIXTURE_ROW        = 'Test;0001;0001;Test product;5,02;1;1000;'
        + '5015;5900;3916,38;';
    C_RATE_TEST          = 2000;        //KZT per 10000
    C_FEE_TEST           = 10;          //percent N1
    C_DELIV_TEST         = 250;         //RUB per 1000g per unit

function FindVal(const AOut: TStrings; const AKey: string): string;
var
    i                    : Integer;
    s                    : string;
begin
    Result := '';
    s := AKey + '=';
    for i := 0 to AOut.Count - 1 do
        if Copy(AOut[i], 1, Length(s)) = s then
            Exit(Copy(AOut[i], Length(s) + 1, MaxInt));
end;                                    //func

procedure Check(var AFail: Integer; const AOut: TStrings;
    const AKey, AExpected: string);
var
    actual               : string;
begin
    if AOut = nil then begin
        WriteLn('FAIL ' + AKey + ': no output');
        Inc(AFail);
        Exit;
    end;
    actual := FindVal(AOut, AKey);
    if actual = AExpected then
        WriteLn('PASS ' + AKey + '=' + actual)
    else begin
        Inc(AFail);
        WriteLn('FAIL ' + AKey + ': expected=' + AExpected +
            ' actual=' + actual);
    end;
end;                                    //proc

procedure CheckInt(var AFail: Integer; const AKey: string;
    AActual, AExpected: Integer);
begin
    if AActual = AExpected then
        WriteLn('PASS ' + AKey + '=' + IntToStr(AActual))
    else begin
        Inc(AFail);
        WriteLn('FAIL ' + AKey + ': expected=' + IntToStr(AExpected) +
            ' actual=' + IntToStr(AActual));
    end;
end;                                    //proc

procedure WriteFixture;
var
    sl                   : TStringList;
begin
    sl := TStringList.Create;
    try
        sl.Add(C_FIXTURE_HEADER);
        sl.Add(C_FIXTURE_ROW);
        sl.SaveToFile(Config.PathBase + C_FIXTURE_NAME);
    finally
        sl.Free;
    end;
end;                                    //proc

procedure RunThree(var AFail: Integer; const AFix: string);
var
    SLout                : TStringList;
    rc                   : Integer;
begin
    out := TStringList.Create;
    try
        /// T1: qty=3, rate=2000 fee=10 delivery=250
        rc := RunPrice('0001', 3, '', AFix, SLout);
        CheckInt(AFail, 'T1.ExitCode', rc, C_EXIT_OK);
        Check(AFail, SLout, 'SumKZ', '17700');
        Check(AFail, SLout, 'SumRUB', '3894');
        Check(AFail, SLout, 'DeliveryRUB', '750');
        Check(AFail, SLout, 'TotalRUB', '4644');
        Check(AFail, SLout, 'PV', '15,06');
        Check(AFail, SLout, 'PriceKZ', '5900');
        Check(AFail, SLout, 'Qty', '3');
        SLout.Clear;

        /// T2: unknown code -> not found, exit 1
        rc := RunPrice('9999', 1, '', AFix, SLout);
        CheckInt(AFail, 'T2.ExitCode', rc, C_EXIT_NOTFOUND);
        if FindVal(SLout, 'Error') = 'not found' then
            WriteLn('PASS T2.Error=not found')
        else begin
            Inc(AFail);
            WriteLn('FAIL T2.Error: expected=not found actual=' +
                FindVal(SLout, 'Error'));
        end;
        SLout.Clear;

        /// T3: qty=0 -> default 1: 5900*2200/10000=1298, +250
        rc := RunPrice('0001', 0, '', AFix, SLout);
        CheckInt(AFail, 'T3.ExitCode', rc, C_EXIT_OK);
        Check(AFail, SLout, 'SumKZ', '5900');
        Check(AFail, SLout, 'SumRUB', '1298');
        Check(AFail, SLout, 'DeliveryRUB', '250');
        Check(AFail, SLout, 'TotalRUB', '1548');
        Check(AFail, SLout, 'Qty', '1');
    finally
        SLout.Free;
    end;
end;                                    //proc

procedure RunAll(var AFail: Integer);
begin
    Config.RatePer10000 := C_RATE_TEST;
    Config.FeeComission := C_FEE_TEST;
    Config.Delivery := C_DELIV_TEST;
    WriteFixture;
    RunThree(AFail, Config.PathBase + C_FIXTURE_NAME);
    DeleteFile(Config.PathBase + C_FIXTURE_NAME);
end;                                    //proc

var
    fail                 : Integer;
begin
    fail := 0;
    RunAll(fail);
    if fail = 0 then
        WriteLn('RESULT: OK')
    else
        WriteLn('RESULT: FAILED tests=' + IntToStr(fail));
    if fail > 0 then
        ExitCode := C_EXIT_BADSIG //values mismatch -> bad signature
    else
        ExitCode := C_EXIT_OK;
end. // ==== END ====

