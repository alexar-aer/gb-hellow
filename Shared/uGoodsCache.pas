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
    uCSVparse;

const
    C_CLIENT_PREFIX      = 'client_';
    C_CLIENT_EXT         = '.csv';

type
    TGoodsCache = class
    private
        FItems: TProductDynArray;
        FIdx: TStringList;
        FMapping: TFieldMapping;
        FBaseFile: string;
        FClientCode: string;
        function GetCount: Integer;     //func
        procedure Clear;                //proc
        procedure LoadFile(const AFileName, AClient: string); //proc
        procedure PutProduct(const AProd: TProduct); //proc
        procedure SetBaseFile(const AFile: string);
    public
        constructor Create;             //func
        destructor Destroy; override;   //proc
        procedure LoadBase;             //proc
        procedure LoadClient(const ACode: string); //proc
        function Find(const ACode: string; out AProd: TProduct):
            Boolean;                    //func
        property Count: Integer read GetCount;
        property ClientCode: string read FClientCode;
    end;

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

procedure TGoodsCache.LoadFile(const AFileName, AClient: string);  //proc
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
            if Trim(sl[i]) = '' then Continue;
            if not Explode(sl[i], cols, CSV_SEPARATOR) then Continue;
            if cols.Count > 1 then
                PutProduct(MapAndCreateProduct(cols, FMapping));
        end;
        if AClient <> '' then FClientCode := AClient;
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

procedure TGoodsCache.LoadClient(const ACode: string); //proc
begin
    if ACode = '' then Exit;
    LoadFile(Config.PathBase + C_CLIENT_PREFIX + ACode + C_CLIENT_EXT,
        ACode);
end;                                    //proc

function TGoodsCache.Find(const ACode: string; out AProd: TProduct):
    Boolean;                            //func
var
    k                    : Integer;
begin
    Result := (Trim(ACode) <> '') and
        FIdx.Find(UpperCase(Trim(ACode)), k);
    if Result then
        AProd := FItems[Integer(FIdx.Objects[k])]
    else
        AProd := EmptyProduct;
end;                                    //func

initialization
finalization
end. // ==== END ====

