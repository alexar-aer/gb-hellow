/// Shopper UI: carts from ..\carts + per-client stats + server log
unit uShopperForm;
interface
uses
    Windows,
    Messages,
    SysUtils,
    Variants,
    Classes,
    Graphics,
    Controls,
    Forms,
    Dialogs,
    StdCtrls,
    ExtCtrls,
    ShellAPI,
    uConsts,
    uTypes,
    uToolsStr,
    uCSVParse,
    uClients,
    uWebExport,
    uShopperTools,
    uShopHtml,
    uShopperServer;
type
    TShopperForm = class(TForm)
        pnlUp: TPanel;
        pnlBottom: TPanel;
        pnlCenter: TPanel;
        pnlLeft: TPanel;
        pnlRight: TPanel;
        splLeft: TSplitter;
        splRight: TSplitter;
        lblHeader: TLabel;
        lblServer: TLabel;
        lblCarts: TLabel;
        lblStats: TLabel;
        lblStatus: TLabel;
        btnShop: TButton;
        btnRefresh: TButton;
        lstCarts: TListBox;
        lstStats: TListBox;
        mCart: TMemo;
        tmrShopper: TTimer;
        procedure FormCreate(Sender: TObject);
        procedure FormDestroy(Sender: TObject);
        procedure FormKeyPress(Sender: TObject; var Key: Char);
        procedure tmrShopperTimer(Sender: TObject);
        procedure lstCartsClick(Sender: TObject);
        procedure lstStatsClick(Sender: TObject);
        procedure btnShopClick(Sender: TObject);
        procedure btnRefreshClick(Sender: TObject);
    private
        FServer: TShopperServer;
        FCfg: TShopperConfig;
        FCartNames: TStringList;
        FStats: TStringList;            /// code=orders,pvYear,pvMonth
        FLogBuf: TStringList;
        FSig: string;
        FLastTry: TDateTime;
        procedure RefreshCarts(AForce: Boolean);
        procedure BuildStats;
        function UrlLabel: string;
    public
    end;
var
    ShopperForm          : TShopperForm;
implementation
{$R *.dfm}

function TShopperForm.UrlLabel: string;
var
    ip                   : string;
begin
    ip := FCfg.Ip;
    if ip = '0.0.0.0' then ip := '127.0.0.1';
    Result := 'http://' + ip + ':' + IntToStr(FCfg.Port);
    if FServer.Active then Result := Result + ' [ON]'
    else Result := Result + ' [OFF]';
end;

procedure TShopperForm.FormCreate(Sender: TObject);
begin
    DoubleBuffered := True;
    FCfg := LoadShopperConfig(AppRoot);
    FCartNames := TStringList.Create;
    FStats := TStringList.Create;
    FLogBuf := TStringList.Create;
    FServer := TShopperServer.Create(FCfg);
    FServer.Start;
    RegenerateShopHtml;
    FLastTry := Now;
    lblServer.Caption := UrlLabel;
    lblStatus.Caption := 'Carts: ' + FCfg.CartsDir;
    RefreshCarts(True);
end;

procedure TShopperForm.FormDestroy(Sender: TObject);
begin
    tmrShopper.Enabled := False;
    FServer.Free;
    FLogBuf.Free;
    FStats.Free;
    FCartNames.Free;
end;

procedure TShopperForm.RefreshCarts(AForce: Boolean);
var
    sig, saved           : string;
    names                : TStringList;
    sr                   : TSearchRec;
    idx                  : Integer;
begin
    sig := DirSignature(FCfg.CartsDir, 'Cart_*.txt');
    if not AForce and (sig = FSig) then Exit;
    FSig := sig;
    saved := '';
    if (lstCarts.ItemIndex >= 0) and (lstCarts.ItemIndex <
        FCartNames.Count) then
        saved := FCartNames[lstCarts.ItemIndex];
    names := TStringList.Create;
    try
        if FindFirst(FCfg.CartsDir + 'Cart_*.txt', faAnyFile, sr) = 0
            then begin
            repeat
                if (sr.Attr and faDirectory) = 0 then
                    names.Add(sr.Name);
            until FindNext(sr) <> 0;
            FindClose(sr);
        end;
        names.Sort;
        FCartNames.Assign(names);
        lstCarts.Items.BeginUpdate;
        try
            lstCarts.Items.Assign(names);
        finally
            lstCarts.Items.EndUpdate;
        end;
    finally
        names.Free;
    end;
    idx := FCartNames.IndexOf(saved);
    if (idx < 0) and (lstCarts.Items.Count > 0) then idx := 0;
    lstCarts.ItemIndex := idx;
    lstCartsClick(nil);
    BuildStats;
