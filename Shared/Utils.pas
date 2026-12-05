unit Utils;
   ///$Author$ AlexAR
   ///$Date$ 12.09.2026 13:41:52
   /// Утилиты и функции
   /// - синтаксический сахар (упрощают код)
   /// - преобразования значений
   /// - математика
   /// - графика
interface

{$mode delphi}{$H+}
uses
    Classes,
    Graphics,
    LoggerUnit,// Логирование действий
    SysUtils, // for IntToStr, Trim, StrToIntDef
    Types,     // Для TPoint
    TypesUnit; // Для новых типов (TPointArray)

   /// Синтаксический сахар
function Min(A, B: integer): integer;
function Max(A, B: integer): integer;
function InBound(V, A, B: integer): boolean;
function InBoundEx(V, A, B: integer): boolean;
function PosEx(const SubStr, S: string; Offset: integer = 1): integer;

function InIndex(const AIndex: integer; AIntDynArray: TIntegerDynArray): boolean;
    overload;
function InIndex(const AIndex: integer; AIntDynArray: TPointArray): boolean; overload;


function IfThen(What: boolean; IfTrue: integer = 1; IfFalse: integer = 0): integer;
    overload;
function IfThen(What: boolean; IfTrue: double = 1.0; IfFalse: double = 0.0): double;
    overload;
function IfThen(What: boolean; IfTrue: string = 'TRUE';
    IfFalse: string = 'FALSE'): string; overload;

// --- Функции получения стандартных и преобразования значений ---
function FakePoint(DefX: integer = -1; DefY: integer = -1): TPoint;
function FakeScreenPoint(AWidth: integer = -1; AHandle: integer = -1): TScreenPoint;
function ShiftPos(APos: TPoint; Shift: integer): TRect;
function LZ(V: integer; Width: word = 2): string;
function Pos2Str(Pos: TRect; Width: word = 3; Divider: string = 'x'): string; overload;
function Pos2Str(Pos: TPoint; Width: word = 3; Divider: string = ':'): string; overload;
function Pos2Str(X, Y: integer; Width: word = 3; Divider: string = ':'): string;
    overload;
function IntArrayToString(Arr: TIntegerDynArray; Splitter: string = ',';
    Width: integer = 3): string;
function PointArrayToString(Arr: TPointArray; Splitter: string = ', ';
    Width: integer = 4; PointSplit: string = ':'): string;
function StringListSlice(AList: TStringList; StartIndex: integer;
    LastIndex: integer = -1): TStringList;

function GetStateStr(AState: TScreenPointState): string;
function DrawModeToString(AMode: TDrawModes): string;
function TrimLZ(AStr: string): string;
function GetInt(AStr: string = '00001234'; DefVal: integer = -1): integer;

/// Математика
function RectWidth(ARect: TRect): integer;
function RectHeight(ARect: TRect): integer;
function Lerp(V, A, B: integer): integer;
function CatmullRomPoint(const P0, P1, P2, P3: TPoint; t: double): TPoint;
procedure PrepareCatmullRomPoints(const InputPoints: TPointArray;
    out ExtendedPoints: TPointArray);
function Progress(V, A, B: integer): double;
function RoundToGrid(AVal, GridStep: integer): integer; overload;
function RoundToGrid(APos, AGrid: TPoint): TPoint; overload;
function OffsetPoint(APoint: TPoint; Dx: integer = 1; Dy: integer = 1): TPoint; overload;
function OffsetPoint(APoint, AOffset: TPoint): TPoint; overload;
function BacksetPoint(APoint: TPoint; Dx: integer = 1; Dy: integer = 1): TPoint; overload;
function BacksetPoint(APoint, AOffset: TPoint): TPoint; overload;

function Ceil(AVal: integer; ACeil: integer = 10): integer;
function Map(AValue: integer; AStart, AEnd: integer; AMapStart: integer = 0;
    AMapEnd: integer = 100): integer;

/// Графика
function GetStandartScreenColor(ADefaultColor: TColor = C_Color_Default): TScreenColor;
function GetContrastTextColor(BGColor: TColor): TColor;
function GetScreenColor(PNode: PScreenPoint): TColor;
procedure SetScreenColor(PNode: PScreenPoint; AColor: TColor);

var
    // --- Глобальная переменная для генерации Handle ---
    LastScreenPointHandle: TScreenPointHandle;

implementation

procedure InitLastHandle;
begin
    LastScreenPointHandle := MaxInt;
    if AppLogger <> nil then begin
        AppLogger.Info('ScreenPointHandle reset to: ' + LZ(LastScreenPointHandle))
    end;
