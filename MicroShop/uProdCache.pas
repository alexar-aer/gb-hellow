/// MicroShop project goods cache
unit uProdCache;

interface

uses
    SysUtils,
    Classes,
    uConsts,
    uTypes,
    uTools,
    uProdRows;

var
    GoodsCache           : TStringListDynArray;
    LastModify           : TDateTime;
    LastDropped          : Integer;     //Пропущено строк при загрузке
    GroupMeta            : TStringList; /// Name=GROUP(\), Value=extras KV через '|'

    /// 7 Cache API
procedure Reindex;
function FindProduct(const Art: string): Integer;
function ProductSL(const Art: string): TStringList;
procedure LoadGoods(const FileName: string);
procedure SaveWebGoods(const FileName: string);
procedure ClearCache;
function LoadGoodsInto(var Cache: TStringListDynArray;
    const FileName: string): Integer;
procedure FreeCache(var Cache: TStringListDynArray);
procedure ListClientCarts(const ACode: string; AOut: TStrings;
    const ADir: string);
procedure LoadCartArticles(const AFileName: string; AOut: TStrings);

/// Serializing values
function GetProductName(const Art: string): TGoodName; overload;
function GetProductName(const AIndex: integer): TGoodName; overload;
function GetProductValue(const Art: string;
    const XKey: string = C_X_PACKVALUE): TValue;
function GetProductString(const Art: string;
    const XKey: string = C_X_NAME): string;

    function GroupMetaValue(const AGroup, AKey: string): string;
procedure StoreGroupMeta(SL: TStringList);

implementation
var
    FByArt               : TStringList;

function LoadGoodsInto(var Cache: TStringListDynArray;
    const FileName: string): Integer;
var
    sl, lineSL           : TStringList;
    i, n, dropped        : Integer;
    row                  : string;
begin
    FreeCache(Cache);
    Result := 0;
    if not FileExists(FileName) then Exit;
    sl := TStringList.Create;
    try
        sl.LoadFromFile(FileName);
        dropped := C_ZERO;
        for i := 1 to sl.Count - 1 do begin
            lineSL := nil;              //make new entity
            row := TrimComment(sl[i]);
            if row <> '' then begin
                n := CSVToGoodSL(row, lineSL);
                if (n = 0) or (lineSL = nil) then begin
                    lineSl.Free;
                    Inc(Dropped);
                end else
                    if (lineSL.Values[C_X_ARTICULE] = '') then begin
                    if lineSL.Values[C_X_GROUP] <> '' then
                        StoreGroupMeta(lineSL);
                    lineSL.Free;
                end else begin
                    SetLength(Cache, Length(Cache) + 1);
                    Cache[High(Cache)] := lineSL;
                end;
            end else Inc(Dropped);
        end;
        LastDropped := dropped;
        Result := Length(Cache);
    finally
        sl.Free;
    end;
end;                                    //func

procedure FreeCache(var Cache: TStringListDynArray);
var
    i                    : Integer;
begin
    for i := 0 to High(Cache) do Cache[i].Free;
    SetLength(Cache, 0);
end;                                    //proc

procedure ClearCache;
begin
    FreeCache(GoodsCache);
    if FByArt <> nil then FByArt.Clear;
end;                                    //proc

procedure LoadGoods(const FileName: string);
begin
    LastDropped := C_DEFAULT;
    ClearCache;
    LoadGoodsInto(GoodsCache, FileName);
    Reindex;
    LastModify := FileDateToDateTime(FileAge(FileName));
    Info('LoadGoods: "' + FileName + '". Goods: '
        + LZ(Length(GoodsCache)) + '. Skipped: ' + LZ(LastDropped) +
        '.');
end;                                    //proc

procedure ListClientCarts(const ACode: string; AOut: TStrings;
    const ADir: string);
var
    sr                   : TSearchRec;
    cname, d             : string;
begin
    d := IncludeTrailingPathDelimiter(ADir);
    cname := C_CLIENT_PREFIX + LZ(ACode, C_CLIENT_DIGITS
        + IfThen((ACode <> '') and (ACode[1] = '+'), 2, 0));
    if FindFirst(d + C_CART_PREFIX + cname + '*' + C_CLIENT_EXT,
        faAnyFile, sr) = 0 then
        try
            repeat
                if (sr.Attr and faDirectory) = 0 then
                    AOut.Add(d + sr.Name);
            until FindNext(sr) <> 0;
        finally
            FindClose(sr);
        end;
end;                                    //proc

procedure LoadCartArticles(const AFileName: string; AOut: TStrings);
var
    sl, row              : TStringList;
    i                    : Integer;
    line                 : string;
begin
    AOut.Clear;
    if not FileExists(AFileName) then Exit;
    sl := TStringList.Create;
    row := nil;
    try
        sl.LoadFromFile(AFileName);
        for i := 0 to sl.Count - 1 do begin
            line := TrimComment(sl[i]);
            if CSVToGoodSL(line, row) > 0 then
                AOut.Add(row.Values[C_X_ARTICULE]);
        end;                            //for i
    finally
        if row <> nil then row.Free;
        sl.Free;
    end;                                // finally..try TStringList
