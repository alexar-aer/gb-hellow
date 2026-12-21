program MicroShop;

uses
    Forms,
    SysUtils,
    uMainForm in 'uMainForm.pas' {MainForm},
    uConsts in 'uConsts.pas',
    uTypes in 'uTypes.pas',
    uTools in 'uTools.pas',
    uProdCache in 'uProdCache.pas',
    uCartMgr in 'uCartMgr.pas',
    uSplash in '..\Shared\uSplash.pas',
    uDesktop in '..\Shared\uDesktop.pas',
    uProdRows in 'uProdRows.pas',
    uPalette in '..\Shared\uPalette.pas',
    uGroups in 'uGroups.pas',
    uClientPrices in 'uClientPrices.pas';

{$R *.res}

begin
    Application.Initialize;
    Application.Title := 'MicroShop';
    Application.CreateForm(TMainForm, MainForm);
    ShowSplash;
    try
        Application.Run;
    except
        on E: Exception do
            WriteLog('CRITICAL[run]: ' + E.ClassName + ': ' +
                E.Message,
                C_LOG_CRITICAL);
    end;
end.

