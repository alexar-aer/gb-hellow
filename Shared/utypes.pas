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
    TFileEnc = (feUTF8, feANSI, feOEM); //Encoding
    TArticule = string[C_StringMaxLen];

    TProduct = record
        Articule: TArticule;
        Group, Name, Weight: string;
        PriceRetail, PriceBuy: TValue;
        Wholesale100, PackValue100: TValue;
        Rate10000, Weight100, Delivery1000grams: TValue;
        RubRetail, RubBuy: TValue;
        Comment: string;
    end;

    TCartTotal = record
        Names, Quantity: TValue;
        PriceRetail, PriceBuy: TValue;
        Wholesale100, PackValue100: TValue;
        Rate10000, Weight100: TValue;
        Delivery: TValue;// Shipping cost for goods based on their Weight100
    end;

    TGoodsItem = record
        Articule: TArticule;
        Qty: Integer;
    end;

    TIntegerDynArray = array of Integer; // for Graphs
    TValueDynArray = array of TValue;   // for Statistics
    TGoodsItemDynArray = array of TGoodsItem; // also using as a Cart
    TStringListDynArray = array of TStringList; // GOODS CACHE
    TFieldMapping = array[0..CSV_FIELDS_COUNT - 1] of Integer;  // CSV fields mapping

function EmptyProduct: TProduct;
function DemoProduct: TProduct;

implementation
uses uCalc;

function EmptyProduct: TProduct;
begin
    with Result do begin
        Group := 'SERVICE';
        Article := '254013';            //'324168'
        Name := 'Standart-Renewal';     //Open-Cart
        Weight := '';
        PriceRetail := 2800;            // 1
        PriceBuy := 2800;               // 1
        Wholesale100 := 0;
        PackValue100 := 0;
        Rate10000 := C_RATE_10000TENGE;
        Weight100 := C_ZERO;
        Delivery1000grams := C_DELIVERY1000G;
        RubRetail := ConvertToRub(PriceRetail, Rate1000);
        RubBuy := ConvertToRub(PriceBuy, Rate1000);
        Comment := 'Late-Renewal=254014;Open-Cart=324168';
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

