/// Implements receipt service: RunReceipt - apply incoming stock CSV
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.07                                       //
//      Copyright (C) 2026 Home Computres Inc.                          //
// Stats: lines=152 code=104 procs=6
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uSvcReceipt;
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
    uCSVdriver,
    uSvcEdit,
    uSvcOut,
    uProdComment;

type
    TReceiptRow = record
        Article: string;
        Qty: Integer;
        PriceKZ: Integer;
    end;
    TReceiptRows = array of TReceiptRow;

function LoadReceipt(const AFile: string;
    out ARows: TReceiptRows): Integer;  //func
function ApplyReceipt(var AProducts: TProductDynArray;
    const ARows: TReceiptRows; AOut: TStrings): Integer; //func
function RunReceipt(const AFile: string; AClient: Int64;
    AOut: TStrings): Integer;           //func

implementation

const
    C_GOODS_PREFIX       = 'goods_';    //client overlay file prefix
    C_GOODS_EXT          = '.csv';      //client overlay file ext

function FindArticleIdx(const AProducts: TProductDynArray;
    const AArticle: string): Integer;   //func
var
    i                    : Integer;
begin
    Result := -1;
    for i := 0 to High(AProducts) do
        if UpperCase(AProducts[i].Article) = UpperCase(AArticle) then
            Exit(i);
end;                                    //func

procedure AddMissing(var AMiss: Integer; const AOut: TStrings;
    const AArticle: string);            //proc
begin
    Inc(AMiss);
    AOut.Add('MissingArticle=' + AArticle);
end;                                    //proc

function LoadReceipt(const AFile: string;
    out ARows: TReceiptRows): Integer;  //func
var
    sl, cols             : TStringList;
    i, qty               : Integer;
    row                  : TReceiptRow;
begin
    Result := -1;                       /// IO error by default
    SetLength(ARows, 0);
    sl := TStringList.Create;
    cols := TStringList.Create;
    try
        try
            sl.LoadFromFile(AFile);
        except
            Exit;                       /// unreadable -> caller exit 3
        end;
        for i := 0 to sl.Count - 1 do begin
            if Trim(sl[i]) = '' then Continue;
            if not Explode(sl[i], cols, CSV_SEPARATOR) then Continue;
            if cols.Count < 1 then Continue;
            if LowerCase(Trim(cols[0])) = 'article' then Continue;  //header
            row.Article := UpperCase(Trim(cols[0]));
            qty := SI0(Trim(cols[1]));
            row.Qty := qty;
            if cols.Count > 2 then
                row.PriceKZ := SI0(Trim(cols[2]))
            else
                row.PriceKZ := 0;
            if (row.Article = '') or (row.Qty < 1) then Continue;
            SetLength(ARows, Length(ARows) + 1);
            ARows[High(ARows)] := row;
        end;                            //for sl
        Result := Length(ARows);
    finally
        cols.Free;
        sl.Free;
    end;
end;                                    //func

function ApplyReceipt(var AProducts: TProductDynArray;
    const ARows: TReceiptRows; AOut: TStrings): Integer; //func
var
    i, k, miss           : Integer;
begin
    Result := 0;
    miss := 0;
    for i := 0 to High(ARows) do begin
        k := FindArticleIdx(AProducts, ARows[i].Article);
        if k < 0 then begin             //Count missing articles
            AddMissing(miss, AOut, ARows[i].Article);
            Continue;
        end;
        /// Stock += Qty, PriceBuy := PriceKZ
        AProducts[k].Stock := GetCommentInt(AProducts[k].Comment,
            C_X_STOCK, 0) + ARows[i].Qty;
        SetCommentValue(AProducts[k].Comment, C_X_STOCK,
            LZ(AProducts[k].Stock, 1));
        if ARows[i].PriceKZ > 0 then begin
            AProducts[k].PriceBuy := ARows[i].PriceKZ;
            RefreshRubComment(AProducts[k]);
        end;
        Inc(Result);
    end;                                //for rows
    KV0(AOut, 'Missing', miss);
end;                                    //func

function RunReceipt(const AFile: string; AClient: Int64;
    AOut: TStrings): Integer;           //func
var
    reader               : TCSVReader;
    products             : TProductDynArray;
    rows                 : TReceiptRows;
    fileName, baseFile   : string;
    loaded, updated      : Integer;
begin
    Result := C_EXIT_OK;
    if not FileExists(AFile) then begin
        AOut.Add('Error=not found');
        Result := C_EXIT_NOTFOUND;
        Exit;
    end;
    if AClient > 0 then
        fileName := C_GOODS_PREFIX + IntToStr(AClient) + C_GOODS_EXT
    else
        fileName := Config.FileName;
    fileName := Config.PathBase + fileName;
    loaded := LoadReceipt(AFile, rows);
    if loaded < 0 then begin
        AOut.Add('Error=IO: receipt not readable');
        Result := C_EXIT_IO;
        Exit;
    end;
    SetLength(products, 0);
    if FileExists(fileName) then begin
        reader := TCSVReader.Create(fileName);
        try
            if not reader.Load(products) then begin
                AOut.Add('Error=IO: goods not readable');
                Result := C_EXIT_IO;
                Exit;
            end;
        finally
            reader.Free;
        end;
    end;
    updated := ApplyReceipt(products, rows, AOut);
    try
        SaveGoods(fileName, products);
    except
        on E: Exception do begin
            AOut.Add('Error=IO: ' + E.Message);
            Result := C_EXIT_IO;
            Exit;
        end;
    end;                                //try save
    KV(AOut, 'File', fileName);
    KV0(AOut, 'Rows', Length(rows));
    KV0(AOut, 'Updated', updated);
end;                                    //func

initialization
finalization
end. // ==== END ====

