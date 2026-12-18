/// MicroShop project goods cache
unit uProdCache;

interface

uses
    SysUtils,
    Classes,
    uConsts,
    uTypes,
    uTools;

var
    GoodsCache           : TStringListDynArray;
    LastModify           : TDateTime;

    /// 4 Cache API
procedure LoadGoods(const FileName: string);
procedure SaveWebGoods(const FileName: string; Rate: Integer);
function FindProduct(const Art: string): Integer;
procedure ClearCache;

/// 2 Groups
function GetGroup(AIndex: Integer): string;
function BuildGroups(out Groups: TProductGroupDynArray): Integer;

implementation

procedure ClearCache;
var
    i                    : Integer;
begin
    for i := 0 to High(GoodsCache) do GoodsCache[i].Free;
    SetLength(GoodsCache, 0);
end;

function GetGroup(AIndex: Integer): string;
begin
    if (AIndex < 0) or (AIndex > High(GoodsCache)) then Result := ''
    else Result := GoodsCache[AIndex].Values[C_X_GROUP];
end;

procedure LoadGoods(const FileName: string);
var
    sl, cols, lineSl     : TStringList;
    i, j, p, dropped     : Integer;
    row, key, val        : string;
begin
    ClearCache;
    if not FileExists(FileName) then Exit;

    sl := TStringList.Create;
    cols := TStringList.Create;
    dropped := 0;
    try
        sl.LoadFromFile(FileName);
        LastModify := FileDateToDateTime(FileAge(FileName));

        for i := 1 to sl.Count - 1 do begin
            row := Trim(sl[i]);
            if row = '' then Continue;

            SplitCSV(row, cols);
            if cols.Count < CSV_FIELDS_COUNT then begin
                Inc(dropped);
                Continue;
            end;

            lineSl := TStringList.Create;
            lineSl.CaseSensitive := False;

            lineSl.Add(C_X_GROUP + '=' + Trim(cols[COL_GROUP]));
            lineSl.Add(C_X_ARTICULE + '=' + Trim(cols[COL_ARTICULE]));
            lineSl.Add(C_X_NAME + '=' + Trim(cols[COL_NAME]));
            lineSl.Add(C_X_WEIGHT + '=' + Trim(cols[COL_WEIGHT]));
            lineSl.Add(C_X_RETAIL + '=' + Trim(cols[COL_RETAIL]));
            lineSl.Add(C_X_BUY + '=' + Trim(cols[COL_BUY]));
            lineSl.Add(C_X_WHOLESALE + '=' +
                Trim(cols[COL_WHOLESALE]));
            lineSl.Add(C_X_PACKVALUE + '=' +
                Trim(cols[COL_PACKVALUE]));

            for j := COL_COMMENT to cols.Count - 1 do begin
                val := Trim(cols[j]);
                if val = '' then Continue;
                p := Pos('=', val);
                if (p > 1) and (p < Length(val)) and (Pos(' ',
                    Copy(val, 1, p - 1)) = 0) then begin
                    lineSl.Add(val);
                end else begin
                    if lineSl.Values[C_X_TEXT] <> '' then
                        lineSl.Values[C_X_TEXT] :=
                            lineSl.Values[C_X_TEXT] + ' ' + val
                    else
                        lineSl.Values[C_X_TEXT] := val;
                end;
            end;

            if lineSl.Values[C_X_PACK] = '' then
                lineSl.Values[C_X_PACK] := '1';
            if lineSl.Values[C_X_URL] = '' then
                lineSl.Values[C_X_URL] := C_URL_PREFIX +
                    lineSl.Values[C_X_ARTICULE];

            SetLength(GoodsCache, Length(GoodsCache) + 1);
            GoodsCache[High(GoodsCache)] := lineSl;
        end;
    finally
        cols.Free;
        sl.Free;
    end;
end;

procedure SaveWebGoods(const FileName: string; Rate: Integer);
var
    sl                   : TStringList;
    i, j                 : Integer;
    item                 : TStringList;
    line, key, val       : string;
begin
    sl := TStringList.Create;
    try
        sl.Add('GROUP;ARTICULE;NAME;WEIGHT;RETAIL;BUY;WHOLESALE;PACKVALUE;COMMENT');
        for i := 0 to High(GoodsCache) do begin
            item := GoodsCache[i];
            line := item.Values[C_X_GROUP] + ';' +
                item.Values[C_X_ARTICULE] + ';' +
                item.Values[C_X_NAME] + ';' + item.Values[C_X_WEIGHT]
                +
                ';' +
                item.Values[C_X_RETAIL] + ';' + item.Values[C_X_BUY] +
                ';' +
                item.Values[C_X_WHOLESALE] + ';' +
                item.Values[C_X_PACKVALUE] + ';';

            val := 'URL=' + UrlEncode(item.Values[C_X_URL]) + ';Pack='
                + UrlEncode(item.Values[C_X_PACK]);
            val := val + ';Rate=' + UrlEncode(IntToStr(Rate));

            for j := 0 to item.Count - 1 do begin
                key := item.Names[j];
                if (key <> '') and (Pos(key, C_CORE_KEYS) = 0) then
                    begin
                    val := val + ';' + key + '=' +
                        UrlEncode(item.ValueFromIndex[j]);
                end;
            end;
            sl.Add(line + val);
        end;
        sl.SaveToFile(FileName);
    finally
        sl.Free;
    end;
end;

function FindProduct(const Art: string): Integer;
var
    i                    : Integer;
begin
    Result := C_DEFAULT;
    i := 0;
    while (Result = C_DEFAULT) and (i < Length(GoodsCache)) do
        if SameText(GoodsCache[i].Values[C_X_ARTICULE], Art) then
            Result := i
        else
            Inc(i);
end;                                    //func

function BuildGroups(out Groups: TProductGroupDynArray): Integer;
var
    i, g, n              : Integer;
    cur                  : string;
begin
    SetLength(Groups, 0);
    n := 0;
    cur := '';
    g := C_DEFAULT;
    for i := 0 to High(GoodsCache) do begin
        cur := GetGroup(i);
        if (g < 0) or not SameText(Groups[g].Name, cur) then begin
            SetLength(Groups, Length(Groups) + 1);
            g := High(Groups);
            Groups[g].Name := cur;
            Groups[g].Expanded := False;
            SetLength(Groups[g].Items, 0);
            Inc(n);
        end;
        SetLength(Groups[g].Items, Length(Groups[g].Items) + 1);
        Groups[g].Items[High(Groups[g].Items)] := i;
    end;
    Result := n;
end;

// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
end.

