program ShopMainProject;

uses
  Forms,
  uShopMainForm in 'uShopMainForm.pas' {ShopMainForm},
  uApi in '..\..\Shared\uApi.pas',
  uSvcOut in '..\..\Shared\uSvcOut.pas',
  ugoodscache in '..\..\Shared\ugoodscache.pas',
  uSvcPrice in '..\..\Shared\uSvcPrice.pas',
  uConsts in '..\..\Shared\uconsts.pas',
  uSvcEdit in '..\..\Shared\uSvcEdit.pas',
  uSvcEditAsk in '..\..\Shared\uSvcEditAsk.pas',
  uSvcReceipt in '..\..\Shared\uSvcReceipt.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.CreateForm(TShopMainForm, ShopMainForm);
  Application.Run;
end.

