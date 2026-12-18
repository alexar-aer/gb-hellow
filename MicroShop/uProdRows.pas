/// MicroShop project goods rows manipulators
unit uProdRows;

interface

uses
    SysUtils,
    Classes,
    uConsts,
    uTypes,
    uTools;

///Split CSVRow into SL Key=Value strings, return SL.Count
function CSVToSL(const CSV: string; SL: TStringList): Integer;
function SLToProduct(SL: TStringList): TProduct;
function SLToCartTotal(SL: TStringList): TCartTotal;

/// Create SL with GoodItems/CartTotal (CSV) rows
function GoodsItemsToSL(GoodItems: TGoodsItemDynArray; SL:
    TStringList): Integer;
function CartTotalToSL(CartTotal: TCartTotal; SL: TStringList):
    Integer;

interface
///Split CSVRow into SL Key=Value strings, return SL.Count
function CSVToSL(const CSV: string; SL: TStringList): Integer;
begin
    if SL = nil then SL := TStringList.Create
    else SL.Clear;

    with SL do begin
       Delimiter := CSV_SEPARATOR;
    end;//with SL
    Result := SL.Count;
end;
function SLToProduct(SL: TStringList): TProduct;
begin

end;
function SLToCartTotal(SL: TStringList): TCartTotal;
begin

end;
/// Create SL with GoodItems/CartTotal (CSV) rows
function GoodsItemsToSL(GoodItems: TGoodsItemDynArray; SL:
    TStringList): Integer;
begin

end;
function CartTotalToSL(CartTotal: TCartTotal; SL: TStringList):
    Integer;
begin

end;
implementation

end.

