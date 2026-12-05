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
    TFileEnc = (feUTF8, feANSI, feOEM);
    TFieldMapping = array[0..CSV_MAX_FIELDS_COUNT - 1] of Integer;

    TProduct = record
        GroupName, Article, Name, Weight: string;
        PriceRetail, PriceBuy: Int64;
        PriceWholesale100, PackValue100: Int64;
        Barcode, URL: string;
        Comment: string;// колонка 10 до конца строки
        PackQty: Int64;// разбирается из Comment
    end;

    TCartItem = record
        ProductIndex, Qty: Integer;
    end;

    TCartTotal = record
        Names, Quantity,
            PackValue100, Weight, Delivery,
            PriceBuy, PriceRetail,
            PriceWholesale100: Cardinal;
    end;

    TCartDynArray = array of TCartItem;
    TProductDynArray = array of TProduct;
    TIntegerDynArray = array of Integer;

function EmptyProduct: TProduct;
function DemoProduct: TProduct;

implementation

function EmptyProduct: TProduct;
begin
    Result.Article := '254013';         //'254014'
    Result.Barcode := '254013';         //'254014'
    Result.GroupName := 'AUXILIARY';
    Result.Name := 'Standart-Renewal';  //Late-Renewal
    Result.Weight := '0';
    Result.URL := 'https://www.kz.amway.com/servisnyj-sbor/p/254013';
    Result.PackValue100 := 0;
    Result.PackQty := 1;
    Result.PriceBuy := 2800;
    Result.PriceRetail := 2800;
    Result.PriceWholesale100 := 0;
end;

function DemoProduct: TProduct;
begin
    with Result do begin
        Article := '0001';
        Barcode := '00001';
        GroupName := 'AMWAY HOME';
        Name := 'LOC 1L';
        Weight := '1000ml';
        URL := 'https://kz.amway.com/p/0001';
        PackValue100 := 502;            //5,02 PV
        PackQty := 12;
        PriceBuy := 5015;
        PriceRetail := 5090;
        PriceWholesale100 := 391638;
    end;                                //with Result
end;                                    //func DemoProduct
end.

