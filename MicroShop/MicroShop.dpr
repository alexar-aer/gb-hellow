program MicroShop;

uses
  Forms,
  uMainForm in 'uMainForm.pas' {MainForm},
  uConsts in 'uConsts.pas',
  uTypes in 'uTypes.pas',
  uTools in 'uTools.pas',
  uProdCache in 'uProdCache.pas',
  uCartMgr in 'uCartMgr.pas',
  uSplash in '..\Shared\uSplash.pas',
  uDesktop in '..\Shared\uDesktop.pas',
  uProdRows in 'uProdRows.pas';

{$R *.res}

begin
  Application.Initialize;
  Application.Title := 'MicroShop';
  Application.CreateForm(TMainForm, MainForm);
  ShowSplash;
  Application.Run;
end.

