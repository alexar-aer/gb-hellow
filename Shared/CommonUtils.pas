unit CommonUtils;
// Общие вспомогательные функции (не зависящие от бизнес-логики)

// ==== ==== ==== ==== ==== ==== INTERFACE ==== ==== ==== ==== ==== ====
interface

uses
    Graphics,
    Windows,
    SysUtils,
    Classes,
    CommonTypes;

// Условное логирование (простая реализация)
function LogDate(const Prefix: string = '['; const Suffix: string =
    ']'): string;                       //='[YYYYMMDD-HHNNSS]'

procedure SimpleLog(const Msg: string; const LogFile: string =
    'COMMONUTILS.LOG');

{ --- Базовые математические функции --- }
function Min(A, B: Integer): Integer;
function Max(A, B: Integer): Integer;
function InBound(V, A, B: Integer): Boolean;
function InBoundEx(V, A, B: Integer): Boolean;
function InIndexDynArray(const AIndex: Integer; ADynArray:
    TIntegerDynArray): Boolean;

{ --- Функции 2D-геометрии --- }
function RectWidth(ARect: TRect): Integer;
function RectHeight(ARect: TRect): Integer;
function Lerp(V, A, B: Integer): Integer;
function Progress(V, A, B: Integer; EnableRangeOverride: boolean =
    False): Double;
function Map(AValue: Integer; AStart, AEnd, BStart, BEnd: Integer):
    Integer;
function RoundToGrid(AVal, GridStep: Integer): Integer; overload;
function RoundToGrid(APos, AGrid: TPoint): TPoint; overload;
function Ceil(AVal: Integer; ACeil: Integer = 10): Integer;
function Distance(A, B: TPoint): Integer;  // Chebyshev distance (square)
function GetNormal(APoint: TPoint; ALine: TRect): TPoint;
function GetIntersect(APoint: TPoint; ALine: TRect): TPoint;
function GetOffsetPoint(AOrig, ANew: TPoint): TPoint;
procedure OffsetPoint(out APoint: TPoint; const AOffset: TPoint);
overload;
procedure OffsetPoint(out APoint: TPoint; const OffsetX: integer = 1;
    OffsetY: Integer = 1); overload;
procedure AddUniquePoint(var AArray: TPointDynArray; APoint: TPoint);

{ --- Работа со строками --- }
function LZ(V: Integer; Width: Word = 2): string;
function PosEx(const SubStr, S: string; Offset: Integer = 1): Integer;
function TrimLZ(AStr: string): string;
function GetInt(AStr: string; DefVal: Integer = -1): Integer;
function HandleArrayToString(Arr: TScreenHandleDynArray; Splitter:
    string = ','; Width: Integer = 3): string;

{ --- Условные операторы --- }
function IfThen(What: Boolean; IfTrue, IfFalse: Integer): Integer;
overload;
function IfThen(What: Boolean; IfTrue, IfFalse: Double): Double;
overload;
function IfThen(What: Boolean; IfTrue, IfFalse: string): string;
overload;

{ --- Преобразование координат --- }
function Pos2Str(Pos: TRect; Width: Word = 3; Divider: string = 'x'):
    string; overload;
function Pos2Str(Pos: TPoint; Width: Word = 3; Divider: string = ':'):
    string; overload;
function Pos2Str(X, Y: Integer; Width: Word = 3; Divider: string =
    ':'): string; overload;

// Генераторы Default значений
function GetFakeScreenPoint(const X: integer = C_Fake_Integer; const
    Y: integer =
    C_Fake_Integer): TScreenPoint; overload;
function GetFakeScreenPoint(const APoint: TPoint): TScreenPoint;
overload;

function GetFakePosition(const X: integer = C_Fake_Integer; const Y:
    integer = C_Fake_Integer):
    TScreenPosition;
function GetFakeScreenWidth(const AWidth: Integer = C_Fake_Integer):
    Integer;
function GetFakeScreenColor(const ADefColor: TColor =
    C_Color_Default): TScreenColor;

{ --- Цвет и контраст --- }
function GetContrastTextColor(BGColor: TColor): TColor;
function GetScreenColorForState(const AScreenColor: TScreenColor; const
    AState: TScreenPointState): TColor;

// ==== ==== ==== ==== ==== ==== implementation ==== ==== ==== ==== ==== ====
implementation

function LogDate(const Prefix: string = '['; const Suffix: string =
    ']'):
    string;                             //='[YYYYMMDD-HHNNSS]'
begin
    Result := Prefix + FormatDateTime('yyyymmdd-hhnnss', Now) +
        Suffix;
end;                                    //func