end;

function FakePoint(DefX: integer = -1; DefY: integer = -1): TPoint;
begin
    Result := Point(DefX, DefY);
end;

function FakeScreenPoint(AWidth: integer = -1; AHandle: integer = -1): TScreenPoint;
begin
    with Result do begin
        Position := FakePoint;
        Color    := GetStandartScreenColor;
        Width    := AWidth;
        State    := stError;
        Handle   := AHandle;
    end;
end;

function ShiftPos(APos: TPoint; Shift: integer): TRect;
begin
    with Result do begin
        Top    := APos.X - Shift;
        Left   := APos.Y - Shift;
        Bottom := APos.X + Shift;
        Right  := APos.Y + Shift;
    end;
end;

function LZ(V: integer; Width: word = 2): string;
begin
    Result := IntToStr(Abs(V));
    while Length(Result) < Width do begin
        Result := '0' + Result
    end;
    if V < 0 then begin
        Result := '-' + Result
    end;
end;

function Min(A, B: integer): integer;
begin
    if A < B then begin
        Result := A
    end else begin
        Result := B
    end;
end; //func

function Max(A, B: integer): integer;
begin
    if A > B then begin
        Result := A
    end else begin
        Result := B
    end;
end; //func

function InBound(V, A, B: integer): boolean;
     /// Check A <= V <= B, where A<B
begin
    Result := (V >= Min(A, B)) and (V <= Max(A, B));
end;

function InBoundEx(V, A, B: integer): boolean;
    /// Check A < V < B, where A<B
begin
    Result := (V > Min(A, B)) and (V < Max(A, B));
end;

function InIndex(const AIndex: integer; AIntDynArray: TIntegerDynArray): boolean;
     /// Check AIndex in (0..Length] of TIntegerDynArray
begin
    Result := (AIndex >= 0) and (AIndex < Length(AIntDynArray));
end; //func

function InIndex(const AIndex: integer; APointArray: TPointArray): boolean;
    /// Check AIndex in (0..Length] of TIntegerDynArray
begin
    Result := (AIndex >= 0) and (AIndex < Length(APointArray));
end; //func

function RectWidth(ARect: TRect): integer;
begin
    Result := ARect.Right - ARect.Left;
end;

function RectHeight(ARect: TRect): integer;
begin
    Result := ARect.Bottom - ARect.Top;
end;

function Lerp(V, A, B: integer): integer;
    // return Linear interpoation
begin
    Result := Min(A, B) + V * (Max(A, B) - Min(A, B));
end;

function CatmullRomPoint(const P0, P1, P2, P3: TPoint; t: double): TPoint;
    //CatmullRom — Кубический сплайн, который проходит через все заданные точки.
    // t = 0..1: Double (прогресс)
var
    t2, t3, f0, f1, f2, f3: double;
begin
    t2 := t * t;
    t3 := t2 * t;

    // Коэффициенты для каждой точки
    f0 := (-t3 + 2 * t2 - t) * 0.5;
    f1 := (3 * t3 - 5 * t2 + 2) * 0.5;
    f2 := (-3 * t3 + 4 * t2 + t) * 0.5;
    f3 := (t3 - t2) * 0.5;

    Result.X := Round(P0.X * f0 + P1.X * f1 + P2.X * f2 + P3.X * f3);
    Result.Y := Round(P0.Y * f0 + P1.Y * f1 + P2.Y * f2 + P3.Y * f3);
end;

procedure PrepareCatmullRomPoints(const InputPoints: TPointArray;
    out ExtendedPoints: TPointArray);
// CatmullRom требует по одной дополнительной точке до первой и
// после последней, чтобы корректно обработать края.
// Самый простой способ — «отразить» крайние точки
var
    i, N: integer;
begin
    N := Length(InputPoints);
    if N >= 2 then begin
        SetLength(ExtendedPoints, N + 2);
        ExtendedPoints[0] := BacksetPoint(InputPoints[1], InputPoints[0]);
        for i := 0 to N - 1 do begin
            ExtendedPoints[i + 1] := InputPoints[i];
        end;
        ExtendedPoints[N + 1] :=
            OffsetPoint(InputPoints[N - 1], BacksetPoint(InputPoints[N - 1],
            InputPoints[N - 2]));
    end;//if N >= 2
end;


function Progress(V, A, B: integer): double;
    /// Return Progress 0..1 of V between A..B
var
    Start, Stop: integer;
