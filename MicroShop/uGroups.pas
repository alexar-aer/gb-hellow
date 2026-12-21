/// MicroShop multi-level group tree with inherited HTML back color
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uGroups;
interface
uses
    SysUtils,
    Classes,
    uConsts,
    uTypes,
    uTools,
    uProdCache;

type
    TGroupTree = class;

    TGroupNode = class
        Parent: TGroupNode;
        Tree: TGroupTree;
            name, Path: string;
        Level: Integer;
        OwnColor: string; /// '#RRGGBB' из groupbackcolor или ''
        Items: TIntegerDynArray; /// индексы в Tree.Cache (ровно этой группы)
        Kids: array of TGroupNode;
        destructor Destroy; override;
        function SubCount: Integer;
        function FindKid(const S: string): TGroupNode;
        procedure Collect(out Arr: TIntegerDynArray);
        function EffectiveColor: string;  /// первое упоминание сверху вниз
    end;

    TGroupTree = class
        Root: TGroupNode;
        Cache: TStringListDynArray;
        OwnsCache: Boolean;
        Flat: array of TGroupNode;
        constructor Create;
        destructor Destroy; override;
        procedure Build(const ARootName: string; ACache:
            TStringListDynArray;
            AOwns: Boolean = False);
        function NodeAt(AIndex: Integer): TGroupNode;
        procedure FlattenRec(ANode: TGroupNode);
    end;

    /// 1 Разбиение 'A / B\C' -> ['A','B','C']
function SplitGroupPath(const S: string; AParts: TStrings): Integer;

implementation

function SplitGroupPath(const S: string; AParts: TStrings): Integer;
var
    i, st                : Integer;
    seg                  : string;
begin
    AParts.Clear;
    st := 1;
    for i := 1 to Length(S) + 1 do
        if (i > Length(S)) or (S[i] in ['/', '\']) then begin
            seg := Trim(Copy(S, st, i - st));
            if seg <> '' then AParts.Add(seg);
            st := i + 1;
        end;
    Result := AParts.Count;
end;                                    //func

{ TGroupNode }

destructor TGroupNode.Destroy;
var
    i                    : Integer;
begin
    for i := 0 to High(Kids) do Kids[i].Free;
    SetLength(Kids, 0);
    SetLength(Items, 0);
    inherited;
end;                                    //destructor

function TGroupNode.SubCount: Integer;
var
    i                    : Integer;
begin
    Result := Length(Items);
    for i := 0 to High(Kids) do Inc(Result, Kids[i].SubCount);
end;                                    //func

function TGroupNode.FindKid(const S: string): TGroupNode;
var
    i                    : Integer;
begin
    Result := nil;
    for i := 0 to High(Kids) do
        if SameText(Kids[i].Name, S) then begin
            Result := Kids[i];
            Exit;
        end;
end;                                    //func

procedure TGroupNode.Collect(out Arr: TIntegerDynArray);

    procedure Rec(Node: TGroupNode);
    var
        i, n             : Integer;
    begin
        for i := 0 to High(Node.Items) do begin
            n := Length(Arr);
            SetLength(Arr, n + 1);
            Arr[n] := Node.Items[i];
        end;
        for i := 0 to High(Node.Kids) do Rec(Node.Kids[i]);
    end;
begin
    SetLength(Arr, 0);
    Rec(Self);
end;                                    //proc

function TGroupNode.EffectiveColor: string;
var
    Node                 : TGroupNode;
begin
    /// первое упоминание цвета действует на группу и все вложенные
    Node := Self;
    Result := '';
    while (Node <> nil) and (Result = '') do begin
        Result := Node.OwnColor;
        Node := Node.Parent;
    end;
end;                                    //func

{ TGroupTree }

constructor TGroupTree.Create;
begin
    inherited Create;
    Root := TGroupNode.Create;
    Root.Level := C_DEFAULT;
    Root.Tree := Self;
end;                                    //constructor

destructor TGroupTree.Destroy;
begin
    if OwnsCache then FreeCache(Cache);
    Root.Free;
    SetLength(Flat, 0);
    inherited;
end;                                    //destructor

procedure TGroupTree.Build(const ARootName: string;
    ACache: TStringListDynArray; AOwns: Boolean);
var
    i, p                 : Integer;
    parts                : TStringList;
    node, kid            : TGroupNode;
    path, c              : string;
begin
    if OwnsCache then FreeCache(Cache);
    Cache := ACache;
    OwnsCache := AOwns;
    for i := High(Root.Kids) downto 0 do
        Root.Kids[i].Free;
    SetLength(Root.Kids, 0);

    Root.Name := ARootName;
    Root.Path := '';
    Root.OwnColor := '';
    parts := TStringList.Create;
    try
        for i := 0 to High(Cache) do begin
            if Cache[i] = nil then Continue;
            SplitGroupPath(Cache[i].Values[C_X_GROUP], parts);
            node := Root;
            path := '';
            for p := 0 to parts.Count - 1 do begin
                if path = '' then path := parts[p]
                else path := path + C_DIR_SEP + parts[p];
                kid := node.FindKid(parts[p]);
                if kid = nil then begin
                    kid := TGroupNode.Create;
                    kid.Parent := node;
                    kid.Tree := Self;
                    kid.Name := parts[p];
                    kid.Path := path;
                    kid.Level := p;
                    SetLength(node.Kids, Length(node.Kids) + 1);
                    node.Kids[High(node.Kids)] := kid;
                end;
                c := GroupMetaValue(path, C_X_GROUP_BACK_COLOR);
                if c <> '' then kid.OwnColor := c;
                node := kid;
            end;
            SetLength(node.Items, Length(node.Items) + 1);
            node.Items[High(node.Items)] := i;
            c := Cache[i].Values[C_X_GROUP_BACK_COLOR];
            if (c <> '') and (node.OwnColor = '') then
                node.OwnColor := c;
        end;
    finally
        parts.Free;
    end;
    /// Flatten: pre-order
    SetLength(Flat, 0);
    FlattenRec(Root);
end;                                    //proc

procedure TGroupTree.FlattenRec(ANode: TGroupNode);
var
    i                    : Integer;
begin
    if ANode <> Root then begin
        SetLength(Flat, Length(Flat) + 1);
        Flat[High(Flat)] := ANode;
    end;
    for i := 0 to High(ANode.Kids) do FlattenRec(ANode.Kids[i]);
end;                                    //proc

function TGroupTree.NodeAt(AIndex: Integer): TGroupNode;
begin
    if (AIndex >= 0) and (AIndex < Length(Flat)) then
        Result := Flat[AIndex]
    else Result := nil;
end;                                    //func

end.
// ==== ==== ==== ==== ==== ==== ==== END. ==== ==== ==== ==== ====