procedure SimpleLog(const Msg: string; const LogFile: string =
    'COMMONUTILS.LOG');
var
    F                    : TextFile;
begin
    if LogFile <> '' then begin
{$I-}
        try
            AssignFile(F, LogFile);
            if FileExists(LogFile) then
                Append(F)
            else
                Rewrite(F);
            WriteLn(F, Msg);
            CloseFile(F);
        except
            // Молча игнорируем ошибки логирования
        end;
{$I+}
    end;                                //if LogFile <> ''
end;

{ Min }

function Min(A, B: Integer): Integer;
begin
    if A < B then Result := A else Result := B;
end;

{ Max }

function Max(A, B: Integer): Integer;
begin
    if A > B then Result := A else Result := B;
end;

{ InBound }

function InBound(V, A, B: Integer): Boolean;
begin
    Result := (V >= Min(A, B)) and (V <= Max(A, B));
end;

{ InBound Exсluding borders }

function InBoundEx(V, A, B: Integer): Boolean;
begin
    Result := (V > Min(A, B)) and (V < Max(A, B));
end;

{ InIndexDynArray }

function InIndexDynArray(const AIndex: Integer; ADynArray:
    TIntegerDynArray):
    Boolean;
begin
    Result := (AIndex >= 0) and (AIndex < Length(ADynArray));
end;

{ RectWidth }

function RectWidth(ARect: TRect): Integer;
begin
    Result := Max(ARect.Right, ARect.Left) - Min(ARect.Right,
        ARect.Left);
end;

{ RectHeight }

function RectHeight(ARect: TRect): Integer;
begin
    Result := Max(ARect.Bottom, ARect.Top) - Min(ARect.Bottom,
        ARect.Top);
end;

{ Lerp, линейная интерполяция}

function Lerp(V, A, B: Integer): Integer;
begin
    Result := Min(A, B) + V * (Max(A, B) - Min(A, B));
end;

{ Progress, относительное расположение V между A..B}

function Progress(V, A, B: Integer; EnableRangeOverride: boolean =
    False): Double;
var
    StartVal, StopVal    : Integer;
begin
    StartVal := Min(A, B);
    StopVal := Max(A, B);
    if StopVal - StartVal > 0 then
        Result := (V - StartVal) / (StopVal - StartVal)
    else
        Result := 0.0;

    if not EnableRangeOverride then begin
        if Result > 1.0 then Result := 1.0;
        if Result < 0.0 then Result := 0.0;
    end;

end;                                    // func Progress

{ Map, трансляция из A- в B-диапазон}

function Map(AValue: Integer; AStart, AEnd, BStart, BEnd: Integer):
    Integer;
var
    InputSpan, OutputSpan: Integer;
    NormalizedPos        : Double;
begin
    InputSpan := AEnd - AStart;
    OutputSpan := BEnd - BStart;
    if InputSpan <> 0 then begin
        NormalizedPos := (AValue - AStart) / InputSpan;
        Result := Round(BStart + (NormalizedPos * OutputSpan));
    end else
        Result := AStart;
end;

{ RoundToGrid, привязка к узлу сетки}

function RoundToGrid(AVal, GridStep: Integer): Integer;
begin
    if GridStep = 0 then
        Result := AVal
    else
        Result := ((AVal + GridStep div 2) div GridStep) * GridStep;
end;

function RoundToGrid(APos, AGrid: TPoint): TPoint;
begin
    Result.X := RoundToGrid(APos.X, AGrid.X);
    Result.Y := RoundToGrid(APos.Y, AGrid.Y);
end;

{ Ceil, приземление}

function Ceil(AVal: Integer; ACeil: Integer = 10): Integer;
var
    Quotient             : Integer;
begin
    if ACeil = 0 then begin
        Result := AVal;
        Exit;
    end;
    if AVal >= 0 then
        Result := ((AVal + ACeil - 1) div ACeil) * ACeil
    else begin
        Quotient := AVal div ACeil;
        if (AVal mod ACeil) <> 0 then
            Dec(Quotient);
        Result := Quotient * ACeil;
    end;
end;

/// <summary>
///   Calculates Chebyshev distance between two points.
///   Returns max(|dx|, |dy|). Square snap zone.
/// </summary>

function Distance(A, B: TPoint): Integer;
var
    DX, DY               : Integer;
begin
    DX := Abs(A.X - B.X);
    DY := Abs(A.Y - B.Y);
    if DX > DY then begin
        Result := DX;
    end else begin
        Result := DY;
    end;
end;

/// <summary>
///   Projects APoint onto infinite line defined by ALine segment.
///   Result may lie outside ALine bounds (t < 0 or t > 1).
/// </summary>

