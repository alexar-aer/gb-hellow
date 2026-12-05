unit ColorUnit;

interface
uses Classes,
    Utils,
    Graphics;

type
    TMyColor = class
    private
        FColor: TColor;
        FColorNames: TStringList;
        procedure SetName(AIndex: integer; const Value: string);
        function GetColor(AIndex: integer): TColor;
        procedure SetMyColor(AIndex: integer; const Value: TColor);
    public
        constructor Create(AColor: TColor = clWhite);
        function GetName(AIndex: integer): string;

        property Color[AIndex: integer]: TColor read GetColor write
        SetMyColor; default;
        property Name[AIndex: integer]: string read GetName write
        SetName;
    end;                                //TMyColor
implementation

{ TMyColor }

constructor TMyColor.Create(AColor: TColor);
begin
    FColor := AColor;
    FColorNames := TStringList.Create;
    FColorNames.Add(LZ(FColor) + '=' + ColorToString(FColor));
end;

function TMyColor.GetColor(AIndex: integer): TColor;
begin
  Result := FColor;
end;

function TMyColor.GetName(AIndex: integer): string;
begin
    AIndex := FColorNames.IndexOfName(LZ(AIndex));
    if AIndex >= 0 then
        Result := FColorNames.ValueFromIndex[AIndex]
    else
        Result := ColorToString(AIndex);
end;

procedure TMyColor.SetMyColor(AIndex: integer; const Value: TColor);
begin
   FColor := Value;
end;

procedure TMyColor.SetName(AIndex: integer; const Value: string);
begin
    if ColorToString(FColor) <> Value then
        FColorNames.Add(LZ(AIndex) + '=' + Value);
end;

end.

