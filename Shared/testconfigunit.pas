unit TestConfigUnit;
/// <summary>
///   DUnit tests for TConfig class.
///   Verifies state management and mouse operations.
/// </summary>
interface

uses
  TestFramework, ConfigUnit, Types, Graphics;

type
  /// <summary>
  ///   Test suite for TConfig.
  /// </summary>
  TestTConfig = class(TTestCase)
  private
    FConfig: IConfig;
    FBitmap: TBitmap;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestCreateConfig;
    procedure TestGlobalState;
    procedure TestMouseOperations;
    procedure TestNodeCreation;
  end;

implementation

{ TestTConfig }

procedure TestTConfig.SetUp;
begin
  inherited;
  FBitmap := TBitmap.Create;
  FBitmap.Width := 400;
  FBitmap.Height := 300;
  FConfig := TConfig.Create(FBitmap.Canvas, FBitmap.Canvas.ClipRect);
end;

procedure TestTConfig.TearDown;
begin
  FConfig := nil;
  FBitmap.Free;
  inherited;
end;

procedure TestTConfig.TestCreateConfig;
begin
  CheckNotNull(FConfig, 'Config should be created');
  CheckNotNull(FConfig.GetNodes, 'Nodes should exist');
  CheckNotNull(FConfig.GetDrawer, 'Drawer should exist');
end;

procedure TestTConfig.TestGlobalState;
begin
  CheckEquals(gsDefault, FConfig.GetGlobalState,
    'Initial state should be Default');
  FConfig.SetGlobalState(gsPanning);
  CheckEquals(gsPanning, FConfig.GetGlobalState,
    'State should be Panning');
end;

procedure TestTConfig.TestMouseOperations;
begin
  FConfig.SetMouse(Point(100, 100));
  CheckEquals(100, FConfig.GetMouse.X, 'Mouse X should be 100');
  CheckEquals(100, FConfig.GetMouse.Y, 'Mouse Y should be 100');
end;

procedure TestTConfig.TestNodeCreation;
begin
  FConfig.MouseClick;
  CheckEquals(1, FConfig.GetNodes.GetCount,
    'One node should be created on click');
end;

initialization
  RegisterTest(TestTConfig.Suite);
end.