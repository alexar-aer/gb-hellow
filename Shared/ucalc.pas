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

/// 1 KZT -> RUB (RatePer10000 = курс ?10000)
function ConvertToRub(const PriceKZ, RatePer10000: TValue): TValue;

/// 1 RUB -> KZT, N100 (тг за 1 руб: 2000 -> 500 = 5,00)
function InverseRate100(const ARatePer10000: TValue): TValue;

/// 1 Курс с комиссией: Rate ? (100 + Fee%) / 100
function EffectiveRate(const ARatePer10000, AFeePercent: TValue):
    TValue;

/// 1 Доставка: граммы ? руб/кг / 1000
function DeliveryFee(const AWeightGrams, ADeliveryPerKg: TValue):
    TValue;

/// 1 Оборот по оптовой цене: Wholesale100 ? Qty ? C_RATE_WHOLESALE_PV / 100
function WholesalePVKZ(const AWholesale100, AQty: TValue): TValue;

/// 1 Стоимость PV по оптовому курсу, N100
function WholesaleRateByPV(const APV100, ARateWholesalePV: TValue;
    const APercent: TValue = 100): TValue;

/// 1 Итог по товару: розница в рублях + доставка по весу
function ProductTotalRUR(const AProduct: TProduct;
    const ARatePer10000: TValue): TValue;

/// 1 Итог корзины: рубли розницы + доставка; заполняет TCartTotal
function CartTotalRub(const ACart: TCartDynArray; const ARatePer10000:
    TValue;
    out CartTotal: TCartTotal): TValue;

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

function CartTotalRub(const ACart: TCartDynArray; const ARatePer10000:
    TValue;
    out CartTotal: TCartTotal): TValue;
var
    i, Idx               : Integer;     /// индексы остаются Integer
    Qty                  : TValue;
    Prod                 : TProduct;
    Seen                 : array of Boolean;
begin
    Result := C_ZERO;
    if GoodsCache <> nil then begin
        FillChar(CartTotal, SizeOf(CartTotal), 0);  /// TCartTotal — только числа
        SetLength(Seen, Length(GoodsCache.));
FillDynArray(Seen, False);
for i := 0 to High(ACart) do begin
    Idx := ACart[i].ProductIndex;
    if not InIndex(Idx, AProducts) then Continue;
    Seen[Idx] := True;
    Prod := AProducts[Idx];
    Qty := ACart[i].Qty;
    Inc(CartTotal.Quantity, Qty);
    Inc(CartTotal.PackValue100, Prod.PackValue100 * Qty);
    Inc(CartTotal.Weight100, Prod.Weight100 * Qty);
    Inc(CartTotal.PriceBuy, Prod.PriceBuy * Qty);
    Inc(CartTotal.PriceRetail, Prod.PriceRetail * Qty);
    Inc(CartTotal.Wholesale100, Prod.Wholesale100 * Qty);
end;                                    //for cart
Qty := 0;
for i := 0 to High(Seen) do
    if Seen[i] then Inc(Qty);
CartTotal.Names := Qty;                 /// уникальных наименований
CartTotal.Delivery := DeliveryFee(CartTotal.Weight100,
    ADeliveryPerKg);
Result := ConvertToRub(CartTotal.PriceRetail, RatePer10000)
+ CartTotal.Delivery;
end;                                    //if AGoodsCache <> nil
end;                                    //func

end.

