/// HTTP server: serves shop.html + prices + images, receives carts/orders
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ShopperProject v. 2026.12.05.1                                //
//      Copyright (C) 2026 Home Computers Inc.                        //
//      _330 lines, _12 procs, __ consts, _1 types, __ globals.       //
//                                                                    //
//      Delphi 7 ships Indy 9 (default). For Indy 10 uncomment        //
//      the INDY10 define below.                                      //
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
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

    uShopperTools,
    uShopperJson;

type
    TShopperServer = class
    private
        FHttp                : TIdHTTPServer;
        FCfg                 : TShopperConfig;
        FLog                 : TStringList;
        FLock                : TCriticalSection;
        FOrders              : Integer;

        procedure CmdGet(
            {$IFDEF INDY10}AContext: TIdContext{$ELSE}AThread: TIdPeerThread{$ENDIF};
            ARequestInfo: TIdHTTPRequestInfo;
            AResponseInfo: TIdHTTPResponseInfo);

        procedure Log(const S: string);
        function PricesFile: string;
        procedure DoCartPost(AReq: TIdHTTPRequestInfo;
            AResp: TIdHTTPResponseInfo);
        procedure DoOrderPost(AReq: TIdHTTPRequestInfo;
            AResp: TIdHTTPResponseInfo);
    public
        constructor Create(const ACfg: TShopperConfig);
        destructor Destroy; override;

        /// 4 Control
        function Start: Boolean;
        procedure Stop;
        function Active: Boolean;
        procedure DrainLog(AOut: TStrings);

        property Config: TShopperConfig read FCfg;
        property Orders: Integer read FOrders;
    end;                                //TShopperServer = class

implementation // ==== ==== ==== ==== IMPLEMENTATION ==== ==== ==== ====

/// ---- Local helpers ----

procedure Cors(R: TIdHTTPResponseInfo);
begin
    R.CustomHeaders.Add('Access-Control-Allow-Origin: *');
    R.CustomHeaders.Add('Access-Control-Allow-Methods: GET, POST, OPTIONS');
    R.CustomHeaders.Add('Access-Control-Allow-Headers: Content-Type, If-None-Match');
    R.CustomHeaders.Add('Access-Control-Expose-Headers: ETag');
    R.CustomHeaders.Add('Access-Control-Max-Age: 86400');
end;                                    //proc

procedure SendJson(R: TIdHTTPResponseInfo; const ABody: AnsiString;
    ACode: Integer = 200);
begin
    R.ResponseNo := ACode;
    R.ContentType := 'application/json; charset=utf-8';
    R.ContentText := ABody;
end;                                    //proc

procedure SendFile(R: TIdHTTPResponseInfo; const APath, AMime: string);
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
    R.FreeContentStream := True;        /// server frees the stream
end;                                    //proc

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
end;                                    //func

function Query(Req: TIdHTTPRequestInfo; const AName: string): string;
var
    raw, pair, key       : string;
    i                    : Integer;
begin
    Result := Req.Params.Values[AName];
    if Result <> '' then Exit;

    /// Fallback: parse query manually (Indy 9/10 differences)
    raw := Req.UnparsedParams;
    i := Pos('?', Req.Document);
    if i > 0 then raw := Copy(Req.Document, i + 1, MaxInt);
    while raw <> '' do begin
        i := Pos('&', raw);
        if i > 0 then begin
            pair := Copy(raw, 1, i - 1);
            Delete(raw, 1, i);
        end else begin
            pair := raw;
            raw := '';
        end;
        i := Pos('=', pair);
        if i > 0 then begin
            key := Copy(pair, 1, i - 1);
            if SameText(key, AName) then begin
                Result := UrlDecode(Copy(pair, i + 1, MaxInt));
                Exit;
            end;
        end;
    end;
end;                                    //func

function ImageMime(const AExt: string): string;
begin
    if (AExt = '.jpg') or (AExt = '.jpeg') then Result := 'image/jpeg'
    else if AExt = '.png'  then Result := 'image/png'
    else if AExt = '.svg'  then Result := 'image/svg+xml'
    else if AExt = '.webp' then Result := 'image/webp'
    else if AExt = '.gif'  then Result := 'image/gif'
    else Result := '';
end;                                    //func

{ TShopperServer }

constructor TShopperServer.Create(const ACfg: TShopperConfig);
begin
    inherited Create;
    FCfg := ACfg;
    FLog := TStringList.Create;
    FLock := TCriticalSection.Create;
    FHttp := TIdHTTPServer.Create(nil);
    FHttp.OnCommandGet := CmdGet;
    FHttp.ServerSoftware := 'Shopper/1.0';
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
            IP := FCfg.Ip;              /// 0.0.0.0 = listen on all interfaces
            Port := FCfg.Port;
        end;
        FHttp.DefaultPort := FCfg.Port;
        FHttp.Active := True;
        Log('server ON  http://' + FCfg.Ip + ':' + IntToStr(FCfg.Port));
        Result := True;
    except
        on E: Exception do
            Log('server OFF: ' + E.Message);
    end;
