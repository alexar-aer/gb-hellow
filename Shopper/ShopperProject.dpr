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
  uShopperServer in 'uShopperServer.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.Title := 'Shopper';
  Application.CreateForm(TShopperForm, ShopperForm);
  Application.Run;
end.
