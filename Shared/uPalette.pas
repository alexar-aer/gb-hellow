/// MicroShop palette: accent/contrast/system colors, Day-Night gamma
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uPalette;
interface
uses
    SysUtils,
    Classes,
    Windows,
    Graphics,
    Controls,
    Forms,
    StdCtrls,
    ComCtrls,
    ExtCtrls;

type
    TGammaMode = (gmDay, gmNight);

    /// 3 Color math
function AccentColor(ABack: TColor): TColor;
function ContrastColor(ABack: TColor): TColor;
function DarkenColor(AColor: TColor; APercent: Integer): TColor;
/// 3 Group colors (KV-aware)
function GroupBackColor(const AGroup: string; ADef: TColor): TColor;
function ColorToKV(AColor: TColor): string;
function KVToColor(const S: string; ADef: TColor): TColor;
/// 3 Windows-10 standard palette
function StdPanelBack: TColor;
function StdListBack: TColor;
function StdFontColor: TColor;
/// 7 Gamma Day/Night
function GammaMode: TGammaMode;
procedure SetGamma(AMode: TGammaMode);
procedure ToggleGamma;
function PanelBack: TColor;
function ListBack: TColor;
function FontColor: TColor;
procedure ApplyGamma(AForm: TForm);

/// 2 HTML colors (#RRGGBB, как в CSS/HTML)
function TryParseColor(const S: string; out AColor: TColor): Boolean;
function ParseColor(const S: string; ADef: TColor): TColor;
function ColorToHTML(AColor: TColor): string; /// '#RRGGBB'
function ColorToDelphi(AColor: TColor): string; /// '$00BBGGRR'
function NormalizeColorHTML(const S: string): string;

implementation
// ==== ==== ==== ==== ==== IMPLEMENTATION ==== ==== ==== ==== ==== ====
uses Dialogs;                           //for ShowMessage
var
    FGamma               : TGammaMode = gmDay;

const
    C_HTML_ARTISTRY      = '#FFE4E8'; /// groupbackcolor=#FFE4E8; // нежно-розовый  цвет группы
    C_HTML_NUTRILITE     = '#C6E6B3'; /// groupbackcolor=#C6E6B3; // трав€нисто-зелЄный цвет группы
    C_HTML_HOME          = '#D6EAF8'; /// groupbackcolor=#D6EAF8; // бледно-голубой цвет группы
    C_BACK_ARTISTRY      = $00E8E4FF; /// RGB(255,228,232) нежно-розовый
    C_BACK_NUTRILITE     = $00B3E6C6; /// RGB(198,230,179) трав€нисто-зелЄный
    C_BACK_HOME          = $00F8EAD6; /// RGB(214,234,248) бледно-голубой
    C_NIGHT_PANEL        = $003A3A3A;
    C_NIGHT_LIST         = $00252525;
    C_NIGHT_FONT         = $00E8E8E8;
    //#FFAE88 // бледно-жЄлтый
    //#A6FFFF //небесный
    //#A8D5D5 //168 168 213 // ћокрый песок цвет SATINICUE

    //#B56B44	Artistry
    //#FFF1E8   фон Artistry
    //#447659	Nutrilite
    //#F5FCF1 фон Nutrilite
    //#9AAACD	Home
    //#2B5299 фон Home
    //#8B3E3D	Aux
    //#FFEBEB фон Aux

function AccentColor(ABack: TColor): TColor;
/// доминирующа€ компонента фона -> 255, остальные -> 0
var
    r, g, b              : Byte;
begin
    ABack := ColorToRGB(ABack);
    r := GetRValue(ABack);
    g := GetGValue(ABack);
    b := GetBValue(ABack);
    if (r >= g) and (r >= b) then Result := RGB(255, g, b)
    else if (g >= r) and (g >= b) then Result := RGB(r, 255, b)
    else Result := RGB(r, g, 255);
end;                                    //func

function ContrastColor(ABack: TColor): TColor;
/// YIQ-€ркость: чЄрный или белый, что лучше видно
var
    y                    : Integer;
begin
    ABack := ColorToRGB(ABack);
    y := ((ABack and $0000FF) * 299 + (ABack and $00FF00 shr 8) * 587
        + (ABack and $FF0000 shr 16) * 114) div 1000;
    if y > 125 then Result := clBlack else Result := clWhite;
end;                                    //func

function DarkenColor(AColor: TColor; APercent: Integer): TColor;
begin
    AColor := ColorToRGB(AColor);
    Result := RGB(GetRValue(AColor) * APercent div 100,
        GetGValue(AColor) * APercent div 100,
        GetBValue(AColor) * APercent div 100);
end;                                    //func

function GroupBackColor(const AGroup: string; ADef: TColor): TColor;
var
    u                    : string;
