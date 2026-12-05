unit InterfacesUnit;

interface

uses
    Classes,
    Graphics,
    Types,
    TypesUnit;

const
    /// <summary>GUID for INode base-data-type.</summary>
    INode_GUID      = '{BED0A20E-60AA-421B-AB38-FFC55F3CE9F5}';
    /// <summary>GUID for IPointTransformer transform Virtual/Screen, Shift, Transpose, Zoom, Rotate.</summary>
    IPointTransformer_GUID = '{5A2D2EBC-A0A1-48DA-A4CE-2379F3AD4298}';
    /// <summary>GUID for IDrawer TCanvas drawings.</summary>
    IDrawer_GUID    = '{A8E9C497-FC8E-4207-BD4C-59AB53A62CFF}';
    /// <summary>GUID for IConfig global info-container.</summary>
    IConfig_GUID    = '{A1294701-0EFF-4E3A-8E4D-D27341958687}';
    /// <summary>GUID for ILogger strings logging in files.</summary>
    ILogger_GUID    = '{A1B2C3D4-E5F6-7890-ABCD-EF1234567890}';
    /// <summary>GUID for Interface for license validation. </summary>
    ILicenseManager_GUID = '{ED00E96F-C6D5-4D84-BF40-1DC356A59655}';
    /// <summary> Interface for encryption operations. </summary>
    ICryptoManager_GUID = '{8CF556CE-7308-4B11-87C1-392728339836}';
    /// <summary> Interface for Rutoken check </summary>
    IRutokenCheck_GUID = '{348ED046-B038-41B3-9FD1-49C916E68C2E}';
    /// IRainbowDrawer GUID for gradient rendering and color lookup.
    IRainbowDrawer_GUID = '{8592CBD7-70E9-445D-A34C-167C450CFA6F}';
    /// <summary> Interface for mouse coords operations </summary>
    IMouseSnap_GUID = '{57D25B3A-9944-4ADB-AC28-1906129CA3B6}';
    /// <summary> Interface for TPoint-data operations </summary>
    IBucketGrid_GUID = '{E93AEF65-BA8A-4F88-820E-D0D1B6173F1B}';
    /// <summary> Interface for dynamic array operations </summary>
    IMassive_GUID   = '{5AC334BC-3BB1-4425-B9F9-3471D370D227}';
    /// <summary> Interface for Clipboard management </summary>
    IClipboardManager_GUID = '{FD05DBA0-B239-44D3-B452-E1059C842CDC}';
    /// <summary> Interface for YAML-config files </summary>
    IYAMLData_GUID  = '{2F19A29A-DABC-4364-9E3C-2EB5EEAD3377}';

