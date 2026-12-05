unit TestFramework;
/// <summary>
///   Custom test framework for DUnit-style testing.
///   Supports test suites, assertions, and result logging.
/// </summary>
interface

uses
  Classes, SysUtils;

type
  /// <summary>Test result status.</summary>
  TTestStatus = (tsPassed, tsFailed, tsError);

  /// <summary>Test result record.</summary>
  TTestResult = record
    Name: string;
    Status: TTestStatus;
    Msg: string;
  end;

  /// <summary>Test result array.</summary>
  TTestResultArray = array of TTestResult;

  /// <summary>Test method type.</summary>
  TTestMethod = procedure of object;

  /// <summary>Base test case class.</summary>
  TTestCase = class
  private
    FResults: TTestResultArray;
    FResultCount: Integer;
    procedure AddResult(const AName: string;
      AStatus: TTestStatus; const AMsg: string);
  protected
    procedure CheckEquals(Expected, Actual: Integer;
      const Msg: string = '');
    procedure CheckTrue(Condition: Boolean;
      const Msg: string = '');
    procedure CheckNotNull(Obj: TObject;
      const Msg: string = '');
  public
    procedure SetUp; virtual;
    procedure TearDown; virtual;
    function RunTest(const AName: string;
      AMethod: TTestMethod): Boolean;
  end;

  /// <summary>Test suite manager.</summary>
  TTestSuite = class
  private
    FTests: TList;
    FResults: TTestResultArray;
    FResultCount: Integer;
  public
    constructor Create;
    destructor Destroy; override;
    procedure AddTest(const AName: string;
      AMethod: TTestMethod);
    procedure Run;
    procedure SaveResults(const AFileName: string);
  end;

implementation

{ TTestCase }

procedure TTestCase.AddResult(const AName: string;
  AStatus: TTestStatus; const AMsg: string);
begin
  if FResultCount >= Length(FResults) then
    SetLength(FResults, Length(FResults) + 10);
  FResults[FResultCount].Name := AName;
  FResults[FResultCount].Status := AStatus;
  FResults[FResultCount].Msg := AMsg;
  Inc(FResultCount);
end;

procedure TTestCase.CheckEquals(Expected, Actual: Integer;
  const Msg: string);
begin
  if Expected <> Actual then
    AddResult('CheckEquals', tsFailed,
      Msg + ' Expected=' + IntToStr(Expected) +
      ' Actual=' + IntToStr(Actual));
end;

procedure TTestCase.CheckTrue(Condition: Boolean;
  const Msg: string);
begin
  if not Condition then
    AddResult('CheckTrue', tsFailed, Msg);
end;

procedure TTestCase.CheckNotNull(Obj: TObject;
  const Msg: string);
begin
  if Obj = nil then
    AddResult('CheckNotNull', tsFailed, Msg);
end;

procedure TTestCase.SetUp;
begin
end;

procedure TTestCase.TearDown;
begin
end;

function TTestCase.RunTest(const AName: string;
  AMethod: TTestMethod): Boolean;
begin
  Result := True;
  try
    AMethod;
  except
    on E: Exception do
    begin
      AddResult(AName, tsError, E.Msg);
      Result := False;
    end;
  end;
end;

{ TTestSuite }

constructor TTestSuite.Create;
begin
  inherited Create;
  FTests := TList.Create;
  FResultCount := 0;
end;

destructor TTestSuite.Destroy;
begin
  FTests.Free;
  inherited;
end;

procedure TTestSuite.AddTest(const AName: string;
  AMethod: TTestMethod);
begin
  FTests.Add(AMethod);
end;

procedure TTestSuite.Run;
begin
end;

procedure TTestSuite.SaveResults(const AFileName: string);
var
  SL: TStringList;
  i: Integer;
begin
  SL := TStringList.Create;
  try
    i := 0;
    while i < FResultCount do
    begin
      SL.Add(FResults[i].Name + ': ' +
        IntToStr(Ord(FResults[i].Status)));
      Inc(i);
    end;
    SL.SaveToFile(AFileName);
  finally
    SL.Free;
  end;
end;

end.