end;                                    //proc

function GetProductName(const Art: string): TGoodName;
begin
    Result := MaxSymbols(
        GetProductString(Art, C_X_NAME),
        SizeOf(TGoodName));
end;                                    //func

function GetProductName(const AIndex: integer): TGoodName; overload;
begin
    if InIndex(AIndex, GoodsCache) then begin
        Result := MaxSymbols(
            GoodsCache[AIndex].Values[C_X_NAME],
            SizeOf(TGoodName));
    end else
        Result := '!Index #' + LZ(AIndex) + ' not found!';
end;                                    //func

function GetProductValue(const Art: string;
    const XKey: string = C_X_PACKVALUE): TValue;
var
    S                    : string;
begin
    S := GetProductString(Art, XKey);
    if (S <> '') and (S[1] <> '!') then
        Result := SI0(S, C_DEFAULT)
    else Result := C_DEFAULT;
end;                                    //func

function GetProductString(const Art: string;
    const XKey: string = C_X_NAME): string;
var
    Idx                  : Integer;
begin
    Idx := FindProduct(Art);
    if Idx <> C_DEFAULT then begin
        Result := GoodsCache[Idx].Values[XKey];
    end else
        Result := '!Articule #' + Art + ' not found!';
end;                                    //func

procedure SaveWebGoods(const FileName: string);
var
    sl                   : TStringList;
    i                    : Integer;
begin
    if Length(GoodsCache) = 0 then Exit;
    sl := TStringList.Create;
    try
        sl.Add(CSV_HEADER);
        for i := 0 to High(GoodsCache) do
            if GoodsCache[i] <> nil then
                sl.Add(GetProductWebRow(GoodsCache[i]));
        sl.SaveToFile(FileName);
    finally
        sl.Free;
    end;
end;                                    //proc

function FindProduct(const Art: string): Integer;
var
    i                    : Integer;
begin
    Result := C_DEFAULT;
    if (FByArt = nil) or (Art = '') then Exit;
    if FByArt.Find(UpperCase(Art), i) then
        Result := Integer(FByArt.Objects[i]);
end;                                    //func

function ProductSL(const Art: string): TStringList;
var
    i                    : Integer;
begin
    i := FindProduct(Art);
    if i <> C_DEFAULT then Result := GoodsCache[i]
    else Result := nil;
end;                                    //func

procedure Reindex;
var
    i                    : Integer;
begin
    if FByArt = nil then begin
        FByArt := TStringList.Create;
        FByArt.Sorted := True;
        FByArt.Duplicates := dupIgnore;
        FByArt.CaseSensitive := False;
    end;
    FByArt.Clear;
    for i := 0 to High(GoodsCache) do
        if GoodsCache[i] <> nil then
            FByArt.AddObject(UpperCase(GoodsCache[i].Values[C_X_ARTICULE]),
                TObject(i));
end;                                    //proc

procedure StoreGroupMeta(SL: TStringList);
var
    i                    : Integer;
    k, s, g              : string;
begin
    g := UpperCase(StringReplace(SL.Values[C_X_GROUP],
        '/', C_DIR_SEP, [rfReplaceAll]));
    s := '';
    for i := 0 to SL.Count - 1 do begin
        k := SL.Names[i];
        if (k <> '') and (Pos(C_X_SEP + k + C_X_SEP, C_CORE_KEYS) = 0)
            then
            s := s + SL[i] + C_X_SEP;
    end;
    if GroupMeta = nil then begin
        GroupMeta := TStringList.Create;
        GroupMeta.Sorted := True;
        GroupMeta.Duplicates := dupIgnore;
        GroupMeta.CaseSensitive := False;
    end;
    i := GroupMeta.IndexOfName(g);
    if i >= 0 then GroupMeta[i] := g + C_KEY_VALUE_SEP + s
    else GroupMeta.Add(g + C_KEY_VALUE_SEP + s);
end;                                    //proc

function GroupMetaValue(const AGroup, AKey: string): string;
var
    i                    : Integer;
    kv                   : TStringList;
    g                    : string;
begin
    Result := '';
    if GroupMeta = nil then Exit;
    g := UpperCase(StringReplace(AGroup, '/', C_DIR_SEP,
        [rfReplaceAll]));
    i := GroupMeta.IndexOfName(g);
    if i < 0 then Exit;
    kv := nil;
    try
        SplitCSV(GroupMeta.ValueFromIndex[i], kv, [C_X_SEP]);
        Result := kv.Values[AKey];
    finally
        kv.Free;
    end;
end;                                    //func
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
initialization
finalization
    try
        if FByArt <> nil then FByArt.Free;
        GroupMeta.Free;
    except
    end;
end.