begin
    Start := Min(A, B);
    Stop  := Max(A, B);
    if Stop - Start > 0 then begin
        Result := (V - Start) / (Stop - Start)
    end else begin
        Result := 0.0
    end;
    if Result > 1.0 then begin
        Result := 1.0
    end;
    if Result < 0.0 then begin
        Result := 0.0
    end;
end; //func

function Pos2Str(Pos: TRect; Width: word = 3; Divider: string = 'x'): string;
begin
    Result := Pos2Str(Pos.Right - Pos.Left, Pos.Bottom - Pos.Top, Width, Divider);
end;

function Pos2Str(Pos: TPoint; Width: word = 3; Divider: string = ':'): string;
begin
    Result := Pos2Str(Pos.X, Pos.Y, Width, Divider);
end;

function Pos2Str(X, Y: integer; Width: word = 3; Divider: string = ':'): string;
begin
    Result := LZ(X, Width) + Divider + LZ(Y, Width);
end;

function IntArrayToString(Arr: TIntegerDynArray; Splitter: string = ',';
    Width: integer = 3): string;
var
    i: integer;
begin
    Result := '';
    if Length(Arr) > 0 then begin
        for i := Low(Arr) to High(Arr) do begin
            if i > Low(Arr) then begin
                Result := Result + Splitter
            end;
            Result     := Result + LZ(Arr[i], Width);
        end
    end;
end; //func

function PointArrayToString(Arr: TPointArray; Splitter: string = ', ';
    Width: integer = 4; PointSplit: string = ':'): string;
var
    i: integer;
begin
    Result := '';
    if Length(Arr) > 0 then begin
        for i := Low(Arr) to High(Arr) do begin
            if i > Low(Arr) then begin
                Result := Result + Splitter
            end;
            Result     := Result + Pos2Str(Arr[i], Width, PointSplit);
        end
    end;
end;//func

function RoundToGrid(AVal, GridStep: integer): integer; overload;
begin
    if GridStep = 0 then begin
        Result := AVal
    end // Защита от деления на ноль
    else begin
        Result := ((AVal + GridStep div 2) div GridStep) * GridStep
    end;
end;

function RoundToGrid(APos, AGrid: TPoint): TPoint; overload;
begin
    Result.X := RoundToGrid(APos.X, AGrid.X);
    Result.Y := RoundToGrid(APos.Y, AGrid.Y);
end; //func

function OffsetPoint(APoint: TPoint; Dx: integer = 1; Dy: integer = 1): TPoint; overload;
begin
    Result.X := APoint.X + Dx;
    Result.Y := APoint.Y + Dy;
end;

function OffsetPoint(APoint, AOffset: TPoint): TPoint; overload;
begin
    Result := OffsetPoint(APoint, AOffset.X, AOffset.Y);
end;
function BacksetPoint(APoint: TPoint; Dx: integer = 1; Dy: integer = 1): TPoint; overload;
begin
    Result.X := APoint.X - Dx;
    Result.Y := APoint.Y - Dy;
end;

function BacksetPoint(APoint, AOffset: TPoint): TPoint; overload;
begin
    Result := OffsetPoint(APoint, AOffset.X, AOffset.Y);
end;

function Ceil(AVal: integer; ACeil: integer = 10): integer;
var
    Quotient: integer;
begin
    if ACeil = 0 then begin
        Result := AVal;
        Exit;
    end;

    if AVal >= 0 then begin
        Result   := ((AVal + ACeil - 1) div ACeil) * ACeil
    end else begin
        Quotient := AVal div ACeil; // Div округляет к -inf
        if (AVal mod ACeil) <> 0 then
            // Остаток не ноль, значит, было округление вниз
        begin
            Dec(Quotient)
        end;
        // Чтобы округлить вверх (в сторону 0), нужно уменьшить частное на 1
        Result := Quotient * ACeil;
    end;
end;

/// Maps an integer value from a source range [AStart, AEnd] to a target range [AMapStart, AMapEnd].
/// Uses linear interpolation with double-precision arithmetic to preserve scaling accuracy.
   /// @param AValue The input value to be transformed.
   /// @param AStart The minimum value of the source interval.
   /// @param AEnd The maximum value of the source interval.
   /// @param AMapStart The minimum value of the target interval. Default is 0.
   /// @param AMapEnd The maximum value of the target interval. Default is 100.
/// @return The mapped integer result. Defaults to AMapStart if the source interval span is zero.

function Map(AValue: integer; AStart, AEnd: integer; AMapStart: integer = 0;
    AMapEnd: integer = 100): integer;
    /// Maps an integer value from a source range [AStart, AEnd] to a target range [AMapStart, AMapEnd].
