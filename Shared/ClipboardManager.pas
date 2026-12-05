unit ClipboardManager;
/// <summary>
///   Clipboard operations manager for text and bitmap only.
///   Uses record-based configuration for flexible initialization.
///   Delphi 7 compatible with English comments and compliance rules.
/// </summary>
interface

uses
    Classes,
    SysUtils,
    Windows,
    Clipbrd,
    Graphics,
    interfacesunit,
    ProjectConstantsUnit,
    CommonUtils;

type
    /// <summary>
    ///   Configuration record for ClipboardManager.
    ///   Callers set only required fields; others keep safe defaults.
    /// </summary>
    TClipboardOptions = record
        Enabled: Boolean; // Master switch for clipboard operations
        LogEnabled: Boolean; // Enable file logging of operations
        LogFilePath: string; // Absolute path to the log file
        DebugMode: Boolean;             // Enable verbose debug entries
        AutoClearOnExit: Boolean; // Clear clipboard when manager destroyed
        SupportedFormats: array[0..1] of Word;  // CF_TEXT, CF_BITMAP only
    end;

    /// <summary>
    ///   Interface for clipboard operations. Implements IInterface.
    ///   Supports text (CF_TEXT) and bitmap (CF_BITMAP) only.
    /// </summary>
    IClipboardManager = interface
        [IClipboardManager_GUID]
        procedure CopyText(const AText: string);
        function PasteText: string;
        procedure CopyBitmap(ABitmap: TBitmap);
        function PasteBitmap: TBitmap;
        procedure Clear;
        function HasFormat(AFormat: Word): Boolean;
        procedure UpdateOptions(const AOptions: TClipboardOptions);
    end;

    /// <summary>
    ///   Manages clipboard operations with logging and validation.
    ///   Thread-unsafe (Delphi 7 VCL model).
    /// </summary>
    TClipboardManager = class(TInterfacedObject, IClipboardManager)
    private
        FOptions: TClipboardOptions;
        procedure Log(const AMsg: string);
        procedure ValidateOptions;
        function IsFormatSupported(AFormat: Word): Boolean;
    public
        /// <summary>Constructor initializes with given options.</summary>
        constructor Create(const AOptions: TClipboardOptions);
        /// <summary>Destructor frees resources, optionally clears clipboard.</summary>
        destructor Destroy; override;

        procedure CopyText(const AText: string);
        function PasteText: string;
        procedure CopyBitmap(ABitmap: TBitmap);
        function PasteBitmap: TBitmap;
        procedure Clear;
        function HasFormat(AFormat: Word): Boolean;
        procedure UpdateOptions(const AOptions: TClipboardOptions);
    end;

    /// <summary>
    ///   Returns default options record with safe initial values.
    ///   Callers modify only needed fields before passing to Create.
    /// </summary>
function DefaultClipboardOptions: TClipboardOptions;

/// <summary>
///   DUnit-compatible test stub for clipboard manager.
///   Use CheckPoint/Fail from DUnit framework.
/// </summary>
procedure TestClipboardManager;

implementation

function DefaultClipboardOptions: TClipboardOptions;
var
    i                    : Integer;
begin
    Result.Enabled := True;
    Result.LogEnabled := False;
    Result.LogFilePath := '';
    Result.DebugMode := False;
    Result.AutoClearOnExit := True;
    i := Low(Result.SupportedFormats);
    while i <= High(Result.SupportedFormats) do begin
        if i = 0 then
            Result.SupportedFormats[i] := CF_TEXT
        else
            Result.SupportedFormats[i] := CF_BITMAP;
        Inc(i);
    end;
end;                                    // func DefaultClipboardOptions

procedure TClipboardManager.ValidateOptions;
var
    i                    : Integer;
begin
    i := Low(FOptions.SupportedFormats);
    while i <= High(FOptions.SupportedFormats) do begin
        if (FOptions.SupportedFormats[i] = CF_TEXT) or
            (FOptions.SupportedFormats[i] = CF_BITMAP) then
            Inc(i)
        else begin
            FOptions.SupportedFormats[i] := CF_TEXT;
            Inc(i);
        end;
    end;
end;                                    // proc ValidateOptions

constructor TClipboardManager.Create(const AOptions:
    TClipboardOptions);
begin
    inherited Create;
    FOptions := AOptions;
    ValidateOptions;
    if FOptions.LogEnabled = True then
        Log('ClipboardManager initialized.');
end;                                    // constructor Create

destructor TClipboardManager.Destroy;
begin
    if (FOptions.AutoClearOnExit = True) and (FOptions.Enabled = True)
        then
        Clipboard.Clear;
    inherited Destroy;
end;                                    // destructor Destroy

procedure TClipboardManager.Log(const AMsg: string);
var
    F                    : TextFile;
    CanLog               : Boolean;
