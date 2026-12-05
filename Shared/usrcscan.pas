/// Project discovery: bpg/dpr/dof/cfg, uses + includes resolution
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uSrcScan;
{$mode objfpc}{$H+}
{$WARN 5091 off}
{$WARN 5092 off : Variable "$1" of a managed type does not seem to be initialized}
interface

uses
  Classes, SysUtils, StrUtils,
  uSrcTypes, uSrcConsts, uSrcTools,
  uEncoding, uFileScan, uSrcStats,
  uProgress, uDict, uPaths;

const
  CIncKw: array[0..1] of string = ('{$i ', '{$include ');

function FindProjects(const Root: string): TStringArray;
function LoadProject(const Root, MainFile: string): TProject;
procedure CollectProject(var P: TProject);
procedure CloseProject(var P: TProject; AAll: TDictNode);
function IsCodeName(const Name: string): boolean;
function IsCodeKind(const K: string): boolean;
function LoadFolderProject(const Root: string): TProject;
procedure CollectCodeFiles(var P: TProject; const T: TFileTree);

implementation

function ReadCP(const Path: string; out Enc: TEncKind; out Losses: integer): string;
var
  raw: TByteArray;
begin
  raw := LoadRaw(Path);
  Enc := DetectEncoding(raw);
  Result := ToCP1251(raw, Enc, Losses);

end;

function ParseBpg(const Text, BaseDir: string): TStringArray;
var
  i, start: integer;
  tok: string;