type
    /// <summary>
    ///   Interface for point transformations.
    /// </summary>

    { IPointTransformer }

    IPointTransformer = interface
    [IPointTransformer_GUID]
        function GetDrawRect: TRect;
        function GetOrigin: TPoint;
        function GetViewRect: TRect;
        procedure SetOrigin(const Value: TPoint);
        procedure SetViewRect(const Value: TRect);
        procedure SetDrawRect(const Value: TRect);
        function VirtualToScreen(const APoint: TPoint): TPoint;
        function ScreenToVirtual(const APoint: TPoint): TPoint;
        function PointVisible(const APoint: TPoint): boolean;
        property Origin: TPoint read GetOrigin write SetOrigin;
        property ViewRect: TRect read GetViewRect write SetViewRect;
        property DrawRect: TRect read GetDrawRect write SetDrawRect;

    end;
    /// <summary>
    ///   Interface for Node management.
    /// </summary>

    { INode }

    INode = interface
    [INode_GUID]
        function GetCount: integer;
        function Add(APoint: TPoint): TNodeIndex;
        function Delete(const AIndex: TNodeIndex): boolean;
        function GetNode(AIndex: TNodeIndex): PScreenPoint;
        procedure SetNode(AIndex: TNodeIndex; const Value: PScreenPoint);
        function NearPointIndex(const APoint: TPoint;
            PointThresholdSquare: integer): TNodeIndex;
        function HandleIndex(AHandle: TScreenPointHandle = -1): TNodeIndex;
        function GetCurrentHandle: TScreenPointHandle;
        function GetCurrentIndex: TNodeIndex;
        procedure SetState(const AIndex: TNodeIndex;
            const AValue: TScreenPointState);
        procedure Draw;
        property Nodes[AIndex: TNodeIndex]: PScreenPoint read GetNode write SetNode;
            default;
        property Count: integer read GetCount;
        property CurrentHandle: TScreenPointHandle read GetCurrentHandle;
        property CurrentIndex: TNodeIndex read GetCurrentIndex;
    end;

    /// <summary>
    ///   Interface for drawing operations.
    /// </summary>
    IDrawer = interface
    [IDrawer_GUID]
        procedure DrawLine(ACanvas: TCanvas; X1, Y1, X2, Y2: integer;
            AColor: TColor = C_Color_Default; AWidth: integer = 1);
        procedure DrawCircle(ACanvas: TCanvas; const APoint: TPoint;
            AColor: TColor = C_Color_Default; AWidth: integer = 1);
        procedure DrawGrid(ACanvas: TCanvas; const ARect: TRect;
            const AOrigin: TPoint; AGridStep: TPoint);
        procedure DrawRuler(ACanvas: TCanvas; const ARect: TRect;
            AHorizontal: boolean; AOffset: integer = 0);
        procedure DrawMouse(ACanvas: TCanvas; const AMouse: TPoint;
            AColor: TColor = C_Color_Cursor);
        procedure Clear(ACanvas: TCanvas; AColor: TColor);
        procedure Flush(ACanvas: TCanvas);
    end;

    /// <summary>
    ///   Interface for configuration management.
    /// </summary>
    IConfig = interface
    [IConfig_GUID]
        function GetGlobalState: TGlobalState;
        procedure SetGlobalState(const Value: TGlobalState);
        function GetMouse: TPoint;
        procedure SetMouse(const Value: TPoint);
        function GetNodes: INode;
        function Status: string;
        function GetCanvas: TCanvas;
        function GetDrawer: IDrawer;
        procedure MouseMove(X, Y: integer; Shift: TShiftState);
        procedure MouseDown(X, Y: integer; Shift: TShiftState);
        procedure MouseUp(X, Y: integer; Shift: TShiftState);
        procedure MouseClick;
        procedure DoRedraw;
        property Canvas: TCanvas read GetCanvas;
        property Drawer: IDrawer read GetDrawer;
    end;

        { ILogger }
        /// <summary>
        /// Interface for logging operations.
        /// Supports verbose and standard modes.
        /// Updated interfaces with security clearing and buffer encryption.
        /// </summary>
    ILogger = interface
    [ILogger_GUID]
        /// <summary>
        /// Writes a message to the log file if enabled.
        /// </summary>
        procedure Log(const Msg: string; const Level: integer = 0);
        /// <summary>
        /// Writes a debug message if verbose mode is active.
        /// </summary>
        procedure Debug(const Msg: string);
        /// <summary>
        /// Returns true if logging is enabled.
        /// </summary>
        function IsEnabled: boolean;
        /// <summary>
        /// Securely clears sensitive log data from memory.
        /// </summary>
        procedure ClearSensitiveData;
        /// <summary>
        /// Clears cached Log-lines (last messages from last FlushLogs).
        /// </summary>
        procedure ClearLogStrings;
        function GetLogLevel: integer;
        function GetDebugFileName: string;
        function GetLogFileName: string;
        // standart operation
        procedure Info(const Msg: string); // verbose infomation

        procedure Flush; // Immediate drop log and debug strings
        procedure BackupLogs(BackupFolder: string = ''); // ZIP-logs
        procedure SetLogLevel(AValue: integer);
        procedure SetDebugFileName(AValue: string);
        procedure SetLogFileName(AValue: string);
        function GetDebugStrings: string;
        function GetLogStrings: string;
        function IsDebug: boolean;
        function IsVerbose: boolean;
        procedure SetEnabled(const AEnabled: boolean);
        procedure SetDebugMode(const AEnabled: boolean);
        procedure SetVerbose(const AEnabled: boolean);
        //truncate old data
        procedure TruncateLogs(TruncateMode: TTruncateMode = tmTodayOnly);

        property Enabled: boolean read IsEnabled write SetEnabled;
        property DebugMode: boolean read IsDebug write SetDebugMode;
        property Verbose: boolean read IsVerbose write SetVerbose;
        property LogLevel: integer read GetLogLevel write SetLogLevel;
        property LogFileName: string read GetLogFileName write SetLogFileName;
        property DebugFileName: string read GetDebugFileName write SetDebugFileName;
        property LogStrings: string read GetLogStrings;
        property DebugStrings: string read GetDebugStrings;
    end;

        /// <summary>Interface for license validation and Rutoken check. </summary>
    ILicenseManager = interface
    [ILicenseManager_GUID]
        /// <summary> Validates current license status and Rutoken presence. </summary>
        function Validate: boolean;
        /// <summary>Returns expiration date as string. </summary>
        function GetExpirationDate: string;
        /// <summary> Clears license data from memory securely. </summary>
        procedure ClearLicenseData;
    end;

        /// <summary> Interface for encryption operations. </summary>
    ICryptoManager = interface
    [ICryptoManager_GUID]
        /// <summary>
        /// Encrypts data stream for transmission.
        /// </summary>
        function EncryptData(const Data: string): string;
        /// <summary>
        /// Encrypts data using buffer for better performance.
        /// </summary>
        function EncryptBuffer(const Buffer: string; Len: integer): string;
    end;

    /// <summary>
    /// Mock Rutoken check interface for dependency injection.
    /// </summary>
    IRutokenCheck = interface
    [IRutokenCheck_GUID]
        function IsPresent: boolean;
        function GetHardwareID: string;
    end;

        /// IRainbowDrawer interface for gradient rendering and color lookup.
    IRainbowDrawer = interface(IInterface)
    [IRainbowDrawer_GUID]
        /// Renders horizontal rainbow gradient using pre-calculated colors.
        procedure Draw(Canvas: TCanvas; const ARect: TRect);
        /// Resizes rainbow array to fit new rectangle dimensions.
        procedure GenerateRainbowArray(const ARect: TRect);
        /// Returns color at specified index from pre-calculated rainbow array.
        function GetColor(AIndex: integer): TColor;
        /// Returns length of rainbow array.
        function GetRainbowWidth: integer;
    end;

        /// <summary>
        ///   Interface for custom snapping callback.
        ///   Implement to provide custom coordinate correction.
        /// </summary>
    IMouseSnapCallback = interface
    [IMouseSnap_GUID]
        /// <summary>
        ///   Corrects mouse coordinates.
        ///   Returns modified point.
        /// </summary>
        function ModeToStr(AMode: TSnapMode): string;
        function SnapCoordinates(const APoint: TPoint): TPoint;
        procedure SetStartPoint(AStartPoint: TPoint);
        function GetStartPoint: TPoint;
        property StartPoint: TPoint read GetStartPoint write SetStartPoint;
    end;

    /// <summary>
    ///   Interface for spatial bucket operations.
    /// </summary>
    IBucketGrid = interface
    [IBucketGrid_GUID]
        function GetBucketCount: integer;
        function GetBucketSize: integer;
        procedure SetBucketSize(AValue: integer);

        function AddPoint(const APoint: TScreenPoint): boolean;
        function RemovePoint(const APoint: TScreenPoint): boolean;

        procedure UpdateStart;
        procedure UpdateEnd;
        function UpdatePoint(const APoint: TScreenPoint): boolean;

        function QueryNear(const ACenter: TPoint;
            const ARadius: integer): THandleArray;
        function QueryRect(const ARect: TRect): THandleArray;

        function SerializePoint(const APoint: TScreenPoint): string;
        function GetBucketString(const ABuckets: THandleArray): string;

        procedure Clear;
        procedure Rebuild;

        property BucketCount: integer read GetBucketCount;
        property BucketSize: integer read GetBucketSize write SetBucketSize;
    end;

    /// <summary>
    ///   Generic interface for dynamic array operations.
    ///   Type-agnostic with callback-based processing.
    /// </summary>
    IMassive = interface
    [IMassive_GUID]
        function GetCount: integer;
        function GetItem(AIndex: integer): Pointer;
        procedure SetItem(AIndex: integer; AValue: Pointer);

        function InIndex(AIndex: integer): boolean;
        function Add(AValue: Pointer): integer;
        function Insert(AIndex: integer; AValue: Pointer): boolean;
        function Delete(AIndex: integer): boolean;

        procedure ForEach(ACallback: TCallbackForEach);
        procedure Sort(ACompare: TCallbackCompare);
        function Exchange(AIndex1, AIndex2: integer): boolean;
        function Copy(AIndex: integer): IMassive;
        function Extract(AStartIndex, AEndIndex: integer): IMassive;

        function Serialize(ACallback: TCallbackToString;
            ASeparator: string = ','): string;
        function Deserialize(const AStr: string; ASeparator: string;
            ACallbackCreate: TCallbackCreateElement): boolean;

        procedure Clear;
        property Count: integer read GetCount;
        property Items[AIndex: integer]: Pointer read GetItem write SetItem;
    end;

var
    IMainApplicationPath: string;
    IMainApplicationExeNameWithOutExt: string;
    Config: IConfig;

implementation

end.
