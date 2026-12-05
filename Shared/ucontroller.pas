/// Controller facade (shared) - FINAL
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uController;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    ///Common uses:
    Classes,
    Clipbrd,
    Forms,
    SysUtils,
    Dialogs,
{$IFDEF MSWINDOWS}
    ShellAPI,
    Windows,
{$ENDIF}

    ///Project uses:
    uConsts,
    uTypes,
    uToolsNum,
    uToolsStr,
    uConfig,
    uCalc,
    uCSVdriver,
    uCart,
    uClients,
    uViewLink;

type
    TController = class
    private
        FInitialized: Boolean;
        FMainForm: TForm;
        FProducts: TProductDynArray;
        FFiltered: TIntegerDynArray;
        FCSV: TCSVReader;
        FCart: TCart;
        FView: TViewLink;
        FTickCount, FCSVCheckCounter: Cardinal;
        FClients: TClients;

        function EffectiveRate: Integer;
        function GetProduct(const AIndex: Integer): TProduct;
        function GetImageFile: string;
    public
        constructor Create(AForm: TForm);
        destructor Destroy; override;
        procedure Tick;
        procedure ApplyFilter(const AText: string);
        procedure RebuildFilter;
        procedure AddToCart(AListIndex: Integer);
        procedure ClearCart;
        procedure OpenURL(const ALink: string);
        procedure SaveCartToFile(const AFileName: string);
        procedure RefreshGoods;
        procedure RefreshCart;
        function LoadProducts(const AFileName: string): Integer;
        function GetSelectedProduct: TProduct;
        function SaveCart(AClientNumber: Integer): string;

        property Clients: TClients read FClients;
        property CurrentImageFile: string read GetImageFile;
        property Initialized: Boolean read FInitialized;
        property Products[const AIndex: Integer]: TProduct read
        GetProduct; default;
    end;

implementation
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====

constructor TController.Create(AForm: TForm);
begin
    inherited Create;
    FInitialized := False;
    FMainForm := AForm;
    FCSV := TCSVReader.Create(Config.FileName);
    FCart := TCart.Create;
    FView := TViewLink.Create(AForm);
    SetLength(FProducts, 0);
    SetLength(FFiltered, 0);
    FTickCount := 0;
    FCSVCheckCounter := CSV_CHECK_INTERVAL;
    FClients := TClients.Create(Config.PathBase + C_JOURNAL_FILE);
end;

destructor TController.Destroy;
begin
    FInitialized := False;
    FClients.Free;
    FCSV.Free;
    FCart.Free;
    FView.Free;
    SetLength(FProducts, 0);
    SetLength(FFiltered, 0);
    inherited Destroy;
end;

function TController.GetImageFile: string;
begin
    Result := FView.ImageFile;
end;

function TController.GetProduct(const AIndex: Integer): TProduct;
begin
    if InIndex(AIndex, FProducts) then Result := FProducts[AIndex]
    else Result := EmptyProduct;
end;

function TController.EffectiveRate: Integer;
begin
    Result := Config.RatePer10000 * (100 + Config.FeeComission) div
        100;
end;

procedure TController.RebuildFilter;
var
    i, n                 : Integer;
    s, t                 : string;
begin
    s := UpperCase(Config.SearchFilter);
    SetLength(FFiltered, Length(FProducts));
    n := 0;
    for i := 0 to High(FProducts) do begin
        if s = '' then begin
            FFiltered[n] := i;
            Inc(n);
            Continue;
        end;
        t := UpperCase(FProducts[i].Article) + ' ' +
            UpperCase(FProducts[i].Name);
        if Pos(s, t) > 0 then begin
            FFiltered[n] := i;
            Inc(n);
        end;
    end;
    SetLength(FFiltered, n);
end;

procedure TController.ApplyFilter(const AText: string);
begin
    Config.SearchFilter := AText;
    RebuildFilter;
    RefreshGoods;
    RefreshCart;          /// инфо/картинка следуют за новым выделением
end;

procedure TController.RefreshGoods;
begin
    FView.RefreshGoods(FProducts, FFiltered);
end;

procedure TController.Tick;
begin
    if FTickCount < 100000 then Inc(FTickCount) else FTickCount := 0;
    if FCSVCheckCounter > 0 then Dec(FCSVCheckCounter);
    if FCSVCheckCounter = 0 then begin
        FCSVCheckCounter := CSV_CHECK_INTERVAL;
        /// только метка времени файла, без перерисовки
        if FCSV.HasChanged then LoadProducts(Config.FileName);
    end;
end;

procedure TController.RefreshCart;
begin
    FView.RefreshCart(FProducts, FFiltered, FCart.Items,
        EffectiveRate, Config.Delivery);
end;

function TController.GetSelectedProduct: TProduct;
begin
    Result := FView.SelectedProduct(FProducts, FFiltered);
end;

procedure TController.AddToCart(AListIndex: Integer);
var
    prodIdx              : Integer;
begin
    if not InIndex(AListIndex, FFiltered) then Exit;
    prodIdx := FFiltered[AListIndex];
    try
        Clipboard.AsText := FProducts[prodIdx].URL;
    except
    end;
    FCart.Add(prodIdx);
    RefreshCart;
    Config.Info := 'Added: ' + FProducts[prodIdx].Name;
end;

procedure TController.ClearCart;
begin
    FCart.Clear;
    RefreshCart;
    Config.Info := 'Cart cleared.';
end;

procedure TController.OpenURL(const ALink: string);
begin
    try
        Clipboard.AsText := ALink;
{$IFDEF MSWINDOWS}
        ShowMessage(ALink);
        ShellExecute(0, 'open', PChar(ALink), nil, nil,
            SW_SHOWNORMAL);
{$ENDIF}
        Config.Info := 'Opened: ' + ALink;
    except
        Config.Info := 'URL open error';
    end;
end;

procedure TController.SaveCartToFile(const AFileName: string);
var
    ATotal               : TCartTotal;
begin
    FCart.SaveToFile(AFileName, FProducts, EffectiveRate,
        Config.Delivery, ATotal);
    Config.CartTotal := ATotal;
end;

function TController.LoadProducts(const AFileName: string): Integer;
begin
    if FileExists(AFileName) then Config.FileName := AFileName;
    FCSV.FileName := AFileName;
    if FCSV.Load(FProducts) then
        Config.Info := 'Loaded: ' + LZ(Length(FProducts)) + ' goods'
    else begin
        Config.Info := 'File not found: ' + AFileName;
        if Length(FProducts) = 0 then SetLength(FProducts, 1);
        FProducts[Low(FProducts)] := DemoProduct;
    end;
    FInitialized := Length(FProducts) > 0;
    RebuildFilter;
    RefreshGoods;
    FView.SelectFirst;
    RefreshCart;
    Result := Length(FProducts);
end;

function TController.SaveCart(AClientNumber: Integer): string;
var
    Totals               : TCartTotal;
    totalRub             : Integer;
begin
    totalRub := CartTotalRub(FProducts, FCart.Items, EffectiveRate,
        Config.Delivery, Totals);
    Result := Config.PathBase + CartFileName(AClientNumber,
        Totals.PackValue100);
    FCart.SaveToFile(Result, FProducts, EffectiveRate,
        Config.Delivery, Totals);
    FClients.Append(Result, Totals.PriceRetail, Totals.PriceBuy,
        InverseRate100(Config.RatePer10000), totalRub,
        Totals.PackValue100);
    Config.Info := FClients.AfterSaveText(LZ(AClientNumber,
        C_CLIENT_DIGITS));
end;

// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
end.

