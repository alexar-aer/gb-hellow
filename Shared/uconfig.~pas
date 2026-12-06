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
    Windows,

    /// 2 Project uses:
    uConsts,
    uWorkDirs,
    uTypes;

type
    TConfig = class
    private
        FCanvas: TCanvas;
        FLastClientNumber: Int64;
        FDelivery, FFeeComission, FRatePer10000: Int64;
        FFileName, FInfo, FSearchFilter, FStatus: string;
        FWorkRect: TRect;
        FPathBase, FPathComments, FPathImages: string;
        FUseImages, FUseComments: Boolean;
        FCartTotal: TCartTotal;
        FLastInfoTick: Cardinal;
        FRoot, FPathCarts, FPathPrices, FPathLogs, FPathWeb: string;
    public
        constructor Create;

        procedure SetLastInfoTick(NewLastTick: Cardinal; AController:
            Boolean = False);
        procedure SetInfo(const AInfo: string = '';
            AController: Boolean = False);

        property FileName: string read FFileName write FFileName;
        property WorkRect: TRect read FWorkRect write FWorkRect;
        property Canvas: TCanvas read FCanvas write FCanvas;
        property RatePer10000: Int64 read FRatePer10000 write
            FRatePer10000;
        property FeeComission: Int64 read FFeeComission write
            FFeeComission;
        property Delivery: Int64 read FDelivery write FDelivery;
        property Info: string read FInfo;
        property LastInfoTick: Cardinal read FLastInfoTick;
        property Status: string read FStatus write FStatus;
        property SearchFilter: string read FSearchFilter write
            FSearchFilter;
        property Root: string read FRoot;
        property PathBase: string read FPathBase write FPathBase;
        property PathCarts: string read FPathCarts write FPathCarts;
        property PathPrices: string read FPathPrices write
            FPathPrices;
        property PathLogs: string read FPathLogs write FPathLogs;
        property PathWeb: string read FPathWeb write FPathWeb;

        property PathComments: string read FPathComments write
            FPathComments;
        property PathImages: string read FPathImages write
            FPathImages;
        property UseComments: Boolean read FUseComments write
            FUseComments;
        property UseImages: Boolean read FUseImages write FUseImages;
        property CartTotal: TCartTotal read FCartTotal write
            FCartTotal;
        property LastClientNumber: Int64 read FLastClientNumber write
            FLastClientNumber;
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
    FLastClientNumber := 7022786528;
    FRatePer10000 := C_RATE_10000TENGE;
    FFeeComission := C_FEE_COMISSION;
    FDelivery := C_DELIVERY;
    FInfo := '..';
    FLastInfoTick := GetTickCount + 10000; // +10 sec
    FStatus := '...';
    FSearchFilter := '';
    FillChar(FCartTotal, SizeOf(FCartTotal), 0);
    FPathBase := ExtractFilePath(ParamStr(0));
    uWorkDirs.EnsureWorkDirs(FPathBase);
    FRoot := uWorkDirs.WorkRoot;
    FPathImages := uWorkDirs.DirImages;
    FPathComments := uWorkDirs.DirComments;
    FPathCarts := uWorkDirs.DirCarts;
    FPathPrices := uWorkDirs.DirPrices;
    FPathLogs := uWorkDirs.DirLogs;
    FPathWeb := uWorkDirs.DirWeb;
    FUseComments := True;
    FUseImages := True;
    if Debug then begin
        
        if FUseImages then ShowMessage(FPathImages);
        if FUseComments then ShowMessage(FPathComments);
    end;                                //if Debug
end;                                    //Constructor

procedure TConfig.SetInfo(const AInfo: string = '';
    AController: Boolean = False);
begin
    if not AController then FLastInfoTick := GetTickCount + 1000;
    FInfo := AInfo;
end;                                    // proc

procedure TConfig.SetLastInfoTick(NewLastTick: Cardinal; AController:
    Boolean = False);
begin
    if AController then FLastInfoTick := NewLastTick;
end;                                    //proc

initialization
    Config := TConfig.Create;
finalization
    Config.Free;
end.

