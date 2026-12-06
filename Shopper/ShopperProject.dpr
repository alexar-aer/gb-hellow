//******************************************************************************
//-------------------------- Project: ShopperProject  --------------------------
//  Main    : ShopperProject.dpr                                               |
//  Root    : C:\DEV\Projects\Shopper\                                         |
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
program ShopperProject;

uses
  Forms,
  uShopperForm in 'uShopperForm.pas' {ShopperForm},
  uShopperTools in 'uShopperTools.pas',
  uShopperJson in 'uShopperJson.pas',
  uShopperServer in 'uShopperServer.pas',
  uWebExport in '..\Shared\uWebExport.pas',
  uConsts in '..\Shared\uconsts.pas',
  uTypes in '..\Shared\utypes.pas',
  uToolsStr in '..\Shared\utoolsstr.pas',
  uToolsNum in '..\Shared\utoolsnum.pas',
  uCalc in '..\Shared\ucalc.pas',
  uConfig in '..\Shared\uconfig.pas',
  uClients in '..\Shared\uclients.pas',
  uSrcTools in '..\Shared\uSrcTools.pas',
  uSrcConsts in '..\Shared\usrcconsts.pas',
  uSrcTypes in '..\Shared\usrctypes.pas',
  uDict in '..\Shared\udict.pas',
  uCSVparse in '..\Shared\ucsvparse.pas',
  uPaths in '..\Shared\upaths.pas',
  uApi in '..\Shared\uApi.pas',
  uHttpCode in '..\Shared\uHttpCode.pas',
  uCli in '..\Shared\ucli.pas',
  uCart in '..\Shared\ucart.pas',
  uPriceList in '..\Shared\uPriceList.pas',
  uCSVdriver in '..\Shared\ucsvdriver.pas',
  uToolsSys in '..\Shared\utoolssys.pas',
  uHash in '..\Shared\uHash.pas',
  uIni in '..\Shared\uIni.pas',
  uReceipt in '..\Shared\uReceipt.pas',
  uGoodsCache in '..\Shared\uGoodsCache.pas',
  uProgress in '..\Shared\uprogress.pas',
  uWorkDirs in '..\Shared\uWorkDirs.pas',
  uShopHtml in '..\Shared\uShopHtml.pas';

{$R *.res}

begin
    Application.Initialize;
    Application.Title := 'Shop Server';
    Application.CreateForm(TShopperForm, ShopperForm);
  Application.Run;
  end.

