/// MicroShop project types
unit uTypes;

interface

uses
    Classes,
    uConsts;

type
    TValue = Int64;
    TFileEnc = (feUTF8, feANSI, feOEM);
    TArticule = string[C_StringMaxLen];
    TClientCode = string[C_StringMaxLen];

    TCartTotal = record
        IsRegistered: Boolean;
        ClientCode: TClientCode;
        CartFileName: string;
        Names, Quantity: TValue;
        PriceRetail, PriceBuy: TValue;
        Wholesale100, PackValue100: TValue;
        Rate10000, Weight100: TValue;
        Delivery: TValue;
        CartDate: TDateTime;
    end;

    TGoodsItem = record
        Articule: TArticule;
        Qty: Integer;
    end;

    TIntegerDynArray = array of Integer;
    TValueDynArray = array of TValue;
    TGoodsItemDynArray = array of TGoodsItem;
    TStringListDynArray = array of TStringList;
    TCartsTotalDynArray = array of TCartTotal;
    TFieldMapping = array[0..CSV_FIELDS_COUNT - 1] of Integer;


    TProductGroup = record
        Name: string;
        Expanded: Boolean;
        Items: TIntegerDynArray;        /// индексы в GoodsCache
    end;
    TProductGroupDynArray = array of TProductGroup;

    TCartGroup = record
        ClientCode: string[C_StringMaxLen];
        Expanded: Boolean;
        CartIdx: Integer; /// индекс в FCarts (TCartMgr.FClients)
    end;
    TCartGroupDynArray = array of TCartGroup;

    /// ¬ариант строки, что лежит в Objects[i] у lbProductList / lbCarts
    TListItemKind = (likNone, likGroupHeader, likProduct,
        likCartHeader, likCartItem);

implementation

// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
end.

