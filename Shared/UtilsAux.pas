unit UtilsAux;

// ==== ==== ==== ==== ==== ==== INTERFACE ==== ==== ==== ==== ==== ====
interface

uses
  Classes, Graphics, CommonTypes, ApplicationConstantsUnit;

// Создание фиктивной точки
function FakePoint(DefX: Integer = -1; DefY: Integer = -1): TPoint;
function FakeScreenPoint(const AWidth: Integer = -1): TScreenPoint;

// Работа с цветами состояний
function GetStandartScreenColor(const ADefaultColor: TColor = C_Color_Default): TScreenColor;
function GetScreenColor(PNode: PScreenPoint): TColor;
procedure SetScreenColor(PNode: PScreenPoint; const AColor: TColor);

// Преобразование состояний в строку
function GetStateStr(const AState: TScreenPointState): string;
function DrawModeToString(const AMode: TDrawModes): string;

// Работа со списками строк
function StringListSlice(AList: TStringList; const StartIndex: Integer; const LastIndex: Integer = -1): TStringList;

// ==== ==== ==== ==== ==== ==== IMPLEMENTATION ==== ==== ==== ==== ==== ====
implementation

uses
  SysUtils;

function FakePoint(const DefX: Integer = -1; const DefY: Integer = -1): TPoint;
begin
  Result := Point(DefX, DefY);
end;

function FakeScreenPoint(const AWidth: Integer = -1): TScreenPoint;
begin
  with Result do
  begin
    Handle := GetScreenHandle;
    Position := FakePoint;
    Color := GetStandartScreenColor;
    Width := AWidth;
    State := stError;
  end;
end;

function GetStandartScreenColor(const ADefaultColor: TColor = C_Color_Default): TScreenColor;
begin
  with Result do
  begin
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
  end;
end;

function GetScreenColor(PNode: PScreenPoint): TColor;
begin
    Result := C_Color_Error;
    if PNode <> nil then
    begin
    	case PNode^.State of
            stDefault: Result := Color.ColorDefault;
            stDisable: Result := Color.ColorDisabled;
            stPanning: Result := Color.ColorPanning;
            stDrag:    Result := Color.ColorDragging;
            stSelect:  Result := Color.ColorSelected;
            stHover:   Result := Color.ColorHover;
            stGrid:    Result := Color.ColorGrid;
            stBackground: Result := Color.ColorBackground;
            stCursor:  Result := Color.ColorCursor;
        else
            Result := Color.ColorError;
        end;//case
    end;//if <> nil 	
end;//func

procedure SetScreenColor(PNode: PScreenPoint; const AColor: TColor);
begin
  if PNode <> nil then with PNode^ do begin
      case State of
        stDefault: Color.ColorDefault := AColor;
        stDisable: Color.ColorDisabled := AColor;
        stPanning: Color.ColorPanning := AColor;
        stDrag:    Color.ColorDragging := AColor;
        stSelect:  Color.ColorSelected := AColor;
        stHover:   Color.ColorHover := AColor;
        stGrid:    Color.ColorGrid := AColor;
        stBackground: Color.ColorBackground := AColor;
        stCursor:  Color.ColorCursor := AColor;
      else
        Color.ColorError := AColor;
      end;//case
  end;//with PNode^ if <> nil  
end;//proc

function GetStateStr(const AState: TScreenPointState): string;
begin
  case AState of
    stDefault:     Result := 'DEFAULT';
    stDisable:     Result := 'DISABLE';
    stPanning:     Result := 'PANNING';
    stDrag:        Result := 'DRAG';
    stSelect:      Result := 'SELECT';
    stHover:       Result := 'HOVER';
    stGrid:        Result := 'GRID';
    stBackground:  Result := 'BKGND';
    stCursor:      Result := 'CURSOR';
  else
    Result := 'ERROR';
  end;
end;

function DrawModeToString(const AMode: TDrawModes): string;
begin
  case AMode of
    dmNone:       Result := '';
    dmDots:       Result := 'DOTS';
    dmLines:      Result := 'LINES';
    dmEraser:     Result := 'ERASE';
    dmCircles:    Result := 'CIRCLE';
    dmRectangles: Result := 'RECT';
    dmSelect:     Result := 'SELECT';
  else
    Result := '--';
  end;
end;

function StringListSlice(AList: TStringList; const StartIndex: Integer; const LastIndex: Integer = -1): TStringList;
var
  i: Integer;
begin
  Result := nil;
  if (AList <> nil) and (AList.Count > 0) and (StartIndex < AList.Count) then
  begin
    Result := TStringList.Create;
    if LastIndex = -1 then LastIndex := AList.Count - 1;
    for i := StartIndex to LastIndex do
      Result.Add(AList.Strings[i]);
  end;
end;

// ==== ==== ==== ==== ==== ==== INITIALIZATION ==== ==== ==== ==== ==== ====
initialization

end.