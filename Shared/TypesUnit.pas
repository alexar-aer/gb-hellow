unit TypesUnit;
   /// <summary>
   ///   Common type definitions for the project.
   ///   Separated to keep units under 200 lines.
   /// </summary>
interface

{$mode delphi}{$H+}
uses
    Graphics,
    Types;

type
    /// <summary>
    /// DrawMode:
    ///   NoDrawings, Eraser(white-fill-circle),
    ///   Dots (fill circles), Lines(thick=Width), FillCircles,
    ///   Rectangle (no fill), SelectRect (Dash XOR lines).
    /// </summary>
    TDrawModes = (dmNone, dmEraser, dmDots, dmLines, dmCircles,
        dmRectangles, dmSelect);

    /// <summary> Line style for drawing operations. </summary>
    TLineStyle = (lsSolid, lsDot, lsDash, lsXorPreview,
        lsDashXorSelect);

    /// <summary>
    ///   Pending command-list (Create new window, close current window, update menus...)
    /// </summary>
    TPendingCommands = (pcNop, pcCreate, pcClose, pcUpdateMenu);

    /// <summary> State of a screen point. </summary>
    TScreenPointState = (stError, stDefault, stDisable, stPanning,
        stDrag, stSelect, stHover, stGrid, stBackground, stCursor);

    /// <summary> Global application state. </summary>
    TGlobalState = (gsError, gsDefault, gsPanning,
        gsMoving, gsNeedRedraw);

    /// <summary>
    ///   Color values for screen points.
    /// </summary>
    TScreenColor = record
        ColorError:    TColor;
        ColorDefault:  TColor;
        ColorDisabled: TColor;
        ColorPanning:  TColor;
        ColorDragging: TColor;
        ColorSelected: TColor;
        ColorHover:    TColor;
        ColorGrid:     TColor;
        ColorBackground: TColor;
        ColorCursor:   TColor;
    end;
    /// <summary>
    /// Files Backup modes.
    /// </summary>
    TBackupMode = (bmNoBackup, bmBackup7ZIP, bmBackupSystem);

    /// <summary>
    /// LOG/StringLists Truncate modes.
    /// Every string is started by: "X [YYYYMMDD-HHNNSS]", where X = Flag/Level.
    /// </summary>
    TTruncateMode = (tmTodayOnly, tmByDate, tmByLines, tmBySize);

    ///<summary>TNodeIndex index type</summary>
    TNodeIndex = integer;
    /// <summary>Unique handle for screen points.</summary>
    TScreenPointHandle = integer;
    PScreenPointHandle = ^TScreenPointHandle;
    /// <summary> ScreenValue/Width for screen points.</summary>
    TScreenPointWidth = integer;

    /// <summary> Screen point with state and color.</summary>
    PScreenPoint = ^TScreenPoint;

    TScreenPoint = record
        Position: TPoint;
        Color:    TScreenColor;
        Width:    TScreenPointWidth;
        State:    TScreenPointState;
        Handle:   TScreenPointHandle;
    end;

    TScreenPointsArray = array of TScreenPoint;
    TPointArray  = array of TPoint;
    TRectArray   = array of TRect;
    THandleArray = array of TScreenPointHandle;

    /// <summary>Drawing state record.</summary>
    TDrawState = record
        Color: TColor;
        Width: TScreenPointWidth;
        Style: TLineStyle;
        Mode:  TDrawModes;               //TPenMode;
    end;

    /// <summary>Snapping mouse cursor modes enumeration.</summary>
    TSnapMode = (smNoSnap, smGrid, smAxis, smCustom);
    /// <summary>Checkered grid with thick lines by every C_GRID_THICK_FACTOR.</summary>
    TGridMode = (gmNoDraw, gmDotted, gmCheckered, gmMesh);
    /// <summary>
    ///   Grid snapping and drawing parameters.
    /// </summary>
    TGridSnapDrawParams = record
        StepX:    integer;
        StepY:    integer;
        SnapMode: TSnapMode;
        GridMode: TGridMode;
    end;

    /// <summary>Comparison result for TMassive.Sort callback.</summary>
    TCompareResult = (crLess, crEqual, crGreater);

    /// <summary>Callback for TMassive.ForEach operation.</summary>
    TCallbackForEach = procedure(AIndex: integer; AData: Pointer) of object;

    /// <summary>Callback for TMassive.Sort comparison.</summary>
    TCallbackCompare = function(AIndex1, AIndex2: integer): TCompareResult of
        object;

    /// <summary>Callback for TMassive.Exchange two elements.</summary>
    TCallbackExchange = function(AIndex1, AIndex2: integer): boolean of
        object;

    /// <summary>Callback for TMassive.CreateElement in Deserialize.</summary>
    TCallbackCreateElement = function(const AStr: string): Pointer of object;

    /// <summary>Callback for TMassive.Serialize for element conversion.</summary>
    TCallbackToString = function(AData: Pointer): string of object;

