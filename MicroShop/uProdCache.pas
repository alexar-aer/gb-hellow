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

    /// 7 Cache API
procedure Reindex;
function FindProduct(const Art: string): Integer;
function ProductSL(const Art: string): TStringList;
procedure LoadGoods(const FileName: string);
procedure SaveWebGoods(const FileName: string; Rate: Integer);
procedure ClearCache;
function LoadGoodsInto(var Cache: TStringListDynArray;
    const FileName: string): Integer;
procedure FreeCache(var Cache: TStringListDynArray);

/// Serializing values
function GetProductName(const Art: string): TGoodName; overload;
function GetProductName(const AIndex: integer): TGoodName; overload;
function GetProductValue(const Art: string;
    const XKey: string = C_X_PACKVALUE): TValue;
function GetProductString(const Art: string;
    const XKey: string = C_X_NAME): string;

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
        dropped := sl.Count;
        for i := 1 to sl.Count - 1 do begin
            lineSL := nil;
            row := Trim(sl[i]);
            if Pos(row, C_COMMENT) > 0 then begin
                //Clear comments
                row := Copy(row, 1, Pos(row, C_COMMENT) -
                    Length(C_COMMENT));
            end;
            if row <> '' then begin
                Dec(dropped);
                n := CSVToGoodSL(row, lineSL);
                if (n = 0) or (lineSL = nil) or
                    (lineSL.Values[C_X_ARTICULE] = '') then lineSL.Free
                else begin
                    Dec(dropped, n);
                    SetLength(Cache, Length(Cache) + 1);
                    Cache[High(Cache)] := lineSL;
                end;
            end;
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
    if Length(Cache) > 0 then begin
        for i := 0 to High(Cache) do Cache[i].Free;
        SetLength(Cache, 0);
    end;
    if FByArt <> nil then FByArt.Clear;
end;                                    //proc

procedure LoadGoods(const FileName: string);
begin
    ClearCache;
    LoadGoodsInto(GoodsCache, FileName);
    Reindex;
    LastModify := FileDateToDateTime(FileAge(FileName));
    Info('LoadGoods: "' + FileName + '". Goods: '
        + LZ(Length(GoodsCache)) + '. Skipped: ' + LZ(LastDropped) +
        '.');
end;                                    //proc

procedure ClearCache;
begin
    FreeCache(GoodsCache);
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

procedure SaveWebGoods(const FileName: string; Rate: Integer);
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
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
initialization
finalization
    if FByArt <> nil then FByArt.Free;
end.

