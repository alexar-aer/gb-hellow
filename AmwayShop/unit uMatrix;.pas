unit uMatrix;

interface

uses
  Types, Classes, Controls, Graphics, uTools;

const
  C_COLOR_CELL_OFF = clWhite;
  C_COLOR_CELL_ON  = clBlue;
  C_COLOR_GRID     = clSilver;

type
  TMatrix = class(TGraphicControl)
  private
    FGridSize: TPoint;          // Number of cells in X and Y
    FCellSize: TPoint;          // Size of each cell in pixels
    FOffset: TRect;             // Margins: Left, Top, Right, Bottom
    FShowGrid: Boolean;         // Draw thin gray lines between cells
    FState: array of Boolean;   // Cell state: ON/OFF
    FBackBuffer: TBitmap;       // Double-buffering bitmap
    FCanvas: TCanvas;           // Canvas of back buffer

    procedure UpdateBufferSize;
    procedure ComputeCellSize;
    procedure DrawGridLines;
    procedure DrawCells;
    function GetCellRect(const Col, Row: Integer): TRect;
    procedure SetGridSize(const Value: TPoint);
    procedure SetCellSize(const Value: TPoint);

  protected
    procedure Paint; override;
    procedure Resize; override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState;
      X, Y: Integer); override;

  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;

    procedure ClearCells;
    procedure ToggleCell(const Col, Row: Integer);
    function IsCellOn(const Col, Row: Integer): Boolean;

    property GridSize: TPoint read FGridSize write SetGridSize;
    property CellSize: TPoint read FCellSize write SetCellSize;
    property ShowGrid: Boolean read FShowGrid write FShowGrid default True;

  published
    property Align;
    property Color default clBtnFace;
    property ParentColor;
  end;

implementation

{******************************************************************************
 * Constructor: TMatrix.Create
 * ----------------------------------------------------------------------------
 * Creates a TMatrix component. Initializes internal arrays, sets default
 * grid size and cell size, prepares double-buffering bitmap, and sets
 * default margins.
 *
 * Parameters:
 *   AOwner - Owner component responsible for lifetime management.
 ******************************************************************************}
constructor TMatrix.Create(AOwner: TComponent);
begin
  inherited Create(AOwner);
  FGridSize.X := 10;
  FGridSize.Y := 10;
  FCellSize.X := 20;
  FCellSize.Y := 20;
  FOffset.Left := 10;
  FOffset.Top := 10;
  FOffset.Right := 10;
  FOffset.Bottom := 10;
  FShowGrid := True;
  SetLength(FState, FGridSize.X * FGridSize.Y);
  ClearCells;
  FBackBuffer := TBitmap.Create;
  FBackBuffer.PixelFormat := pf24bit;
  UpdateBufferSize;
  FCanvas := FBackBuffer.Canvas;
end;

{******************************************************************************
 * Destructor: TMatrix.Destroy
 * ----------------------------------------------------------------------------
 * Destroys the TMatrix component, frees allocated resources including
 * the double-buffering bitmap.
 *
 * Parameters:
 *   None.
 ******************************************************************************}
destructor TMatrix.Destroy;
begin
  FBackBuffer.Free;
  inherited Destroy;
end;

{******************************************************************************
 * Procedure: TMatrix.ClearCells
 * ----------------------------------------------------------------------------
 * Resets all cells to OFF state (white).
 *
 * Parameters:
 *   None.
 ******************************************************************************}
procedure TMatrix.ClearCells;
var
  I: Integer;
begin
  for I := 0 to High(FState) do
    FState[I] := False;
  Invalidate;
end;

{******************************************************************************
 * Procedure: TMatrix.ToggleCell
 * ----------------------------------------------------------------------------
 * Toggles the state of a specific cell (ON/OFF). If the cell coordinates
 * are out of bounds, nothing happens.
 *
 * Parameters:
 *   Col - Column index (0-based).
 *   Row - Row index (0-based).
 ******************************************************************************}
procedure TMatrix.ToggleCell(const Col, Row: Integer);
var
  Index: Integer;
begin
  if (Col >= 0) and (Col < FGridSize.X) and
     (Row >= 0) and (Row < FGridSize.Y) then
  begin
    Index := Row * FGridSize.X + Col;
    FState[Index] := not FState[Index];
    Invalidate;
  end;
end;

