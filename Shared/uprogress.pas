unit uProgress;
{$IFDEF FPC}
{$MODE objfpc}
{$H+}
{$ENDIF}
interface
{$IFDEF FPC}
uses
    SysUtils,
    uSrcConsts,
    uSrcTools,
    uConsole;
{$ENDIF}

var
    ShowProgress         : boolean = False;

procedure Progress(const AStage, AName: string; const AInfo: string =
    ''; APct: integer = -1); overload;
procedure ProgressReset;
procedure ProgressStop(const AInfo: string = 'done');

implementation
{$IFDEF FPC}
var
    FCount               : integer = 0;
    FStart               : QWord = 0;
    FLast                : QWord = 0;

procedure ProgressReset;
begin
    FCount := 0;
    FStart := GetTickCount64;
    FLast := 0;
end;

procedure Progress(const AStage, AName: string; const AInfo: string;
    APct: integer);
var
    t                    : QWord;
    S                    : string;
begin
    if not ShowProgress then Exit;
    Inc(FCount);
    t := GetTickCount64;
    if (FLast <> 0) and (t - FLast < 200) and (APct < 0) then Exit;  // 5 раз/сек
    FLast := t;
    S := Format('// Stage: %6d %4ds %-5s %-38s %s',
        [FCount, Round((t - FStart) / 1000), AStage, Copy(AName, 1,
            38), AInfo]);
    if APct >= 0 then S := S + SPC + IntToStr(APct) + '%';
    Write(PadR(S + #13, C_ConsoleWidth));
    if APct >= 100 then WriteLn; // 100%: строка переносится.
    Flush(Output);
end;

procedure ProgressStop(const AInfo: string = 'done');
var
    S                    : string;
    t                    : QWord;
begin
    if not ShowProgress then Exit;
    t := GetTickCount64;
    if FStart = 0 then FStart := t;
    S := PadR(Format('// TOTAL: %6d ops %4ds %s',
        [FCount, (t - FStart) div 1000, AInfo]), C_ConsoleWidth);
    WriteLn(S);
    /// затираем хвост прогресса и переводим строку
    Flush(Output);
    FLast := 0;
end;
{$ELSE}

procedure Progress(const AStage, AName: string; const AInfo: string =
    ''; APct: integer = -1); overload;
begin
    //
end;

procedure ProgressReset;
begin
    //
end;

procedure ProgressStop(const AInfo: string = 'done');
begin
    //
end;
{$ENDIF}
end.

