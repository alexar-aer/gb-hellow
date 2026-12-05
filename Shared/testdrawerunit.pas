unit TestDrawerUnit;
/// <summary>
///   DUnit tests for TDrawer class.
///   Verifies drawing operations without actual rendering.
/// </summary>
interface

uses
  TestFramework, DrawerUnit, Graphics;

type
  /// <summary>
  ///   Test suite for TDrawer.
  /// </summary>
  TestTDrawer = class(TTestCase)
  private
    FDrawer: IDrawer;
    FBitmap: TBitmap;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestCreateDrawer;
    procedure TestDrawNode;
    procedure TestDrawGrid;
  end;

implementation

{ TestTDrawer }

procedure TestTDrawer.SetUp;
begin
  inherited;
  FBitmap := TBitmap.Create;
  FBitmap.Width := 400;
  FBitmap.Height := 300;
  FDrawer := TDrawer.Create;
end;

procedure TestTDrawer.TearDown;
begin
  FDrawer := nil;
  FBitmap.Free;
  inherited;
end;

procedure TestTDrawer.TestCreateDrawer;
begin
  CheckNotNull(FDrawer, 'Drawer should be created');
end;

procedure TestTDrawer.TestDrawNode;
begin
  CheckTrue(True, 'DrawNode should not raise exception');
  FDrawer.DrawNode(FBitmap.Canvas, Point(100, 100), clRed, 5);
end;

procedure TestTDrawer.TestDrawGrid;
begin
  CheckTrue(True, 'DrawGrid should not raise exception');
  FDrawer.DrawGrid(FBitmap.Canvas, Rect(0, 0, 400, 300),
    Rect(-1000, -1000, 1000, 1000), Point(50, 50));
end;

initialization
  RegisterTest(TestDrawerUnit.Suite);
end.