/// Cached form controls + all UI refresh (shared)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uViewLink;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    Classes,
    Controls,
    Forms,
    StdCtrls,
    ExtCtrls,
    SysUtils,

    /// 8 Project uses:
    uConsts,
    uTypes,
    uToolsNum,
    uToolsStr,
    uConfig,
    uCalc,
    uLaTeXToRTF,
    uImage;

type
    TViewLink = class
    private
        FLbProducts, FLbCart: TListBox;
        FLblStatus, FLblInfo, FLblLink: TLabel;
        FPbMain: TPaintBox;
        FInfoKey, FImageFile: string;
        procedure RefreshProductInfo(const AProd: TProduct);
    public
        constructor Create(AForm: TForm);
        procedure RefreshGoods(const AProducts: TProductDynArray;
            const AFiltered: TIntegerDynArray);
        procedure RefreshCart(const AProducts: TProductDynArray;
            const AFiltered: TIntegerDynArray;
            const ACart: TCartDynArray; ARate, ADelivery: Integer);
        procedure SelectFirst;
        function SelectedProduct(const AProducts: TProductDynArray;
            const AFiltered: TIntegerDynArray): TProduct;
        property ImageFile: string read FImageFile;
    end;

implementation

constructor TViewLink.Create(AForm: TForm);
begin
    inherited Create;
    FLbProducts := AForm.FindComponent('lbProducts') as TListBox;
    FLbCart := AForm.FindComponent('lbCart') as TListBox;
    FLblStatus := AForm.FindComponent('lblStatus') as TLabel;
    FLblInfo := AForm.FindComponent('lblProductInfo') as TLabel;
    FLblLink := AForm.FindComponent('lblLink') as TLabel;
    FPbMain := AForm.FindComponent('pbMain') as TPaintBox;
    FInfoKey := '';
    FImageFile := '';
end;

procedure TViewLink.RefreshGoods(const AProducts: TProductDynArray;
    const AFiltered: TIntegerDynArray);
var
    i, idx, sel          : Integer;
begin
    if not Assigned(FLbProducts) then Exit;
    sel := FLbProducts.ItemIndex;
    FLbProducts.Items.BeginUpdate;
    try
        FLbProducts.Items.Clear;
        for i := 0 to High(AFiltered) do begin
            idx := AFiltered[i];
            if not InIndex(idx, AProducts) then Continue;
            FLbProducts.Items.Add(Trim(AProducts[idx].Article) + ' ' +
                Trim(AProducts[idx].Name) + ' ' +
                LZ(AProducts[idx].PriceRetail) + C_TG);
        end;
    finally
        FLbProducts.Items.EndUpdate;
    end;
    if sel < FLbProducts.Items.Count then
        FLbProducts.ItemIndex := sel;
end;

procedure TViewLink.SelectFirst;
begin
    if Assigned(FLbProducts) and (FLbProducts.Items.Count > 0) then
        FLbProducts.ItemIndex := 0;
end;

function TViewLink.SelectedProduct(const AProducts: TProductDynArray;
    const AFiltered: TIntegerDynArray): TProduct;
var
    Idx                  : Integer;
begin
    Result := EmptyProduct;
    if not Assigned(FLbProducts) then Exit;
    Idx := FLbProducts.ItemIndex;
    if InIndex(Idx, AFiltered) and InIndex(AFiltered[Idx], AProducts)
        then
        Result := AProducts[AFiltered[Idx]];
end;

procedure TViewLink.RefreshProductInfo(const AProd: TProduct);
var
    Key, CacheKey, CommentFile, Hint: string;
    sl                   : TStringList;
    OldImage             : string;
begin
    if not Assigned(FLblInfo) then Exit;
    if AProd.Article = '' then begin
        FLblInfo.Caption := '..';
        FLblInfo.Hint := '';
        if FImageFile <> '' then begin
            FImageFile := '';
            LoadProductImage('');
            if Assigned(FPbMain) then FPbMain.Invalidate;
        end;
        FInfoKey := '';
        Exit;
    end;
    Key := IfThen(AProd.Barcode <> '', AProd.Barcode, AProd.Article);
    CacheKey := AProd.Barcode + '#' + AProd.Article + '#' +
        LZ(Config.RatePer10000, 1) + '#' + LZ(Config.FeeComission, 1)
            +
        '#' + LZ(Config.Delivery, 1);
    if CacheKey = FInfoKey then Exit;   /// единственный guard
    FInfoKey := CacheKey;
    Hint := '';
    CommentFile := Config.PathComments + Key + '.txt';
    if Config.UseComments and FileExists(CommentFile) then begin
        sl := TStringList.Create;
        try
            sl.LoadFromFile(CommentFile);
{$IFDEF FPC}
            Hint := LaTeXToPlain(sl.Text);
{$ELSE}
            Hint := LaTeXToRTF(sl.Text);
{$ENDIF}
        finally
            sl.Free;
        end;
    end;
    FLblInfo.Caption := FormatProduct(AProd);
    FLblInfo.Hint := Hint;
    if Assigned(FLblLink) then FLblLink.Caption := AProd.URL;
    OldImage := FImageFile;
    FImageFile := FindProductImage(Config.PathImages, AProd.Barcode,
        AProd.Article);
    LoadProductImage(FImageFile);
    if Assigned(FPbMain) then begin
        FPbMain.Hint := Hint;
        if FImageFile <> OldImage then FPbMain.Invalidate;
    end;
end;

procedure TViewLink.RefreshCart(const AProducts: TProductDynArray;
    const AFiltered: TIntegerDynArray;
    const ACart: TCartDynArray; ARate, ADelivery: Integer);
var
    i, idx, totalRub     : Integer;
    Totals               : TCartTotal;
begin
    if Assigned(FLbCart) then begin
        FLbCart.Items.BeginUpdate;
        try
            FLbCart.Items.Clear;
            for i := 0 to High(ACart) do begin
                idx := ACart[i].ProductIndex;
                if not InIndex(idx, AProducts) then Continue;
                FLbCart.Items.Add(AProducts[idx].Article + '  ' +
                    MaxSymbols(AProducts[idx].Name) + '  x' +
                    LZ(ACart[i].Qty, 1) + '  = ' +
                    LZ(AProducts[idx].PriceRetail * ACart[i].Qty) +
                    C_TG);
            end;
        finally
            FLbCart.Items.EndUpdate;
        end;
    end;
    totalRub := CartTotalRub(AProducts, ACart, ARate, ADelivery,
        Totals);
    if Assigned(FLblStatus) then
        FLblStatus.Caption := 'Total: ' + LZ(totalRub) + C_RUR +
            ' PV:' + LZ100(Totals.PackValue100);
    Config.SetInfo(FLblStatus.Caption);  /// для лога/статуса
    RefreshProductInfo(SelectedProduct(AProducts, AFiltered));
end;

end.

