unit uSrcTypes;
{$IFDEF FPC}
{$MODE objfpc}{$H+}
{$WARN 5091 OFF} //Warning of no intialized vars.
{$ENDIF}

interface

uses
    Classes,
    SysUtils,
    uDict;

type
    TEncKind = (ekASCII, ekANSI1251, ekOEM866, ekUTF8, ekUTF8BOM,
        ekUTF16LE, ekUTF16BE);
    TIntDynArray = array of integer;
    TByteArray = array of byte;
    TStringArray = array of string;

    TFileStats = record
        Lines, Blank, Comments, Code: integer;
        Procs, Consts, Types, Globals, Useses: integer;
    end;

    TSourceFile = record
        AbsPath, RelPath, Kind: string;
        Enc: TEncKind;
        Text: string;                   /// уже в CP1251
        Losses: integer;
        External: boolean;              //File in Shared
        Stats: TFileStats;
    end;
    TSourceFileArray = array of TSourceFile;

    TProject = record
        Name, RootDir, MainFile: string;
        SearchDirs: TStringArray;
        Files: TSourceFileArray;
        Dict: TDictNode;                // project file-node
        UsesProj: TDictNode;            // project uses
    end;

function EncName(E: TEncKind): string;

implementation

function EncName(E: TEncKind): string;
begin
    case E of
        ekASCII: Result := 'ASCII';
        ekANSI1251: Result := 'ANSI-1251';
        ekOEM866: Result := 'OEM-866';
        ekUTF8: Result := 'UTF-8';
        ekUTF8BOM: Result := 'UTF-8 BOM';
        ekUTF16LE: Result := 'UTF-16LE';
        ekUTF16BE: Result := 'UTF-16BE';
    else
        Result := '?';
    end;
end;

end.

