unit Commons;

interface

function Max(a, b: integer): integer;
function Min(a, b: integer): integer;
function LZ(V:integer):String;

implementation

uses
  System.SysUtils, Vcl.Forms;

{ AdjustResolution ******************************************************* }
{ Данная процедура масштабирует все дочерние формы данной формы для        }
{ соответствия текущему разрешению                                         }
{ ************************************************************************ }
procedure AdjustResolution(oForm:TForm);
var
  iPercentage:integer;
begin
  if Screen.Width > 640 then
  begin
    iPercentage:=Round(((Screen.Width-640)/640)*100)+100;
    oForm.ScaleBy(iPercentage,100);
  end;
end;
function Max(a, b: integer): integer;
begin
  if a > b then
    Result := a
  else
    Result := b;

end;

function Min(a, b: integer): integer;
begin
  if a < b then
    Result := a
  else
    Result := b;
end;

function LZ;
begin
  Result := IntToStr(V);
end;
end.
