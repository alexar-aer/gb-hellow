program MicroShop;

uses
    Forms,
    SysUtils,
    uMainForm in 'uMainForm.pas' {MainForm},
    uConfig in 'uConfig.pas',
    uConsts in 'uConsts.pas',
    uTypes in 'uTypes.pas',
    uTools in 'uTools.pas',
    uPalette in '..\Shared\uPalette.pas',
    uSerialize in 'uSerialize.pas',
    uDeserialize in 'uDeserialize.pas',
    uController in 'uController.pas',
    uSplash in '..\Shared\uSplash.pas',
    uDesktop in '..\Shared\uDesktop.pas';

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
            WriteLog('CRITICAL[run]: ' + E.ClassName
                + ': ' + E.Message, C_LOG_CRITICAL);
    end;
    try
      FreeAndNil(MainForm);
    except
      on E: Exception do
        WriteLog('CRITICAL[free form]: ' + E.ClassName + ': '
          + E.Message, C_LOG_CRITICAL);
    end;    
end.