const
    VK_RETURN = 13;
    VK_DOWN   = 80;
    VK_UP     = 81;
    C_DEMO_LICENSE = 'DEMO LICENSE';

    /// <summary>Default colors.</summary>
    C_Color_Default = clBlack;
    C_Color_Error = clFuchsia;
    C_Color_Disabled = clDkGray;
    C_Color_Panning = clLtGray;
    C_Color_Drag = clBlue;
    C_Color_Select = clRed;
    C_Color_Hover = clYellow;
    C_Color_Grid = clLtGray;
    C_Color_Cursor = clWhite;
    C_COLOR_BACKGROUND = clAppWorkspace;

const
    C_CenterPointWidth: TScreenPointWidth = 3;  // Point(0,0) ScreenValue/Width
    C_FakeWidth: TScreenPointWidth = -1;
    // Default value for ScreenValue/Width
    C_FakeIndex: TNodeIndex = -1;  // Default value for NotIndex
    C_FakeHandle: TScreenPointHandle = -1;  // Default value for NotHandle
    C_GRID_THICK_FACTOR = 5; // Every 5-cell drawing with bold lines
    C_RULER_TICK_BOLD = 50;  // Set wich pixels will marked by bold Ticks
    C_RULER_TICK_EVERY = 10;
    C_CONTROL_HEIGHT = 20; // Height of lower control panel (default)
    C_CONTROL_WIDTH = 700; // Width of lower control panel (default)
    C_BORDER_WIDTH = 10; // Width of Border Measure panels
    C_NEAR_THRESHOLD = 10;          // Snap distance
    C_NEAR_TRESSHOLD_SQUARE = C_NEAR_THRESHOLD * C_NEAR_THRESHOLD;
    C_MAXIMAL_AXES_DISTANCE = 46340;    // <= SQRT(MaxInt);
    C_RULER_SIZE = 20;

    /// <summary>TBucket Default size (2D-grid -50..+50 x -50..+50 = 101x101).</summary>
    C_BucketDefaultSize = 50; /// <summary>Default bucket size.</summary>
    /// <summary>Default search radius multiplier.</summary>
    C_BucketSearchRadiusMultiplier = 2;

    /// <summary>
    ///   Generates unique screen point handles.
    ///   Decrements from MaxInt.
    /// </summary>
function GetScreenPointHandle: TScreenPointHandle;

implementation

var
    /// <summary>Last generated handle.</summary>
    LastScreenPointHandle: TScreenPointHandle;

procedure ResetScreenPointHandle;
begin
    LastScreenPointHandle := MaxInt;
end;

function GetScreenPointHandle: TScreenPointHandle;
begin
    Dec(LastScreenPointHandle);
    // Bypass Handle = -1 !!!
    if LastScreenPointHandle = C_FakeHandle then
        Dec(LastScreenPointHandle);
    Result := LastScreenPointHandle;
end;

initialization
    {$IFNDEF  TypesUnitInitialized}
{$DEFINE  TypesUnitInitialized}
    ResetScreenPointHandle;
    {$ENDIF}
end.