function GetNormal(APoint: TPoint; ALine: TRect): TPoint;
var
    DX, DY, LenSq, T     : Double;
    AX, AY, BX, BY       : Integer;
begin
    AX := ALine.Left;
    AY := ALine.Top;
    BX := ALine.Right;
    BY := ALine.Bottom;
    DX := BX - AX;
    DY := BY - AY;
    LenSq := DX * DX + DY * DY;
    if LenSq = 0 then begin
        Result := Point(AX, AY);        // Degenerate line
    end else begin
        T := ((APoint.X - AX) * DX + (APoint.Y - AY) * DY) / LenSq;
        Result := Point(Round(AX + T * DX), Round(AY + T * DY));
    end;
end;

/// <summary>
///   Returns intersection of perpendicular from APoint to ALine segment.
///   If projection falls outside segment, returns fake point (C_Fake_Integer).
/// </summary>

function GetIntersect(APoint: TPoint; ALine: TRect): TPoint;
var
    DX, DY, LenSq, T     : Double;
    AX, AY, BX, BY       : Integer;
begin
    AX := ALine.Left;
    AY := ALine.Top;
    BX := ALine.Right;
    BY := ALine.Bottom;
    DX := BX - AX;
    DY := BY - AY;
    LenSq := DX * DX + DY * DY;
    if LenSq = 0 then begin
        Result := GetFakePosition;
    end else begin
        T := ((APoint.X - AX) * DX + (APoint.Y - AY) * DY) / LenSq;
        if (T >= 0.0) and (T <= 1.0) then begin
            Result := Point(Round(AX + T * DX), Round(AY + T * DY));
        end else begin
            Result := GetFakePosition;  // Outside segment
        end;
    end;
end;

/// <summary>
///   Return Offset of AOrig and ANew.
/// </summary>

function GetOffsetPoint(AOrig, ANew: TPoint): TPoint;
begin
    Result.X := ANew.X - AOrig.X;
    Result.Y := ANew.Y - AOrig.Y;
end;                                    //func

/// <summary>
///   Move APoint by Offset: TPoint.
/// </summary>

procedure OffsetPoint(out APoint: TPoint; const AOffset: TPoint);
    overload;
begin
    OffsetPoint(APoint, AOffset.X, AOffset.Y);
end;                                    //proc

/// <summary>
///   Move APoint by Offset X,Y.
/// </summary>

procedure OffsetPoint(out APoint: TPoint; const OffsetX: integer = 1;
    OffsetY: Integer = 1); overload;
begin
    Inc(APoint.X, OffsetX);
    Inc(APoint.Y, OffsetY);
end;                                    //proc

/// <summary>
///   Adds point to dynamic array if not duplicate.
/// </summary>

procedure AddUniquePoint(var AArray: TPointDynArray; APoint: TPoint);
var
    i, N                 : Integer;
    Found                : Boolean;
begin
    //    if (APoint.X = C_Fake_Integer) or (APoint.Y = C_Fake_Integer) then
    //        Exit;
    N := Length(AArray);
    Found := False;
    i := 0;
    while i < N do begin
        if (AArray[i].X = APoint.X) and (AArray[i].Y = APoint.Y) then
            begin
            Found := True;
            i := N;                     // Break loop
        end;
        Inc(i);
    end;
    if not Found then begin
        SetLength(AArray, N + 1);
        AArray[N] := APoint;
    end;
end;

{ LZ – дополнение нулями }

function LZ(V: Integer; Width: Word = 2): string;
begin
    Result := IntToStr(Abs(V));
    while Length(Result) < Width do
        Result := '0' + Result;
    if V < 0 then Result := '-' + Result;
end;

{ PosEx }

function PosEx(const SubStr, S: string; Offset: Integer = 1): Integer;
var
    SearchStr            : string;
begin
    Result := 0;
    if (Offset < 1) or (Offset > Length(S)) or (SubStr = '') then
        Exit;
    SearchStr := Copy(S, Offset, MaxInt);
    Result := Pos(SubStr, SearchStr);
    if Result > 0 then
        Result := Result + Offset - 1;
end;

{ TrimLZ }

function TrimLZ(AStr: string): string;
begin
    Result := Trim(AStr);
    if Result <> '' then
        while Result[1] = '0' do
            Result := Copy(Result, 2, MaxInt);
end;

{ GetInt }

function GetInt(AStr: string; DefVal: Integer = -1): Integer;
begin
    Result := StrToIntDef(TrimLZ(AStr), DefVal);
end;

{ IntArrayToString }