{******************************************************************************
 * Function: TMatrix.IsCellOn
 * ----------------------------------------------------------------------------
 * Checks whether a specific cell is currently ON (blue).
 *
 * Parameters:
 *   Col - Column index (0-based).
 *   Row - Row index (0-based).
 *
 * Returns:
 *   Boolean: True if the cell is ON, False otherwise.
 ******************************************************************************}
function TMatrix.IsCellOn(const Col, Row: Integer): Boolean;
var
  Index: Integer;
begin
  Result := False;
  if (Col >= 0) and (Col < FGridSize.X) and
     (Row >= 0) and (Row < FGridSize.Y) then
  begin
    Index := Row * FGridSize.X + Col;
    Result := FState[Index];
  end;
end;

{******************************************************************************
 * Procedure: TMatrix.SetGridSize
 * ----------------------------------------------------------------------------
 * Sets the number of cells in the grid (columns and rows). Reallocates
 * the internal state array and triggers a repaint.
 *
 * Parameters:
 *   Value - TPoint where X = number of columns, Y = number of rows.
 ******************************************************************************}
procedure TMatrix.SetGridSize(const Value: TPoint);
begin
  FGridSize := Value;
  SetLength(FState, FGridSize.X * FGridSize.Y);
  ClearCells;
  ComputeCellSize;
  Invalidate;
end;

{******************************************************************************
 * Procedure: TMatrix.SetCellSize
 * ----------------------------------------------------------------------------
 * Manually sets the pixel size of each cell. This overrides automatic
 * sizing based on client area. Triggers a repaint.
 *
 * Parameters:
 *   Value - TPoint where X = width, Y = height of each cell in pixels.
 ******************************************************************************}
procedure TMatrix.SetCellSize(const Value: TPoint);
begin
  FCellSize := Value;
  Invalidate;
end;

{******************************************************************************
 * Procedure: TMatrix.ComputeCellSize
 * ----------------------------------------------------------------------------
 * Computes optimal cell size to fit the entire grid within the client area,
 * taking margins into account. Ensures at least 1 pixel per cell.
 *
 * Parameters:
 *   None.
 ******************************************************************************}
procedure TMatrix.ComputeCellSize;
var
  AvailableW, AvailableH: Integer;
begin
  AvailableW := ClientWidth - FOffset.Left - FOffset.Right;
  AvailableH := ClientHeight - FOffset.Top - FOffset.Bottom;

  if FGridSize.X > 0 then
    FCellSize.X := MaxInt(1, AvailableW div FGridSize.X)
  else
    FCellSize.X := 1;

  if FGridSize.Y > 0 then
    FCellSize.Y := MaxInt(1, AvailableH div FGridSize.Y)
  else
    FCellSize.Y := 1;
end;

{******************************************************************************
 * Procedure: TMatrix.UpdateBufferSize
 * ----------------------------------------------------------------------------
 * Adjusts the size of the back-buffer bitmap to match the current client size.
 * Used for double-buffering to avoid flicker.
 *
 * Parameters:
 *   None.
 ******************************************************************************}
procedure TMatrix.UpdateBufferSize;
begin
  FBackBuffer.Width := ClientWidth;
  FBackBuffer.Height := ClientHeight;
end;

{******************************************************************************
 * Function: TMatrix.GetCellRect
 * ----------------------------------------------------------------------------
 * Returns the bounding rectangle of a specific cell in client coordinates.
 * This rectangle represents the full cell area including potential grid lines.
 *
 * Parameters:
 *   Col - Column index (0-based).
 *   Row - Row index (0-based).
 *
 * Returns:
 *   TRect: Rectangle representing the cell's bounds.
 ******************************************************************************}
function TMatrix.GetCellRect(const Col, Row: Integer): TRect;
begin
  Result.Left   := FOffset.Left + Col * FCellSize.X;
  Result.Top    := FOffset.Top + Row * FCellSize.Y;
  Result.Right  := Result.Left + FCellSize.X;
  Result.Bottom := Result.Top + FCellSize.Y;
end;

{******************************************************************************
 * Procedure: TMatrix.DrawGridLines
 * ----------------------------------------------------------------------------
 * Draws thin gray lines between cells if ShowGrid is True. Lines are drawn
 * on the back buffer canvas.
 *
 * Parameters:
 *   None.
 ******************************************************************************}
procedure TMatrix.DrawGridLines;
var
  Col, Row: Integer;
  R: TRect;
