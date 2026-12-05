unit uGraphics;

interface

uses
    /// 3 Commons uses:
    Classes,
    Graphics,
    SysUtils,

    /// 4 Project uses:
    uConfig,
    uConsts,
    uTypes;

procedure DrawBackground(AColor: TColor = clGreen);

implementation

procedure DrawBackground(AColor: TColor);
begin
    if Config.Canvas <> nil then begin
        with Config.Canvas do begin
            Brush.Style := bsSolid;
            Brush.Color := AColor;
            FillRect(Config.WorkRect);
        end;                            //with Config.Canvas
    end;                                //if <> nil
end;

end.