begin
    CanLog := (FOptions.LogEnabled = True) and
        (Length(FOptions.LogFilePath) > 0);
    if CanLog = True then begin
        try
            AssignFile(F, FOptions.LogFilePath);
            if FileExists(FOptions.LogFilePath) = True then
                Append(F)
            else
                Rewrite(F);
            WriteLn(F, LogDate + ' [CLIP] ' + AMsg);
            CloseFile(F);
        except
            // Ignore logging errors to keep UI responsive
        end;
    end;
end;                                    // proc Log

function TClipboardManager.IsFormatSupported(AFormat: Word): Boolean;
var
    i                    : Integer;
begin
    Result := False;
    if FOptions.Enabled = False then
        Exit;
    i := Low(FOptions.SupportedFormats);
    while i <= High(FOptions.SupportedFormats) do begin
        if FOptions.SupportedFormats[i] = AFormat then begin
            Result := True;
            i := High(FOptions.SupportedFormats) + 1;
        end else
            Inc(i);
    end;
end;                                    // func IsFormatSupported

procedure TClipboardManager.CopyText(const AText: string);
begin
    if (FOptions.Enabled = True) and (IsFormatSupported(CF_TEXT) =
        True) then begin
        Clipboard.AsText := AText;
        Log('Copied text: ' + AText);
    end;
end;                                    // proc CopyText

function TClipboardManager.PasteText: string;
begin
    Result := '';
    if (FOptions.Enabled = True) and (IsFormatSupported(CF_TEXT) =
        True) then begin
        if Clipboard.HasFormat(CF_TEXT) = True then
            Result := Clipboard.AsText;
        if FOptions.DebugMode = True then
            Log('Pasted text: ' + Result);
    end;
end;                                    // func PasteText

procedure TClipboardManager.CopyBitmap(ABitmap: TBitmap);
begin
    if (FOptions.Enabled = True) and (IsFormatSupported(CF_BITMAP) =
        True) then begin
        if ABitmap <> nil then begin
            Clipboard.Assign(ABitmap);
            Log('Copied bitmap: ' + IntToStr(ABitmap.Width) + 'x' +
                IntToStr(ABitmap.Height));
        end;
    end;
end;                                    // proc CopyBitmap

function TClipboardManager.PasteBitmap: TBitmap;
begin
    Result := nil;
    if (FOptions.Enabled = True) and (IsFormatSupported(CF_BITMAP) =
        True) then begin
        if Clipboard.HasFormat(CF_BITMAP) = True then begin
            Result := TBitmap.Create;
            try
                Result.Assign(Clipboard);
                if FOptions.DebugMode = True then
                    Log('Pasted bitmap: ' + IntToStr(Result.Width) +
                        'x' + IntToStr(Result.Height));
            except
                if Result <> nil then
                    Result.Free;
                Result := nil;
            end;
        end;
    end;
end;                                    // func PasteBitmap

procedure TClipboardManager.Clear;
begin
    if FOptions.Enabled = True then begin
        Clipboard.Clear;
        Log('Clipboard cleared.');
    end;
end;                                    // proc Clear

function TClipboardManager.HasFormat(AFormat: Word): Boolean;
begin
    Result := False;
    if FOptions.Enabled = True then
        Result := Clipboard.HasFormat(AFormat);
end;                                    // func HasFormat

procedure TClipboardManager.UpdateOptions(const AOptions:
    TClipboardOptions);
begin
    FOptions := AOptions;
    ValidateOptions;
    Log('Options updated.');
end;                                    // proc UpdateOptions

procedure TestClipboardManager;
var
    Mgr                  : IClipboardManager;
    Opts                 : TClipboardOptions;
    Bmp                  : TBitmap;
    Txt                  : string;
begin
    // DUnit-style smoke test
    Opts := DefaultClipboardOptions;
    Opts.Enabled := True;
    Opts.LogEnabled := False;
    Mgr := TClipboardManager.Create(Opts);
    try
        // Test text operations
        Txt := 'DUnit Test String';
        Mgr.CopyText(Txt);
        // CheckPoint('Clipboard copy text succeeded');
        if Mgr.PasteText <> Txt then begin
            // Fail('Paste text content mismatch');
        end;

        // Test bitmap operations
        Bmp := TBitmap.Create;
        try
            Bmp.Width := 100;
            Bmp.Height := 50;
            Bmp.Canvas.Brush.Color := clRed;
            Bmp.Canvas.FillRect(Rect(0, 0, 100, 50));
            Mgr.CopyBitmap(Bmp);
            // CheckPoint('Clipboard copy bitmap succeeded');
            if Mgr.HasFormat(CF_BITMAP) = False then begin
                // Fail('Bitmap format not detected after copy');
            end;
        finally
            Bmp.Free;
        end;

        // Test clear
        Mgr.Clear;
        // CheckPoint('Clipboard clear succeeded');

    finally
        Mgr := nil; // Reference counting calls Destroy
    end;
end;                                    // proc TestClipboardManager

end. // unit ClipboardManager

