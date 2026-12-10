/// CLI price edit shell: article -> interactive, row/post -> RunEdit
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.07                                       //
//      Copyright (C) 2026 Home Computres Inc.                          //
// Stats: lines=121 code=99 procs=0
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
program svcEdit;
{$APPTYPE CONSOLE}
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
uses
  SysUtils,
  Classes,
  uConsts,
  uTypes,
  uToolsNum,
  uToolsStr,
  uConfig,
  uCSVparse,
  uSvcOut,
  uSvcEdit,
  uSvcEditAsk;

var
    arg, client, outFile : string;
    s                    : string;
    i, rc, err           : Integer;
    cli                  : Int64;
    fUtf8, fSign         : Boolean;
    prod                 : TProduct;
    AOut                 : TStringList;

begin
    arg := '';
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
            end else if s = '/goods' then begin
                if i >= ParamCount then rc := C_EXIT_BADARGS
                else begin
                    Inc(i);
                    Config.FileName := ParamStr(i);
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
            else if arg = '' then
                arg := ParamStr(i);
        end;                            //for params
        cli := SI0(client);
        if (rc = C_EXIT_OK) and (arg = '') then begin
            rc := C_EXIT_BADARGS;
            AOut.Add('Error=bad args');
        end;
        if rc = C_EXIT_OK then begin
            if IsArticleParam(arg) then begin
                prod := EmptyProduct;
                prod.Article := UpperCase(arg);
                FillProduct(prod);
                if not Confirmed(prod) then begin
                    AOut.Add('Error=cancelled');
                    rc := C_EXIT_BADARGS;
                end else
                    rc := RunEdit(GetRowProduct(prod), cli, AOut);
            end else
                rc := RunEdit(arg, cli, AOut);
        end;                            //if OK
        err := FlushOut(AOut, outFile, fUtf8, fSign);
        if (rc = C_EXIT_OK) and (err <> C_EXIT_OK) then rc := err;
        ExitCode := rc;
    finally
        AOut.Free;
    end;
end. // ==== END ====
