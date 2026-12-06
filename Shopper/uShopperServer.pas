/// HTTP server: serves shop.html + Amway_goods.csv + images,
/// converts POST /api/order into AmwayShop Cart file in ..\carts
unit uShopperServer;
{.$DEFINE INDY10}
interface
uses
    Windows,
    SysUtils,
    Classes,
    SyncObjs,
{$IFDEF INDY10}
    IdContext,
    IdCustomHTTPServer,
    IdHTTPServer,
{$ELSE}
    IdBaseComponent,
    IdComponent,
    IdTCPServer,
    IdCustomHTTPServer,
    IdHTTPServer,
    IdThread,
{$ENDIF}
    uConsts,
    uTypes,
    uToolsStr,
    uCalc,
    uCart,
    uCSVparse,
    uPriceList,
    uClients,
    uApi,
    uHttpCode,
    uWebExport,
    uWorkDirs,
    uShopperTools,
    uShopperJson;

type
    TShopperServer = class
    private
        FHttp: TIdHTTPServer;
        FCfg: TShopperConfig;
        FLog: TStringList;
        FLock: TCriticalSection;
        FOrders: Integer;
        procedure CmdGet(
{$IFDEF INDY10}AContext: TIdContext{$ELSE}AThread:
            TIdPeerThread{$ENDIF};
            ARequestInfo: TIdHTTPRequestInfo;
            AResponseInfo: TIdHTTPResponseInfo);
        procedure Log(const S: string);
        procedure DoOrderPost(AReq: TIdHTTPRequestInfo;
            AResp: TIdHTTPResponseInfo);
    public
        constructor Create(const ACfg: TShopperConfig);
        destructor Destroy; override;
        function Start: Boolean;
        procedure Stop;
        function Active: Boolean;
        procedure DrainLog(AOut: TStrings);
        property Config: TShopperConfig read FCfg;
        property Orders: Integer read FOrders;
    end;
implementation

procedure Cors(R: TIdHTTPResponseInfo);
begin
    R.CustomHeaders.Add('Access-Control-Allow-Origin: *');
    R.CustomHeaders.Add('Access-Control-Allow-Methods: GET, POST, OPTIONS');
    R.CustomHeaders.Add('Access-Control-Allow-Headers: Content-Type, If-None-Match');
    R.CustomHeaders.Add('Access-Control-Expose-Headers: ETag');
end;

procedure SendJson(R: TIdHTTPResponseInfo; const ABody: AnsiString;
    ACode: Integer = 200);
begin
    R.ResponseNo := ACode;
    R.ContentType := 'application/json; charset=utf-8';
    R.ContentText := ABody;
end;

procedure SendFile(R: TIdHTTPResponseInfo; const APath, AMime:
    string);
var
    ms                   : TMemoryStream;
begin
    if not FileExists(APath) then begin
        SendJson(R, '{"ok":false,"error":"file not found"}', 404);
        Exit;
    end;
    ms := TMemoryStream.Create;
    ms.LoadFromFile(APath);
    R.ContentType := AMime;
    R.ContentStream := ms;
    R.FreeContentStream := True;
end;

function ReadBody(Req: TIdHTTPRequestInfo): AnsiString;
var
    st                   : TStream;
begin
    Result := '';
    st := Req.PostStream;
    if (st <> nil) and (st.Size > 0) then begin
        st.Position := 0;
        SetLength(Result, st.Size);
        st.ReadBuffer(Result[1], st.Size);
    end else
        Result := Req.UnparsedParams;
end;

function ImageMime(const AExt: string): string;
begin
    if (AExt = '.jpg') or (AExt = '.jpeg') then Result := 'image/jpeg'
    else if AExt = '.png' then Result := 'image/png'
    else if AExt = '.svg' then Result := 'image/svg+xml'
    else if AExt = '.webp' then Result := 'image/webp'
    else Result := '';
end;
{ TShopperServer }

constructor TShopperServer.Create(const ACfg: TShopperConfig);
begin
    inherited Create;
    FCfg := ACfg;
    FLog := TStringList.Create;
    FLock := TCriticalSection.Create;
    FHttp := TIdHTTPServer.Create(nil);
    FHttp.OnCommandGet := CmdGet;
    FHttp.ServerSoftware := 'Shopper/2.0';
end;

destructor TShopperServer.Destroy;
begin
    Stop;
    FHttp.Free;
    FLog.Free;
    FLock.Free;
    inherited;
end;