function HandleArrayToString(Arr: TScreenHandleDynArray; Splitter:
    string = ','; Width: Integer = 3): string;
var
    i                    : Integer;
begin
    Result := '';
    for i := Low(Arr) to High(Arr) do begin
        if i > Low(Arr) then
            Result := Result + Splitter;
        Result := Result + LZ(Arr[i], Width);
    end;
end;

{ IfThen для Integer }

function IfThen(What: Boolean; IfTrue, IfFalse: Integer): Integer;
begin
    if What then Result := IfTrue else Result := IfFalse;
end;

{ IfThen для Double }

function IfThen(What: Boolean; IfTrue, IfFalse: Double): Double;
begin
    if What then Result := IfTrue else Result := IfFalse;
end;

{ IfThen для string }

function IfThen(What: Boolean; IfTrue, IfFalse: string): string;
begin
    if What then Result := IfTrue else Result := IfFalse;
end;

{ Pos2Str для TRect }

function Pos2Str(Pos: TRect; Width: Word = 3; Divider: string = 'x'):
    string;
begin
    Result := Pos2Str(Pos.Right - Pos.Left, Pos.Bottom - Pos.Top,
        Width, Divider);
end;

{ Pos2Str для TPoint }

function Pos2Str(Pos: TPoint; Width: Word = 3; Divider: string = ':'):
    string;
begin
    Result := Pos2Str(Pos.X, Pos.Y, Width, Divider);
end;

{ Pos2Str для X,Y }

function Pos2Str(X, Y: Integer; Width: Word = 3; Divider: string =
    ':'): string;
begin
    Result := LZ(X, Width) + Divider + LZ(Y, Width);
end;

{ ГЕНЕРАТОРЫ ДЕФОЛТНЫХ ЗНАЧЕНИЙ}

function GetFakeScreenPoint(const X: integer = C_Fake_Integer; const
    Y: integer =
    C_Fake_Integer): TScreenPoint;
begin
    Result := GetFakeScreenPoint(Point(X, Y));
end;                                    //func

function GetFakeScreenPoint(const APoint: TPoint): TScreenPoint;
begin
    with Result do begin
        Handle := C_Fake_Screen_Handle;
        Position := GetFakePosition(APoint.X, APoint.Y);
        Width := GetFakeScreenWidth;
        Color := GetFakeScreenColor;
        State := stDefault;
    end;                                //with
end;                                    //func

function GetFakePosition(const X: integer = C_Fake_Integer; const Y:
    integer = C_Fake_Integer):
    TScreenPosition;
begin
    Result.X := X;
    Result.Y := Y;
end;                                    //func

function GetFakeScreenWidth(const AWidth: Integer = C_Fake_Integer):
    Integer;
begin
    Result := AWidth;
end;                                    //func

function GetFakeScreenColor(const ADefColor: TColor =
    C_Color_Default): TScreenColor;
begin
    with Result do begin
        ColorError := C_Color_Error;
        ColorDefault := ADefColor;
        ColorDisabled := C_Color_Disabled;
        ColorPanning := C_Color_Panning;
        ColorDragging := C_Color_Drag;
        ColorSelected := C_Color_Select;
        ColorHover := C_Color_Hover;
        ColorGrid := C_Color_Grid;
        ColorBackground := C_COLOR_BACKGROUND;
        ColorCursor := C_Color_Cursor;
    end;                                //with Result
end;                                    //func

{ GetContrastTextColor }

function GetContrastTextColor(BGColor: TColor): TColor;
var
    C, R, G, B, Lum      : Integer;
begin
    C := ColorToRGB(BGColor);
    R := C and $FF;
    G := (C shr 8) and $FF;
    B := (C shr 16) and $FF;
    Lum := (R * 299 + G * 587 + B * 114) div 1000;
    if Lum > 128 then
        Result := clBlack
    else
        Result := clWhite;
end;

function GetScreenColorForState(const AScreenColor: TScreenColor; const
    AState: TScreenPointState): TColor;
begin
    with AScreenColor do begin
        case AState of
            stDefault: Result := ColorDefault;
            stDisable: Result := ColorDisabled;
            stPanning: Result := ColorPanning;
            stDrag: Result := ColorDragging;
            stSelect: Result := ColorSelected;
            stHover: Result := ColorHover;
            stGrid: Result := ColorGrid;
            stBackground: Result := ColorBackground;
            stCursor: Result := ColorCursor;
            else
                Result := ColorError;
        end;                            //case AState
    end;                                //with
end;                                    //func

// ==== ==== ==== ==== ==== ==== INITIALIZATION ==== ==== ==== ==== ==== ====
initialization

end.

