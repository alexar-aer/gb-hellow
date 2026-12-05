/// Tree info (deep phase) + rendering from memory (shared)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uFileTree;
{$IFDEF FPC}
{$MODE objfpc}{$H+}
{$WARN 5091 OFF} //Warning of no intialized vars.
{$ENDIF}
interface

uses
    Classes,
    SysUtils,
    uSrcTypes,
    uSrcConsts,
    uSrcTools,
    uEncoding,
    uProgress,
    uFileScan;

function HumanSize(const ASize: int64): string;
function IsTextName(const Name: string): boolean;
function FirstTextLine(const Path: string): string;
function StatsLine(const F: TSourceFile): string;
function TotalLine(const P: TProject): string;
procedure FillTreeInfo(var T: TFileTree; const P: TProject);
procedure RenderTree(const T: TFileTree; const P: TProject; Lines:
    TStringList);

implementation

const
    C_Suf                : array[0..4] of string =
        ('Байт ', 'Кбайт', 'МБ   ', 'ГБ   ', 'ТБ   ');

var
    C_SufA               : array[0..4] of string; /// уже в CP1251

function HumanSize(const ASize: int64): string;
var
    v                    : double;
    idx                  : integer;
begin
    v := ASize;
    idx := 0;
    while (v >= 1024) and (idx < 4) do begin
        v := v / 1024;
        Inc(idx);
    end;
    if idx = 0 then Result := IntToStr(ASize) + ' ' + C_SufA[0]
    else
        Result := Format('%.2f', [v]) + ' ' + C_SufA[idx];
end;

function IsTextName(const Name: string): boolean;
var
    base, ext            : string;
    p                    : integer;
begin
    base := Name;
    p := Pos(';', base); /// backup-копии: file.pas;1
    if p > 0 then base := Copy(base, 1, p - 1);
    ext := LowerCase(ExtractFileExt(base));
    Result := (ext <> '') and (Pos(ext + '.', C_TextExts) > 0);
end;

function FirstTextLine(const Path: string): string;
var
    fs                   : TFileStream;
    buf                  : TByteArray;
    n, i, j, loss        : integer;
    s, line              : string;
    enc                  : TEncKind;
