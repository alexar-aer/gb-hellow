program AmwayShop;
uses
    Forms,
    uTypes in '..\Shared\utypes.pas',
    uConsts in '..\Shared\uconsts.pas',
    uToolsNum in '..\Shared\utoolsnum.pas',
    uToolsStr in '..\Shared\utoolsstr.pas',
    uToolsSys in '..\Shared\utoolssys.pas',
    uPaths in '..\Shared\upaths.pas',
    uConfig in '..\Shared\uconfig.pas',
    uCalc in '..\Shared\ucalc.pas',
    uCSVparse in '..\Shared\ucsvparse.pas',
    uCSVdriver in '..\Shared\ucsvdriver.pas',
    uHash in '..\Shared\uhash.pas',
    uGoodsCache in '..\Shared\ugoodscache.pas',
    uPriceList in '..\Shared\upricelist.pas',
    uIni in '..\Shared\uini.pas',
    uHttpCode in '..\Shared\uhttpcode.pas',
    uApi in '..\Shared\uapi.pas',
    uCart in '..\Shared\ucart.pas',
    uClients in '..\Shared\uClients.pas',
    uClientDlg in '..\Shared\uclientdlg.pas',
    uGraphics in '..\Shared\ugraphics.pas',
    uImage in '..\Shared\uimage.pas',
    uLaTeXToRTF in '..\Shared\ulatextortf.pas',
    uRichHint in '..\Shared\urichhint.pas',
    uViewLink in '..\Shared\uviewlink.pas',
    uController in '..\Shared\ucontroller.pas',
    uCli in '..\Shared\ucli.pas',
    uMain in 'uMain.pas' {MainForm},
    uSrcTools in '..\Shared\uSrcTools.pas',
    uSrcConsts in '..\Shared\usrcconsts.pas',
    uSrcTypes in '..\Shared\usrctypes.pas',
    uDict in '..\Shared\udict.pas',
    uProgress in '..\Shared\uprogress.pas';

{$R *.res}

begin
    if IsCliMode then begin
        SetupConsole(1251);
        RunCli;
    end else begin
        Application.Initialize;
        Application.CreateForm(TMainForm, MainForm);
        Application.Run;
    end;                                //
end.

