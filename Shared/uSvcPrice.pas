/// Implements price service: RunPrice - lookup and price calculation
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.07                                       //
//      Copyright (C) 2026 Home Computres Inc.                          //
// Stats: lines=102 code=68 procs=3
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uSvcPrice;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    /// Common uses:
    SysUtils,
    Classes,

    /// Project uses:
    uConsts,
    uTypes,
    uToolsNum,
    uToolsStr,
    uConfig,
    uCalc,
    uApi,
    uSvcOut,
    uGoodsCache;

function RunPrice(const ACode: string; AQty: Integer;
    AOut: TStrings): Integer; overload; //func
function RunPrice(const ACode: string; AQty: Integer; const AClient,
    AGoodsFile: string; AOut: TStrings): Integer; overload; //func

implementation

uses
    uProdComment;

function EffectiveRate(ARate, AFee: Integer): Integer; //func
begin
    Result := ARate * (100 + AFee) div 100;
end;                                    //func

function RunPrice(const ACode: string; AQty: Integer; const AClient,
    AGoodsFile: string; AOut: TStrings): Integer; overload; //func
var
    cache                : TGoodsCache;
    prod                 : TProduct;
    effRate, sumKZ, sumRub, delivRub, totalRub, weightG: Integer;
begin
    Result := C_EXIT_OK;
    AQty := Max(1, AQty);
    cache := TGoodsCache.Create;
    try
        if AGoodsFile <> '' then cache.SetBaseFile(AGoodsFile);
        cache.LoadBase;
        if AClient <> '' then cache.LoadClient(AClient);
        if not cache.Find(ACode, prod) then begin
            AOut.Add('Error=not found');
            Result := C_EXIT_NOTFOUND;
            Exit;
        end;
        effRate := EffectiveRate(Config.RatePer10000,
            Config.FeeComission);
        sumKZ := prod.PriceRetail * AQty;
        sumRub := ConvertToRub(sumKZ, effRate);
        weightG := SI0(prod.Weight) * AQty;
        delivRub := DeliveryFee(weightG, Config.Delivery);
        totalRub := sumRub + delivRub;
        KV(AOut, 'LineHash', LineHash(prod.Article, prod.Name,
            prod.PriceRetail, AQty));
        KV(AOut, 'Article', prod.Article);
        KV(AOut, 'Name', prod.Name);
        KV0(AOut, 'Weight', weightG);
        KV0(AOut, 'Qty', AQty);
        KV0(AOut, 'PriceKZ', prod.PriceRetail);
        KV0(AOut, 'PriceBuyKZ', prod.PriceBuy);
        KV(AOut, 'Wholesale', LZ100(prod.PriceWholesale100));
        KV0(AOut, 'SumKZ', sumKZ);
        KV0(AOut, 'SumRUB', sumRub);
        KV0(AOut, 'DeliveryRUB', delivRub);
        KV0(AOut, 'TotalRUB', totalRub);
        KV(AOut, 'PV', LZ100(prod.PackValue100 * AQty));
        KV0(AOut, 'Rate', Config.RatePer10000);
        KV0(AOut, 'Pack', prod.PackQty);
    finally
        cache.Free;
    end;
end;                                    //func

function RunPrice(const ACode: string; AQty: Integer;
    AOut: TStrings): Integer;           //func
begin
    Result := RunPrice(ACode, AQty, '', '', AOut);
end;                                    //func

initialization
finalization
end. // ==== END ====

