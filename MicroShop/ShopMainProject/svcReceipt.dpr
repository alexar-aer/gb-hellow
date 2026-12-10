/// CLI receipt shell: positional file, /client overlay, flags, flush
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.07                                       //
//      Copyright (C) 2026 Home Computres Inc.                          //
// Stats: lines=101 code=82 procs=0
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
program svcReceipt;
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
  uSvcReceipt,
  uProdComment in '..\..\Shared\uProdComment.pas',
  uGoodsRow in '..\..\Shared\uGoodsRow.pas',
  uCSVRecord in '..\..\Shared\uCSVRecord.pas';

var
    aFile, client, outFile : string;
    s                    : string;
    i, rc, err           : Integer;
    cli                  : Int64;
    fUtf8, fSign         : Boolean;
    AOut                 : TStringList;

begin
    aFile := '';
    client := '';
    outFile := '';
    fUtf8 := False;
    fSign := False;
    rc := C_EXIT_OK;
    AOut := TStringList.Create;
    try
        LoadIni(client);
        for i := 1 to ParamCount do begin
            s := LowerCase(Trim(ParamStr(i)));
            if s = '/utf8' then fUtf8 := True
            else if s = '/sign' then fSign := True
            else if s = '/client' then begin
                if i >= ParamCount then rc := C_EXIT_BADARGS
                else begin
                    Inc(i);
                    client := ParamStr(i);
                end;
            end else if s = '/out' then begin
                if i >= ParamCount then rc := C_EXIT_BADARGS
                else begin
                    Inc(i);
                    outFile := ParamStr(i);
                end;
            end else if s = '/rate' then begin
                if i >= ParamCount then rc := C_EXIT_BADARGS
                else begin
                    Inc(i);
                    Config.RatePer10000 := SI0(ParamStr(i));
                end;
            end else if s = '/fee' then begin
                if i >= ParamCount then rc := C_EXIT_BADARGS
                else begin
                    Inc(i);
                    Config.FeeComission := SI0(ParamStr(i));
                end;
            end else if s = '/delivery' then begin
                if i >= ParamCount then rc := C_EXIT_BADARGS
                else begin
                    Inc(i);
                    Config.Delivery := SI0(ParamStr(i));
                end;
            end else if Copy(s, 1, 1) = '/' then
                rc := C_EXIT_BADARGS
            else if aFile = '' then
                aFile := ParamStr(i);
        end;                            //for params
        cli := SI0(client);
        if (rc = C_EXIT_OK) and (aFile = '') then begin
            rc := C_EXIT_BADARGS;
            AOut.Add('Error=bad args: receipt file required');
        end;
        if rc = C_EXIT_OK then
            rc := RunReceipt(aFile, cli, AOut);
        err := FlushOut(AOut, outFile, fUtf8, fSign);
        if (rc = C_EXIT_OK) and (err <> C_EXIT_OK) then rc := err;
        ExitCode := rc;
    finally
        AOut.Free;
    end;
end. // ==== END ====
