/// Cart storage / persistence (shared)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uCart;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    /// 2 Common uses:
    Classes,
    SysUtils,

    /// 6 Project uses:
    uConsts,
    uTypes,
    uToolsNum,
    uToolsStr,
    uCalc,
    uConfig;

type
    TCart = class
    private
        FItems: TCartDynArray;
    public
        procedure Add(AProductIndex: Integer);
        procedure Clear;
        procedure SaveToFile(const AFileName: string;
            const AProducts: TProductDynArray; ARate, ADelivery:
            Int64; out ATotals: TCartTotal);
        property Items: TCartDynArray read FItems;
    end;

implementation

procedure TCart.Add(AProductIndex: Integer);
var
    i, n                 : Integer;
begin
    i := 0;
    while (i <= High(FItems)) and (FItems[i].ProductIndex <>
        AProductIndex) do Inc(i);
    if i <= High(FItems) then Inc(FItems[i].Qty)
    else begin
        n := Length(FItems);
        SetLength(FItems, n + 1);
        FItems[n].ProductIndex := AProductIndex;
        FItems[n].Qty := 1;
    end;
end;

procedure TCart.Clear;
begin
    SetLength(FItems, 0);
end;

procedure TCart.SaveToFile(const AFileName: string;
    const AProducts: TProductDynArray; ARate, ADelivery: Int64;
    out ATotals: TCartTotal);
var
    sl                   : TStringList;
    i, idx               : Integer;
	qty, sumKZ, pv100, 
	wsKZ, wsPV, totalRub : Int64;
    Pr                   : TProduct;
    S                    : string;
begin
    S := CSV_SEPARATOR;
    sl := TStringList.Create;
    try
        sl.Add(C_CLIENT + ' order ' + DateTimeToStr(Now));
        sl.Add('Rate*10000=' + LZ(Config.RatePer10000, 1) + '  ' +
            AtRate(Config.RatePer10000) + '  Fee%=' +
            LZ(Config.FeeComission, 1));
        sl.Add('Article' + S + 'Qty' + S + 'RetailKZ' + S + 'RetailRUB'
            + S +
            'PV' + S + 'Name+Weight' + S + 'SumRetailKZ' + S +
            'SumRetailRUB' + S +
            'SumPV' + S + 'BuyKZ' + S + 'SumBuyKZ' + S + 'WholesaleKZ'
            + S +
            'SumWholesaleKZ' + S + 'SumWholesalePVKZ' + S +
            'WholesalePVRUB');
        for i := 0 to High(FItems) do begin
            idx := FItems[i].ProductIndex;
            if not InIndex(idx, AProducts) then Continue;
            Pr := AProducts[idx];
            qty := FItems[i].Qty;
            sumKZ := Pr.PriceRetail * qty;
            pv100 := Pr.PackValue100 * qty;
            wsKZ := Pr.PriceWholesale100 * qty;
            wsPV := WholesalePVKZ(Pr.PriceWholesale100, qty);
            sl.Add(Pr.Article + S + LZ(qty, 1) + S +
                LZ(Pr.PriceRetail, 1) + S +
                LZ(ConvertToRub(Pr.PriceRetail, ARate), 1) + S +
                LZ100(Pr.PackValue100) + S +
                Pr.Name + ' ' + Pr.Weight + S +
                LZ(sumKZ, 1) + S + LZ(ConvertToRub(sumKZ, ARate), 1) +
                S +
                LZ100(pv100) + S +
                LZ(Pr.PriceBuy, 1) + S + LZ(Pr.PriceBuy * qty, 1) + S
                +
                LZ100(Pr.PriceWholesale100) + S + LZ100(wsKZ) + S +
                LZ(wsPV, 1) + S + LZ(ConvertToRub(wsPV, ARate), 1));
        end;
        totalRub := CartTotalRub(AProducts, FItems, ARate, ADelivery,
            ATotals);
        sl.Add('');
        sl.Add('TOTAL' + S + LZ(ATotals.Quantity, 1) + S + S + S + S +
            S +
            LZ(ATotals.PriceRetail, 1) + S +
            LZ(ConvertToRub(ATotals.PriceRetail, ARate), 1) + S +
            LZ100(ATotals.PackValue100) + S + S +
            LZ(ATotals.PriceBuy, 1) + S + S +
            LZ100(ATotals.PriceWholesale100));
        sl.Add('Weight g=' + LZ(ATotals.Weight, 1));
        sl.Add('Delivery RUB=' + LZ(ATotals.Delivery, 1));
        sl.Add('Total RUB=' + LZ(totalRub, 1));
        sl.SaveToFile(AFileName);
    finally
        sl.Free;
    end;
end;

end.

