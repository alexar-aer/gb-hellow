/// Implements cart service: RunCart - parse POST, totals, save, journal
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.07                                       //
//      Copyright (C) 2026 Home Computres Inc.                          //
// Stats: lines=158 code=104 procs=4
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uSvcCart;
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
    uToolsSys,
    uConfig,
    uCalc,
    uCart,
    uClients,
    uGoodsCache,
    uSvcOut;

function RunCart(const APost: string; AClient: Int64;
    const AOutFile: string; AOut: TStrings): Integer; //func

implementation

const
    C_RESERVED_KEYS      = 'client;sign;utf8;out;rate;fee;delivery;' +
        'goods';                      //POST keys that are not goods
    C_NAME_SEP           = ';';

function IsReservedKey(const AKey: string): Boolean; //func
begin
    Result := Pos(';' + LowerCase(Trim(AKey)) + ';',
        ';' + C_RESERVED_KEYS + ';') > 0;
end;                                    //func

procedure AddMissing(var AMiss: string; const ACode: string); //proc
begin
    if AMiss = '' then
        AMiss := ACode
    else
        AMiss := AMiss + C_NAME_SEP + ACode;
end;                                    //proc

procedure FillCart(const APost: string; const ACache: TGoodsCache;
    const ACart: TCart; var AMiss: string); //proc
var
    pairs, kv            : TStringList;
    i, qty               : Integer;
    code, key, val       : string;
    prod                 : TProduct;
begin
    pairs := TStringList.Create;
    kv := TStringList.Create;
    try
        ParsePost(APost, pairs);
        for i := 0 to pairs.Count - 1 do begin
            if not Explode(pairs[i], kv, '=') then Continue;
            if kv.Count < 2 then Continue;
            key := Trim(kv[0]);
            val := Trim(kv[1]);
            if (key = '') or IsReservedKey(key) then Continue;
            code := UpperCase(key);
            qty := SI0(val);
            if qty < 1 then qty := 1;
            if ACache.Find(code, prod) then
                ACart.Add(code, qty)
            else
                AddMissing(AMiss, code);
        end;                            //for pairs
    finally
        kv.Free;
        pairs.Free;
    end;
end;                                    //proc

procedure EmitTotals(const AOut: TStrings; const ACart: TCart;
    const ACache: TGoodsCache; const AMiss: string); //proc
var
    total                : TCartTotal;
    names                : TStringList;
    i                    : Integer;
    prod                 : TProduct;
begin
    total := CartTotalRub(ACart, Config.RatePer10000,
        Config.FeeComission, Config.Delivery);
    names := TStringList.Create;
    try
        for i := 0 to ACart.Count - 1 do
            if ACache.Find(ACart.Code[i], prod) then
                names.Add(prod.Name);
        KV0(AOut, 'Cart', ACart.Count);
        KV(AOut, 'ClientPV', LZ100(total.PV100));
        KV(AOut, 'Names', names.Text);
        KV0(AOut, 'Quantity', total.Quantity);
        KV0(AOut, 'Weight', total.WeightG);
        KV0(AOut, 'SumKZ', total.SumKZ);
        KV0(AOut, 'SumBuyKZ', total.SumBuyKZ);
        KV(AOut, 'SumWholesale', LZ100(total.SumWholesale100));
        KV0(AOut, 'DeliveryRUB', total.DeliveryRUB);
        KV0(AOut, 'TotalRUB', total.TotalRUB);
        KV(AOut, 'PV', LZ100(total.PV100));
        if AMiss <> '' then
            KV(AOut, 'Missing', AMiss);
    finally
        names.Free;
    end;
end;                                    //proc

function RunCart(const APost: string; AClient: Int64;
    const AOutFile: string; AOut: TStrings): Integer; //func
var
    cache                : TGoodsCache;
    cart                 : TCart;
    clients              : TClients;
    miss, cartFile, line : string;
begin
    Result := C_EXIT_OK;
    if Trim(APost) = '' then begin
        AOut.Add('Error=empty body');
        Result := C_EXIT_BADARGS;
        Exit;
    end;
    miss := '';
    cache := TGoodsCache.Create;
    cart := TCart.Create;
    clients := TClients.Create;
    try
        cache.LoadBase;
        FillCart(APost, cache, cart, miss);
        if cart.Count = 0 then begin
            AOut.Add('Error=no goods');
            Result := C_EXIT_BADARGS;
            Exit;
        end;
        EmitTotals(AOut, cart, cache, miss);
        cartFile := CartFileName(AClient);
        cart.SaveToFile(Config.PathBase + cartFile);
        line := IntToStr(AClient) + C_NAME_SEP + cartFile + C_NAME_SEP +
            IntToStr(cart.Count) + C_NAME_SEP +
            IntToStr(cart.TotalQty);
        clients.Append(line);
        KV(AOut, 'CartFile', cartFile);
    finally
        clients.Free;
        cart.Free;
        cache.Free;
    end;
end;                                    //func

initialization
finalization
end. // ==== END ====
