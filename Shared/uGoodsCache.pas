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
        function GetCount: Integer;     //func
        procedure Clear;                //proc
        procedure LoadFile(const AFileName: string); //proc
        procedure PutProduct(const AProd: TProduct); //proc
        procedure SetBaseFile(const AFile: string);
        procedure SetRate10000(const Value: TValue);
        procedure SetFieldMapping(const Value: TFieldMapping);
    public
        constructor Create;             //func
        destructor Destroy; override;   //proc

        procedure RefreshCache;
        procedure LoadBase;             //proc
        procedure LoadClient(const AClientCode: string); //proc

        function IndexOf(const S: string): Integer;
        function Find(const Articule: string; out AProd: TProduct):
            Boolean;                    //func
        function GetProductByIndex(const AIndex: Integer):TProduct;

        property FieldMapping: TFieldMapping read FMapping write
            SetFieldMapping;
        property BaseFileName: string FBaseFile read SetBaseFile;
        property ClientFileName: string read FClientFile;
        property Count: Integer read GetCount;
        property ClientCode: string read FClientCode;
        property Rate10000: TValue read FRate10000 write SetRate10000;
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
begin
    SetLength(FItems, 0);
    FIdx.Clear;
    FClientCode := '';
end;                                    //proc

constructor TGoodsCache.Create;         //func
var
    s                    : string;
begin
    inherited Create;
    FIdx := TStringList.Create;
    FIdx.Sorted := True;
    FIdx.CaseSensitive := False;
    FIdx.Duplicates := dupIgnore;
    s := COL_DEFAULT_MAP;
    ParseMappingString(s, FMapping);
    FBaseFile := '';
    FClientCode := '';
    FClientFileName := '';
end;                                    //func

destructor TGoodsCache.Destroy;         //proc
begin
    Clear;
    FIdx.Free;
    inherited Destroy;
end;                                    //proc

procedure TGoodsCache.PutProduct(const AProd: TProduct); //proc
var
    k, n                 : Integer;
begin
    k := 0;
    if FIdx.Find(UpperCase(AProd.Article), k) then
        FItems[Integer(FIdx.Objects[k])] := AProd
    else begin
        n := Length(FItems);
        SetLength(FItems, n + 1);
        FItems[n] := AProd;
        FIdx.AddObject(UpperCase(AProd.Article), Pointer(n));
    end;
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
    LoadFile(FBaseFile, '');
end;                                    //proc

procedure TGoodsCache.LoadClient(const AClientCode: string); //proc
begin
    if AClientCode <> '' then begin
        FClientCode := MaxSymbols(AClientCode, C_CLIENT_DIGITS);
        FClientFileName := Config.PathBase + C_CLIENT_PREFIX
            + FClientCode + C_CLIENT_EXT;
        LoadFile(FClientFileName);
    end;
end;                                    //proc

function TGoodsCache.Find(const Articule: string; out AProd:
    TProduct):
    Boolean;                            //func
var
    k                    : Integer;
begin
    Result := False;
    k := IndexOf(Trim(Articule));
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

function TGoodsCache.IndexOf(const S: string): Integer;
begin
    /// Find S in FItems.Articule, based on the current locale without case sensitivity.
    for Result := 0 to High(FItems) do
        if AnsiCompareText(FItems[Result].Articule, S) = 0 then Exit;
    Result := C_DEFAULT;
end;

procedure TGoodsCache.SetFieldMapping(const Value: TFieldMapping);
begin
    if FMapping <> Value then begin
        FMapping := Value;
        RefreshCache;
    end;                                //if <>
end;                                    //proc

function TGoodsCache.GetProductByIndex(const AIndex: Integer): TProduct;
begin
if InIndex(AIndex, FGoods) then begin
   Result := GetProductFromSL(FGoods[AIndex]);
end else Result := GetNewProduct;
end;

initialization
    GoodsCache := TGoodsCache.Create;
    GoodsCache.LoadBase;
finalization
    GoodsCache.Free;
end. // ==== END ====

