/// CSV file reader (shared)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uCSVdriver;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    /// 2 Commons uses:
    Classes,
    SysUtils,
    Dialogs,

    /// 7 Project uses:
    uConsts,
    uTypes,
    uToolsNum,
    uToolsStr,
    uToolsSys,
    uConfig,
    uCSVparse;

type
    TCSVReader = class
    private
        FFileName: string;
        FLastModify: TDateTime;
        FMapping: TFieldMapping;
        FFileEnc: TFileEnc;
    public
        constructor Create(const AFileName: string);
        function HasChanged: Boolean;
        function Load(var AProducts: TProductDynArray): Boolean;
        class function DetectEncoding(const AFileName: string):
            TFileEnc;
        property FileName: string read FFileName write FFileName;
        property Mapping: TFieldMapping read FMapping write FMapping;
        property FileEnc: TFileEnc read FFileEnc write FFileEnc;
    end;

implementation

constructor TCSVReader.Create(const AFileName: string);
var
    s                    : string;
begin
    inherited Create;
    FFileName := AFileName;
    s := COL_DEFAULT_MAP;
    ParseMappingString(s, FMapping);    /// default mapping, not all -1
    FFileEnc := feANSI;
    FLastModify := 0;
    if FileExists(FFileName) then begin
        FFileEnc := DetectEncoding(FFileName);
        FLastModify := FileDateToDateTime(FileAge(FFileName));
    end;
end;

class function TCSVReader.DetectEncoding(const AFileName: string):
    TFileEnc;
var
    fs                   : TFileStream;
    buf                  : array[0..8191] of Byte;
    n, i, dosCount, ansiCount: Integer;
begin
    Result := feANSI;
    if not FileExists(AFileName) then Exit;
    fs := TFileStream.Create(AFileName, fmOpenRead or
        fmShareDenyNone);
    try
        n := fs.Read(buf, SizeOf(buf));
        if (n >= 3) and (buf[0] = $EF) and (buf[1] = $BB) and (buf[2]
            = $BF) then begin
            Result := feUTF8;
            Exit;
        end;
        dosCount := 0;
        ansiCount := 0;
        for i := 0 to n - 1 do begin
            if InBound(buf[i], $C0, $FF) then Inc(ansiCount);
            if InBound(buf[i], $80, $AF) or InBound(buf[i], $E0, $EF)
                then Inc(dosCount);
        end;
        if dosCount > ansiCount then Result := feOEM;
    finally
        fs.Free;
    end;
end;

function TCSVReader.HasChanged: Boolean;
var
    f                    : Integer;
    m                    : TDateTime;
begin
    Result := False;
    if FileExists(FFileName) then begin
        f := FileAge(FFileName);
        if f <> -1 then begin
            m := FileDateToDateTime(f);
            if m <> FLastModify then begin
                FLastModify := m;
                Result := True;
            end;
        end;
    end else //if not found, then always "new"
        Result := True;
end;

function TCSVReader.Load(var AProducts: TProductDynArray): Boolean;
var
    sl, cols             : TStringList;
    i, n                 : Integer;
    line                 : string;
    Pr                   : TProduct;
    tmp                  : TProductDynArray;
begin
    Result := False;
    if FileExists(FFileName) then begin
        sl := TStringList.Create;
        cols := TStringList.Create;
        try
            sl.LoadFromFile(FFileName);
            SetLength(tmp, sl.Count);   /// preallocate, trim at end
            n := 0;
            for i := 0 to sl.Count - 1 do begin
                line := Trim(sl[i]);
                if line = '' then Continue;
                if (i = 0) and (FFileEnc = feUTF8) then
                    line := Copy(line, 4, Length(line));  /// strip BOM char
                line := FileLineToUI(line, FFileEnc);
                if Pos(C_CSV_HEADER, line) > 0 then Continue;
                if DEBUG then
                    ShowMessage(C_CSV_HEADER + #13#10 + line);
                cols.Clear;
                Explode(line, cols, CSV_SEPARATOR);
                if cols.Count = 0 then Continue;
                Pr := MapAndCreateProduct(cols, FMapping);
                if Config.UseComments then
                    ExportProductComment(Pr, cols);
                tmp[n] := Pr;
                Inc(n);
            end;
            SetLength(tmp, n);
            if n > 0 then begin
                AProducts := tmp;
                Result := True;
            end;
        finally
            SetLength(tmp, 0);
            cols.Free;
            sl.Free;
        end;
    end;                                //if FileExists
end;                                    //func

end.

