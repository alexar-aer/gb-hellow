{ Command Line Interface unit utils
- find parameters in app command line parameters.
- structured convert CLparameter and return TTreeView-struct.
$Author$ AlexAR
$Date$ 04.04.2026 14:48:50
}
unit cliunit;

{$mode ObjFPC}{$H+}

interface

uses
    Classes,
    ComCtrls,
    SysUtils;

implementation

procedure ParseCLI(AResult: TTreeNodeArray);
var
    i:     integer;
    Param: string;
begin
    i := 1;
    {while i <= ParamCount do begin
        Param := LowerCase(ParamStr(i));
        if Param = '--logoff' then
            FEnabled := False
        else if (Param = '-l') and (i < ParamCount) then begin
            Inc(i);
            FLogFile := ParamStr(i);
        end else if (Param = '-v') or (Param = '--verbose') then
            FVerbose := True
        else if (Param = '--debug') and (i < ParamCount) then begin
            Inc(i);
            FDebugFile := ParamStr(i);
            FDebugMode := True;
        end else if Param = '--backup' then
            FBackupMode := bmBackup7ZIP
        else if Param = '--backupsys' then
            FBackupMode := bmBackupSystem
        else if (Param = '--maxlength') and (i < ParamCount) then begin
            Inc(i);
            FMaxLength := StrToIntDef(ParamStr(i), CDefaultMaxLines);
        end else if (Param = '--mindate') and (i < ParamCount) then begin
            Inc(i);//Date = YYYYMMDD
            FMinDate := EncodeDate(StrToIntDef(Copy(ParamStr(i), 1, 4),
                2026), StrToIntDef(Copy(ParamStr(i), 6, 2), 1),
                StrToIntDef(Copy(ParamStr(i), 9, 2), 1));
        end else if (Param = '--truncate') and (i < ParamCount) then begin
            Inc(i);
            FTruncateMethod := ParseTruncateMethod(ParamStr(i));
        end else if Param = '--clear-sensitive' then
            FClearSensitiveOnFlush := True;//else else if
        Inc(i);
    end;    // while i
    }
end; // proc ParseCLI

end.
