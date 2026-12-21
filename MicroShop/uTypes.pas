/// MicroShop project types
unit uTypes;

interface

uses
    Classes,
    Contnrs,
    Graphics,
    SysUtils,
    uConsts;

type
    TValue = Int64;
    TFileEnc = (feUTF8, feANSI, feOEM);
    TArticule = string[C_StringMaxLen];
    TGoodName = string[C_StringMaxLen * 10];
    TClientCode = string[C_StringMaxLen];
    TGroupName = string[C_StringMaxLen * 4];
    TCharSet = set of char;

    TCartTotal = record
        IsRegistered: Boolean;
        ClientCode: TClientCode;
        CartFileName: string;
        CartDate: TDateTime;
        ClientOrder: Integer;
        Names, Quantity: TValue;
        PriceRetail, PriceBuy: TValue;
        Wholesale100, PackValue100: TValue;
        Rate10000, Weight100: TValue;
        Delivery: TValue;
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
        Group: TGroupName;
        Expanded: Boolean;
        Items: TIntegerDynArray;        /// индексы в GoodsCache
    end;
    TProductGroupDynArray = array of TProductGroup;

    TCartGroup = record
        ClientCode: TClientCode;
        Expanded: Boolean;
        CartIdx: Integer; /// индекс в FCarts (TCartMgr.FClients)
    end;
    TCartGroupDynArray = array of TCartGroup;

    /// Вариант строки, что лежит в Objects[i] в lbProductList / lbCarts
    TListItemKind = (likNone, likGroupHeader, likProduct,
        likCartHeader, likCartItem);

    /// Payload для Objects[] в lbProductList / lbCarts
    PItemTag = ^TItemTag;
    TItemTag = record
        Kind: TListItemKind;
        Index: Integer; /// индекс в FProductGroups / FCartGroups / GoodsCache / Items
    end;

implementation

// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
end.

