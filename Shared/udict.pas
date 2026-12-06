/// Multi-level dictionary with per-branch duplicate policy
{use TDict:
Root := TDictNode.Create('ALL', False);          /// глобально уникальные
Proj := Root.Branch(P.Name, False);              /// уникальные по проекту
ProjAll := Root.Branch(P.Name + '#all', True);   /// с повторами
FileN := ProjAll.Branch(F.RelPath, True);        /// повторы внутри файла
AnalyzeUnit(F.Text, F.Stats, FileN);             /// наполняет FileN
/// уникальные проектные — только те, что реально собраны:
for k := 0 to FileN.Keys.Count - 1 do
  if ProjectHasUnit(P, FileN.Keys[k]) then Proj.Add(FileN.Keys[k]);
Root.MergeUnique(FileN);                          /// все уникальные
}

unit uDict;
{$IFDEF FPC}
{$MODE objfpc}
{$H+}
{$ENDIF}

interface

uses Classes,
    SysUtils;

type

    { TDictNode }

    TDictNode = class
    private
        FName: string;
        FKeys: TStringList; /// имя -> TDictNode, sorted, case-insensitive
        FDup: boolean; /// ветвь учитывает повторы
        FHits: integer; /// всего обращений Add в эту ветвь
        function GetUnique: integer;
    public
        constructor Create(const AName: string; ADup: boolean);
        destructor Destroy; override;
        function Branch(const AName: string; ADup: boolean):
            TDictNode;
        function Add(const AName: string): TDictNode;
        function Find(const AName: string): TDictNode;
        procedure MergeUnique(ASrc: TDictNode);
        property Name: string read FName;
        property Hits: integer read FHits; /// с повторами
        property Unique: integer read GetUnique;  /// без повторов
        property Keys: TStringList read FKeys;
    end;

implementation

constructor TDictNode.Create(const AName: string; ADup: boolean);
begin
    inherited Create;
    FName := AName;
    FDup := ADup;
    FKeys := TStringList.Create;
    FKeys.Sorted := True;
    FKeys.CaseSensitive := False;
    FKeys.Duplicates := dupIgnore;
end;

destructor TDictNode.Destroy;
var
    i                    : integer;
begin
    for i := 0 to FKeys.Count - 1 do FKeys.Objects[i].Free;
    FKeys.Free;
    inherited;
end;

function TDictNode.GetUnique: integer;
begin
    Result := FKeys.Count;
end;

function TDictNode.Find(const AName: string): TDictNode;
var
    i                    : integer;
begin
    Result := nil;
    if FKeys.Find(AName, i) then
        Result := TDictNode(FKeys.Objects[i]);
end;

function TDictNode.Branch(const AName: string; ADup: boolean):
    TDictNode;
begin
    Result := Find(AName);
    if Result = nil then begin
        Result := TDictNode.Create(AName, ADup);
        FKeys.AddObject(AName, Result);
    end;
end;

function TDictNode.Add(const AName: string): TDictNode;
begin
    Inc(FHits); /// счётчик обращений ветви
    Result := Find(AName);
    if Result = nil then begin
        Result := TDictNode.Create(AName, FDup);
        Result.FHits := 1;
        FKeys.AddObject(AName, Result);
    end
    else if FDup then Inc(Result.FHits);
end;

procedure TDictNode.MergeUnique(ASrc: TDictNode);
var
    i                    : integer;
begin
    for i := 0 to ASrc.FKeys.Count - 1 do Add(ASrc.FKeys[i]);
end;

end.