var
    InputSpan, OutputSpan: integer;
    NormalizedPos:  double;
    IsSafeToDivide: boolean;
begin
    // Calculate the width of both intervals
    InputSpan      := AEnd - AStart;
    OutputSpan     := AMapEnd - AMapStart;
    IsSafeToDivide := False;
    // Validate divisor against zero to prevent runtime exceptions
    if (InputSpan <> 0) = True then begin
        IsSafeToDivide := True
    end;
        // Execute scaling calculation only when mathematical operation is valid
    if (IsSafeToDivide = True) then begin
        // Determine relative position of AValue within the source span
        NormalizedPos := (AValue - AStart) / InputSpan;
        // Translate relative position to the target span and round to integer
        Result := Round(AMapStart + (NormalizedPos * OutputSpan));
    end else begin
        Result := AMapStart
    end // Assign default boundary when source span is degenerate
    ;   //else if IsSafeToDivide
end; //func

function IfThen(What: boolean; IfTrue: integer = 1; IfFalse: integer = 0): integer;
begin
    if What then begin
        Result := IfTrue
    end else begin
        Result := IfFalse
    end;
end;

function IfThen(What: boolean; IfTrue: double = 1.0; IfFalse: double = 0.0): double;
begin
    if What then begin
        Result := IfTrue
    end else begin
        Result := IfFalse
    end;
end;

function IfThen(What: boolean; IfTrue: string = 'TRUE';
    IfFalse: string = 'FALSE'): string;
begin
    if What then begin
        Result := IfTrue
    end else begin
        Result := IfFalse
    end;
end;

function GetStandartScreenColor(ADefaultColor: TColor = C_Color_Default): TScreenColor;
begin
    //TState = (stError, stDefault, stDisable, stPanning,
    //    stDrag, stSelect, stHover, stGrid, stBackground, stCursor);
    with Result do begin
        ColorError    := C_Color_Error;
        ColorDefault  := ADefaultColor;
        ColorDisabled := C_Color_Disabled;
        ColorPanning  := C_Color_Panning;
        ColorDragging := C_Color_Drag;
        ColorSelected := C_Color_Select;
        ColorHover    := C_Color_Hover;
        ColorGrid     := C_Color_Grid;
        ColorBackground := C_COLOR_BACKGROUND;
        ColorCursor   := C_Color_Cursor;
    end; //with
end;

function GetContrastTextColor(BGColor: TColor): TColor;
var
    C, R, G, B, Lum: integer;
begin
    C      := ColorToRGB(BGColor);
    R      := C and $FF;
    G      := (C shr 8) and $FF;
    B      := (C shr 16) and $FF;
    // W3C formula of luminance (0..255)
    Lum    := (R * 299 + G * 587 + B * 114) div 1000;
    Result := IfThen(Lum > 100, clBlack, clWhite);
    if AppLogger <> nil then begin
        AppLogger.Debug('For text color:' + LZ(BGColor) + ' luminance=' +
            LZ(Lum) + '->' + LZ(Result))
    end;
end; //func

function GetScreenColor(PNode: PScreenPoint): TColor;
begin
    //TState = (stError, stDefault, stDisable, stPanning,
    //    stDrag, stSelect, stHover, stGrid, stBackground, stCursor);
    Result := C_Color_Error;
    if PNode <> nil then begin
        with PNode^, PNode^.Color do begin
            case State of
                stDefault: begin
                    Result := ColorDefault
                end;
                stDisable: begin
                    Result := ColorDisabled
                end;
                stPanning: begin
                    Result := ColorPanning
                end;
                stDrag: begin
                    Result := ColorDragging
                end;
                stSelect: begin
                    Result := ColorSelected
                end;
                stHover: begin
                    Result := ColorHover
                end;
                stGrid: begin
                    Result := ColorGrid
                end;
                stBackground: begin
                    Result := ColorBackground
                end;
                stCursor: begin
                    Result := ColorCursor
                end;
            else // stError :
            begin
                Result := ColorError
            end;
            end
        end
    end; //Case/With/if PNode <> nil
end;