begin
    u := UpperCase(AGroup);
    if Pos('ARTISTRY', u) > 0 then Result := C_BACK_ARTISTRY
    else if Pos('NUTRILITE', u) > 0 then Result := C_BACK_NUTRILITE
    else if (Pos('HOME', u) > 0) or (Pos('ESPRING', u) > 0) then
        Result := C_BACK_HOME
    else Result := ADef;
end;                                    //func

function ColorToKV(AColor: TColor): string;
begin
    Result := IntToHex(AColor and $FFFFFF, 6);
end;                                    //func

function KVToColor(const S: string; ADef: TColor): TColor;
begin
    Result := ParseColor(S, ADef);
end;                                    //func

function StdPanelBack: TColor;
begin
    Result := GetSysColor(COLOR_BTNFACE);
end;

function StdListBack: TColor;
begin
    Result := GetSysColor(COLOR_WINDOW);
end;

function StdFontColor: TColor;
begin
    Result := GetSysColor(COLOR_WINDOWTEXT);
end;

function GammaMode: TGammaMode;
begin
    Result := FGamma;
end;

procedure SetGamma(AMode: TGammaMode);
begin
    FGamma := AMode;
end;

procedure ToggleGamma;
begin
    if FGamma = gmDay then FGamma := gmNight else FGamma := gmDay;
end;                                    //proc

function PanelBack: TColor;
begin
    if FGamma = gmNight then Result := C_NIGHT_PANEL
    else Result := StdPanelBack;
end;                                    //func

function ListBack: TColor;
begin
    if FGamma = gmNight then Result := C_NIGHT_LIST
    else Result := StdListBack;
end;                                    //func

function FontColor: TColor;
begin
    if FGamma = gmNight then Result := C_NIGHT_FONT
    else Result := StdFontColor;
end;                                    //func

procedure ApplyGamma(AForm: TForm);

    procedure Walk(C: TControl);
    var
        i                : Integer;
    begin
        if C is TPanel then
            (C as TPanel).Color := PanelBack
        else if C is TListBox then begin
            (C as TListBox).Color := ListBack;
            (C as TListBox).Font.Color := FontColor;
        end else if C is TTreeView then begin
            (C as TTreeView).Color := ListBack;
            (C as TTreeView).Font.Color := FontColor;
        end else if C is TEdit then begin
            (C as TEdit).Color := ListBack;
            (C as TEdit).Font.Color := FontColor;
        end else if C is TLabel then
            (C as TLabel).Font.Color := FontColor
        else if C is TCheckBox then
            (C as TCheckBox).Font.Color := FontColor;
        if C is TWinControl then
            for i := 0 to (C as TWinControl).ControlCount - 1 do
                Walk((C as TWinControl).Controls[i]);
    end;
begin
    AForm.Color := PanelBack;
    Walk(AForm);
end;                                    //proc

function TryParseColor(const S: string; out AColor: TColor): Boolean;
var
    t                    : string;
    r, g, b              : Integer;
begin
    Result := False;
    t := Trim(S);
    if t = '' then Exit;
    if t[1] = '$' then begin            /// $00BBGGRR как есть
        if (Length(t) = 9) and (Copy(t, 2, 2) = '00') then begin
            AColor := TColor(StrToIntDef(t, -1));
            Result := AColor <> TColor(-1);
        end;
        Exit;
    end;
    if t[1] = '#' then Delete(t, 1, 1); /// далее RR GG BB (HTML)
    if Length(t) >= 6 then begin
        r := StrToIntDef('$' + Copy(t, 1, 2), -1);
        g := StrToIntDef('$' + Copy(t, 3, 2), -1);
        b := StrToIntDef('$' + Copy(t, 5, 2), -1);
        if (r >= 0) and (g >= 0) and (b >= 0) then begin
            AColor := RGB(r, g, b);
            Result := True;
        end;
    end;
end;                                    //func

function ParseColor(const S: string; ADef: TColor): TColor;
begin
    if not TryParseColor(S, Result) then Result := ADef;
end;                                    //func

function ColorToHTML(AColor: TColor): string;
begin
    Result := '#' + IntToHex(GetRValue(AColor), 2)
        + IntToHex(GetGValue(AColor), 2)
        + IntToHex(GetBValue(AColor), 2);
end;                                    //func

function ColorToDelphi(AColor: TColor): string;
begin
    Result := '$' + IntToHex(AColor and $FFFFFF, 6);
end;                                    //func

function NormalizeColorHTML(const S: string): string;
var
    c                    : TColor;
begin
    if TryParseColor(S, c) then Result := ColorToHTML(c)
    else Result := S;                   /// не распознали Ч не трогаем
end;                                    //func
end.
// ==== ==== ==== ==== ==== ==== ==== END. ==== ==== ==== ==== ==== ====