begin
  if not FShowGrid then
    Exit;

  FCanvas.Pen.Color := C_COLOR_GRID;
  FCanvas.Pen.Width := 1;
  FCanvas.Pen.Style := psSolid;

  // Vertical lines
  for Col := 1 to FGridSize.X - 1 do
  begin
    R := GetCellRect(Col, 0);
    FCanvas.MoveTo(R.Left, FOffset.Top);
    FCanvas.LineTo(R.Left, FOffset.Top + (FGridSize.Y * FCellSize.Y));
  end;

  // Horizontal lines
  for Row := 1 to FGridSize.Y - 1 do
  begin
    R := GetCellRect(0, Row);
    FCanvas.MoveTo(FOffset.Left, R.Top);
    FCanvas.LineTo(FOffset.Left + (FGridSize.X * FCellSize.X), R.Top);
  end;
end;

{******************************************************************************
 * Procedure: TMatrix.DrawCells
 * ----------------------------------------------------------------------------
 * Draws all cells. Each cell is drawn as a square of size
 * Rect(1, Grid.X-1, 1, Grid.Y-1) within its cell area. If ShowGrid is True,
 * a 1px gap is left between cells (filled with background color). If
 * ShowGrid is False, cells are drawn edge-to-edge with no gap.
 *
 * Parameters:
 *   None.
 ******************************************************************************}
procedure TMatrix.DrawCells;
var
  Col, Row: Integer;
  R, CellR: TRect;
  Index: Integer;
begin
  for Col := 0 to FGridSize.X - 1 do
  begin
    for Row := 0 to FGridSize.Y - 1 do
    begin
      CellR := GetCellRect(Col, Row);
      Index := Row * FGridSize.X + Col;

      if FShowGrid then
      begin
        R.Left   := CellR.Left + 1;
        R.Top    := CellR.Top + 1;
        R.Right  := CellR.Left + FCellSize.X - 1;
        R.Bottom := CellR.Top + FCellSize.Y - 1;
      end
      else
      begin
        R := CellR;
      end;

      if FState[Index] then
        FCanvas.Brush.Color := C_COLOR_CELL_ON
      else
        FCanvas.Brush.Color := C_COLOR_CELL_OFF;

      FCanvas.Pen.Style := psClear;
      FCanvas.FillRect(R);
    end;
  end;
end;

{******************************************************************************
 * Procedure: TMatrix.Paint
 * ----------------------------------------------------------------------------
 * Renders the entire matrix to the back buffer, then copies the back buffer
 * to the control's canvas. Fills background, draws grid lines (if enabled),
 * and draws all cells.
 *
 * Parameters:
 *   None.
 ******************************************************************************}
procedure TMatrix.Paint;
begin
  inherited Paint;
  ComputeCellSize;
  UpdateBufferSize;

  FCanvas.Brush.Color := Color;
  FCanvas.FillRect(Rect(0, 0, ClientWidth, ClientHeight));

  DrawCells;
  DrawGridLines;

  Canvas.Draw(0, 0, FBackBuffer);
end;

{******************************************************************************
 * Procedure: TMatrix.Resize
 * ----------------------------------------------------------------------------
 * Handles control resize. Updates back buffer dimensions and recomputes
 * cell sizes to fit the new client area.
 *
 * Parameters:
 *   None.
 ******************************************************************************}
procedure TMatrix.Resize;
begin
  inherited Resize;
  if (ClientWidth > 0) and (ClientHeight > 0) then
  begin
    UpdateBufferSize;
    ComputeCellSize;
    Invalidate;
  end;
end;

{******************************************************************************
 * Procedure: TMatrix.MouseDown
 * ----------------------------------------------------------------------------
 * Handles mouse click events. Converts mouse coordinates to cell indices
 * and toggles the corresponding cell state.
 *
 * Parameters:
 *   Button - Mouse button that was pressed.
 *   Shift  - Shift/Ctrl/Alt state at the time of click.
 *   X, Y   - Mouse position in client coordinates.
 ******************************************************************************}
procedure TMatrix.MouseDown(Button: TMouseButton; Shift: TShiftState;
  X, Y: Integer);
var
  Col, Row: Integer;
begin
  inherited MouseDown(Button, Shift, X, Y);

  GetCellIndex(Point(X, Y), FOffset.Left, FOffset.Top,
    FCellSize.X, FCellSize.Y, Col, Row);

  if (Col >= 0) and (Col < FGridSize.X) and
     (Row >= 0) and (Row < FGridSize.Y) then
    ToggleCell(Col, Row);
end;

end.