end;                                    //func

procedure TShopperServer.Stop;
begin
    if FHttp.Active then FHttp.Active := False;
end;

function TShopperServer.Active: Boolean;
begin
    Result := FHttp.Active;
end;

procedure TShopperServer.Log(const S: string);
begin
    FLock.Enter;
    try
        FLog.Add(FormatDateTime('hh:nn:ss', Now) + '  ' + S);
    finally
        FLock.Leave;
    end;
end;                                    //proc

procedure TShopperServer.DrainLog(AOut: TStrings);
begin
    FLock.Enter;
    try
        AOut.AddStrings(FLog);
        FLog.Clear;
    finally
        FLock.Leave;
    end;
end;                                    //proc

function TShopperServer.PricesFile: string;
var
    sr                   : TSearchRec;
    best                 : TDateTime;
    cur                  : TDateTime;
begin
    Result := '';
    best := 0;
    if FindFirst(FCfg.PricesDir + '*.csv', faAnyFile, sr) = 0 then begin
        repeat
            if (sr.Attr and faDirectory) = 0 then begin
                cur := FileDateToDateTime(sr.Time);
                if cur >= best then begin
                    best := cur;
                    Result := FCfg.PricesDir + sr.Name;
                end;
            end;
        until FindNext(sr) <> 0;
        FindClose(sr);
    end;
end;                                    //func

// ==== ==== ==== ==== Routing ==== ==== ==== ====

procedure TShopperServer.CmdGet(
    {$IFDEF INDY10}AContext: TIdContext{$ELSE}AThread: TIdPeerThread{$ENDIF};
    ARequestInfo: TIdHTTPRequestInfo;
    AResponseInfo: TIdHTTPResponseInfo);
var
    doc, rawDoc, cmd     : string;
    fname, tag, mime     : string;
begin
    Cors(AResponseInfo);
    cmd := UpperCase(ARequestInfo.Command);
    rawDoc := ARequestInfo.Document;
    doc := rawDoc;
    if Pos('?', doc) > 0 then
        doc := Copy(doc, 1, Pos('?', doc) - 1);
    doc := LowerCase(doc);

    if cmd = 'OPTIONS' then begin       /// CORS preflight
        AResponseInfo.ResponseNo := 204;
        AResponseInfo.ContentLength := 0;
        Exit;
    end;

    try
        /// -- Static: shop.html --
        if (doc = '/') or (doc = '/shop.html') or (doc = '/index.html') then begin
            SendFile(AResponseInfo, FCfg.WebDir + 'shop.html',
                'text/html; charset=utf-8');
            Exit;
        end;
        if doc = '/favicon.ico' then begin
            AResponseInfo.ResponseNo := 204;
            Exit;
        end;

        /// -- API: ping / config --
        if doc = '/api/ping' then begin
            SendJson(AResponseInfo, '{"ok":true,"server":"Shopper","orders":'
                + IntToStr(FOrders) + '}');
            Exit;
        end;
        if doc = '/api/config' then begin
            SendJson(AResponseInfo, '{"ok":true,"ip":"' + FCfg.Ip
                + '","port":' + IntToStr(FCfg.Port) + ',"prices":"'
                + ExtractFileName(PricesFile) + '"}');
            Exit;
        end;

        /// -- API: prices (ETag / 304 = client-side cache friendly) --
        if doc = '/api/prices' then begin
            fname := PricesFile;
            if fname = '' then begin
                SendJson(AResponseInfo,
                    '{"ok":false,"error":"no csv in prices"}', 404);
                Exit;
            end;
            tag := FileETag(fname);
            AResponseInfo.CustomHeaders.Add('ETag: ' + tag);
            if SameText(ARequestInfo.RawHeaders.Values['If-None-Match'], tag)
                then begin
                AResponseInfo.ResponseNo := 304;
                AResponseInfo.ContentLength := 0;
                Exit;
            end;
            AResponseInfo.ContentType := 'text/csv; charset=utf-8';
            AResponseInfo.ContentText := ReadFileRaw(fname);
            Exit;
        end;

        /// -- API: comment text --
        if doc = '/api/comment' then begin
            fname := FCfg.CommentsDir
                + SafeId(Query(ARequestInfo, 'id')) + '.txt';
            if FileExists(fname) then begin
                AResponseInfo.ContentType := 'text/plain; charset=utf-8';
                AResponseInfo.ContentText := ReadFileRaw(fname);
            end else
                SendJson(AResponseInfo, '{"ok":false}', 404);
            Exit;
        end;

        /// -- Images --
        if Copy(doc, 1, 8) = '/images/' then begin
            fname := rawDoc;
            if Pos('?', fname) > 0 then
                fname := Copy(fname, 1, Pos('?', fname) - 1);
            fname := SafeFile(Copy(fname, 9, MaxInt));
            mime := ImageMime(LowerCase(ExtractFileExt(fname)));
            if (fname <> '') and (mime <> '') then
                SendFile(AResponseInfo, FCfg.ImagesDir + fname, mime)
            else
                SendJson(AResponseInfo, '{"ok":false}', 404);
            Exit;
        end;

        /// -- API: cart (draft, synced from shop.html) --
        if doc = '/api/cart' then begin
            if cmd = 'POST' then
                DoCartPost(ARequestInfo, AResponseInfo)
            else begin
                fname := FCfg.CartsDir
                    + SafeId(Query(ARequestInfo, 'user')) + '.json';
                if FileExists(fname) then begin
                    AResponseInfo.ContentType :=
                        'application/json; charset=utf-8';
                    AResponseInfo.ContentText := ReadFileRaw(fname);
                end else
                    SendJson(AResponseInfo,
                        '{"ok":false,"error":"no cart"}', 404);
            end;
            Exit;
        end;

        /// -- API: order (finalize -> archive cart) --
        if (doc = '/api/order') and (cmd = 'POST') then begin
            DoOrderPost(ARequestInfo, AResponseInfo);
            Exit;
        end;

        SendJson(AResponseInfo, '{"ok":false,"error":"not found"}', 404);
    except
        on E: Exception do begin
            Log('ERR ' + E.Message);
            SendJson(AResponseInfo, '{"ok":false,"error":"server error"}', 500);
        end;
    end;
