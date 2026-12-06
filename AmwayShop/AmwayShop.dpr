{AmwayShop.exe USAGE:   (default) -> GUI
AmwayShop.exe 0001                -> ShowMessage с информацией о товаре
AmwayShop.exe /price 0001         -> CLI
AmwayShop.exe /cart "client=..."  -> CLI

CSVTool.exe 0001                  -> интерактивное редактирование 0001
CSVTool.exe 0001 /client 7022786528 -> правка в goods_7022786528.csv
CSVTool.exe /price 0001           -> обычный CLI
}
program AmwayShop;
uses
  Forms,
  Dialogs,
  SysUtils,
  Classes,
  uApi in '..\Shared\uapi.pas',
  uCSVdriver in '..\Shared\ucsvdriver.pas',
  uCSVparse in '..\Shared\ucsvparse.pas',
  uCalc in '..\Shared\ucalc.pas',
  uCart in '..\Shared\ucart.pas',
  uCli in '..\Shared\ucli.pas',
  uClientDlg in '..\Shared\uclientdlg.pas',
  uClients in '..\Shared\uclients.pas',
  uConfig in '..\Shared\uconfig.pas',
  uConsts in '..\Shared\uconsts.pas',
  uController in '..\Shared\ucontroller.pas',
  uDict in '..\Shared\udict.pas',
  uGoodsCache in '..\Shared\uGoodsCache.pas',
  uGraphics in '..\Shared\ugraphics.pas',
  uHash in '..\Shared\uHash.pas',
  uHttpCode in '..\Shared\uhttpcode.pas',
  uImage in '..\Shared\uimage.pas',
  uIni in '..\Shared\uIni.pas',
  uLaTeXToRTF in '..\Shared\ulatextortf.pas',
  uPaths in '..\Shared\upaths.pas',
  uPriceList in '..\Shared\uPriceList.pas',
  uProgress in '..\Shared\uprogress.pas',
  uRichHint in '..\Shared\urichhint.pas',
  uSrcConsts in '..\Shared\usrcconsts.pas',
  uSrcTools in '..\Shared\uSrcTools.pas',
  uSrcTypes in '..\Shared\usrctypes.pas',
  uToolsNum in '..\Shared\utoolsnum.pas',
  uToolsStr in '..\Shared\utoolsstr.pas',
  uToolsSys in '..\Shared\utoolssys.pas',
  uTypes in '..\Shared\utypes.pas',
  uViewLink in '..\Shared\uviewlink.pas',
  uMain in 'uMain.pas' {MainForm},
  uWebExport in '..\Shared\uWebExport.pas',
  uReceipt in '..\Shared\uReceipt.pas',
  uWorkDirs in '..\Shared\uWorkDirs.pas';

{$R *.res}

/// Параметр = код товара: только буквы/цифры, без '/', '-', '=', '&', ';'
function IsArticleParam(const S: string): Boolean;
var
  i: Integer;
begin
  Result := False;
  if (S = '') or (Length(S) > C_StringMaxLen) then Exit;
  if S[1] in ['/', '-'] then Exit;
  i := 1;
  while i <= Length(S) do begin
    if not (S[i] in ['0'..'9', 'A'..'Z', 'a'..'z']) then Exit;
    Inc(i);
  end;
  Result := True;
end;

function BaseGoods: string;
begin
  if (Pos(':', Config.FileName) > 0) or (Copy(Config.FileName, 1, 2) = '\\') then
    Result := Config.FileName
  else
    Result := Config.PathBase + Config.FileName;
end;

/// Одиночный код товара -> ShowMessage с информацией, без главного окна
procedure ShowProductInfo(const ACode: string);
var
  cache: TGoodsCache;
  Pr: TProduct;
  rate, rub, dlv: Int64;
  s: string;
begin
  LoadIni;
  cache := TGoodsCache.Create;
  try
    cache.Refresh(BaseGoods, '');
    Pr := cache.Product(ACode);
    if Pr.Article = '' then begin
      ShowMessage('Not found: ' + ACode);
      Exit;
    end;
    rate := EffectiveRate(Config.RatePer10000, Config.FeeComission);
    rub := ConvertToRub(Pr.PriceRetail, rate);
    dlv := DeliveryFee(SI0(Pr.Weight), Config.Delivery);
    s := FormatProduct(Pr) + CRLF + CRLF +
      'Group:    ' + Pr.GroupName + CRLF +
      'Barcode:  ' + Pr.Barcode + CRLF +
      'Retail:   ' + TENGE(Pr.PriceRetail) + CRLF +
      'Buy:      ' + TENGE(Pr.PriceBuy) + CRLF +
      'WS aka BO:' + LZ100(Pr.PriceWholesale100) + CRLF +
      'PV:       ' + LZ100(Pr.PackValue100) + CRLF +
      'Pack:     ' + LZ(Pr.PackQty, 1) + CRLF +
      'RUB:      ' + RUR(rub) + ' + ' + C_DELIV + ' ' + RUR(dlv) +
        ' = ' + RUR(rub + dlv) + CRLF +
      'Rate:     ' + AtRate(Config.RatePer10000) + CRLF +
      'URL:      ' + Pr.URL + CRLF;
    ShowMessage(s);
  finally
    cache.Free;
  end;
end;

begin
  if ParamCount = 0 then begin
    Application.Initialize;
    Application.Title := 'AmwayShop';
    Application.CreateForm(TMainForm, MainForm);
  Application.Run;
  end
  else if IsArticleParam(ParamStr(1)) then begin
    Application.Initialize;
    Application.Title := 'AmwayShop Informer';
    ShowProductInfo(ParamStr(1));
  end
  else begin
    SetupConsole(1251);
    RunCli;
  end;
end.
