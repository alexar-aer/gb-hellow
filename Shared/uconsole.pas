/// Console scrollback fix (Crt shrinks buffer to window size)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uConsole;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface

uses
  {$IFDEF WINDOWS}
    Windows,
  {$ENDIF}
  SysUtils;

const
  C_ScrollRows = 32765;   /// можно до 32765
  C_ConsoleWidth: integer = 79;

procedure FixConsoleScrollback;

implementation

procedure FixConsoleScrollback;
{$IFDEF WINDOWS}
var
    h                    : THandle;
    bi                   : TConsoleScreenBufferInfo;
    sz                   : TCoord;
begin
    h := GetStdHandle(STD_OUTPUT_HANDLE);
    if (h = 0) or (h = INVALID_HANDLE_VALUE) then Exit;
    if not GetConsoleScreenBufferInfo(h, bi) then Exit;
    if bi.dwSize.Y >= C_ScrollRows then Exit;
    sz.X := bi.dwSize.X;             /// ширину не трогаем
    sz.Y := C_ScrollRows;
    SetConsoleScreenBufferSize(h, sz);
    C_ConsoleWidth := sz.X;
end;
{$ELSE}
begin
end;
{$ENDIF}

end.
