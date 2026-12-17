unit uShopMainForm;

interface

uses
    Windows,
    Messages,
    SysUtils,
    Variants,
    Classes,
    Graphics,
    Controls,
    Forms,
    Dialogs,
    ExtCtrls,
    StdCtrls;

type
    TShopMainForm = class(TForm)
        pnlTop: TPanel;
        pnlBottom: TPanel;
        pnlMiddle: TPanel;
        pnlLeft: TPanel;
        pnlRight: TPanel;
        splLeft: TSplitter;
        splRight: TSplitter;
        splTop: TSplitter;
        splBottom: TSplitter;
        pnlMain: TPanel;
        pnlLeftTool: TPanel;
        pnlRightTool: TPanel;
        lbLeft: TListBox;
        lbRight: TListBox;
        lbledtFind: TLabeledEdit;
        lbledtRate10000: TLabeledEdit;
        lbledtPercentFee: TLabeledEdit;
        lbledtDeliveryKg: TLabeledEdit;
        lblStatus: TLabel;
        lblInfo: TLabel;
        pbMain: TPaintBox;
    Timer1: TTimer;
        procedure pnlMiddleResize(Sender: TObject);
        procedure FormKeyPress(Sender: TObject; var Key: Char);
    private
        { Private declarations }
    public
        { Public declarations }
    end;

var
    ShopMainForm         : TShopMainForm;

implementation

{$R *.dfm}

procedure TShopMainForm.pnlMiddleResize(Sender: TObject);
var
    W                    : Integer;
begin
    W := pnlMiddle.ClientWidth div 4;
    pnlLeft.Width := W;
    pnlRight.Width := W;
    pnlMain.Width := W * 2;
end;

procedure TShopMainForm.FormKeyPress(Sender: TObject; var Key: Char);
begin
    if Key = #27 then Close;
end;

end.

