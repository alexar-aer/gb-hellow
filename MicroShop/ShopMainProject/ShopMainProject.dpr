program ShopMainProject;

uses
  Forms,
  uConsts in '..\..\Shared\uconsts.pas',
  uTypes in '..\..\Shared\utypes.pas',
  uToolsNum in '..\..\Shared\utoolsnum.pas',
  uToolsStr in '..\..\Shared\utoolsstr.pas',
  uToolsSys in '..\..\Shared\utoolssys.pas',
  uPaths in '..\..\Shared\upaths.pas',
  uCalc in '..\..\Shared\ucalc.pas',
  uConfig in '..\..\Shared\uconfig.pas',
  uCSVparse in '..\..\Shared\ucsvparse.pas',
  uCSVRecord in '..\..\Shared\uCSVRecord.pas',
  uDesktop in '..\..\Shared\uDesktop.pas',
  ugoodscache in '..\..\Shared\ugoodscache.pas',
  uImage in '..\..\Shared\uimage.pas',
  uProdComment in '..\..\Shared\uProdComment.pas',
  uSplash in '..\..\Shared\uSplash.pas',
  uSvcEdit in '..\..\Shared\uSvcEdit.pas',
  uSvcEditAsk in '..\..\Shared\uSvcEditAsk.pas',
  uSvcOut in '..\..\Shared\uSvcOut.pas',
  uSvcPrice in '..\..\Shared\uSvcPrice.pas',
  uSvcReceipt in '..\..\Shared\uSvcReceipt.pas',
  uWorkDirs in '..\..\Shared\uWorkDirs.pas',
  uShopMainForm in 'uShopMainForm.pas' {ShopMainForm},
  uGoodsRow in '..\..\Shared\uGoodsRow.pas';

{$R *.res}

begin
    if ParamCount = 0 then begin
        Application.Initialize;
        Application.Title := 'Amway Shop v.'; // + C_APP_VERSION;
        LoadIni;
        ShowSplash;
        Application.CreateForm(TShopMainForm, ShopMainForm);
  FadeSplash;
        Application.Run;
    end;                                //if ParamCount=0
end.

