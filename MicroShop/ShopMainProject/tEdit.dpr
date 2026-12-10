/// Implements price edit service self-test: POST upsert, row, base hash
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.07                                       //
//      Copyright (C) 2026 Home Computres Inc.                          //
// Stats: lines=158 code=113 procs=6
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
program tEdit;
{$APPTYPE CONSOLE}
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
uses
  SysUtils,
  Classes,
  uConsts,
  uToolsNum,
  uToolsStr,
  uConfig,
  uApi,
  uSvcOut,
  uSvcEdit;

const
    C_FIXTURE_NAME       = 'tEdit_goods.csv';
    C_FIXTURE_HEADER     = 'Group;Article;Barcode;Name;PackValue100;' +
        'PackQty;Weight;PriceBuy;PriceRetail;PriceWholesale;URL';
    C_FIXTURE_ROW        = 'Test;0001;0001;Test product;5,02;1;1000;' +
        '5015;5900;3916,38;';
    C_CLIENT             = 7022786528; //test client overlay
    C_RATE_TEST          = 2000;       //KZT per 10000
    C_FEE_TEST           = 10;         //percent N1
    C_DELIV_TEST         = 250;        //RUB per 1000g per unit
    C_POST_UPD           = 'article=0001&retail=6000';
    C_ROW_UPD            = 'Test;0001;0001;Test product;5,02;1;1000;' +
        '5015;6100;3916,38;';
    C_POST_NEW           = 'article=0002&retail=1000';
    C_POST_EMPTY         = 'retail=6000'; //no article -> bad args
    C_POST_CLI           = 'article=0003&retail=7777';

function FindVal(const AOut: TStrings; const AKey: string): string; //func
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
    const AKey, AExpected: string); //proc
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
    AActual, AExpected: Integer); //proc
begin
    if AActual = AExpected then
        WriteLn('PASS ' + AKey + '=' + IntToStr(AActual))
    else begin
        Inc(AFail);
        WriteLn('FAIL ' + AKey + ': expected=' + IntToStr(AExpected) +
            ' actual=' + IntToStr(AActual));
    end;
end;                                    //proc

function FileHash(const AFileName: string): string; //func
var
    sl                   : TStringList;
begin
    Result := '';
    if not FileExists(AFileName) then Exit;
    sl := TStringList.Create;
    try
        sl.LoadFromFile(AFileName);
        Result := Md5Hex(sl.Text);
    finally
        sl.Free;
    end;
end;                                    //func

procedure WriteFixture; //proc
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

procedure TestPostUpsert(var AFail: Integer); //proc
var
    out                  : TStringList;
    rc                   : Integer;
begin
    out := TStringList.Create;
    try
        /// T1: POST article=0001 retail=6000 -> rows same, price changed
        rc := RunEdit(C_POST_UPD, 0, out);
        CheckInt(AFail, 'T1.ExitCode', rc, C_EXIT_OK);
        Check(AFail, out, 'New', '0');
        Check(AFail, out, 'Rows', '1');
        Check(AFail, out, 'Article', '0001');
        Check(AFail, out, 'PriceKZ', '6000');
        Check(AFail, out, 'TotalRUB', '1570'); //6000*2200/10000+250
        out.Clear;

        /// T2: full CSV row -> upsert by article, rows same
        rc := RunEdit(C_ROW_UPD, 0, out);
        CheckInt(AFail, 'T2.ExitCode', rc, C_EXIT_OK);
        Check(AFail, out, 'New', '0');
        Check(AFail, out, 'Rows', '1');
        Check(AFail, out, 'PriceKZ', '6100');
        out.Clear;

        /// T3: new article -> rows+1
        rc := RunEdit(C_POST_NEW, 0, out);
        CheckInt(AFail, 'T3.ExitCode', rc, C_EXIT_OK);
        Check(AFail, out, 'New', '1');
        Check(AFail, out, 'Rows', '2');
        out.Clear;

        /// T4: empty article -> bad args
        rc := RunEdit(C_POST_EMPTY, 0, out);
        CheckInt(AFail, 'T4.ExitCode', rc, C_EXIT_BADARGS);
        Check(AFail, out, 'Error', 'empty article');
    finally
        out.Free;
    end;
end;                                    //proc

procedure TestClientIsolation(var AFail: Integer); //proc
var
    out                  : TStringList;
    rc                   : Integer;
    hBefore, hAfter      : string;
begin
    out := TStringList.Create;
    try
        /// T5: client edit must not touch base file (hash equal)
        hBefore := FileHash(Config.PathBase + C_FIXTURE_NAME);
        rc := RunEdit(C_POST_CLI, C_CLIENT, out);
        CheckInt(AFail, 'T5.ExitCode', rc, C_EXIT_OK);
        Check(AFail, out, 'New', '1');
        Check(AFail, out, 'Article', '0003');
        if Pos('goods_' + IntToStr(C_CLIENT) + '.csv',
            FindVal(out, 'File')) > 0 then
            WriteLn('PASS T5.File=client overlay')
        else begin
            Inc(AFail);
            WriteLn('FAIL T5.File: actual=' + FindVal(out, 'File'));
        end;
        hAfter := FileHash(Config.PathBase + C_FIXTURE_NAME);
        if hAfter = hBefore then
            WriteLn('PASS T5.BaseHash unchanged')
        else begin
            Inc(AFail);
            WriteLn('FAIL T5.BaseHash: base file was modified');
        end;
        if FileExists(Config.PathBase + 'goods_' +
            IntToStr(C_CLIENT) + '.csv') then
            WriteLn('PASS T5.ClientFile created')
        else begin
            Inc(AFail);
            WriteLn('FAIL T5.ClientFile: not found');
        end;
    finally
        out.Free;
    end;
end;                                    //proc

procedure RunAll(var AFail: Integer); //proc
begin
    Config.RatePer10000 := C_RATE_TEST;
    Config.FeeComission := C_FEE_TEST;
    Config.Delivery := C_DELIV_TEST;
    Config.FileName := C_FIXTURE_NAME;
    WriteFixture;
    TestPostUpsert(AFail);
    TestClientIsolation(AFail);
    DeleteFile(Config.PathBase + C_FIXTURE_NAME);
    DeleteFile(Config.PathBase + 'goods_' + IntToStr(C_CLIENT) + '.csv');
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
        ExitCode := C_EXIT_BADSIG       //values mismatch -> bad signature
    else
        ExitCode := C_EXIT_OK;
end. // ==== END ====
