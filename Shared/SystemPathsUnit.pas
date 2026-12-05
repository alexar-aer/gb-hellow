unit SystemPathsUnit;
/// <summary>
///   System folder paths retrieval for Windows.
///   Uses SHGetFolderPath API for Delphi 7 compatibility.
///   Supports My Documents, My Pictures, and other special folders.
/// </summary>
interface

uses
    Windows,
    ShlObj,      // Для SHGetFolderPath и CSIDL констант
    SysUtils;

const
    /// <summary>CSIDL for "My Documents" folder.</summary>
    CSIDL_MY_DOCUMENTS = CSIDL_PERSONAL;
    /// <summary>CSIDL for "My Pictures" folder.</summary>
    CSIDL_MY_PICTURES = CSIDL_MYPICTURES;
    /// <summary>CSIDL for "Desktop" folder.</summary>
    CSIDL_DESKTOP_FOLDER = CSIDL_DESKTOP;
    /// <summary>CSIDL for "Application Data" folder.</summary>
    CSIDL_APP_DATA = CSIDL_APPDATA;
    /// <summary>CSIDL for "Local Application Data" folder.</summary>
    CSIDL_LOCAL_APP_DATA = CSIDL_LOCAL_APPDATA;

type
    /// <summary>System folder identifier enumeration.</summary>
    TSystemFolder = (
        sfMyDocuments,
        sfMyPictures,
        sfDesktop,
        sfAppData,
        sfLocalAppData,
        sfCommonDocuments,
        sfCommonPictures,
        sfProgramFiles,
        sfWindows,
        sfTemp
    );

/// <summary>
///   Gets path to system folder by CSIDL.
///   Returns empty string on failure.
/// </summary>
function GetSystemFolderPath(CSIDL: Integer): string;

/// <summary>
///   Gets path to system folder by enumeration.
///   Returns empty string on failure.
/// </summary>
function GetSystemFolder(Folder: TSystemFolder): string;

/// <summary>
///   Gets "My Documents" path.
/// </summary>
function GetMyDocumentsPath: string;

/// <summary>
///   Gets "My Pictures" path.
/// </summary>
function GetMyPicturesPath: string;

/// <summary>
///   Gets "Desktop" path.
/// </summary>
function GetDesktopPath: string;

/// <summary>
///   Gets "AppData" path.
/// </summary>
function GetAppDataPath: string;

/// <summary>
///   Gets "Local AppData" path.
/// </summary>
function GetLocalAppDataPath: string;

/// <summary>
///   Gets system Temp folder path.
/// </summary>
function GetTempPath: string;

/// <summary>
///   Ensures folder exists, creates if needed.
///   Returns full path or empty string on failure.
/// </summary>
function EnsureFolderExists(const APath: string): string;

/// <summary>
///   Gets default save path for images.
///   Tries My Pictures, falls back to My Documents.
/// </summary>
function GetDefaultImageSavePath: string;

implementation

function GetSystemFolderPath(CSIDL: Integer): string;
var
    Path: array[0..MAX_PATH] of Char;
begin
    Result := '';
    FillChar(Path, SizeOf(Path), 0);
    if SHGetFolderPath(0, CSIDL, 0, 0, @Path[0]) = S_OK then
        Result := string(Path);
end; // func GetSystemFolderPath

function GetSystemFolder(Folder: TSystemFolder): string;
begin
    case Folder of
        sfMyDocuments:
            Result := GetSystemFolderPath(CSIDL_MY_DOCUMENTS);
        sfMyPictures:
            Result := GetSystemFolderPath(CSIDL_MY_PICTURES);
        sfDesktop:
            Result := GetSystemFolderPath(CSIDL_DESKTOP_FOLDER);
        sfAppData:
            Result := GetSystemFolderPath(CSIDL_APP_DATA);
        sfLocalAppData:
            Result := GetSystemFolderPath(CSIDL_LOCAL_APP_DATA);
        sfCommonDocuments:
            Result := GetSystemFolderPath(CSIDL_COMMON_DOCUMENTS);
        sfCommonPictures:
            Result := GetSystemFolderPath(CSIDL_COMMON_PICTURES);
        sfProgramFiles:
            Result := GetSystemFolderPath(CSIDL_PROGRAM_FILES);
        sfWindows:
            Result := GetSystemFolderPath(CSIDL_WINDOWS);
        sfTemp:
            Result := GetTempPath;
    else
        Result := '';
    end; // case Folder
end; // func GetSystemFolder

function GetMyDocumentsPath: string;
begin
    Result := GetSystemFolderPath(CSIDL_MY_DOCUMENTS);
end; // func GetMyDocumentsPath

function GetMyPicturesPath: string;
begin
    Result := GetSystemFolderPath(CSIDL_MY_PICTURES);
end; // func GetMyPicturesPath

function GetDesktopPath: string;
begin
    Result := GetSystemFolderPath(CSIDL_DESKTOP_FOLDER);
end; // func GetDesktopPath

function GetAppDataPath: string;
begin
    Result := GetSystemFolderPath(CSIDL_APP_DATA);
end; // func GetAppDataPath

function GetLocalAppDataPath: string;
begin
    Result := GetSystemFolderPath(CSIDL_LOCAL_APP_DATA);
end; // func GetLocalAppDataPath

function GetTempPath: string;
var
    Path: array[0..MAX_PATH] of Char;
begin
    FillChar(Path, SizeOf(Path), 0);
    if Windows.GetTempPath(MAX_PATH, @Path[0]) > 0 then
        Result := string(Path)
    else
        Result := '';
end; // func GetTempPath

function EnsureFolderExists(const APath: string): string;
begin
    Result := APath;
    if (Result <> '') and not DirectoryExists(Result) then
    begin
        if not ForceDirectories(Result) then
            Result := '';
    end; // if not DirectoryExists
end; // func EnsureFolderExists

function GetDefaultImageSavePath: string;
begin
    // Try My Pictures first
    Result := GetMyPicturesPath;
    // Fallback to My Documents
    if Result = '' then
        Result := GetMyDocumentsPath;
    // Final fallback to application directory
    if Result = '' then
        Result := ExtractFilePath(ParamStr(0));
    // Ensure folder exists
    Result := EnsureFolderExists(Result);
end; // func GetDefaultImageSavePath

end. // unit SystemPathsUnit