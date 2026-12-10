/// CLI price service shell: parses args, outputs Key=Value lines
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.07                                       //
//      Copyright (C) 2026 Home Computres Inc.                          //
// Stats: lines=97 code=76 procs=0
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
program svcPrice;
{$APPTYPE CONSOLE}
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
uses
    /// Common uses:
    SysUtils,
    Classes,

    /// Project uses:
    uConsts,
    uToolsNum,
    uToolsStr,
    uConfig,
    uSvcOut,
    uSvcPrice;

var
    code, client, goodsFile, outFile : string;
    s                    : string;
    qty                  : Integer;
    i, rc                : Integer;
    fUtf8, fSign, fQty   : Boolean;
    AOut                 : TStringList;

begin
    code := '';
    client := '';
    goodsFile := '';
    outFile := '';
    qty := 1;
    fUtf8 := False;
    fSign := False;
    fQty := False;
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
            end else if s = '/goods' then begin
                if i >= ParamCount then rc := C_EXIT_BADARGS
                else begin
                    Inc(i);
                    goodsFile := ParamStr(i);
                    if Pos(':', goodsFile) = 0 then
                        goodsFile := Config.PathBase + goodsFile;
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
            else if code = '' then
                code := ParamStr(i)
            else if not fQty then begin
                qty := SI0(ParamStr(i));
                fQty := True;
            end else
                rc := C_EXIT_BADARGS;
        end;                            //for params
        if (rc = C_EXIT_OK) and ((code = '') or (qty < 1)) then
            rc := C_EXIT_BADARGS;
        if rc = C_EXIT_OK then
            rc := RunPrice(code, qty, client, goodsFile, AOut)
        else
            AOut.Add('Error=bad args');
        if rc = C_EXIT_OK then
            rc := FlushOut(AOut, outFile, fUtf8, fSign);
        ExitCode := rc;
    finally
        AOut.Free;
    end;
end. // ==== END ====


