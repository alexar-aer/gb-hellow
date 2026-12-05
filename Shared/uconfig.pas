/// Global config (shared)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uConfig;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    /// 4 Commons uses:
    Types,
    Classes,
    Graphics,
    SysUtils,
    Dialogs,

    /// 2 Project uses:
    uConsts,
    uTypes;

type
    TConfig = class
    private
        FCanvas: TCanvas;
        FDelivery, FFeeComission, FRatePer10000: Integer;
        FFileName, FInfo, FSearchFilter, FStatus: string;
        FWorkRect: TRect;
        FPathBase, FPathComments, FPathImages: string;
        FUseImages, FUseComments: Boolean;
        FCartTotal: TCartTotal;
    public
        constructor Create;
        property FileName: string read FFileName write FFileName;
        property WorkRect: TRect read FWorkRect write FWorkRect;
        property Canvas: TCanvas read FCanvas write FCanvas;
        property RatePer10000: Integer read FRatePer10000 write
            FRatePer10000;
        property FeeComission: Integer read FFeeComission write
            FFeeComission;
        property Delivery: Integer read FDelivery write FDelivery;
        property Info: string read FInfo write FInfo;
        property Status: string read FStatus write FStatus;
        property SearchFilter: string read FSearchFilter write
            FSearchFilter;
        property PathBase: string read FPathBase write FPathBase;
        property PathComments: string read FPathComments write
            FPathComments;
        property PathImages: string read FPathImages write
            FPathImages;
        property UseComments: Boolean read FUseComments write
            FUseComments;
        property UseImages: Boolean read FUseImages write FUseImages;
        property CartTotal: TCartTotal read FCartTotal write
            FCartTotal;
    end;

var
    Config               : TConfig;

implementation

constructor TConfig.Create;
begin
    inherited;
    FFileName := CSV_FILE_NAME;
    FWorkRect := Rect(0, 0, 0, 0);
    FCanvas := nil;
    FRatePer10000 := C_RATE_10000TENGE;
    FFeeComission := C_FEE_COMISSION;
    FDelivery := C_DELIVERY;
    FInfo := '..';
    FStatus := '...';
    FSearchFilter := '';
    FillChar(FCartTotal, SizeOf(FCartTotal), 0);
    FPathBase := ExtractFilePath(ParamStr(0));
    FPathComments := IncludeTrailingPathDelimiter(FPathBase +
        C_FOLDER_COMMENTS);
    FPathImages := IncludeTrailingPathDelimiter(FPathBase +
        C_FOLDER_IMAGES);
    FUseComments := DirectoryExists(FPathComments);
    FUseImages := DirectoryExists(FPathImages);
    if Debug then begin
        if FUseImages then ShowMessage(FPathImages);
        if FUseComments then ShowMessage(FPathComments);
    end;                                //if Debug
end;                                    //Constructor

initialization
    Config := TConfig.Create;
finalization
    Config.Free;
end.

