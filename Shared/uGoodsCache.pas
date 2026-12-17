/// Implements TGoodsCache - base + client overlay product lookup
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.07                                       //
//      Copyright (C) 2026 Home Computres Inc.                          //
// Stats: lines=142 code=98 procs=10
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uGoodsCache;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    /// Common uses:
    SysUtils,
    Classes,

    /// Project uses:
    uConsts,
    uTypes,
    uToolsNum,
    uToolsStr,
    uConfig,
    uGoodsRow,
    uCSVparse;

type
    TGoodsCache = class
    private
        FGoods: TStringListDynArray;
        FItems: TGoodsItemDynArray;
        FMapping: TFieldMapping;
        FBaseFile: string;
        FClientCode: string;
        FRate10000: TValue;
        FClientFile: string;
        function GetCount: Integer;
        procedure Clear;
        procedure LoadFile(const AFileName: string);
        procedure PutProduct(const AProd: TProduct);
        procedure SetBaseFile(const AFile: string);
        procedure SetRate10000(const Value: TValue);
        procedure SetFieldMapping(const Value: TFieldMapping);
        function GetQty(const AIndex: Integer): Integer;
        procedure SetQty(const AIndex, Value: Integer);
    public
        constructor Create;
        destructor Destroy; override;

        procedure RefreshCache;
        procedure LoadBase;
        procedure LoadClient(const AClientCode: string);

        function IndexOfArt(const S: string): Integer;
        function Find(const Articule: string; out AProd: TProduct):
            Boolean;
        function GetProductByIndex(const AIndex: Integer): TProduct;
        function AddQty(const AIndex: Integer; const AQty: Integer):
            Integer;

        property FieldMapping: TFieldMapping read FMapping write
            SetFieldMapping;
        property BaseFileName: string read FBaseFile write
            SetBaseFile;
        property ClientFileName: string read FClientFile;
        property Count: Integer read GetCount;
        property ClientCode: string read FClientCode;
        property Rate10000: TValue read FRate10000 write SetRate10000;
        property Qty[const AIndex: Integer]: Integer read GetQty write
        SetQty;
    end;

var
    GoodsCache           : TGoodsCache;
implementation

procedure TGoodsCache.SetBaseFile(const AFile: string);
begin
    FBaseFile := AFile;
end;                                    //proc

function TGoodsCache.GetCount: Integer; //func
begin
    Result := Length(FItems);
end;                                    //func

procedure TGoodsCache.Clear;            //proc
var
    i                    : Integer;
begin
    if Length(FGoods) > 0 then
        for i := 0 to High(FGoods) do
            FGoods[i].Free;
    SetLength(FGoods, 0);
    SetLength(FItems, 0);
    FClientCode := '';
end;                                    //proc

constructor TGoodsCache.Create;         //func
var
    s                    : string;
begin
    inherited Create;
    SetLength(FItems, 0);
    SetLength(FGoods, 0);
    s := COL_DEFAULT_MAP;
    ParseMappingString(s, FMapping);
    FBaseFile := '';
    FClientCode := '';
    FClientFile := '';
end;                                    //func

destructor TGoodsCache.Destroy;         //proc
begin
    Clear;
    inherited Destroy;
end;                                    //proc

procedure TGoodsCache.PutProduct(const AProd: TProduct);
var
    k, n                 : Integer;
begin
    k := IndexOf(FGoods, AProd.Articule);
    if k <> C_DEFAULT then begin
        GetProductSL(AProd, FGoods[k]);
        FItems[k].Qty := FItems[k].Qty + 1;
    end else begin
        n := Length(FGoods);
        SetLength(FGoods, n + 1);
        SetLength(FItems, n + 1);
        GetProductSL(AProd, FGoods[n]);
        FItems[n].Articule := AProd.Articule;
        FItems[n].Qty := 0;
    end;                                //else if k <> C_DEFAULT
end;                                    //proc

procedure TGoodsCache.LoadFile(const AFileName: string); //proc
var
    sl, cols             : TStringList;
    i                    : Integer;
begin
    if not FileExists(AFileName) then Exit;
    sl := TStringList.Create;
    cols := TStringList.Create;
    try
        sl.LoadFromFile(AFileName);
        for i := 1 to sl.Count - 1 do begin
            if (Trim(sl[i]) <> '')
                and Explode(sl[i], cols, CSV_SEPARATOR)
                and (cols.Count > 1) then
                PutProduct(MapAndCreateProduct(cols, FMapping));
        end;
    finally
        cols.Free;
        sl.Free;
    end;
end;                                    //proc

procedure TGoodsCache.LoadBase;         //proc
begin
    Clear;
    if FBaseFile = '' then
        FBaseFile := Config.PathBase + Config.FileName;
    LoadFile(FBaseFile);
end;                                    //proc

procedure TGoodsCache.LoadClient(const AClientCode: string); //proc
begin
    if AClientCode <> '' then begin
        FClientCode := MaxSymbols(AClientCode, C_CLIENT_DIGITS);
        FClientFile := Config.PathBase + C_CLIENT_PREFIX
            + FClientCode + C_CLIENT_EXT;
        LoadFile(FClientFile);
    end;
end;                                    //proc

function TGoodsCache.Find(const Articule: string; out AProd:
    TProduct):
    Boolean;                            //func
var
    k                    : Integer;
begin
    Result := False;
    k := IndexOfArt(Articule);
    if k <> C_DEFAULT then begin
        AProd := GetProductByIndex(k);
        Result := True;
    end else
        AProd := EmptyProduct;
end;                                    //func

procedure TGoodsCache.SetRate10000(const Value: TValue);
begin
    if FRate10000 <> Value then begin
        FRate10000 := Value;
        RefreshCache;
    end;                                //if
end;

procedure TGoodsCache.RefreshCache;
begin
    LoadBase;
    if FClientCode <> '' then LoadClient(FClientCode);
end;

function TGoodsCache.IndexOfArt(const S: string): Integer;
begin
    /// Find S in FItems.Articule, based on the current locale without case sensitivity.
    for Result := 0 to High(FItems) do
        if AnsiCompareText(FItems[Result].Articule, S) = 0 then Exit;
    Result := C_DEFAULT;
end;

procedure TGoodsCache.SetFieldMapping(const Value: TFieldMapping);
begin
    FMapping := Value;
    RefreshCache;
end;                                    //proc

function TGoodsCache.GetProductByIndex(const AIndex: Integer):
    TProduct;
begin
    if InIndex(AIndex, FGoods) then begin
        Result := GetProductFromSL(FGoods[AIndex]);
    end else Result := EmptyProduct;
end;

function TGoodsCache.GetQty(const AIndex: Integer): Integer;
begin
    if InIndex(AIndex, FItems) then
        Result := FItems[AIndex].Qty
    else Result := C_ZERO;
end;

procedure TGoodsCache.SetQty(const AIndex, Value: Integer);
begin
    if InIndex(AIndex, FItems) then
        FItems[AIndex].Qty := Value;
end;

function TGoodsCache.AddQty(const AIndex: Integer; const AQty:
    Integer):
    Integer;
begin
    if InIndex(AIndex, FItems) then begin
        FItems[AIndex].Qty := FItems[AIndex].Qty + AQty;
        Result := FItems[AIndex].Qty;
    end else Result := C_ZERO;
end;

initialization
    GoodsCache := TGoodsCache.Create;
    GoodsCache.LoadBase;
finalization
    GoodsCache.Free;
end. // ==== END ====

