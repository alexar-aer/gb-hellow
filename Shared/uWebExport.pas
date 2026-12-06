/// Shared folders + web catalog export (AmwayShop writes, Shopper reads)
unit uWebExport;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    Classes,
    SysUtils,
{$IFDEF MSWINDOWS}Windows,
{$ENDIF}
    uConsts,
    uTypes,
    uToolsStr,
    uSrcTools,
    uConfig,
    uCSVparse,
    uPaths;

/// 4 Shared folders (оба exe лежат на один уровень ниже корня)
function SharedRoot: string;
function PricesDir: string;
function CartsDir: string;
function SharedImagesDir: string;
function SharedCommentsDir: string;
function WebCatalogFile: string;

/// 2 Export
function WebHeader: string;
procedure ExportWebCatalog(const AProducts: TProductDynArray;
    const AFileName: string; ARate: Int64);

implementation

function SharedRoot: string;
begin
    Result := AbsPath('..', Config.PathBase);
end;

function PricesDir: string;
begin
    Result := IncludeTrailingPathDelimiter(
        AbsPath(C_FOLDER_PRICES, SharedRoot));
end;

function CartsDir: string;
begin
    Result := IncludeTrailingPathDelimiter(
        AbsPath(C_FOLDER_CARTS, SharedRoot));
end;

function SharedImagesDir: string;
begin
    Result := IncludeTrailingPathDelimiter(
        AbsPath('AmwayShop' + DirSep + C_FOLDER_IMAGES, SharedRoot));
end;

function SharedCommentsDir: string;
begin
    Result := IncludeTrailingPathDelimiter(
        AbsPath('AmwayShop' + DirSep + C_FOLDER_COMMENTS,
        SharedRoot));
end;

function WebCatalogFile: string;
begin
    Result := PricesDir + C_WEB_GOODS_NAME;
end;

/// заголовок содержит C_CSV_HEADER -> TCSVReader его пропускает

function WebHeader: string;
begin
    Result := 'GROUP;' + C_CSV_HEADER +
        ';PRODUCT;VOLUME;RETAIL;BUY;WHOLESALE;PV;BARCODE;URL;COMMENT';
end;

procedure ExportWebCatalog(const AProducts: TProductDynArray;
    const AFileName: string; ARate: Int64);
var
    sl                   : TStringList;
    tmp                  : string;
    i                    : Integer;
begin
    sl := TStringList.Create;
    try
        sl.Add(WebHeader);
        for i := 0 to High(AProducts) do
            sl.Add(ProductRow(AProducts[i], ARate));  /// RUB/Stock/Rate в extras
        tmp := AFileName + '.tmp';
        sl.SaveToFile(tmp);
        /// атомарно: читатель (Shopper) не увидит полфайла
{$IFDEF MSWINDOWS}
        MoveFileEx(PChar(tmp), PChar(AFileName),
            MOVEFILE_REPLACE_EXISTING);
{$ELSE}
        DeleteFile(AFileName);
        RenameFile(tmp, AFileName);
{$ENDIF}
    finally
        sl.Free;
    end;
end;

end.

