/// Command line interface: price / cart / edit
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//                                                                    //
//      ProjectShop v. 2026.12.05   Shared                            //
//                                                                    //
//      Copyright (C) 2026 Home Computres Inc.                        //
//                                                                    //
//      248 lines, _9 procs, _3 consts, _0 types, _2 globals,         //
//       _16 uses.                                                    //
//                                                                    //
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uCli;

{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}

interface

uses
    /// 2 Common uses:
    Classes,
    SysUtils,
{$IFDEF MSWINDOWS}
    Windows,
{$ENDIF}

    /// 14 Project uses:
    uConsts,
    uTypes,
    uToolsNum,
    uToolsStr,
    uConfig,
    uCalc,
    uCart,
    uClients,
    uIni,
    uHttpCode,
    uPriceList,
    uReceipt,
    uGoodsCache,
    uApi,
    uProgress;

/// 1 Признак CLI-режима: первый параметр начинается с '/' или '-'
function IsCliMode: Boolean;
function FirstLineOf(const AFileName: string): string;
function Ask(const AMsg: string = 'Enter text: ';
    const AValue: string = ''): string;
function AskInt(const AMsg: string = 'Enter integer value: ';
    const AValue: Integer = 0): Integer;
function Ask100(const AMsg: string = 'Enter fixed-dot-100 value: ';
    const AValue: Int64 = 0): Int64;

/// 1 Точка входа: разбор параметров и диспетчеризация
procedure RunCli;

implementation
uses QDialogs;                          //for GUI Ask

const
    C_VERBS              = '|price|cart|edit|help|receipt|';
    C_FLAGS              = '|utf8|sign|';
    C_VALUED             = '|client|goods|out|rate|fee|delivery|';

    /// ключи POST, которые НЕ являются позицией товара
    C_RESERVED           = '|client|rate|fee|delivery|goods|out|utf8|sign|'
        + 'sig|ts|nonce|item|';

var
    FUtf8                : Boolean = False;
    FSign                : Boolean = False;
    FOut                 : TStringList; /// накапливаем тело ответа

    // ==== ==== ==== ==== ==== ==== Output ==== ==== ==== ==== ==== ==== ====

function ToUtf8(const S: string): string;
begin
{$IFDEF FPC}
    Result := S;                        /// LCL/FPC строки уже UTF-8
{$ELSE}
    Result := UTF8Encode(WideString(S)); /// D7: ANSI-1251 -> UTF-8
{$ENDIF}
end;                                    //func

procedure ToOut(const AKey, AValue: string);
begin
    FOut.Add(AKey + '=' + AValue);
end;                                    //proc

/// Печать накопленного тела; при FSign дописывается подпись по телу

procedure FlushOut;
var
    i                    : Integer;
    body, sig            : string;
    line                 : string;
{$IFDEF MSWINDOWS}
    h                    : THandle;
    n                    : DWORD;
{$ENDIF}

    procedure Raw(const S: string);
    begin
{$IFDEF MSWINDOWS}
        h := GetStdHandle(STD_OUTPUT_HANDLE);
        if (h <> 0) and (h <> INVALID_HANDLE_VALUE) and (Length(S) > 0)
            then
            WriteFile(h, S[1], Length(S), n, nil);
{$ELSE}
        Write(S);
{$ENDIF}
    end;                                //local