begin
  Result := nil;
  i := 1;
  while i <= Length(Text) do
  begin
    if Text[i] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '-', '.', '\', '/'] then
    begin
      start := i;
      while (i <= Length(Text)) and
        (Text[i] in ['A'..'Z', 'a'..'z', '0'..'9', '_', '-', '.', '\', '/']) do Inc(i);
      tok := Copy(Text, start, i - start);
      if (LowerCase(ExtractFileExt(tok)) = '.dpr') or
        (LowerCase(ExtractFileExt(tok)) = '.lpr') then
        if FileExists(ExpandFileName(BaseDir + tok)) then
          AddUnique(Result, ExpandFileName(BaseDir + tok));
    end
    else
      Inc(i);
  end;
end;

function ParseSearchPaths(const Text: string): TStringArray;
var
  sl: TStringList;
  i, p: integer;
  line, item: string;
  parts: TStringArray;
begin
  Result := nil;
  sl := TStringList.Create;
  try
    sl.Text := Text;
    for i := 0 to sl.Count - 1 do
    begin
      line := Trim(sl[i]);
      p := Pos('SearchPath=', line);
      if p > 0 then
      begin
        SplitStr(Copy(line, p + 11, Length(line)), ';', parts);
        for item in parts do
          if Trim(item) <> '' then AddUnique(Result, NormDir(Trim(item)));
      end;
      if (Copy(line, 1, 2) = '-U') or (Copy(line, 1, 2) = '-I') then
      begin
        item := StringReplace(Copy(line, 3, Length(line)), '"',
          '', [rfReplaceAll]);
        SplitStr(item, ';', parts);
        for item in parts do
          if Trim(item) <> '' then AddUnique(Result, NormDir(Trim(item)));
      end;
    end;
  finally
    sl.Free;
  end;
end;

function FindProjects(const Root: string): TStringArray;
var
  bpgs: TStringArray;
  i, loss: integer;
  enc: TEncKind;
  txt: string;
begin
  Result := nil;
  bpgs := ListFiles(Root, '.bpg');
  for i := 0 to High(bpgs) do
  begin
    txt := ReadCP(bpgs[i], enc, loss);
    AddUniqueArr(Result, ParseBpg(txt, ExtractFilePath(bpgs[i])));
  end;
  if Length(Result) = 0 then
  begin
    AddUniqueArr(Result, ListFiles(Root, '.dpr'));
    AddUniqueArr(Result, ListFiles(Root, '.lpr'));
  end;
end;

function LoadProject(const Root, MainFile: string): TProject;
var
  cfg: string;
  loss: integer;
  enc: TEncKind;
begin
  Result.Name := ChangeFileExt(ExtractFileName(MainFile), '');
  Result.RootDir := NormDir(Root);
  Result.MainFile := AbsPath(MainFile, Root);
  Result.Files := nil;
  Result.SearchDirs := nil;
  AddUnique(Result.SearchDirs, Result.RootDir);
  AddUnique(Result.SearchDirs, ExtractFilePath(Result.MainFile));
  cfg := ChangeFileExt(Result.MainFile, '.dof');
  if FileExists(cfg) then
    AddUniqueArr(Result.SearchDirs, ParseSearchPaths(ReadCP(cfg, enc, loss)));
  cfg := ChangeFileExt(Result.MainFile, '.cfg');
  if FileExists(cfg) then
    AddUniqueArr(Result.SearchDirs, ParseSearchPaths(ReadCP(cfg, enc, loss)));
  Result.Dict := TDictNode.Create('files', True);
  Result.UsesProj := TDictNode.Create(Result.Name, False);
end;

function SearchUnit(const P: TProject; const Name: string): string;
var
  i: integer;
begin
  Result := '';
  for i := 0 to High(P.SearchDirs) do
  begin
    if FileExists(P.SearchDirs[i] + Name + '.pas') then
      Exit(P.SearchDirs[i] + Name + '.pas');
    if FileExists(P.SearchDirs[i] + Name + '.pp') then
      Exit(P.SearchDirs[i] + Name + '.pp');
  end;
end;

procedure AddFile(var P: TProject; const Path: string);
var
  i, loss: integer;
  raw: TByteArray;
  F: TSourceFile;
  ap: string;
  DictNode: TDictNode;
begin
  if Path = '' then Exit;
  ap := AbsPath(Path, P.RootDir);
  if not FileExists(ap) then Exit;
  for i := 0 to High(P.Files) do
    if SameText(P.Files[i].AbsPath, ap) then Exit;
  if Length(P.Files) >= C_MaxFiles then Exit;

  raw := LoadRaw(ap);
  Progress('scan', ExtractFileName(ap), LZ(Length(raw)) + ' bytes');

  F.AbsPath := ap;
  F.RelPath := ExtractRelativePath(P.RootDir, ap);
  F.Kind := LowerCase(ExtractFileExt(ap));
  F.Enc := DetectEncoding(raw);
  F.Text := ToCP1251(raw, F.Enc, loss);
  F.Losses := loss;
  F.External := not SameText(Copy(ap, 1, Length(P.RootDir)), P.RootDir);
  FillChar(F.Stats, SizeOf(F.Stats), 0);

  /// статистика считается ДЛЯ ВСЕХ кодовых файлов, включая внешние
  if IsCodeKind(F.Kind) then
  begin
    DictNode := P.Dict.Branch(F.RelPath, True);
    AnalyzeUnit(F.Text, F.Stats, DictNode, P.Dict.Branch('_TOTAL', True));
  end
  else
    F.Stats.Lines := CountLines(F.Text);

  SetLength(P.Files, Length(P.Files) + 1);
  P.Files[High(P.Files)] := F;
  AddUnique(P.SearchDirs, ExtractFilePath(ap));
end;

procedure ScanUses(var P: TProject; const AIndex: integer);
var
  F: TSourceFile;
  clean, low: string;
  pw, q, qe, i, j, k, cl, cm: integer;
  buf, item, nm, ip: string;
  parts: TStringArray;
  cand: string;
begin
  F := P.Files[AIndex];
  StripComments(F.Text, clean, cl, cm);
  low := LowerCase(clean);
  pw := FindWord(low, 'uses', 1);
  while pw > 0 do
  begin
    q := pw;
    while (q <= Length(clean)) and (clean[q] <> ';') do Inc(q);
    buf := Copy(clean, pw + 4, q - pw - 4);
    SplitStr(buf, ',', parts);
    for i := 0 to High(parts) do
    begin
      item := Trim(parts[i]);
      if item = '' then Continue;
      k := 1;
      nm := ReadIdent(item, k);
      ip := '';
      k := Pos(' in ', LowerCase(item));
      if k > 0 then
      begin
        ip := Copy(item, k + 4, Length(item));
        k := Pos('''', ip);
        if k > 0 then
        begin
          ip := Copy(ip, k + 1, Length(ip));
          qe := Pos('''', ip);
          /// отдельная переменная, не q!
          if qe > 0 then ip := Copy(ip, 1, qe - 1)
          else
            ip := '';
        end;
      end;
      if ip <> '' then
        cand := AbsPath(ip, ExtractFilePath(F.AbsPath))
      else
        cand := SearchUnit(P, nm);
      AddFile(P, cand);
    end;
    pw := FindWord(low, 'uses', q + 1);
    /// гарантированное продвижение
  end;
  /// {$I ...} / {$INCLUDE ...}
  low := LowerCase(F.Text);
  for k := 0 to 1 do
  begin
    pw := Pos(CIncKw[k], low);
    while pw > 0 do
    begin
      j := pw + Length(CIncKw[k]);
      i := j;
      while (i <= Length(F.Text)) and not (F.Text[i] in ['}', ' ', #9]) do Inc(i);
      item := Trim(Copy(F.Text, j, i - j));
      cand := AbsPath(item, ExtractFilePath(F.AbsPath));
      if not FileExists(cand) then cand := SearchUnit(P, ChangeFileExt(item, ''));
      AddFile(P, cand);
      pw := PosEx(CIncKw[k], low, i);
    end;
  end;
  /// {$R *.dfm} / *.lfm
  if Pos('{$r *.dfm', low) > 0 then
    AddFile(P, ChangeFileExt(F.AbsPath, '.dfm'));
  if Pos('{$r *.lfm', low) > 0 then
    AddFile(P, ChangeFileExt(F.AbsPath, '.lfm'));
end;

procedure CollectProject(var P: TProject);
var
  i: integer;
begin
  AddFile(P, P.MainFile);
  i := 0;
  while i < Length(P.Files) do
  begin
    /// uses разворачиваем только у файлов внутри Root (и у самого main-файла);
    /// внешние уже прочитаны и посчитаны в AddFile — их ветви не растим
    if IsCodeKind(P.Files[i].Kind) and (not P.Files[i].External or (i = 0)) then
      ScanUses(P, i);
    Inc(i);
  end;
end;

procedure CloseProject(var P: TProject; AAll: TDictNode);
var
  TN, UN: TDictNode;
  i: integer;
begin
  TN := P.Dict.Find('_TOTAL');
  if TN = nil then Exit;
  UN := TN.Find('uses');
  if UN = nil then Exit;
  for i := 0 to UN.Keys.Count - 1 do
  begin
    P.UsesProj.Add(UN.Keys[i]);
    AAll.Add(UN.Keys[i]);
  end;
end;

function IsCodeName(const Name: string): boolean;
var
  ext: string;
begin
  ext := LowerCase(ExtractFileExt(Name));
  /// уже с точкой; '.pas;1' не совпадёт
  Result := (ext <> '') and (Pos(ext + '.', C_CodeExts) > 0);
end;

function IsCodeKind(const K: string): boolean;
begin
  Result := (K = '.pas') or (K = '.pp') or (K = '.inc') or (K = '.dpr') or
    (K = '.lpr') or (K = '.dpk');
end;

function LoadFolderProject(const Root: string): TProject;
begin
  Result.RootDir := NormDir(Root);
  Result.Name := ExtractFileName(ExcludeTrailingPathDelimiter(Result.RootDir));
  Result.Name := StringReplace(Result.Name, ':', '', [rfReplaceAll]);
  if Result.Name = '' then Result.Name := 'Project';
  Result.MainFile := '';
  /// признака "нет проекта"
  Result.Files := nil;
  Result.SearchDirs := nil;
  AddUnique(Result.SearchDirs, Result.RootDir);
  Result.Dict := TDictNode.Create('files', True);
  Result.UsesProj := TDictNode.Create(Result.Name, False);
end;

procedure CollectCodeFiles(var P: TProject; const T: TFileTree);

  function UnderSkip(Idx: integer): boolean;
  var
    i: integer;
  begin
    Result := False;
    i := T.Nodes[Idx].Parent;
    while i > 0 do
    begin
      if Pos('|' + LowerCase(T.Nodes[i].Name) + '|', C_SkipDirs) > 0 then Exit(True);
      i := T.Nodes[i].Parent;
    end;
  end;

var
  i: integer;
begin
  for i := 0 to T.Count - 1 do
    if (T.Nodes[i].Kind = nkFile) and IsCodeName(T.Nodes[i].Name) and
      not UnderSkip(i) then
      AddFile(P, T.Nodes[i].Path);
end;

end.
