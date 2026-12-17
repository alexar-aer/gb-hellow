/// Implements price calculations
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//                                                                    //
//      ProjectShop v. 2026.12.05   Shared                            //
//                                                                    //
//      Copyright (C) 2026 Home Computres Inc.                        //
//                                                                    //
//      128 lines, _8 procs, __ consts, __ types, __ globals,         //
//       _6 uses.                                                     //
//                                                                    //
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uCalc;

{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}

interface

uses
    /// 4 Project uses:
    uConsts,
    uTypes,
    uToolsNum,
    uToolsStr,
    uConfig;

function ConvertToRub(const PriceKZ, RatePer10000: TValue): TValue;
function InverseRate100(const ARatePer10000: TValue): TValue;
function EffectiveRate(const ARatePer10000, AFeePercent: TValue):
    TValue;
function DeliveryFee(const AWeightGrams, ADeliveryPerKg: TValue):
    TValue;
function WholesalePVKZ(const AWholesale100, AQty: TValue): TValue;
function WholesaleRateByPV(const APV100, ARateWholesalePV: TValue;
    const APercent: TValue = 100): TValue;
function ProductTotalRUR(const AProduct: TProduct;
    const ARatePer10000: TValue): TValue;
function CartTotalRub(const ACart: TGoodsItemDynArray; const
    ARatePer10000: TValue; out CartTotal: TCartTotal): TValue;

implementation
// ==== ==== ==== ==== Rates ==== ==== ==== ==== ==== ==== ==== ==== ====
uses
    uGoodsCache;

function ConvertToRub(const PriceKZ, RatePer10000: TValue): TValue;
begin
    if (RatePer10000 <= 0) or (PriceKZ <= 0) then Result := 0
    else Result := PriceKZ * RatePer10000 div 10000;
end;                                    //func

function InverseRate100(const ARatePer10000: TValue): TValue;
begin
    if ARatePer10000 <= 0 then Result := 0
    else Result := 1000000 div ARatePer10000;  /// 2000 -> 500 = 5,00 тг/руб
end;                                    //func

function EffectiveRate(const ARatePer10000, AFeePercent: TValue):
    TValue;
begin
    Result := ARatePer10000 * (100 + AFeePercent) div 100;
end;                                    //func

// ==== ==== ==== ==== Fees ==== ==== ==== ==== ==== ==== ==== ==== ====

function DeliveryFee(const AWeightGrams, ADeliveryPerKg: TValue):
    TValue;
begin
    if (AWeightGrams < 0) or (ADeliveryPerKg < 0) then Result := 0
    else Result := AWeightGrams * ADeliveryPerKg div 1000;
end;                                    //func

function WholesalePVKZ(const AWholesale100, AQty: TValue): TValue;
begin
    Result := AWholesale100 * AQty * C_RATE_WHOLESALE_PV div 100;
end;                                    //func

function WholesaleRateByPV(const APV100, ARateWholesalePV: TValue;
    const APercent: TValue): TValue;
begin
    Result := APV100 * ARateWholesalePV * APercent div 100;
end;                                    //func

function ProductTotalRUR(const AProduct: TProduct;
    const ARatePer10000: TValue): TValue;
begin
    Result := ConvertToRub(AProduct.PriceRetail, ARatePer10000)
        ; //        + DeliveryFee(SI0(AProduct.Weight, 0), Config.);
end;                                    //func

// ==== ==== ==== ==== Cart ==== ==== ==== ==== ==== ==== ==== ==== ====

function CartTotalRub(const ACart: TGoodsItemDynArray; const
    ARatePer10000: TValue;
    out CartTotal: TCartTotal): TValue;
var
    i, Idx               : Integer;     /// индексы остаются Integer
    Qty                  : TValue;
    Prod                 : TProduct;
    Seen                 : array of Boolean; // просмотренные товары
begin
    Result := C_ZERO;
    if GoodsCache <> nil then begin
        FillChar(CartTotal, SizeOf(CartTotal), 0);
        SetLength(Seen, GoodsCache.Count);
        FillDynArray(Seen, False);
        for i := 0 to High(ACart) do begin
            Idx := GoodsCache.IndexOfArt(ACart[i].Articule);
            if Idx = C_DEFAULT then Continue;
            Seen[Idx] := True;
            Prod := GoodsCache.GetProductByIndex(Idx);
            Qty := ACart[i].Qty;
            GoodsCache.AddQty(Idx, -Qty);
            Inc(CartTotal.Quantity, Qty);
            Inc(CartTotal.PackValue100, Prod.PackValue100 * Qty);
            Inc(CartTotal.Weight100, Prod.Weight100 * Qty);
            Inc(CartTotal.PriceBuy, Prod.PriceBuy * Qty);
            Inc(CartTotal.PriceRetail, Prod.PriceRetail * Qty);
            Inc(CartTotal.Wholesale100, Prod.Wholesale100 * Qty);
            Inc(CartTotal.Delivery, Prod.Weight100 *
                Prod.Delivery1000grams div 100);
        end;                            //for cart

        CartTotal.Names := 0;
        for i := 0 to High(Seen) do
            if Seen[i] then Inc(CartTotal.Names);  // уникальных наименований
        Result := ConvertToRub(IfThen(CartTotal.Registered = 1,
            CartTotal.PriceBuy, CartTotal.PriceRetail),
            ARatePer10000) + CartTotal.Delivery;
    end;                                //if AGoodsCache <> nil
end;                                    //func

end.

