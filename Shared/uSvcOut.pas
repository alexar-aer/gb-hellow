/// Implements shared CLI output: Key=Value lines, /utf8, /sign, LoadIni
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.07                                       //
//      Copyright (C) 2026 Home Computres Inc.                          //
// Stats: lines=84 code=46 procs=4
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uSvcOut;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    /// Common uses:
    Windows,
    SysUtils,
    Classes,
    IniFiles,

    /// Project uses:
    uConsts,
    uConfig,
    uApi;

const
    C_EXIT_OK            = 0;           //OK
    C_EXIT_NOTFOUND      = 1;           //not found
    C_EXIT_BADARGS       = 2;           //bad args
    C_EXIT_IO            = 3;           //IO error
    C_EXIT_BADSIG        = 4;           //bad signature

procedure KV(const AOut: TStrings; const AKey, AVal: string); //proc
procedure KV0(const AOut: TStrings; const AKey: string;
    AVal: Integer);                     //proc
function FlushOut(const AOut: TStrings; const AOutFile: string;
    AUTF8, ASign: Boolean): Integer;    //func
procedure LoadIni(out AClient: string); //proc

implementation

procedure KV(const AOut: TStrings; const AKey, AVal: string); //proc
begin
    AOut.Add(AKey + '=' + AVal);
end;                                    //proc

procedure KV0(const AOut: TStrings; const AKey: string;
    AVal: Integer);                     //proc
begin
    AOut.Add(AKey + '=' + IntToStr(AVal));
end;                                    //proc

function FlushOut(const AOut: TStrings; const AOutFile: string;
    AUTF8, ASign: Boolean): Integer;    //func
var
    body                 : string;
    hOut, written        : Cardinal;
begin
    Result := C_EXIT_OK;
    body := AOut.Text;
    if ASign then
        body := body + 'Sign=' + SignResponse(body) + CRLF;
    if AOutFile <> '' then begin
        try
            with TStringList.Create do
                try
                    Text := body;
                    SaveToFile(AOutFile);
                finally
                    Free;
                end;
        except
            on E: Exception do begin
                AOut.Add('Error=IO: ' + E.Message);
                Result := C_EXIT_IO;
                Exit;
            end;
        end;
    end else begin
        if AUTF8 then begin
            SetConsoleOutputCP(65001);  //CP_UTF8
            body := AnsiToUtf8(body);
        end;
        hOut := GetStdHandle(STD_OUTPUT_HANDLE);
        WriteFile(hOut, PChar(body)^, Length(body), written, nil);
    end;
end;                                    //func

procedure LoadIni(out AClient: string); //proc
var
    ini                  : TIniFile;
begin
    AClient := '';
    ini := TIniFile.Create(ChangeFileExt(ParamStr(0), '.ini'));
    try
        Config.RatePer10000 := ini.ReadInteger('Svc', 'Rate',
            Config.RatePer10000);
        Config.FeeComission := ini.ReadInteger('Svc', 'Fee',
            Config.FeeComission);
        Config.Delivery := ini.ReadInteger('Svc', 'Delivery',
            Config.Delivery);
        Config.FileName := ini.ReadString('Svc', 'Goods',
            Config.FileName);
        AClient := ini.ReadString('Svc', 'Client', '');
    finally
        ini.Free;
    end;
end;                                    //proc

initialization
finalization
end. // ==== END ====

