unit SystemFoldersUnit;
/// <summary>
///   System folder paths retrieval from Windows Registry.
///   Compatible with Windows 7, 10, 11.
///   Delphi 7 compatible with English comments and compliance rules.
///   Uses WideChar for safe environment variable expansion.
/// </summary>
interface

uses
    Windows, // Required for WideChar and API functions
    Registry,
    SysUtils;

/// <summary>
///   Gets path to user's Pictures folder from Registry.
///   Reads from HKCU\...\Shell Folders or User Shell Folders.
///   Expands environment variables safely using WideChar.
///   Returns empty string on failure.
/// </summary>
function GetUserPicturesFolder: string;
/// <summary>
///   Gets path to user's Documents folder from Registry.
/// </summary>
function GetUserDocumentsFolder: string;
/// <summary>
///   Gets path to user's Desktop folder from Registry.
/// </summary>
function GetUserDesktopFolder: string;
/// <summary>
///   Ensures folder exists, creates if needed.
///   Returns full path or empty string on failure.
/// </summary>
function EnsureFolderExists(const APath: string): string;

implementation

function GetUserPicturesFolder: string;
var
    Reg                  : TRegistry;
    Path                 : string;
    KeyPath              : string;
    TempWidePath         : WideString; // Temporary buffer for API call
    ExpandedLen          : DWORD;
begin
    Result := '';
    Reg := nil;
    try
        Reg := TRegistry.Create(KEY_READ);
        if Reg = nil then
            Exit;
        Reg.RootKey := HKEY_CURRENT_USER;

        // Try User Shell Folders first (supports environment variables)
        KeyPath :=
            'Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders';
        if Reg.OpenKeyReadOnly(KeyPath) then begin
            try
                if Reg.ValueExists('My Pictures') then begin
                    Path := Reg.ReadString('My Pictures');
                    // Expand environment variables safely using WideChar
                    TempWidePath := Path + #0#0;  // Null-terminate for API
                    ExpandedLen :=
                        ExpandEnvironmentStringsW(PWideChar(TempWidePath),
                        nil, 0);
                    if ExpandedLen > 0 then begin
                        SetLength(TempWidePath, ExpandedLen);
                        ExpandEnvironmentStringsW(PWideChar(TempWidePath), PWideChar(TempWidePath), ExpandedLen);
                        Path :=
                            string(WideString(PWideChar(TempWidePath)));                                        // Convert back to string
                    end;
                    Result := IncludeTrailingPathDelimiter(Path);
                end;
            finally
                Reg.CloseKey;
            end;
        end; // if OpenKeyReadOnly User Shell Folders

        // Fallback to Shell Folders if not found
        if Result = '' then begin
            KeyPath :=
                'Software\Microsoft\Windows\CurrentVersion\Explorer\Shell Folders';
            if Reg.OpenKeyReadOnly(KeyPath) then begin
                try
                    if Reg.ValueExists('My Pictures') then begin
                        Path := Reg.ReadString('My Pictures');
                        Result := IncludeTrailingPathDelimiter(Path);
                    end;
                finally
                    Reg.CloseKey;
                end;
            end; // if OpenKeyReadOnly Shell Folders
        end;                            // if Result = ''

        // Final fallback: construct default path
        if Result = '' then begin
            Path := GetEnvironmentVariable('USERPROFILE');
            if Path <> '' then
                Result := IncludeTrailingPathDelimiter(
                    Path + '\Pictures');
        end;                            // if Result = '' fallback
    finally
        if Reg <> nil then
            Reg.Free;
    end;                                // try/finally
end;                                    // func GetUserPicturesFolder

function GetUserDocumentsFolder: string;
var
    Reg                  : TRegistry;
    Path                 : string;
    TempWidePath         : WideString; // Temporary buffer for API call
    ExpandedLen          : DWORD;
begin
    Result := '';
    Reg := nil;
    try
        Reg := TRegistry.Create(KEY_READ);
        if Reg <> nil then begin
            Reg.RootKey := HKEY_CURRENT_USER;

            // Try User Shell Folders
            if Reg.OpenKeyReadOnly(
                'Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders') then
                    begin
                try
                    if Reg.ValueExists('Personal') then begin
                        Path := Reg.ReadString('Personal');
                        // Expand environment variables safely using WideChar
                        TempWidePath := Path + #0#0;  // Null-terminate for API
                        ExpandedLen :=
                            ExpandEnvironmentStringsW(PWideChar(TempWidePath), nil, 0);
                        if ExpandedLen > 0 then begin
                            SetLength(TempWidePath, ExpandedLen);
                            ExpandEnvironmentStringsW(PWideChar(TempWidePath), PWideChar(TempWidePath), ExpandedLen);
                            Path :=
                                string(WideString(PWideChar(TempWidePath)));                                    // Convert back to string
                        end;
                        Result := IncludeTrailingPathDelimiter(Path);
                    end;
                finally
                    Reg.CloseKey;
                end;
            end;                        // if OpenKeyReadOnly

            // Fallback
            if Result = '' then begin
                Path := GetEnvironmentVariable('USERPROFILE');
                if Path <> '' then
                    Result := IncludeTrailingPathDelimiter(
                        Path + '\Documents');
            end;                        // if Result = ''
        end;                            //if Reg <> nil
    finally
        if Reg <> nil then
            Reg.Free;
    end;                                // try/finally
end;                                    // func GetUserDocumentsFolder

function GetUserDesktopFolder: string;
var
    Reg                  : TRegistry;
    Path                 : string;
    TempWidePath         : WideString; // Temporary buffer for API call
    ExpandedLen          : DWORD;
begin
    Result := '';
    Reg := nil;
    try
        Reg := TRegistry.Create(KEY_READ);
        if Reg = nil then
            Exit;
        Reg.RootKey := HKEY_CURRENT_USER;

        // Try User Shell Folders
        if Reg.OpenKeyReadOnly(
            'Software\Microsoft\Windows\CurrentVersion\Explorer\User Shell Folders') then
                begin
            try
                if Reg.ValueExists('Desktop') then begin
                    Path := Reg.ReadString('Desktop');
                    // Expand environment variables safely using WideChar
                    TempWidePath := Path + #0#0;  // Null-terminate for API
                    ExpandedLen :=
                        ExpandEnvironmentStringsW(PWideChar(TempWidePath),
                        nil, 0);
                    if ExpandedLen > 0 then begin
                        SetLength(TempWidePath, ExpandedLen);
                        ExpandEnvironmentStringsW(PWideChar(TempWidePath), PWideChar(TempWidePath), ExpandedLen);
                        Path :=
                            string(WideString(PWideChar(TempWidePath)));                                        // Convert back to string
                    end;
                    Result := IncludeTrailingPathDelimiter(Path);
                end;
            finally
                Reg.CloseKey;
            end;
        end;                            // if OpenKeyReadOnly

        // Fallback
        if Result = '' then begin
            Path := GetEnvironmentVariable('USERPROFILE');
            if Path <> '' then
                Result := IncludeTrailingPathDelimiter(
                    Path + '\Desktop');
        end;                            // if Result = ''
    finally
        if Reg <> nil then
            Reg.Free;
    end;                                // try/finally
end;                                    // func GetUserDesktopFolder

function EnsureFolderExists(const APath: string): string;
begin
    Result := APath;
    if (Result <> '') and not DirectoryExists(Result) then begin
        if not ForceDirectories(Result) then
            Result := '';
    end;                                // if not DirectoryExists
end;                                    // func EnsureFolderExists

end. // unit SystemFoldersUnit