procedure SetScreenColor(PNode: PScreenPoint; AColor: TColor);
begin
    //TState = (stError, stDefault, stDisable, stPanning,
    //    stDrag, stSelect, stHover, stGrid, stBackground, stCursor);
    if PNode <> nil then begin
        with PNode^, PNode^.Color do begin
            case State of
                stDefault: begin
                    ColorDefault  := AColor
                end;
                stDisable: begin
                    ColorDisabled := AColor
                end;
                stPanning: begin
                    ColorPanning  := AColor
                end;
                stDrag: begin
                    ColorDragging := AColor
                end;
                stSelect: begin
                    ColorSelected := AColor
                end;
                stHover: begin
                    ColorHover    := AColor
                end;
                stGrid: begin
                    ColorGrid     := AColor
                end;
                stBackground: begin
                    ColorBackground := AColor
                end;
                stCursor: begin
                    ColorCursor   := AColor
                end;
            else // stError :
            begin
                ColorError := AColor
            end;
            end
        end
    end; //case with if PNode <> nil
end;     //proc

function GetStateStr(AState: TScreenPointState): string;
    ///Convert TState to their string representation
begin
    //TState = (stError, stDefault, stDisable, stPanning,
    //    stDrag, stSelect, stHover, stGrid, stBackground, stCursor);
    case AState of
        stDefault: begin
            Result := 'DEFAULT'
        end;
        stDisable: begin
            Result := 'DISABLE'
        end;
        stPanning: begin
            Result := 'PANNING'
        end;
        stDrag: begin
            Result := 'DRAG'
        end;
        stSelect: begin
            Result := 'SELECT'
        end;
        stHover: begin
            Result := 'HOVER'
        end;
        stGrid: begin
            Result := 'GRID'
        end;
        stBackground: begin
            Result := 'BKGND'
        end;
        stCursor: begin
            Result := 'CURSOR'
        end;
    else begin
        Result := 'ERROR'
    end;
    end; //case
end;     //func

function TrimLZ(AStr: string): string;
    ///Trim string from leading zeroes
begin
    Result := Trim(AStr);
    if Result <> '' then begin
        while Result[1] = '0' do begin
            Result := Copy(Result, 2, MaxInt)
        end
    end; //if Result <> ''
end;

function GetInt(AStr: string = '00001234'; DefVal: integer = -1): integer;
    //** FUNCTION
    //* <descr>Return integer value from string representation</descr>
    //* <in> AStr: string '00001234'
    //*     DefVal: Integer = -1</in>
    //* <out>StrToIntDef(TrimLZ(string), defval=-1); </out>
    //**
begin
    Result := StrToIntDef(TrimLZ(AStr), DefVal);
end; // func

function PosEx(const SubStr, S: string; Offset: integer = 1): integer;
    //** FUNCTION PosEx
    //* <descr>Return position of SubStr in S, start from Offset </descr>
    //* <in> SubStr='\n', S = '000123\n' </in>
    //* <out> 7 or 0 (if nothing) </out>
    //**
var
    SearchStr: string;
begin
    Result := 0;
    if (Offset > 0) and (Offset <= Length(S)) and (SubStr <> '') then begin
        SearchStr := Copy(S, Offset, MaxInt);
        Result    := Pos(SubStr, SearchStr);
        if Result > 0 then begin
            Result := Result + Offset - 1
        end;
    end;//if Offset>0
end;

function DrawModeToString(AMode: TDrawModes): string;
    //** FUNCTION
    //* <descr>Return string representation of TDrawModes</descr>
    //* <in> AMode = dmNop..dmCircles </in>
    //* <out> 'NOP'..'CIRC'</out>
    //**
begin
    case AMode of
        dmNone: begin
            Result := ''
        end;
        dmDots: begin
            Result := 'DOTS'
        end;
        dmLines: begin
            Result := 'LINES'
        end;
        dmEraser: begin
            Result := 'ERASE'
        end;
        dmCircles: begin
            Result := 'CIRCLE'
        end;
        dmRectangles: begin
            Result := 'RECT'
        end;
        //dmTubes: Result := 'TUBE';
        dmSelect: begin
            Result := 'SELECT'
        end;
        //dmCurves: Result := 'CURVE';

    else begin
        Result := '--'
    end;
    end; //case AMode
end;     // func

function StringListSlice(AList: TStringList; StartIndex: integer;
    LastIndex: integer = -1): TStringList;
    /// Get items of TStringList from Start to Last
var
    i: integer;
begin
    Result := nil;
    if (AList <> nil) and (AList.Count > 0) and (AList.Count < StartIndex) then begin
        Result := TStringList.Create;
        if LastIndex = -1 then begin
            LastIndex := AList.Count - 1
        end;
        for i := StartIndex to LastIndex do begin
            Result.Add(AList.Strings[i])
        end; //for i
    end;     //if AList<> nil
end; //func

initialization
    InitLastHandle;

end.