function TShopperServer.Start: Boolean;
begin
    Result := False;
    try
        FHttp.Active := False;
        FHttp.Bindings.Clear;
        with FHttp.Bindings.Add do begin
            IP := FCfg.Ip;
            Port := FCfg.Port;
        end;
        FHttp.DefaultPort := FCfg.Port;
        FHttp.Active := True;
        Log('server ON  http://' + FCfg.Ip + ':' +
            IntToStr(FCfg.Port));
        Result := True;
    except
        on E: Exception do Log('server OFF: ' + E.Message);
    end;
end;

procedure TShopperServer.Stop;
begin
    if FHttp.Active then FHttp.Active := False;
end;

function TShopperServer.Active: Boolean;
begin
    Result := FHttp.Active;
end;

procedure TShopperServer.Log(const S: string);
var
    L                    : string;
begin
    FLock.Enter;
    try
        L := FormatDateTime('hh:nn:ss', Now) + '  ' + S;
        FLog.Add(L);
        AppendLog('Shopper', L);
    finally
        FLock.Leave;
    end;
end;

procedure TShopperServer.DrainLog(AOut: TStrings);
begin
    FLock.Enter;
    try
        AOut.AddStrings(FLog);
        FLog.Clear;
    finally
        FLock.Leave;
    end;
end;
// ==== ==== ==== ==== Routing ==== ==== ==== ==== ==== ==== ==== ====

procedure TShopperServer.CmdGet(
{$IFDEF INDY10}AContext: TIdContext{$ELSE}AThread:
    TIdPeerThread{$ENDIF};
    ARequestInfo: TIdHTTPRequestInfo;
    AResponseInfo: TIdHTTPResponseInfo);
var
    doc, rawDoc, cmd, fname, tag, mime: string;
begin
    Cors(AResponseInfo);
    cmd := UpperCase(ARequestInfo.Command);
    rawDoc := ARequestInfo.Document;
    doc := rawDoc;
    if Pos('?', doc) > 0 then doc := Copy(doc, 1, Pos('?', doc) - 1);
    doc := LowerCase(doc);
    if cmd = 'OPTIONS' then begin
        AResponseInfo.ResponseNo := 204;
        AResponseInfo.ContentLength := 0;
        Exit;
    end;
    try
        /// -- static: shop.html --
        if (doc = '/') or (doc = '/shop.html') or (doc = '/index.html')
            then begin
            SendFile(AResponseInfo, FCfg.WebDir + 'shop.html',
                'text/html; charset=utf-8');
            Exit;
        end;
        if doc = '/favicon.ico' then begin
            AResponseInfo.ResponseNo := 204;
            Exit;
        end;
        /// -- api: ping / config --
        if doc = '/api/ping' then begin
            SendJson(AResponseInfo,
                '{"ok":true,"server":"Shopper","orders":'
                + IntToStr(FOrders) + '}');
            Exit;
        end;
        /// -- api: prices (файл готовит AmwayShop) --
        if doc = '/api/prices' then begin
            fname := WebCatalogFile;
            if not FileExists(fname) then begin
                SendJson(AResponseInfo,
                    '{"ok":false,"error":"catalog not ready"}', 404);
                Exit;
            end;
            tag := FileETag(fname);
            AResponseInfo.CustomHeaders.Add('ETag: ' + tag);
            if
                SameText(ARequestInfo.RawHeaders.Values['If-None-Match'],
                tag) then begin
                AResponseInfo.ResponseNo := 304;
                AResponseInfo.ContentLength := 0;
                Exit;
            end;
            AResponseInfo.ContentType := 'text/csv; charset=utf-8';
            AResponseInfo.ContentText := ReadFileRaw(fname);
            Exit;
        end;
        /// -- api: comment text --
        if doc = '/api/comment' then begin
            fname := FCfg.CommentsDir
                +
                SafeId(uHttpCode.UrlDecode(ARequestInfo.UnparsedParams)) + '.txt';
            if FileExists(fname) then begin
                AResponseInfo.ContentType :=
                    'text/plain; charset=utf-8';
                AResponseInfo.ContentText := ReadFileRaw(fname);
            end else
                SendJson(AResponseInfo, '{"ok":false}', 404);
            Exit;
        end;
        /// -- images (полные пути готовит AmwayShop, здесь только отдача) --
        if Copy(doc, 1, 8) = '/images/' then begin
            fname := SafeFile(Copy(rawDoc, 9, MaxInt));
            if Pos('?', fname) > 0 then
                fname := Copy(fname, 1, Pos('?', fname) - 1);
            mime := ImageMime(LowerCase(ExtractFileExt(fname)));
            if (fname <> '') and (mime <> '') then
                SendFile(AResponseInfo, FCfg.ImagesDir + fname, mime)
            else
                SendJson(AResponseInfo, '{"ok":false}', 404);
            Exit;
        end;
        /// -- api: order -> Cart file in ..\carts --
        if (doc = '/api/order') and (cmd = 'POST') then begin
            DoOrderPost(ARequestInfo, AResponseInfo);
            Exit;
        end;
        SendJson(AResponseInfo, '{"ok":false,"error":"not found"}',
            404);
    except
        on E: Exception do begin
            Log('ERR ' + E.Message);
            SendJson(AResponseInfo,
                '{"ok":false,"error":"server error"}', 500);
        end;
    end;
