program LazSourceProject;
{$mode objfpc}{$H+}{$R+}
{$apptype console}
uses
  {$IFDEF UNIX}
    cthreads,
  {$ENDIF}
  {$IFDEF WINDOWS}
    Windows,
  {$ENDIF}
  Classes,
  SysUtils,
  CustApp,

  /// Project uses:
  uSrcTypes,
  uSrcConsts,
  uSrcTools,
  uEncoding,
  uSrcStats,
  uSrcScan,
  uSrcReport,
  uFileTree,
  uWait,
  uConsole,
  uProgress,
  uFileScan,
  uPaths,
  uDict;

type
  TMode = (mNormal, mAuto, mDirOnly);

  TProjectSourceApplication = class(TCustomApplication)
  protected
    procedure DoRun; override;
  public
    constructor Create(TheOwner: TComponent); override;
    procedure WriteHelp; virtual;
  end;

var
  Application: TProjectSourceApplication;

  procedure TProjectSourceApplication.DoRun;
  var
    Root: string;
    projects: TStringArray;
    i: integer;
    P: TProject;
    T: TFileTree;
    mode: TMode;
    timeout: integer;
    autorestart: boolean;
    act: TWaitAction;
    AllUses: TDictNode;
  begin
    {$IFDEF WINDOWS}
    SetConsoleOutputCP(1251);
    SetConsoleCP(1251);
    SetTextCodePage(Output, 1251);
    SetTextCodePage(ErrOutput, 1251);
    {$ENDIF}
    mode := mNormal;
    timeout := 10;
    autorestart := False;
    for i := 1 to ParamCount do
      case LowerCase(ParamStr(i)) of
        '-t': begin
          mode := mAuto;
          timeout := 60;
          autorestart := True;
        end;
        '-d': begin
          mode := mDirOnly;
          timeout := 60;
          autorestart := True;
        end;
        '-h', '--help': begin
          WriteHelp;
          Terminate;
          Exit;
        end;
      end;
    if (ParamCount >= 1) and (ParamStr(1)[1] <> '-') then
      Root := ParamStr(1)
    else
      Root := GetCurrentDir;
    Root := NormDir(Root);
    ShowProgress := True;//mode <> mDirOnly;
    AllUses := TDictNode.Create('ALL', False);

    repeat
      ProgressReset;
      WriteLn;
      WriteLn('// ' + PadC(Application.Title, '*', 77));

      /// ФАЗА 1: быстрый обход дерева, сбор метаданные
      ScanTree(Root, T);
      WriteLn('// ' + PadC(Format(' Scanned: %d dirs, %d files, %s ',
        [T.DirCount, T.FileCount, HumanSize(T.TotalSize)]), '=', 78));

      projects := FindProjects(Root);
      if Length(projects) = 0 then
      begin
        /// Работа без проекта. Только кодовые файлы.
        SetLength(projects, 1);
        projects[0] := '';
      end;
      for i := 0 to High(projects) do
      begin
        /// ФАЗА 2: чтение + статистика
        if projects[i] = '' then
        begin
          P := LoadFolderProject(Root);
          CollectCodeFiles(P, T);
          CloseProject(P, AllUses);
          WriteLn(PadC('No project file - folder mode: ' + P.Name + SPC, '=', 80));
        end
        else
        begin
          P := LoadProject(Root, projects[i]);
          CollectProject(P);
          CloseProject(P, AllUses);
          WriteLn('// ' + PadC(' Project: ' + P.Name + SPC, '=', 77));
        end;

        /// ФАЗА 3: сохранение результатов
        if mode <> mDirOnly then WriteSource(P);
        WriteStructure(P, T, mode = mDirOnly);
        WriteLn('// ' + TotalLine(P));
        WriteLn(Format('// uses: project=%d  all=%d',
          [P.UsesProj.Unique, AllUses.Unique]));
        P.UsesProj.Free;
        P.Dict.Free;
      end;
      ProgressStop('ALL DONE. Root: ' + Root);
      WriteLn('// ' + PadC(' ALL DONE. Root: ' + Root + SPC, '*', 77));
      act := WaitAction(timeout, autorestart);
    until act = waExit;
    AllUses.Free;
    Terminate;
  end;

  constructor TProjectSourceApplication.Create(TheOwner: TComponent);
  begin
    inherited Create(TheOwner);
    StopOnException := True;
  end;

  procedure TProjectSourceApplication.WriteHelp;
  begin
    Writeln('Usage: ', ExeName, ' [root] [-t] [-d] [-h]');
    Writeln('  -t  auto mode: 60s delay then restart');
    Writeln('  -d  structure only, print to screen, 60s then restart');
    Writeln('  default: 10s wait for Enter, any key pauses, Space restarts');
  end;

begin
  Application := TProjectSourceApplication.Create(nil);
  Application.Title := ' SourceCode extractor. ';
  Application.Run;
  Application.Free;
end.