begin
    Result := '';
    if not FileExists(Path) then Exit;
    fs := TFileStream.Create(Path, fmOpenRead or fmShareDenyWrite);
    try
        SetLength(buf, 512); /// первой строки хватает
        n := fs.Read(buf[0], 512);
        SetLength(buf, n);
    finally
        fs.Free;
    end;
    if n = 0 then Exit;
    for i := 0 to n - 1 do
        if buf[i] = 0 then Exit;        /// NUL -> бинарный
    enc := DetectEncoding(buf);
    s := ToCP1251(buf, enc, loss);
    i := 1;
    while (i <= Length(s)) and (s[i] in [#10, #13]) do Inc(i);
    j := i;
    while (j <= Length(s)) and not (s[j] in [#10, #13]) do Inc(j);
    line := Trim(Copy(s, i, j - i));
    if Length(line) > C_FirstLineMax then
        line := Copy(line, 1, C_FirstLineMax) + '...';
    Result := line;
end;

function StatsLine(const F: TSourceFile): string;
begin
    Result :=
        Format('lines=%d code=%d procs=%d consts=%d types=%d globals=%d uses=%d',
        [F.Stats.Lines, F.Stats.Code, F.Stats.Procs, F.Stats.Consts,
        F.Stats.Types, F.Stats.Globals, F.Stats.Useses]);
end;

function TotalLine(const P: TProject): string;
var
    T                    : TFileStats;
    i                    : integer;
begin
    FillChar(T, SizeOf(T), 0);
    for i := 0 to High(P.Files) do begin
        if (P.Files[i].Kind <> '.pas') and (P.Files[i].Kind <> '.inc')
            and
            (P.Files[i].Kind <> '.dpr') and (P.Files[i].Kind <> '.lpr')
                then Continue;
        Inc(T.Lines, P.Files[i].Stats.Lines);
        Inc(T.Code, P.Files[i].Stats.Code);
        Inc(T.Procs, P.Files[i].Stats.Procs);
        Inc(T.Consts, P.Files[i].Stats.Consts);
        Inc(T.Types, P.Files[i].Stats.Types);
        Inc(T.Globals, P.Files[i].Stats.Globals);
        Inc(T.Useses, P.Files[i].Stats.Useses);
        Inc(T.Comments, P.Files[i].Stats.Comments);
        Inc(T.Blank, P.Files[i].Stats.Blank);
    end;
    //Dec(T.Lines, T.Comments);
    Result := Format(
        'TOTAL %s: files=%d lines=%d code=%d procs=%d consts=%d types=%d globals=%d uses=%d comment=%d blank=%d',
        [P.Name, Length(P.Files), T.Lines, T.Code, T.Procs, T.Consts,
        T.Types, T.Globals, T.Useses, T.Comments, T.Blank]);
end;

/// ФАЗА 2: глубокое чтение содержимого (индекс вместо линейного поиска)

procedure FillTreeInfo(var T: TFileTree; const P: TProject);
var
    Idx                  : TStringList;
    i, k                 : integer;
begin
{$IFDEF FPC}
    Idx := TStringList.Create;
    try
        Idx.Sorted := True;
        Idx.CaseSensitive := False;
        Idx.Duplicates := dupIgnore;
        for i := 0 to High(P.Files) do
            Idx.AddObject(LowerCase(P.Files[i].AbsPath),
                TObject(PtrInt(i)));
        for i := 0 to T.Count - 1 do begin
            if T.Nodes[i].Kind <> nkFile then Continue;
            T.Nodes[i].FileIdx := -1;
            if Idx.Find(LowerCase(T.Nodes[i].Path), k) then begin
                T.Nodes[i].FileIdx := PtrInt(Idx.Objects[k]);
                T.Nodes[i].Info :=
                    StatsLine(P.Files[T.Nodes[i].FileIdx]);
                T.Nodes[i].Checked := True;
                Continue;
            end;
            if T.Nodes[i].Checked then Continue;
            if IsTextName(T.Nodes[i].Name) then begin
                Progress('info', T.Nodes[i].Name,
                    HumanSize(T.Nodes[i].Size));
                T.Nodes[i].Info := FirstTextLine(T.Nodes[i].Path);
            end;
            T.Nodes[i].Checked := True;
        end;
    finally
        Idx.Free;
    end;
{$ENDIF}
end;

procedure RenderTree(const T: TFileTree; const P: TProject; Lines:
    TStringList);

    procedure Emit(Idx: integer; const Prefix: string);
    var
        j, a, b          : integer;
        sym, pre         : string;
    begin
        a := T.Nodes[Idx].KidStart;
        b := T.Nodes[Idx].KidEnd;
        for j := a to b do begin
            if j = b then sym := C_TreeLast
            else
                sym := C_TreeMid;
            if T.Nodes[j].Kind = nkDir then begin
                Lines.Add(Prefix + sym + T.Nodes[j].Name + DirSep);
                if j = b then pre := Prefix + C_TreeSpace
                else
                    pre := Prefix + C_TreeVert;
                Emit(j, pre);
            end else
                Lines.Add(Prefix + sym + PadR(T.Nodes[j].Name,
                    C_PadWidth -
                    Length(Prefix + sym)) + ' #' +
                    FormatDateTime('yyyymmdd-hhnnss',
                    T.Nodes[j].MTime) + ' @' +
                    FormatDateTime('yyyymmdd-hhnnss',
                    T.Nodes[j].CTime) + SPC +
                    PadL(HumanSize(T.Nodes[j].Size), 15) +
                    SPC + T.Nodes[j].Info);
        end;
    end;

    /// ФАЗА 3: только память, ни одного обращения к диску
var
    i                    : integer;
    m, c                 : TDateTime;
    sz                   : int64;
begin
    /// файлы вне Root — в конце, без структуры их папок
    for i := 0 to High(P.Files) do
        if not SameText(Copy(P.Files[i].AbsPath, 1, Length(T.Root)),
            T.Root) then begin
            FileInfo(P.Files[i].AbsPath, m, c, sz);
            Lines.Add(C_TreeLast + PadR(P.Files[i].RelPath, C_PadWidth)
                +
                ' #' + FormatDateTime('yyyymmdd-hhnnss', m) + ' @' +
                FormatDateTime('yyyymmdd-hhnnss', c) + SPC +
                PadL(HumanSize(sz), 15) +
                SPC + StatsLine(P.Files[i]));
        end;
    Lines.Add('//' + Spaces(78, '='));
    Lines.Add(T.Root);
    if T.Count > 0 then Emit(0, '');
    Lines.Add('//' + Spaces(78, '='));
    Lines.Add('// ' + TotalLine(P));
end;

var
    i                    : integer;

initialization
    for i := 0 to 4 do C_SufA[i] := AnsiOut(C_Suf[i]);
end.

