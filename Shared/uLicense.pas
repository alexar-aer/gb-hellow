unit uLicense;

interface

uses
  SysUtils, DateUtils, uInterfaces;

type

  /// <summary>
  /// License Manager implementation.
  /// </summary>
  TLicenseManager = class(TInterfacedObject, ILicenseManager)
  private
    FExpirationDate: TDateTime;
    FRutokenCheck: IRutokenCheck;
    FHardwareID: string;
    FValidated: Boolean;
    /// <summary>
    /// Checks if current date is before expiration.
    /// </summary>
    function IsDateValid: Boolean;
    /// <summary>
    /// Validates hardware binding.
    /// </summary>
    function IsHardwareBound: Boolean;
  public
    constructor Create(const RutokenImpl: IRutokenCheck);
    destructor Destroy; override;
    function Validate: Boolean;
    function GetExpirationDate: string;
    procedure ClearLicenseData;
  end;

implementation

constructor TLicenseManager.Create(const RutokenImpl: IRutokenCheck);
begin
  inherited Create;
  FRutokenCheck := RutokenImpl;
  FExpirationDate := IncMonth(Now, 1);
  FValidated := False;
  FHardwareID := C_DEMO_LICENSE;
end;

destructor TLicenseManager.Destroy;
begin
  ClearLicenseData;
  inherited Destroy;
end;

function TLicenseManager.IsDateValid: Boolean;
begin
  Result := False;
  if Now <= FExpirationDate then
    Result := True;
end;

function TLicenseManager.IsHardwareBound: Boolean;
begin
  Result := False;
  if FRutokenCheck <> nil then
  begin
    if FRutokenCheck.IsPresent = True then
    begin
      FHardwareID := FRutokenCheck.GetHardwareID;
      if Length(FHardwareID) > 0 then
        Result := True;
    end;
  end;
end;

function TLicenseManager.Validate: Boolean;
begin
  Result := False;
  if FValidated = True then
  begin
    Result := True;
    Exit;
  end;
  if IsHardwareBound = True then
  begin
    if IsDateValid = True then
    begin
      FValidated := True;
      Result := True;
    end;
  end;
end;

function TLicenseManager.GetExpirationDate: string;
begin
  Result := DateTimeToStr(FExpirationDate);
end;

procedure TLicenseManager.ClearLicenseData;
begin
  FExpirationDate := 0;
  FHardwareID := '';
  FValidated := False;
end;

end.