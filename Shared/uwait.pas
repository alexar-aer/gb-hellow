/// Keyboard wait with countdown / restart (no Crt: keeps scrollback)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uWait;
{$mode objfpc}{$H+}
interface
uses
{$IFDEF WINDOWS}
    Windows,
{$ENDIF}
    SysUtils, uSrcTools;

type
    TWaitAction = (waExit, waRestart);

function WaitAction(TimeoutSec: Integer; AutoRestart: Boolean): TWaitAction;

implementation

{$IFDEF WINDOWS}
function WaitAction(TimeoutSec: Integer; AutoRestart: Boolean): TWaitAction;
var
    hIn                  : THandle;
    ir                   : TInputRecord;
    nRead                : DWORD;
    deadline             : TDateTime;
    paused               : Boolean;
    sec, lastSec         : Integer;
    vk                   : Word;
begin
    hIn := GetStdHandle(STD_INPUT_HANDLE);
    paused := False;
    lastSec := -1;
    deadline := Now + TimeoutSec / 86400;
    Write(PadR('DONE.   [Space]=restart    [Enter/Esc]=exit', 80)+#13);
    while True do begin
        while PeekConsoleInput(hIn, ir, 1, nRead) and (nRead > 0) do begin
            ReadConsoleInput(hIn, ir, 1, nRead);
            if (ir.EventType <> KEY_EVENT)
                or not ir.Event.KeyEvent.bKeyDown then Continue;  /// мышь игнорируем
            vk := ir.Event.KeyEvent.wVirtualKeyCode;
            case vk of
                VK_SPACE:             Exit(waRestart);
                VK_RETURN, VK_ESCAPE: Exit(waExit);
                else begin
                    paused := True;
                    Write(#13 + PadR('Paused. [Space]=restart    [Enter/Esc]=exit', 80));
                end;
            end;
        end;
        if not paused then begin
            sec := Round((deadline - Now) * 86400);
            if sec < 0 then sec := 0;
            if sec <> lastSec then begin
                Write(#13 + LZ(sec, 3) + '...  [Space]=restart    [Enter/Esc]=exit    [AUTO-ACTION in '+LZ(TimeoutSec)+' sec ]');
                lastSec := sec;
            end;
            if Now >= deadline then begin
                WriteLn;
                if AutoRestart then Exit(waRestart) else Exit(waExit);
            end;
        end;
        Sleep(50);
    end;
end;
{$ELSE}
function WaitAction(TimeoutSec: Integer; AutoRestart: Boolean): TWaitAction;
begin
    Sleep(TimeoutSec * 1000);
    if AutoRestart then Result := waRestart else Result := waExit;
end;
{$ENDIF}

end.