begin
    body := '';
    for i := 0 to FOut.Count - 1 do begin
        if i > 0 then body := body + #10;
        body := body + FOut[i];
    end;                                //for build body
    if FSign and (ApiKey <> '') then begin
        sig := SignResponse(body);
        ToOut('Sig', sig); /// подпись НЕ входит в подписываемое тело
    end;                                //if sign
    for i := 0 to FOut.Count - 1 do begin
        line := FOut[i];
        if FUtf8 then line := ToUtf8(line);
        Raw(line + #13#10);
    end;                                //for print
end;                                    //proc

// ==== ==== ==== ==== ==== ==== Helpers ==== ==== ==== ==== ==== ==== ====

function InSet(const AKey, ASet: string): Boolean;
begin
    Result := Pos('|' + AKey + '|', ASet) > 0;
end;                                    //func

/// Относительное имя -> полный путь внутри PathBase; абсолютное как есть

function ResolveFile(const AName: string): string;
begin
    if AName = '' then Result := ''
    else if (Pos(':', AName) > 0) or (Copy(AName, 1, 2) = '\\') then
        Result := AName
    else
        Result := Config.PathBase + AName;
end;                                    //func

function IsCliMode: Boolean;
var
    s                    : string;
begin
    Result := False;
    if ParamCount = 0 then Exit;
    s := ParamStr(1);
    Result := (s <> '') and (s[1] in ['/', '-']);
end;                                    //func

function FirstLineOf(const AFileName: string): string;
var
    sl                   : TStringList;
begin
    Result := '';
    if not FileExists(AFileName) then Exit;
    sl := TStringList.Create;
    try
        sl.LoadFromFile(AFileName);
        if sl.Count > 0 then Result := sl[0];
    finally
        sl.Free;
    end;
end;                                    //func

function Ask(const AMsg: string = 'Enter text: ';
    const AValue: string = ''): string;
begin
    Result := AValue;
    if IsCliMode then begin
        Write(AMsg + '(' + Result + '):');
        ReadLn(Result);
    end else                            //in GUI-mode
        QDialogs.InputQuery(ParamStr(0), AMsg, Result);
end;

function AskInt(const AMsg: string = 'Enter integer value: ';
    const AValue: Integer = 0): Integer;
var
    Res                  : string;
begin
    Result := AValue;
    if IsCliMode then begin
        Write(AMsg + '(' + LZ(Result) + '):');
        ReadLn(Res);
        Result := Si0(Res, AValue);
    end else                            //in GUI-mode
        QDialogs.InputQuery(ParamStr(0), AMsg, Result);
end;                                    //func

function Ask100(const AMsg: string = 'Enter fixed-dot-100 value: ';
    const AValue: Int64 = 0): Int64;
var
    Res                  : string;
begin
    Result := AValue;
    Res := LZ100(AValue);
    if IsCliMode then begin
        Write(AMsg + '(' + Res + '):');
        ReadLn(Res);
        if Res <> '' then Result := Si100(Res);
    end else                            //in GUI-mode
        if QDialogs.InputQuery(ParamStr(0), AMsg, Res) then
        Result := Si100(Res);
end;                                    //func

// ==== ==== ==== ==== ==== ==== Dispatcher ==== ==== ==== ==== ==== ==== ==

procedure RunCli;
var
    sw                   : TStringList; /// ключи со значениями
    posArg               : TStringList; /// позиционные аргументы
    pairs                : TStringList; /// разобранный POST
    cache                : TGoodsCache;
    cart                 : TCart;
    clients              : TClients;
    verb, baseName, clientName, outFile, code, data, key, val: string;
    client, qty, rate, totalRub, kz, rub, dlv: Int64;
    Pr                   : TProduct;
    list                 : TProductDynArray;
    Totals               : TCartTotal;
    i, idx               : Integer;
    seenErr              : Boolean;
    rows                 : TReceiptRows;
    miss                 : TStringList;
    upd                  : Integer;
    fn, target           : string;

    procedure NeedClient;
    begin
        if client <= 0 then begin
            ToOut('Error', 'client required');
            seenErr := True;
        end;                            //if
    end;                                //local

begin
    FUtf8 := False;
    FSign := False;
    FOut := TStringList.Create;
    sw := TStringList.Create;
    miss := TStringList.Create;
    posArg := TStringList.Create;
    pairs := TStringList.Create;
    cache := TGoodsCache.Create;
    cart := TCart.Create;
    clients := nil;
    seenErr := False;
    try
        LoadIni;                        /// goods.ini -> Config

        // ---- разбор параметров ----
        verb := '';
        client := 0;
        baseName := '';
        outFile := '';
        i := 1;
        while i <= ParamCount do begin
            data := ParamStr(i);
            if (data <> '') and (data[1] in ['/', '-']) then begin
                key := LowerCase(Copy(data, 2, Length(data)));
                if InSet(key, C_VERBS) and (verb = '') then
                    verb := key
                else if InSet(key, C_FLAGS) then begin
                    if key = 'utf8' then FUtf8 := True
                    else if key = 'sign' then FSign := True;
                end else if InSet(key, C_VALUED) then begin
                    val := '';
                    if (i < ParamCount) and not ((ParamStr(i + 1) <>
                        '') and
                        (ParamStr(i + 1)[1] in ['/', '-'])) then begin
                        Inc(i);
                        val := ParamStr(i);
                    end;                //if value
                    if key = 'client' then client := SI0(val)
                    else if key = 'goods' then baseName := val
                    else if key = 'out' then outFile := val
                    else if key = 'rate' then
                        Config.RatePer10000 := SI0(val)
                    else if key = 'fee' then
                        Config.FeeComission := SI0(val)
                    else if key = 'delivery' then
                        Config.Delivery := SI0(val);
                end else
                    sw.Add(key + '=1'); /// неизвестный переключатель = флаг
            end else
                posArg.Add(data);
            Inc(i);
        end;                            //while params

        // ---- разрешение файлов прайса ----
        if baseName = '' then
            baseName := Config.PathBase + Config.FileName
        else
            baseName := ResolveFile(baseName);
        clientName := '';
        if client > 0 then
            clientName := ClientGoodsPath(client);

        Progress('load', ExtractFileName(baseName));
        cache.Refresh(baseName, clientName);  /// наследующий прайс + кеш хешей
        rate := EffectiveRate(Config.RatePer10000,
            Config.FeeComission);
        ToOut('Goods', ExtractFileName(baseName));
        ToOut('Client', IfThen(client > 0, LZ(client,
            C_CLIENT_DIGITS),
            '-'));
        ToOut('Loaded', LZ(Length(cache.Items), 1));
        ToOut('BaseHash', cache.BaseHash);
        ToOut('ClientHash', cache.ClientHash);
        ToOut('Hash', cache.CombinedHash);

        // ---- /price ----
        if verb = 'price' then begin
            if posArg.Count = 0 then begin
                ToOut('Error', 'article required');
                seenErr := True;
            end else begin
                code := posArg[0];
                qty := 1;
                if posArg.Count > 1 then qty := SI0(posArg[1], 1);
                idx := cache.Find(code);
                if idx < 0 then begin
                    ToOut('Error', 'not found: ' + code);
                    seenErr := True;
                end else begin
                    Pr := cache.Items[idx];
                    kz := Pr.PriceRetail * qty;
                    rub := ConvertToRub(kz, rate);
                    dlv := DeliveryFee(SI0(Pr.Weight) * qty,
                        Config.Delivery);
                    ToOut('LineHash', cache.LineHash(code));
                    ToOut('Article', Pr.Article);
                    ToOut('Name', Pr.Name);
                    ToOut('Weight', Pr.Weight);
                    ToOut('Qty', LZ(qty, 1));
                    ToOut('PriceKZ', LZ(Pr.PriceRetail, 1));
                    ToOut('PriceBuyKZ', LZ(Pr.PriceBuy, 1));
                    ToOut('Wholesale', LZ100(Pr.PriceWholesale100));
                    ToOut('SumKZ', LZ(kz, 1));
                    ToOut('SumRUB', LZ(rub, 1));
                    ToOut('DeliveryRUB', LZ(dlv, 1));
                    ToOut('TotalRUB', LZ(rub + dlv, 1));
                    ToOut('PV', LZ100(Pr.PackValue100 * qty));
                    ToOut('Rate', AtRate(Config.RatePer10000));
                    ToOut('Pack', LZ(Pr.PackQty, 1));
                end;                    //if found
            end;                        //if pos
        end

            // ---- /cart ----
        else if verb = 'cart' then begin
            if posArg.Count = 0 then begin
                ToOut('Error', 'post body required');
                seenErr := True;
            end else begin
                ParsePost(posArg[0], pairs);
                client := PostInt(pairs, 'client', client);
                Config.RatePer10000 := PostInt(pairs, 'rate',
                    Config.RatePer10000);
                Config.FeeComission := PostInt(pairs, 'fee',
                    Config.FeeComission);
                Config.Delivery := PostInt(pairs, 'delivery',
                    Config.Delivery);
                rate := EffectiveRate(Config.RatePer10000,
                    Config.FeeComission);
                ToOut('Rate', AtRate(Config.RatePer10000));
                for i := 0 to pairs.Count - 1 do begin
                    key := LowerCase(pairs.Names[i]);
                    val := pairs.ValueFromIndex[i];
                    if InSet(key, C_RESERVED) then Continue;
                    idx := cache.Find(key);
                    if idx < 0 then begin
                        ToOut('Missing', key);
                        Continue;
                    end;                //if not found
                    qty := SI0(val, 1);
                    while qty > 0 do begin
                        cart.Add(idx);
                        dec(qty);
                    end;
                end;                    //for pairs
                totalRub := CartTotalRub(cache.Items, cart.Items,
                    rate,
                    Config.Delivery, Totals);
                if outFile = '' then
                    outFile := Config.PathCarts +
                        CartFileName(client, Totals.PackValue100);
                cart.SaveToFile(outFile, cache.Items, rate,
                    Config.Delivery,
                    Totals);
                clients := TClients.Create(Config.PathLogs +
                    C_JOURNAL_FILE);
                clients.Append(outFile, Totals.PriceRetail,
                    Totals.PriceBuy,
                    InverseRate100(Config.RatePer10000), totalRub,
                    Totals.PackValue100);
                ToOut('Cart', ExtractFileName(outFile));
                ToOut('ClientPV', clients.AfterSaveText(
                    LZ(client, C_CLIENT_DIGITS)));
                ToOut('Names', LZ(Totals.Names, 1));
                ToOut('Quantity', LZ(Totals.Quantity, 1));
                ToOut('Weight', LZ(Totals.Weight, 1));
                ToOut('SumKZ', LZ(Totals.PriceRetail, 1));
                ToOut('SumBuyKZ', LZ(Totals.PriceBuy, 1));
                ToOut('SumWholesale',
                    LZ100(Totals.PriceWholesale100));
                ToOut('DeliveryRUB', LZ(Totals.Delivery, 1));
                ToOut('TotalRUB', LZ(totalRub, 1));
                ToOut('PV', LZ100(Totals.PackValue100));
            end;                        //if pos
        end

            // ---- /edit (индивидуальный прайс) ----
        else if verb = 'edit' then begin
            NeedClient;
            if not seenErr then begin
                if posArg.Count = 0 then begin
                    ToOut('Error', 'csv row or post body required');
                    seenErr := True;
                end else begin
                    data := posArg[0];
                    clientName := ClientGoodsPath(client);
                    LoadGoods(clientName, list); /// только свой файл
                    if (Pos('&', data) > 0) and (Pos('=', data) > 0)
                        then begin
                        ParsePost(data, pairs);
                        code := PostVal(pairs, 'article',
                            PostVal(pairs, 'art', ''));
                        idx := FindProduct(list, code);
                        if idx >= 0 then
                            Pr := ProductFromPost(pairs, list[idx])
                        else
                            Pr := ProductFromPost(pairs,
                                EmptyProduct);
                    end else
                        Pr := ProductFromRow(UrlDecode(data));
                    if Pr.Article = '' then begin
                        ToOut('Error', 'empty article');
                        seenErr := True;
                    end else begin
                        UpsertProduct(list, Pr);
                        SaveGoods(clientName, list);
                        ToOut('File', ExtractFileName(clientName));
                        ToOut('Article', Pr.Article);
                        ToOut('PriceKZ', LZ(Pr.PriceRetail, 1));
                        ToOut('TotalRUB', LZ(ProductTotalRUR(Pr, rate,
                            Config.Delivery), 1));
                        ToOut('Rows', LZ(Length(list), 1));
                    end;                //if article
                end;                    //if pos
            end;                        //if needclient
        end

            // ---- /receipt (приходная накладная) ----
        else if verb = 'receipt' then begin
            if posArg.Count = 0 then begin
                ToOut('Error', 'receipt file required');
                seenErr := True;
            end else begin
                fn := ResolveFile(posArg[0]);
                if not LoadReceipt(fn, rows) then begin
                    ToOut('Error', 'cannot read ' + fn);
                    seenErr := True;
                end else begin
                    if client > 0 then
                        target := ClientGoodsPath(client)
                    else target := baseName;
                    LoadGoods(target, list);
                    ApplyReceipt(list, rows, upd, miss);
                    SaveGoods(target, list, FirstLineOf(target));
                    ToOut('File', ExtractFileName(target));
                    ToOut('Rows', LZ(Length(rows), 1));
                    ToOut('Updated', LZ(upd, 1));
                    ToOut('Missing', LZ(miss.Count, 1));
                    for i := 0 to miss.Count - 1 do
                        ToOut('MissingArticle', miss[i]);
                end;
            end;
        end
            // ---- help / unknown ----
        else begin
            ToOut('Usage',
                'CSVTool /price <code> [qty] [/goods f] [/client N]');
            ToOut('Usage',
                'CSVTool /cart "client=N&code=qty&..." [/out f]');
            ToOut('Usage',
                'CSVTool /edit "<csv-row | post>" /client N');
            ToOut('Switch', '/rate N /fee N /delivery N /utf8 /sign');
            if verb <> '' then begin
                ToOut('Error', 'unknown verb: ' + verb);
                seenErr := True;
            end;                        //if verb
        end;                            //else usage

        FlushOut;                       /// тело + (опц.) Sig
    finally
        if clients <> nil then clients.Free;
        cart.Free;
        cache.Free;
        pairs.Free;
        posArg.Free;
        sw.Free;
        FOut.Free;
    end;                                //finally
end;                                    //proc

end.

