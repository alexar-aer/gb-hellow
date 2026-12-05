unit TestNodeUnit;
/// <summary>
///   DUnit Tests for TNode.
///   Verifies Add, Delete, NearPoint, Handle logic.
/// </summary>
interface

uses
  TestFramework, NodeUnit, TypesUnit;

type
  /// <summary>
  ///   Test suite for TNode.
  /// </summary>
  TestTNode = class(TTestCase)
  private
    FNode: INode;
	FBeforeTestCount: Integer;
  protected
    procedure SetUp; override;
    procedure TearDown; override;
  published
    procedure TestCreateNode;
    procedure TestAddNode;
    procedure TestDeleteNode;
    procedure TestNearPoint;
	procedure TestHandleNode;
	procedure TestColor;
	procedure TesWidth;
	procedure TestState;
	procedure TestHandleState;
	procedure TestCLIParameters;
  end;

implementation

{ TestTNode }

procedure TestTNode.SetUp;
begin
  inherited;
  FNode := TNode.Create;
  FBeforeTestCount := Fnode.GetCount;
end;

procedure TestTNode.TearDown;
begin
  FNode := nil;
  inherited;
end;

procedure TestTNode.TestCreateNode;
begin
  CheckNotNull(FNode, 'Node should be created');
  CheckEquals(0, FNode.GetCount, 'Count should be 0');
end;

procedure TestTNode.TestAddNode;
var
  Idx: Integer;
begin
  Idx := FNode.Add(Point(10, 10));
  CheckEquals(0, Idx, 'First index should be 0');
  CheckEquals(1, FNode.GetCount, 'Count should be 1');
end;

procedure TestTNode.TestDeleteNode;
var
  Idx: Integer;
  Deleted: Boolean;
begin
  Idx := FNode.Add(Point(10, 10));
  Deleted := FNode.Delete(Idx);
  CheckTrue(Deleted, 'Delete should return True');
  CheckEquals(FBeforeTestCount, FNode.GetCount, 'Count should be 0');
end;

procedure TestTNode.TestNearPoint;
var
  Idx, NearIdx: Integer;
begin
  Idx := FNode.Add(Point(10, 10));
  NearIdx := FNode.NearPoint(Point(12, 12), NEAR_TRESHOLD_SQUARE);
  CheckEquals(0, NearIdx, 'Should find near point');
  NearIdx := FNode.NearPoint(Point(100, 100));
  CheckEquals(-1, NearIdx, 'Should not find far point', NEAR_TRESHOLD_SQUARE);
end;

procedure TestTNode.TestHandleNode;
var
  Idx, HandleIdx: Integer;
  Handle: TScreenPointHandle;
begin
  Idx := FNode.Add(Point(10, 10));
  Handle := FNode.GetCurrentNodeHandle;
  HandleIdx := FNode.HandleIndex(Handle);
  CheckEquals(Idx, HandleIdx, 'Handle search should work');
  HandleIdx := FNode.HandleIndex(-1);
  CheckEquals(Idx, HandleIdx, 'Handle -1 should return current');
  HandleIdx := FNode.HandleIndex(High(Integer));
  CheckEquals(-1, HandleIdx, 'High Integer should not exist');
  HandleIdx := FNode.HandleIndex(Low(Integer));
  CheckEquals(-1, HandleIdx, 'Low Integer should not exist');
end;

procedure TestTNode.TestColor;
var
  Idx: Integer;
begin
  Idx := FNode.Add(Point(10, 10));
  FNode.SetColor(clRed, Idx);
  FNode.SetColor(clBlue, -1);
  FNode.SetColor(clGreen, High(Integer));
  FNode.SetColor(clYellow, Low(Integer));
end;

procedure TestTNode.TestWidth;
var
  Idx: Integer;
begin
  Idx := FNode.Add(Point(10, 10));
  FNode.SetWidth(5, Idx);
  FNode.SetWidth(3, -1);
  FNode.SetWidth(2, High(Integer));
  FNode.SetWidth(1, Low(Integer));
end;

procedure TestTNode.TestState;
begin
  FNode.Add(Point(10, 10));
  FNode.Add(Point(20, 20));
  FNode.SetState(0, stSelect);
  FNode.SetState(1, stHover);
  FNode.SetState(0, stDefault);
end;

procedure TestTNode.TestHandleState;
var
  Handle: TScreenPointHandle;
begin
  FNode.Add(Point(10, 10));
  Handle := FNode.GetCurrentNodeHandle;
  FNode.SetState(FNode.HandleIndex(Handle), stSelect);
end;

procedure TestTNode.TestCLIParameters;
begin
  CheckTrue(ParamCount >= 0, 'ParamCount should be valid');
end;

initialization
  RegisterTest(TestTNode.Suite);
end.
