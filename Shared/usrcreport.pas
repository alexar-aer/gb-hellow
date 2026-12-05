/// Reports: <Project>Source.txt + <Project>FolderStructure.txt (ANSI)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uSrcReport;
{$mode objfpc}{$H+}
interface

uses
  Classes, SysUtils,
  uSrcTypes, uSrcConsts, uSrcTools,
  uFileScan, uEncoding, uFileTree,
  uProgress;

procedure WriteSource(const P: TProject);
procedure WriteStructure(const P: TProject;
  var T: TFileTree; ToConsole: boolean = False);

implementation

function A(const S: string): string;
begin
  Result := AnsiOut(S);
end;

procedure SaveAnsi(const Path, S: string);
var
  fs: TFileStream;
begin
  fs := TFileStream.Create(Path, fmCreate);
  try
    if Length(S) > 0 then fs.WriteBuffer(S[1], Length(S));
  finally
    fs.Free;
  end;
end;

procedure WriteSource(const P: TProject);
var
  fs: TFileStream;
  i: integer;
  F: TSourceFile;

  procedure W(const S: string);
  begin
    if Length(S) > 0 then fs.WriteBuffer(S[1], Length(S));
  end;

begin
  fs := TFileStream.Create(P.RootDir + P.Name + C_SourceSuffix, fmCreate);
  try
    W(A('//' + Spaces(78, '*')) + CRLF);
    W(A('//' + PadC(' Project: ' + P.Name + SPC, '-', 78)) + CRLF);
    W(A(PadR(IfThen(P.MainFile <> '', '//  Main    : ' +
      ExtractFileName(P.MainFile), '//  Main    : (folder mode, code files only)'),
      79) + '|') + CRLF);
    W(A(PadR('//  Date    : ' + DateTimeToStr(Now), 79) + '|') + CRLF);
    W(A(PadR('//  Root    : ' + P.RootDir, 79) + '|') + CRLF);
    W(A(PadR('//  Files   : ' + LZ(Length(P.Files)), 79) + '|') + CRLF);
    W(A('//' + Spaces(78, ' ====')) + CRLF + CRLF);
    for i := 0 to High(P.Files) do
    begin
      F := P.Files[i];
      Progress('write', ExtractFileName(F.AbsPath), HumanSize(Length(F.Text)));
      W(A('// ' + Spaces(78, '-')) + CRLF);
      W(A(PadR('// File: ' + ExtractFileName(F.AbsPath) + '  [' +
        EncName(F.Enc) + ']  ' + F.RelPath, 79) + '|') + CRLF);
      W(A(PadR('// Stats: ' + StatsLine(F), 79) + '|') + CRLF);
      if F.Losses > 0 then
        W(A(PadR('// Converted: ' + EncName(F.Enc) + ' -> ANSI-1251, lost=' +
          LZ(F.Losses), 79) + '|') + CRLF);
      W(F.Text);
      if (Length(F.Text) = 0) or (F.Text[Length(F.Text)] <> #10) then
        W(CRLF);
      W(CRLF);
    end;
    W(A('// ' + TotalLine(P)) + CRLF);
  finally
    fs.Free;
  end;
end;

procedure WriteStructure(const P: TProject; var T: TFileTree;
  ToConsole: boolean = False);
var
  Lines: TStringList;
  fs: TFileStream;
  i: Integer;

  procedure W(const S: string);
  begin
    if Length(S) > 0 then fs.WriteBuffer(S[1], Length(S));
    if ToConsole then Write(S);
  end;

begin
  FillTreeInfo(T, P);                     /// фаза 2
  Lines := TStringList.Create;
  fs := TFileStream.Create(P.RootDir + P.Name + C_StructSuffix, fmCreate);
  try
    RenderTree(T, P, Lines);              /// фаза 3
    W(A('//' + Spaces(78, '=')) + CRLF);
    W(A(PadR('//  Project : ' + P.Name, 79) + '|') + CRLF);
    W(A(PadR('//  Full folder structure (all files)', 79) + '|') + CRLF);
    W(A(PadR('//  Date    : ' + DateTimeToStr(Now), 79) + '|') + CRLF);
    W(A('//' + Spaces(78, '-')) + CRLF);
    W(A('// FileName  #Changed YYYYmmDD-HHMMSS @Created YYYYmmDD-HHMMSS  FileSize  Info |') + CRLF);
    W(A('//' + Spaces(78, '-')) + CRLF);
    for i := 0 to Lines.Count - 1 do W(Lines[i] + CRLF);
    if ToConsole then begin WriteLn; Flush(Output); end;
  finally
    fs.Free;
    Lines.Free;
  end;
end;

end.
