/// Client number dialog with MRU list (shared VCL/LCL)
unit uClientDlg;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    /// 6 Common uses:
    Classes,
    SysUtils,
    Forms,
    StdCtrls,
    Controls,
    ExtCtrls,

    /// 3 Project uses:
    uConsts,
    uToolsStr,
    uClients;

type
    TClientDialog = class
    private
        FForm: TForm;
        FCombo: TComboBox;
        FInfo: TLabel;
        FClients: TClients;
        procedure ComboChange(Sender: TObject);
    public
        constructor Create(AClients: TClients);
        destructor Destroy; override;
        function Execute(out AClientNumber: Integer): Boolean;
    end;

implementation

constructor TClientDialog.Create(AClients: TClients);

    function NewButton(const ACaption: string; ALeft: Integer;
        AModal: Integer): TButton;
    begin
        Result := TButton.Create(FForm);
        Result.Parent := FForm;
        Result.SetBounds(ALeft, 10, 70, 26);
        Result.Caption := ACaption;
        Result.ModalResult := AModal;
    end;

begin
    inherited Create;
    FClients := AClients;
    FForm := TForm.CreateNew(nil);
    FForm.Caption := C_CLIENT;
    FForm.BorderStyle := bsDialog;
    FForm.Position := poScreenCenter;
    FForm.ClientWidth := 384;
    FForm.ClientHeight := 100;
    FCombo := TComboBox.Create(FForm);
    FCombo.Parent := FForm;
    FCombo.SetBounds(12, 12, 200, 24);
    FCombo.Style := csDropDown;
    FCombo.Items.Assign(FClients.Codes);
    FCombo.OnChange := ComboChange;
    FCombo.OnSelect := ComboChange;
    with NewButton('OK', 224, mrOk) do Default := True;
    NewButton('Cancel', 300, mrCancel);
    FInfo := TLabel.Create(FForm);
    FInfo.Parent := FForm;
    FInfo.SetBounds(12, 46, 360, 44);
    FInfo.AutoSize := False;
    FInfo.WordWrap := True;
end;

destructor TClientDialog.Destroy;
begin
    FForm.Free;
    inherited Destroy;
end;

procedure TClientDialog.ComboChange(Sender: TObject);
begin
    FInfo.Caption := FClients.InfoText(LZ(SI0(FCombo.Text),
        C_CLIENT_DIGITS));
end;

function TClientDialog.Execute(out AClientNumber: Integer): Boolean;
begin
    AClientNumber := 0;
    if FCombo.Items.Count > 0 then FCombo.ItemIndex := 0;
    ComboChange(nil);
    Result := FForm.ShowModal = mrOk;
    if Result then AClientNumber := SI0(FCombo.Text);
end;

end.

