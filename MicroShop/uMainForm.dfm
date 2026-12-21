object MainForm: TMainForm
  Left = 784
  Top = 218
  Width = 758
  Height = 557
  Caption = 'MainForm'
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  KeyPreview = True
  OldCreateOrder = False
  OnCreate = FormCreate
  OnKeyDown = FormKeyDown
  OnKeyPress = FormKeyPress
  OnResize = FormResize
  PixelsPerInch = 96
  TextHeight = 13
  object splLeft: TSplitter
    Left = 185
    Top = 101
    Width = 10
    Height = 356
    Color = clScrollBar
    ParentColor = False
  end
  object splRight: TSplitter
    Left = 547
    Top = 101
    Width = 10
    Height = 356
    Align = alRight
    Color = clScrollBar
    ParentColor = False
  end
  object pnlLeft: TPanel
    Left = 0
    Top = 101
    Width = 185
    Height = 356
    Align = alLeft
    TabOrder = 0
    object splProductTool: TSplitter
      Left = 1
      Top = 181
      Width = 183
      Height = 5
      Cursor = crVSplit
      Align = alTop
      Color = clScrollBar
      ParentColor = False
    end
    object pnlProductTools: TPanel
      Left = 1
      Top = 1
      Width = 183
      Height = 100
      Align = alTop
      TabOrder = 0
      object lblCurrentGroup: TLabel
        Left = 1
        Top = 74
        Width = 181
        Height = 25
        Align = alBottom
        Alignment = taCenter
        AutoSize = False
        Caption = 'GROUP:'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -16
        Font.Name = 'Tahoma'
        Font.Style = [fsBold]
        ParentFont = False
      end
      object chkAllCheck: TCheckBox
        Tag = 2
        Left = 20
        Top = 10
        Width = 120
        Height = 27
        Caption = 'Fold all'
        Checked = True
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -20
        Font.Name = 'Tahoma'
        Font.Style = []
        ParentFont = False
        State = cbChecked
        TabOrder = 0
        OnClick = chkAllCheckClick
      end
      object chkUncheckAll: TCheckBox
        Tag = 1
        Left = 20
        Top = 40
        Width = 120
        Height = 31
        Caption = 'Unfold all'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -20
        Font.Name = 'Tahoma'
        Font.Style = []
        ParentFont = False
        TabOrder = 1
        OnClick = chkUncheckAllClick
      end
    end
    object lbProductList: TListBox
      Left = 1
      Top = 186
      Width = 183
      Height = 169
      Style = lbOwnerDrawFixed
      Align = alClient
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Tahoma'
      Font.Style = []
      ItemHeight = 13
      ParentFont = False
      TabOrder = 1
      OnClick = lbProductListClick
      OnDblClick = lbProductListDblClick
      OnDrawItem = lbProductListDrawItem
    end
    object tvGroups: TTreeView
      Left = 1
      Top = 101
      Width = 183
      Height = 80
      Align = alTop
      HotTrack = True
      Indent = 19
      TabOrder = 2
      OnChange = tvGroupsChange
    end
  end
  object pnlRight: TPanel
    Left = 557
    Top = 101
    Width = 185
    Height = 356
    Align = alRight
    Caption = 'pnlRight'
    TabOrder = 1
    object splClients: TSplitter
      Left = 1
      Top = 181
      Width = 183
      Height = 5
      Cursor = crVSplit
      Align = alTop
      Color = clScrollBar
      ParentColor = False
    end
    object pnlCartTools: TPanel
      Left = 1
      Top = 1
      Width = 183
      Height = 100
      Align = alTop
      TabOrder = 0
      DesignSize = (
        183
        100)
      object lblLink: TLabel
        Left = 1
        Top = 1
        Width = 181
        Height = 30
        Cursor = crHandPoint
        Align = alTop
        Alignment = taRightJustify
        AutoSize = False
        Caption = 'https://kz.amway.com/p/0001'
        Color = clBtnFace
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clHotLight
        Font.Height = -18
        Font.Name = 'Tahoma'
        Font.Style = []
        ParentColor = False
        ParentFont = False
        Layout = tlCenter
        WordWrap = True
        OnClick = lblLinkClick
        OnMouseMove = lblLinkMouseMove
      end
      object lblCurrentCart: TLabel
        Left = 1
        Top = 74
        Width = 181
        Height = 25
        Align = alBottom
        Alignment = taCenter
        AutoSize = False
        Caption = 'CART:'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -16
        Font.Name = 'Tahoma'
        Font.Style = [fsBold]
        ParentFont = False
      end
      object btnSave: TBitBtn
        Left = 0
        Top = 30
        Width = 101
        Height = 41
        Anchors = [akLeft, akTop, akRight]
        Caption = 'SAVE'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -16
        Font.Name = 'Tahoma'
        Font.Style = []
        ModalResult = 1
        ParentFont = False
        TabOrder = 0
        OnClick = btnSaveClick
        Glyph.Data = {
          DE010000424DDE01000000000000760000002800000024000000120000000100
          0400000000006801000000000000000000001000000000000000000000000000
          80000080000000808000800000008000800080800000C0C0C000808080000000
          FF0000FF000000FFFF00FF000000FF00FF00FFFF0000FFFFFF00333333333333
          3333333333333333333333330000333333333333333333333333F33333333333
          00003333344333333333333333388F3333333333000033334224333333333333
          338338F3333333330000333422224333333333333833338F3333333300003342
          222224333333333383333338F3333333000034222A22224333333338F338F333
          8F33333300003222A3A2224333333338F3838F338F33333300003A2A333A2224
          33333338F83338F338F33333000033A33333A222433333338333338F338F3333
          0000333333333A222433333333333338F338F33300003333333333A222433333
          333333338F338F33000033333333333A222433333333333338F338F300003333
          33333333A222433333333333338F338F00003333333333333A22433333333333
          3338F38F000033333333333333A223333333333333338F830000333333333333
          333A333333333333333338330000333333333333333333333333333333333333
          0000}
        NumGlyphs = 2
      end
      object btnClear: TBitBtn
        Left = 110
        Top = 30
        Width = 75
        Height = 41
        Anchors = [akTop, akRight]
        Cancel = True
        Caption = 'CLEAR'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -13
        Font.Name = 'Tahoma'
        Font.Style = []
        ModalResult = 3
        ParentFont = False
        TabOrder = 1
        OnClick = btnClearClick
        Glyph.Data = {
          DE010000424DDE01000000000000760000002800000024000000120000000100
          0400000000006801000000000000000000001000000000000000000000000000
          80000080000000808000800000008000800080800000C0C0C000808080000000
          FF0000FF000000FFFF00FF000000FF00FF00FFFF0000FFFFFF00333333333333
          333333333333333333333333000033338833333333333333333F333333333333
          0000333911833333983333333388F333333F3333000033391118333911833333
          38F38F333F88F33300003339111183911118333338F338F3F8338F3300003333
          911118111118333338F3338F833338F3000033333911111111833333338F3338
          3333F8330000333333911111183333333338F333333F83330000333333311111
          8333333333338F3333383333000033333339111183333333333338F333833333
          00003333339111118333333333333833338F3333000033333911181118333333
          33338333338F333300003333911183911183333333383338F338F33300003333
          9118333911183333338F33838F338F33000033333913333391113333338FF833
          38F338F300003333333333333919333333388333338FFF830000333333333333
          3333333333333333333888330000333333333333333333333333333333333333
          0000}
        NumGlyphs = 2
      end
    end
    object lbCarts: TListBox
      Left = 1
      Top = 186
      Width = 183
      Height = 169
      Align = alClient
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Tahoma'
      Font.Style = []
      ItemHeight = 19
      ParentFont = False
      TabOrder = 1
      OnClick = lbCartsClick
      OnDblClick = lbCartsDblClick
    end
    object tvClients: TTreeView
      Left = 1
      Top = 101
      Width = 183
      Height = 80
      Align = alTop
      HotTrack = True
      Indent = 19
      TabOrder = 2
      OnChange = tvClientsChange
      OnCustomDrawItem = tvClientsCustomDrawItem
      OnDblClick = tvClientsDblClick
    end
  end
  object pnlTop: TPanel
    Left = 0
    Top = 0
    Width = 742
    Height = 101
    Align = alTop
    TabOrder = 2
    object lblInfo: TLabel
      Left = 1
      Top = 51
      Width = 740
      Height = 49
      Align = alClient
      Alignment = taCenter
      AutoSize = False
      Caption = 'NO INFORMATION.'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -20
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
      Layout = tlBottom
      WordWrap = True
      OnDblClick = lblInfoDblClick
    end
    object pnlEdits: TPanel
      Left = 1
      Top = 1
      Width = 740
      Height = 50
      Align = alTop
      TabOrder = 0
      object lblFind: TLabel
        Left = 0
        Top = 0
        Width = 120
        Height = 19
        Alignment = taCenter
        AutoSize = False
        Caption = 'FIND:'
        FocusControl = edtFind
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -16
        Font.Name = 'Tahoma'
        Font.Style = [fsBold]
        ParentFont = False
      end
      object lblRate10000: TLabel
        Left = 140
        Top = 0
        Width = 120
        Height = 19
        Alignment = taCenter
        AutoSize = False
        Caption = 'Rate 10000 tg:'
        FocusControl = edtRate10000
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -16
        Font.Name = 'Tahoma'
        Font.Style = []
        ParentFont = False
      end
      object lblFeePercent: TLabel
        Left = 280
        Top = 0
        Width = 120
        Height = 19
        Alignment = taCenter
        AutoSize = False
        Caption = 'Fee %:'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -16
        Font.Name = 'Tahoma'
        Font.Style = []
        ParentFont = False
      end
      object edtFind: TEdit
        Left = 0
        Top = 20
        Width = 120
        Height = 30
        CharCase = ecUpperCase
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -18
        Font.Name = 'Tahoma'
        Font.Style = []
        ParentFont = False
        TabOrder = 0
        OnChange = edtFindChange
      end
      object edtRate10000: TEdit
        Left = 140
        Top = 20
        Width = 120
        Height = 30
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -18
        Font.Name = 'Tahoma'
        Font.Style = []
        ParentFont = False
        TabOrder = 1
        Text = '2000'
        OnChange = edtRateChange
      end
      object edtFeePercent: TEdit
        Left = 280
        Top = 20
        Width = 120
        Height = 30
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -18
        Font.Name = 'Tahoma'
        Font.Style = []
        ParentFont = False
        TabOrder = 2
        Text = '10 %'
      end
      object lbLog: TListBox
        Left = 410
        Top = 1
        Width = 329
        Height = 48
        Align = alRight
        Anchors = [akLeft, akTop, akRight, akBottom]
        BorderStyle = bsNone
        Ctl3D = False
        ItemHeight = 13
        Items.Strings = (
          '[0000] Starting Logging of app events...'
          '[0001] Welcome!'
          '[0002] Loading...')
        MultiSelect = True
        ParentColor = True
        ParentCtl3D = False
        TabOrder = 3
      end
    end
  end
  object pnlBottom: TPanel
    Left = 0
    Top = 457
    Width = 742
    Height = 61
    Align = alBottom
    TabOrder = 3
    object lblStatus: TLabel
      Left = 1
      Top = 1
      Width = 740
      Height = 59
      Align = alClient
      Alignment = taCenter
      AutoSize = False
      Caption = 'STATUS OK.'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -20
      Font.Name = 'Tahoma'
      Font.Style = []
      ParentFont = False
      Layout = tlCenter
      WordWrap = True
      OnDblClick = lblStatusDblClick
    end
  end
  object pnlCenter: TPanel
    Left = 195
    Top = 101
    Width = 352
    Height = 356
    Align = alClient
    TabOrder = 4
    object pbMain: TPaintBox
      Left = 1
      Top = 1
      Width = 350
      Height = 354
      Align = alClient
      OnClick = pbMainClick
      OnPaint = pbMainPaint
    end
  end
  object Timer1: TTimer
    OnTimer = Timer1Timer
    Left = 440
    Top = 477
  end
end
