/// INI-files helper
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//                                                                    //
//      ProjectShop v. 2026.12.05   Shared                            //
//                                                                    //
//      Copyright (C) 2026 Home Computres Inc.                        //
//                                                                    //
//      96 lines, _5 procs, _1 consts, _0 types, _0 globals,          //
//       _5 uses.                                                     //
//                                                                    //
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uIni;

{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}

interface

uses
    /// 2 Common uses:
    SysUtils,
    IniFiles,

    /// 3 Project uses:
    uConsts,
    uToolsStr,
    uConfig;

const
    C_INI_FILE           = 'goods.ini';

function IniPath: string;               // Путь к goods.ini рядом с exe

/// goods_<ClientNumber>.csv — индивидуальный прайс
function ClientGoodsPath(const AClient: Int64): string;

/// Загрузка из ini в Config; отсутствующий файл заполняется uConsts
procedure LoadIni(const AFileName: string = '');

/// Сохранение Config в ini
procedure SaveIni(const AFileName: string = '');

implementation

/// Разрешение относительного пути внутри ini против базы exe

function FullPath(const AValue: string): string;
begin
    if (Pos(':', AValue) > 0) or (Copy(AValue, 1, 2) = '\\') then
        Result := AValue
    else
        Result := Config.PathBase + AValue;
end;                                    //func

function IniPath: string;
begin
    Result := Config.PathBase + C_INI_FILE;
end;                                    //func

function ClientGoodsPath(const AClient: Int64): string;
begin
    /// дефолт берём из Config.FileName, чтобы goods_7022786528.csv
    /// совпадал с базовым прайсом независимо от его имени
    Result := Config.PathPrices +
        ChangeFileExt(ExtractFileName(Config.FileName), '') + '_' +
        LZ(AClient, C_CLIENT_DIGITS) + '.csv';
end;                                    //func

procedure SaveIni(const AFileName: string);
var
    fn                   : string;
    ini                  : TIniFile;
begin
    fn := AFileName;
    if fn = '' then fn := IniPath;
    ini := TIniFile.Create(fn);
    try
        ini.WriteInteger('Rate', 'RatePer10000', Config.RatePer10000);
        ini.WriteInteger('Rate', 'FeeComission', Config.FeeComission);
        ini.WriteInteger('Rate', 'Delivery', Config.Delivery);
        ini.WriteString('Files', 'Goods', Config.FileName);
        ini.WriteString('Paths', 'Images', C_FOLDER_IMAGES);
        ini.WriteString('Paths', 'Comments', C_FOLDER_COMMENTS);
    finally
        ini.Free;
    end;                                //try ini
end;                                    //proc

procedure LoadIni(const AFileName: string);
var
    fn                   : string;
    ini                  : TIniFile;
begin
    fn := AFileName;
    if fn = '' then fn := IniPath;
    if not FileExists(fn) then SaveIni(fn); /// создаём дефолтный
    ini := TIniFile.Create(fn);
    try
        Config.RatePer10000 := ini.ReadInteger('Rate', 'RatePer10000',
            C_RATE_10000TENGE);
        Config.FeeComission := ini.ReadInteger('Rate', 'FeeComission',
            C_FEE_COMISSION);
        Config.Delivery := ini.ReadInteger('Rate', 'Delivery',
            C_DELIVERY);
        Config.FileName := ini.ReadString('Files', 'Goods',
            CSV_FILE_NAME);
        Config.PathImages := IncludeTrailingPathDelimiter(
            FullPath(ini.ReadString('Paths', 'Images',
            C_FOLDER_IMAGES)));
        Config.PathComments := IncludeTrailingPathDelimiter(
            FullPath(ini.ReadString('Paths', 'Comments',
            C_FOLDER_COMMENTS)));
        Config.UseImages := DirectoryExists(Config.PathImages);
        Config.UseComments := DirectoryExists(Config.PathComments);
    finally
        ini.Free;
    end;                                //try ini
end;                                    //proc

end.

