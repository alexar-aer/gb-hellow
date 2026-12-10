/// Implements cart service self-test: POST parse, totals, cart file
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.07                                       //
//      Copyright (C) 2026 Home Computres Inc.                          //
// Stats: lines=158 code=112 procs=7
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
program tCart;
{$APPTYPE CONSOLE}
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
uses
    SysUtils,
    Classes,
    uConsts in '..\..\Shared\uconsts.pas',
    uToolsNum in '..\..\Shared\uToolsNum.pas',
    uToolsStr in '..\..\Shared\uToolsStr.pas',
    uConfig in '..\..\Shared\uconfig.pas',
    uCart in '..\..\Shared\ucart.pas',
    uClients in '..\..\Shared\uclients.pas',
    uSvcOut in '..\..\Shared\uSvcOut.pas',
    uSvcCart in '..\..\Shared\uSvcCart.pas';

const
    C_FIXTURE_NAME       = 'tCart_goods.csv';
    C_FIXTURE_HEADER         = 'Group;Article;Barcode;Name;PackValue100;'
        +
        'PackQty;Weight;PriceBuy;PriceRetail;PriceWholesale;URL';
    C_FIXTURE_ROW            = 'Test;0001;0001;Test product;5,02;1;1000;'
        +
        '5015;5900;3916,38;';
    C_CLIENT             = 7022786528;
    C_POST_FULL              =
        'client=7022786528&0001=2&delivery=250&9999=1';
    C_POST_EMPTY         = '';
    C_RATE_TEST          = 2200;        //KZT per 10000
    C_DELIV_TEST         = 250;         //RUB per 1000g per unit

function FindVal(const AOut: TStrings; const AKey: string): string;  //func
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
    const AKey, AExpected: string);     //proc
var
    actual               : string;
begin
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
    AActual, AExpected: Integer);       //proc
begin
    if AActual = AExpected then
        WriteLn('PASS ' + AKey + '=' + IntToStr(AActual))
    else begin
        Inc(AFail);
        WriteLn('FAIL ' + AKey + ': expected=' + IntToStr(AExpected) +
            ' actual=' + IntToStr(AActual));
    end;
end;                                    //proc

procedure WriteFixture;                 //proc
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

function JournalLines: Integer;         //func
var
    sl                   : TStringList;
    clients              : TClients;
begin
    Result := 0;
    sl := TStringList.Create;
    clients := TClients.Create;
    try
        if clients.Load(sl) then
            Result := sl.Count;
    finally
        clients.Free;
        sl.Free;
    end;
end;                                    //func

function CartFileExists: Boolean;       //func
var
    sr                   : TSearchRec;
begin
    Result := FindFirst(Config.PathBase + 'Cart_' +
        IntToStr(C_CLIENT) + '_*.TXT', faAnyFile, sr) = 0;
    if Result then FindClose(sr);
end;                                    //func

procedure TestFull(var AFail: Integer); //proc
var
    out                  : TStringList;
    rc, jBefore, jAfter  : Integer;
begin
    out := TStringList.Create;
    try
        jBefore := JournalLines;
        rc := RunCart(C_POST_FULL, C_CLIENT, '', out);
        CheckInt(AFail, 'T1.ExitCode', rc, C_EXIT_OK);
        Check(AFail, out, 'SumKZ', '11800');
        Check(AFail, out, 'SumRUB', '2596');
        Check(AFail, out, 'DeliveryRUB', '500');
        Check(AFail, out, 'TotalRUB', '3096');
        Check(AFail, out, 'PV', '10,04');
        Check(AFail, out, 'Weight', '2000');
        Check(AFail, out, 'Quantity', '2');
        Check(AFail, out, 'Missing', '9999');
        Check(AFail, out, 'Cart', '1');
        if CartFileExists then
            WriteLn('PASS CartFile created')
        else begin
            Inc(AFail);
            WriteLn('FAIL CartFile: not found');
        end;
        jAfter := JournalLines;
        CheckInt(AFail, 'T1.Journal', jAfter, jBefore + 1);
    finally
        out.Free;
    end;
end;                                    //proc

procedure TestEmpty(var AFail: Integer); //proc
var
    out                  : TStringList;
    rc                   : Integer;
begin
    out := TStringList.Create;
    try
        rc := RunCart(C_POST_EMPTY, 0, '', out);
        CheckInt(AFail, 'T2.ExitCode', rc, C_EXIT_BADARGS);
        Check(AFail, out, 'Error', 'empty body');
    finally
        out.Free;
    end;
end;                                    //proc

procedure RunAll(var AFail: Integer);   //proc
begin
    Config.RatePer10000 := C_RATE_TEST;
    Config.Delivery := C_DELIV_TEST;
    Config.FileName := C_FIXTURE_NAME;
    WriteFixture;
    TestFull(AFail);
    TestEmpty(AFail);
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