end;
// ==== ==== ==== ==== Order -> Cart ==== ==== ==== ==== ==== ==== ====

procedure TShopperServer.DoOrderPost(AReq: TIdHTTPRequestInfo;
    AResp: TIdHTTPResponseInfo);
var
    node, items, k       : TJsonNode;
    user, id, fname, payload, sig: string;
    client, rate, totalRub, qty: Int64;
    products             : TProductDynArray;
    cart                 : TCart;
    Totals               : TCartTotal;
    i, q, idx            : Integer;
begin
    node := JsonParseUtf8(ReadBody(AReq));
    if node = nil then begin
        SendJson(AResp, '{"ok":false,"error":"bad json"}', 400);
        Exit;
    end;
    cart := nil;
    try
        user := SafeId(node.Str('user'));
        if user = '' then user := SafeId(node.Str('client'));
        client := SI0(user);
        if client <= 0 then begin
            SendJson(AResp, '{"ok":false,"error":"client required"}',
                400);
            Exit;
        end;
        items := node.Child('items');
        if (items = nil) or (items.Count = 0) then begin
            SendJson(AResp, '{"ok":false,"error":"empty order"}',
                400);
            Exit;
        end;
        /// опциональная подпись запроса паролем клиента
        sig := node.Str('sig');
        if sig <> '' then begin
            payload := user;
            for i := 0 to items.Count - 1 do begin
                k := items.Item(i);
                if k = nil then Continue;
                payload := payload + '|' + k.Str('id') + ':'
                    + IntToStr(k.Int('qty', 1));
            end;
            if not CheckRequest(payload, sig, ClientPassHash(client))
                then begin
                SendJson(AResp,
                    '{"ok":false,"error":"bad signature"}', 403);
                Exit;
            end;
        end;
        /// каталог с RUB-ценами, подготовленный AmwayShop
        if not LoadGoods(WebCatalogFile, products) then begin
            SendJson(AResp,
                '{"ok":false,"error":"catalog not ready"}', 503);
            Exit;
        end;
        rate := C_RATE_10000TENGE;
        if Length(products) > 0 then
            rate := SI0(GetExtra(products[0].Comment, C_X_RATE,
                IntToStr(rate)), rate);
        cart := TCart.Create;
        for i := 0 to items.Count - 1 do begin
            k := items.Item(i);
            if k = nil then Continue;
            id := SafeId(k.Str('id'));
            qty := k.Int('qty', 1);
            if (id = '') or (qty <= 0) then Continue;
            idx := FindProduct(products, id);
            if idx < 0 then begin
                Log('ORDER miss: ' + id);
                Continue;
            end;
            for q := 1 to qty do cart.Add(idx);
        end;
        if Length(cart.Items) = 0 then begin
            SendJson(AResp, '{"ok":false,"error":"no known items"}',
                400);
            Exit;
        end;
        totalRub := CartTotalRub(products, cart.Items, rate,
            C_DELIVERY, Totals);
        fname := FCfg.CartsDir + CartFileName(client,
            Totals.PackValue100);
        cart.SaveToFile(fname, products, rate, C_DELIVERY, Totals);
        Inc(FOrders);
        Log('ORDER ' + ExtractFileName(fname) + '  ' + user + '  '
            + IntToStr(totalRub) + ' r.');
        SendJson(AResp, '{"ok":true,"file":"'
            + ExtractFileName(fname) + '","totalRub":'
            + IntToStr(totalRub) + ',"pv":"'
            + LZ100(Totals.PackValue100) + '"}');
    finally
        cart.Free;
        node.Free;
    end;
end;
end.

