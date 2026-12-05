unit MyColorUnit;

interface
uses Classes,
    Utils,
    Types,
    Graphics;

type

    TMyColor = class
    private
        FColor: TColor;
        FColorNames: TStringList;
        FColorArray: TIntegerDynArray;
        procedure SetName(AColor: TColor; const Value: string);
        procedure SetMyColor(AIndex: integer; const Value: TColor);
    public
        constructor Create(AColor: TColor = clWhite);
        function GetName(AColor: TColor): string;
        function GetColor(AIndex: integer): TColor;
        function GetColorProgress(AProgress: Integer = 0; AMax: integer
            = 100): TColor;

        property Color[AIndex: integer]: TColor read GetColor write
        SetMyColor; default;
        property Name[AColor: TColor]: string read GetName write
        SetName;
    end;                                //TMyColor

var
    MyColor              : TMyColor;


procedure DrawColorGradientRect(ACanvas: TCanvas; ARect: TRect);

implementation

    procedure DrawColorGradientRect(ACanvas: TCanvas; ARect: TRect);
begin

end;//proc

{ TMyColor }
const
    MyColorInitialized   : Boolean = False;

constructor TMyColor.Create(AColor: TColor);
begin
    FColor := AColor;
    SetLength(FColorArray, 4);
    FColorNames := TStringList.Create;
    FColorNames.Add(LZ(FColor) + '=' + ColorToString(FColor));
end;

function TMyColor.GetColor(AIndex: integer): TColor;
begin
    if InIndexDynArray(AIndex, FColorArray) then begin
        Result := FColorArray[AIndex];
    end else                            //if InIndex
        Result := FColor;
end;

function TMyColor.GetColorProgress(AProgress, AMax: integer): TColor;
// Return TColor of position in color-line from Black to White (lerp)
begin
    Result := Map(AProgress, 0, AMax, clBlack, clWhite);
end;

function TMyColor.GetName(AColor: TColor): string;
begin
    AColor := FColorNames.IndexOfName(LZ(AColor));
    if AColor >= 0 then
        Result := FColorNames.ValueFromIndex[AColor]
    else
        Result := '_'+ColorToString(AColor);
end;

procedure TMyColor.SetMyColor(AIndex: integer; const Value: TColor);
begin
    FColor := Value;
    if not InIndexDynArray(AIndex, FColorArray) then begin
        SetLength(FColorArray, AIndex+1);
    end;//if not InIndex
    if (AIndex > -1) then FColorArray[AIndex] := Value;
end;

procedure TMyColor.SetName(AColor: TColor; const Value: string);
begin
    if ColorToString(AColor) <> Value then
        FColorNames.Add(LZ(AColor) + '=' + Value);
end;

initialization
    if (MyColorInitialized = False) and (MyColor = nil) then begin
        MyColor := TMyColor.Create;
        MyColorInitialized := True;
    end;                                //if

finalization
    if MyColor <> nil then begin
        MyColorInitialized := False;
        MyColor.Free;
    end;                                //if
end.

