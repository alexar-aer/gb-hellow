/// Fast filesystem scan: names, sizes, times (no content reading)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uFileScan;
{$IFDEF FPC}
{$mode objfpc}{$H+}
{$WARN 5091 OFF}//Warning of no intialized vars.
{$WARN 5092 OFF}
{$ENDIF}
interface

uses
  Classes, SysUtils,
  {$IFDEF WINDOWS}
  Windows,
  {$ENDIF}
  uSrcTypes, uSrcTools, uProgress;

type
  TNodeKind = (nkDir, nkFile);

  TFileNode = record
    Name, Path: string;
    Parent: integer;
    Kind: TNodeKind;
    Size: int64;
    MTime, CTime: TDateTime;
    Info: string;
    FileIdx: integer;          /// индекс в P.Files или -1
    Checked: boolean;
    /// содержимое уже прочитано (фаза 2)
    KidStart, KidEnd: integer; /// непрерывный отрезок детей
  end;

  TFileTree = record
    Root: string;
    Nodes: array of TFileNode;
    Count, Cap: integer;
    DirCount, FileCount: integer;
    TotalSize: int64;
  end;

function AddNode(var T: TFileTree; const AName, APath: string;
  AParent: integer; AKind: TNodeKind): integer;
function FileInfo(const Path: string; out MTime, CTime: TDateTime;
  out Size: int64): boolean;
procedure ScanTree(const Root: string; var T: TFileTree);

implementation

function AddNode(var T: TFileTree; const AName, APath: string;
  AParent: integer; AKind: TNodeKind): integer;
begin
  if T.Count >= T.Cap then
  begin
    if T.Cap = 0 then T.Cap := 1024
    else
      T.Cap := T.Cap * 2;
    SetLength(T.Nodes, T.Cap);   /// рост вдвое, не O(n^2)
  end;
  Result := T.Count;
  Inc(T.Count);
  T.Nodes[Result].Name := AName;
  T.Nodes[Result].Path := APath;
  T.Nodes[Result].Parent := AParent;
  T.Nodes[Result].Kind := AKind;
  T.Nodes[Result].Size := 0;
  T.Nodes[Result].MTime := 0;
  T.Nodes[Result].CTime := 0;
  T.Nodes[Result].Info := '';
  T.Nodes[Result].FileIdx := -1;
  T.Nodes[Result].Checked := False;
  T.Nodes[Result].KidStart := -1;
  T.Nodes[Result].KidEnd := -1;
end;

function FileInfo(const Path: string; out MTime, CTime: TDateTime;
  out Size: int64): boolean;
{$IFDEF WINDOWS}
var
  fa: TWin32FileAttributeData;
  ftL: TFileTime;
  st: TSystemTime;
begin
  Result := False;
  MTime := 0; CTime := 0; Size := 0;
  /// метаданные без открытия файла
  if not GetFileAttributesEx(PChar(Path), GetFileExInfoStandard, @fa) then Exit;
  Size := (Int64(fa.nFileSizeHigh) shl 32) or fa.nFileSizeLow;
  FileTimeToLocalFileTime(fa.ftLastWriteTime, ftL);
  FileTimeToSystemTime(ftL, st);
  MTime := EncodeDate(st.wYear, st.wMonth, st.wDay) +
    EncodeTime(st.wHour, st.wMinute, st.wSecond, 0);
  FileTimeToLocalFileTime(fa.ftCreationTime, ftL);
  FileTimeToSystemTime(ftL, st);
  CTime := EncodeDate(st.wYear, st.wMonth, st.wDay) +
    EncodeTime(st.wHour, st.wMinute, st.wSecond, 0);
  Result := True;
end;
  {$ELSE}
var
  sr: TSearchRec;
begin
  MTime := 0;
  CTime := 0;
  Size := 0;
  Result := SysUtils.FindFirst(Path, faAnyFile, sr) = 0;
  if Result then
  begin
    Size := sr.Size;
    MTime := FileDateToDateTime(sr.Time);
    CTime := MTime;
  end;
  SysUtils.FindClose(sr);
end;
{$ENDIF}

procedure ScanTree(const Root: string; var T: TFileTree);
var
  stack: TIntDynArray;
  sp, scap, cur, i, idx, First: integer;
  dirs, files: TStringList;
  sr: TSearchRec;
  nm, dp: string;
  m, c: TDateTime;
  sz: int64;

  procedure Push(V: integer);
  begin
    if sp >= scap then
    begin
      if scap = 0 then scap := 64
      else
        scap := scap * 2;
      SetLength(stack, scap);
    end;
    stack[sp] := V;
    Inc(sp);
  end;

begin
  T.Root := NormDir(Root);
  T.Nodes := nil;
  T.Count := 0;
  T.Cap := 0;
  T.DirCount := 0;
  T.FileCount := 0;
  T.TotalSize := 0;
  AddNode(T, T.Root, T.Root, -1, nkDir);
  stack := nil;
  sp := 0;
  scap := 0;
  Push(0);
  dirs := TStringList.Create;
  files := TStringList.Create;
  try
    dirs.Sorted := True;
    dirs.Duplicates := dupIgnore;
    files.Sorted := True;
    files.Duplicates := dupIgnore;
    while sp > 0 do
    begin
      Dec(sp);
      cur := stack[sp];
      dp := T.Nodes[cur].Path;

      Progress('scan', dp, IntToStr(T.FileCount) + ' files');
      dirs.Clear;
      files.Clear;
      if FindFirst(dp + '*', faAnyFile, sr) = 0 then
        repeat
          nm := sr.Name;
          if (nm = '.') or (nm = '..') then Continue;
          if (sr.Attr and faDirectory) <> 0 then
          begin
            {$IFDEF WINDOWS}
            if (sr.Attr and faSymLink) = 0 then dirs.Add(nm);
            {$ELSE}
            dirs.Add(nm);
            {$ENDIF}
          end
          else
            files.Add(nm);
        until FindNext(sr) <> 0;
      SysUtils.FindClose(sr);
      First := T.Count;
      for i := 0 to dirs.Count - 1 do
      begin
        idx := AddNode(T, dirs[i], dp + dirs[i] + DirSep, cur, nkDir);
        Inc(T.DirCount);
        Push(idx);
      end;
      for i := 0 to files.Count - 1 do
      begin
        idx := AddNode(T, files[i], dp + files[i], cur, nkFile);
        if FileInfo(T.Nodes[idx].Path, m, c, sz) then
        begin
          T.Nodes[idx].MTime := m;
          T.Nodes[idx].CTime := c;
          T.Nodes[idx].Size := sz;
          Inc(T.TotalSize, sz);
        end;
        Inc(T.FileCount);
      end;
      T.Nodes[cur].KidStart := First;
      T.Nodes[cur].KidEnd := T.Count - 1;
    end;
  finally
    files.Free;
    dirs.Free;
  end;
  SetLength(T.Nodes, T.Count);
  T.Cap := T.Count;
end;

end.
