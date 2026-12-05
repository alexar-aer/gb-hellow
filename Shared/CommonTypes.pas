unit CommonTypes;

// Общие типы и константы для всех модулей проекта

// ==== ==== ==== ==== ==== ==== INTERFACE ==== ==== ==== ==== ==== ====
interface
{$IFNDEF CommonTypesPas}
{$DEFINE CommonTypesPas}

uses
    Graphics,
    Classes,
    Contnrs,
    Types;

const
    // Имя файла для логирования программы
    DEFAULT_LOG_FILE     = 'application.log';

    // Коэффициенты для расчёта яркости фона (для контрастного текста)
    C_LUMINANCE_R        = 299;
    C_LUMINANCE_G        = 587;
    C_LUMINANCE_B        = 114;
    C_LUMINANCE_DIV      = 1000;
    C_LUMINANCE_THRESHOLD = 120;        //128

const
    // Стандартные цвета для экранных объектов
    C_Color_Default      = clBlack;     // Стандартный цвет рисования
    C_Color_Error        = clFuchsia;       // Цвет ошибки
    C_Color_Disabled     = clGray;      // Цвет отключённого элемента
    C_Color_Panning      = clLime; // Цвет панорамируемого элемента
    C_Color_Drag         = clAqua;      // Цвет перемещаемого элемента
    C_Color_Select       = clBlue;      // Цвет выделенного элемента
    C_Color_Hover        = clYellow; // Цвет элемента ближнего к курсору
    C_Color_Grid         = clSilver;    // Цвет элементов сетки
    C_COLOR_BACKGROUND   = clBtnFace;   // Цвет подложки
    C_Color_Cursor       = clBlack;     // Цвет курсора

    C_Fake_Integer       = -1; // Дефолтное значение координаты и Width
    C_Status_Important   = True; // Константа для важного статуса
    C_Grid_Treshold      = 20; // Максимальное расстояние привязки к сетке

const // Типизированные константы, которые можно программно корректировать
    C_Near_Treshold      = 10;
    C_SNAP_DEFAULT_LENGTH: Integer = C_Near_Treshold;  // расстояние привязки точек
    C_DEFAULT_GRID_STEP  : Integer = C_Grid_Treshold; // шаг сетки
    C_SPAN_WIDTH         : Integer = C_Near_Treshold div 2;  //размер отступов

type
    TColorItem = 0..7;                  // Index into C_PureColorsArray

    // Безопасный список объектов с владением (замена TList)
    // Базовый класс уже есть в Contnrs - TObjectList, но для удобства создадим псевдоним
    TObjectList = Contnrs.TObjectList;

    // Событие для уведомления об изменении данных
    TObjectChangedEvent = procedure(Sender: TObject) of object;

    // Идентификатор объектов
    TScreenHandle = integer;

    // Координаты экранных точек
    TScreenPosition = TPoint;

    // Состояния TScreenPoint
    TScreenPointState = (
        stError,
        stDefault,
        stDisable,
        stPanning,
        stDrag,
        stSelect,
        stHover,
        stGrid,
        stBackground,
        stCursor
        );

    // Набор цветов для каждого состояния
    TScreenColor = record
        ColorError: TColor;
        ColorDefault: TColor;
        ColorDisabled: TColor;
        ColorPanning: TColor;
        ColorDragging: TColor;
        ColorSelected: TColor;
        ColorHover: TColor;
        ColorGrid: TColor;
        ColorBackground: TColor;
        ColorCursor: TColor;
    end;

    // Структура экранной точки
    PScreenPoint = ^TScreenPoint;
    TScreenPoint = record
        Handle: TScreenHandle;
        Position: TScreenPosition;
        Color: TScreenColor;
        Width: Integer;
        State: TScreenPointState;
    end;

    // Режимы рисования
    TDrawModes = (
        dmNone,
        dmDots,
        dmLines,
        dmEraser,
        dmCircles,
        dmRectangles,
        dmSelect
        );

    //Динамические массивы стандартных типов
    TScreenHandleDynArray = array of TScreenHandle;
    TIntegerDynArray = array of integer;
    TScreenPointDynArray = array of TScreenPoint;
    TScreenPositionsDynArray = array of TScreenPosition;
    TPointDynArray = array of TPoint;
    TRectDynArray = array of TRect;
    TColorArray = array of TColor;

    /// <summary>Line orientation types.</summary>
    TLineOrientation = (loHorizontal, loVertical, loDiagonalDown,
        loDiagonalUp);

const
    C_Fake_Screen_Handle = Low(TScreenHandle);  //Невозможное значение Handle

function GetScreenHandle: TScreenHandle;
{$ENDIF}                                //IFNDEF CommonTypesPas

// ==== ==== ==== ==== ==== ==== IMPLEMENTATION ==== ==== ==== ==== ==== ====
implementation

{$IFNDEF CommonTypesPasScreenHandle}
{$DEFINE CommonTypesPasScreenHandle}

var
    LastScreenHandle     : TScreenHandle;

function GetScreenHandle: TScreenHandle;
begin
    Result := LastScreenHandle;
    Dec(LastScreenHandle);
end;
{$ENDIF}                                // IFNDEF CommonTypesPasScreenHandle

// ==== ==== ==== ==== ==== ==== INITIALIZATION ==== ==== ==== ==== ==== ====
initialization

{$IFNDEF CommonTypesPasLastScreenHandle}
{$DEFINE CommonTypesPasLastScreenHandle}
    LastScreenHandle := High(TScreenHandle);
{$ENDIF} // IFNDEF CommonTypesPasLastScreenHandle

finalization

{$IFDEF CommonTypesPas}
{$UNDEF CommonTypesPas}
    LastScreenHandle := Low(TScreenHandle);
{$ENDIF}                                // IFDEF CommonTypesPas

end.