end;

procedure TShopperForm.BuildStats;
var
    i, o                 : Integer;
    code, stamp, vals    : string;
    pv, y, m             : Int64;
    yy, ym               : string;
    parts                : TStringList;
begin
    yy := FormatDateTime('yyyy', Now);
    ym := FormatDateTime('yyyymm', Now);
    FStats.Clear;
    parts := TStringList.Create;
    try
        for i := 0 to FCartNames.Count - 1 do begin
            if not ParseCartName(FCartNames[i], code, stamp, pv) then
                Continue;
            o := FStats.IndexOfName(code);
            if o < 0 then begin
                FStats.Add(code + '=0,0,0');
                o := FStats.IndexOfName(code);
            end;
            vals := FStats.ValueFromIndex[o];
            parts.Clear;
            Explode(vals, parts, ',');
            y := SI0(IfThen(parts.Count > 1, parts[1], ''), 0);
            m := SI0(IfThen(parts.Count > 2, parts[2], ''), 0);
            o := SI0(IfThen(parts.Count > 0, parts[0], ''), 0);
            Inc(o);
            if Copy(stamp, 1, 4) = yy then y := y + pv;
            if Copy(stamp, 1, 6) = ym then m := m + pv;
            FStats[o] := code + '=' + IntToStr(o) + ',' + IntToStr(y)
                + ',' + IntToStr(m);
        end;
        lstStats.Items.BeginUpdate;
        try
            lstStats.Items.Clear;
            for i := 0 to FStats.Count - 1 do begin
                vals := FStats.ValueFromIndex[i];
                parts.Clear;
                Explode(vals, parts, ',');
                lstStats.Items.Add(FStats.Names[i]
                    + '  orders=' + parts[0]
                    + '  PV ' + LZ100(SI0(parts[2], 0)) + '/' + C_MONTH
                    + '  ' + LZ100(SI0(parts[1], 0)) + '/' + C_YEAR);
            end;
        finally
            lstStats.Items.EndUpdate;
        end;
    finally
        parts.Free;
    end;
end;

procedure TShopperForm.lstCartsClick(Sender: TObject);
var
    i                    : Integer;
    code, stamp, fn      : string;
    pv                   : Int64;
begin
    mCart.Lines.Clear;
    i := lstCarts.ItemIndex;
    if (i < 0) or (i >= FCartNames.Count) then Exit;
    fn := FCfg.CartsDir + FCartNames[i];
    if FileExists(fn) then mCart.Lines.LoadFromFile(fn);
    if ParseCartName(FCartNames[i], code, stamp, pv) then
        lblStatus.Caption := ' ' + FCartNames[i] + '  ' + C_CLIENT +
            ' '
            + code + '  PV ' + LZ100(pv) + '  ' + stamp
    else
        lblStatus.Caption := ' ' + FCartNames[i];
end;

procedure TShopperForm.lstStatsClick(Sender: TObject);
var
    i                    : Integer;
    code                 : string;
begin
    i := lstStats.ItemIndex;
    if (i < 0) or (i >= FStats.Count) then Exit;
    code := FStats.Names[i];
    for i := 0 to FCartNames.Count - 1 do
        if Pos(code, FCartNames[i]) = 6 then begin
            lstCarts.ItemIndex := i;
            lstCartsClick(nil);
            Break;
        end;
end;

procedure TShopperForm.tmrShopperTimer(Sender: TObject);
begin
    if not FServer.Active then
        if Now - FLastTry > 10 / SecsPerDay then begin
            FServer.Start;
            FLastTry := Now;
            lblServer.Caption := UrlLabel;
        end;
    FServer.DrainLog(FLogBuf);
    if FLogBuf.Count > 0 then begin
        lblStatus.Caption := ' ' + FLogBuf[FLogBuf.Count - 1];
        FLogBuf.Clear;
    end;
    RegenerateShopHtml;
    RefreshCarts(False);
end;

procedure TShopperForm.btnShopClick(Sender: TObject);
var
    ip                   : string;
begin
    ip := FCfg.Ip;
    if ip = '0.0.0.0' then ip := '127.0.0.1';
    ShellExecute(0, 'open',
        PChar('http://' + ip + ':' + IntToStr(FCfg.Port) + '/'),
        nil, nil, SW_SHOWNORMAL);
end;

procedure TShopperForm.btnRefreshClick(Sender: TObject);
begin
    RefreshCarts(True);
end;

procedure TShopperForm.FormKeyPress(Sender: TObject; var Key: Char);
begin
    if Key = #27 then Close;
end;
end.