end;                                    //proc

procedure TShopperServer.DoCartPost(AReq: TIdHTTPRequestInfo;
    AResp: TIdHTTPResponseInfo);
var
    node                 : TJsonNode;
    user                 : string;
    items                : TJsonNode;
    n                    : Integer;
begin
    node := JsonParseUtf8(ReadBody(AReq));
    if node = nil then begin
        SendJson(AResp, '{"ok":false,"error":"bad json"}', 400);
        Exit;
    end;
    try
        user := SafeId(node.Str('user'));
        if user = '' then begin
            SendJson(AResp, '{"ok":false,"error":"user required"}', 400);
            Exit;
        end;
        node.SetStr('status', 'draft');
        if node.Str('updated') = '' then
            node.SetStr('updated', NowIso);
        WriteFileAtomic(FCfg.CartsDir + user + '.json', JsonWriteUtf8(node));
        items := node.Child('items');
        n := 0;
        if items <> nil then n := items.Count;
        Log('cart: ' + user + ' (' + IntToStr(n) + ' items)');
        SendJson(AResp, '{"ok":true}');
    finally
        node.Free;
    end;
end;                                    //proc

procedure TShopperServer.DoOrderPost(AReq: TIdHTTPRequestInfo;
    AResp: TIdHTTPResponseInfo);
var
    node, items          : TJsonNode;
    user, orderNo        : string;
begin
    node := JsonParseUtf8(ReadBody(AReq));
    if node = nil then begin
        SendJson(AResp, '{"ok":false,"error":"bad json"}', 400);
        Exit;
    end;
    try
        user := SafeId(node.Str('user'));
        items := node.Child('items');
        if (user = '') or (items = nil) or (items.Count = 0) then begin
            SendJson(AResp, '{"ok":false,"error":"empty order"}', 400);
            Exit;
        end;

        orderNo := FormatDateTime('yymmdd-hhnnss', Now);
        node.SetStr('status', 'sent');
        node.SetStr('orderNo', orderNo);
        node.SetStr('sentAt', NowIso);

        /// Archive as user_orderNo.json, remove the live draft
        WriteFileAtomic(FCfg.CartsDir + user + '_' + orderNo + '.json',
            JsonWriteUtf8(node));
        Windows.DeleteFile(PChar(FCfg.CartsDir + user + '.json'));

        Inc(FOrders);
        Log('ORDER ' + orderNo + '  ' + user + '  '
            + IntToStr(node.Int('total')) + ' r.');
        SendJson(AResp, '{"ok":true,"orderNo":"' + orderNo + '"}');
    finally
        node.Free;
    end;
end;                                    //proc

end. // ==== ==== ==== ==== ==== ==== ==== END. ==== ==== ==== ==== ====
