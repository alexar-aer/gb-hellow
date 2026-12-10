/// Common types (shared D7/FPC)
/// Common types (shared D7/FPC)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.11.29  Shared                             //
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uTypes;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    Classes,
    SysUtils,
    uConsts;

type
    TValue = Int64;

    TProduct = record
        Group, Article, Name, Weight: string;
        PriceRetail, PriceBuy,
            Wholesale100, PackValue100,
            RubRetail, RubBuy,
            Rate10000: TValue;
        Comment: string;
    end;

    TCartItem = record
        ProductIndex, Qty: Integer;
    end;

    TCartTotal = record
        Names, Quantity, Weight100,
            PriceRetail, PriceBuy,
            Wholesale100, PackValue100,
            Rate10000, Delivery: TValue;
    end;

    TCartDynArray = array of TCartItem;
    TProductDynArray = array of TProduct;
    TIntegerDynArray = array of Integer;
    TValueDynArray = array of TValue;

    TFileEnc = (feUTF8, feANSI, feOEM);
    TFieldMapping = array[0..CSV_FIELDS_COUNT - 1] of Integer;

function EmptyProduct: TProduct;
function DemoProduct: TProduct;

implementation

function EmptyProduct: TProduct;
begin
    with Result do begin
        Article := '254013';            //'254014'
        Name := 'Standart-Renewal';     //Late-Renewal
        Weight := '0';
        PackValue100 := 0;
        PriceBuy := 2800;
        PriceRetail := 2800;
        Wholesale100 := 0;
        Comment := 'group=AUXILIARY' + CSV_SEPARATOR;
    end;                                //with
end;                                    //func

function DemoProduct: TProduct;
begin
    with Result do begin
        Article := '0001';
        Name := 'LOC 1L';
        Weight := '1000ml';
        PriceRetail := 5900;
        PriceBuy := 5015;
        Wholesale100 := 391638;
        PackValue100 := 502;            //5,02 PV
        Comment := 'Group=AMWAY HOME' + CSV_SEPARATOR
            + 'Stock=12' + CSV_SEPARATOR
            + 'pack=12' + CSV_SEPARATOR
            + 'netto=1000' + CSV_SEPARATOR
            + 'rate10000=2000' + CSV_SEPARATOR
            + 'delivery=250' + CSV_SEPARATOR
            + 'RubRetail=1180' + CSV_SEPARATOR
            + 'RubBuy=1003' + CSV_SEPARATOR
            + 'barcode=00001' + CSV_SEPARATOR
            + 'url=' + CSV_URL_PREFIX + Article
            + CSV_SEPARATOR;
    end;                                //with Result
end;                                    //func DemoProduct
end.

