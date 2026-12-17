object ShopMainForm: TShopMainForm
  Left = 855
  Top = 228
  Width = 600
  Height = 459
  Caption = 'ShopMainForm'
  Color = clWindowFrame
  Constraints.MinWidth = 600
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  KeyPreview = True
  OldCreateOrder = False
  OnKeyPress = FormKeyPress
  PixelsPerInch = 96
  TextHeight = 13
  object splTop: TSplitter
    Left = 0
    Top = 101
    Width = 584
    Height = 10
    Cursor = crVSplit
    Align = alTop
    Color = clBtnShadow
    ParentColor = False
  end
  object splBottom: TSplitter
    Left = 0
    Top = 369
    Width = 584
    Height = 10
    Cursor = crVSplit
    Align = alBottom
    Color = clBtnShadow
    ParentColor = False
  end
  object pnlTop: TPanel
    Left = 0
    Top = 0
    Width = 584
    Height = 101
    Align = alTop
    Constraints.MinHeight = 100
    ParentColor = True
    TabOrder = 0
    DesignSize = (
      584
      101)
    object lblStatus: TLabel
      Left = 430
      Top = 10
      Width = 150
      Height = 51
      Alignment = taCenter
      Anchors = [akLeft, akTop, akRight, akBottom]
      AutoSize = False
      Caption = '............................... ...............................'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -18
      Font.Name = 'Tahoma'
      Font.Style = []
      ParentFont = False
      WordWrap = True
    end
    object lblInfo: TLabel
      Left = 1
      Top = 69
      Width = 582
      Height = 31
      Align = alBottom
      Anchors = [akLeft, akTop, akRight, akBottom]
      AutoSize = False
      Caption = '..'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
      WordWrap = True
    end
    object lbledtFind: TLabeledEdit
      Left = 10
      Top = 28
      Width = 91
      Height = 33
      AutoSize = False
      CharCase = ecUpperCase
      EditLabel.Width = 80
      EditLabel.Height = 22
      EditLabel.Caption = 'SEARCH...'
      EditLabel.Font.Charset = DEFAULT_CHARSET
      EditLabel.Font.Color = clWindowText
      EditLabel.Font.Height = -18
      EditLabel.Font.Name = 'Tahoma'
      EditLabel.Font.Style = []
      EditLabel.ParentFont = False
      EditLabel.Layout = tlCenter
      EditLabel.WordWrap = True
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -21
      Font.Name = 'Tahoma'
      Font.Style = []
      ParentColor = True
      ParentFont = False
      TabOrder = 0
    end
    object lbledtRate10000: TLabeledEdit
      Left = 110
      Top = 28
      Width = 121
      Height = 33
      AutoSize = False
      CharCase = ecUpperCase
      EditLabel.Width = 122
      EditLabel.Height = 22
      EditLabel.Caption = 'Rate by 10000:'
      EditLabel.Font.Charset = DEFAULT_CHARSET
      EditLabel.Font.Color = clWindowText
      EditLabel.Font.Height = -18
      EditLabel.Font.Name = 'Tahoma'
      EditLabel.Font.Style = []
      EditLabel.ParentFont = False
      EditLabel.WordWrap = True
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -21
      Font.Name = 'Tahoma'
      Font.Style = []
      ParentColor = True
      ParentFont = False
      TabOrder = 1
    end
    object lbledtPercentFee: TLabeledEdit
      Left = 240
      Top = 27
      Width = 61
      Height = 33
      AutoSize = False
      CharCase = ecUpperCase
      EditLabel.Width = 57
      EditLabel.Height = 22
      EditLabel.Caption = 'Fee %:'
      EditLabel.Font.Charset = DEFAULT_CHARSET
      EditLabel.Font.Color = clWindowText
      EditLabel.Font.Height = -18
      EditLabel.Font.Name = 'Tahoma'
      EditLabel.Font.Style = []
      EditLabel.ParentFont = False
      EditLabel.WordWrap = True
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -21
      Font.Name = 'Tahoma'
      Font.Style = []
      ParentColor = True
      ParentFont = False
      TabOrder = 2
    end
    object lbledtDeliveryKg: TLabeledEdit
      Left = 310
      Top = 27
      Width = 111
      Height = 33
      CharCase = ecUpperCase
      EditLabel.Width = 103
      EditLabel.Height = 22
      EditLabel.Caption = 'Delivery 1kg:'
      EditLabel.Font.Charset = DEFAULT_CHARSET
      EditLabel.Font.Color = clWindowText
      EditLabel.Font.Height = -18
      EditLabel.Font.Name = 'Tahoma'
      EditLabel.Font.Style = []
      EditLabel.ParentFont = False
      EditLabel.WordWrap = True
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -21
      Font.Name = 'Tahoma'
      Font.Style = []
      ParentColor = True
      ParentFont = False
      TabOrder = 3
    end
  end
  object pnlBottom: TPanel
    Left = 0
    Top = 379
    Width = 584
    Height = 41
    Align = alBottom
    Constraints.MinHeight = 40
    ParentColor = True
    TabOrder = 1
  end
  object pnlMiddle: TPanel
    Left = 0
    Top = 111
    Width = 584
    Height = 258
    Align = alClient
    ParentColor = True
    TabOrder = 2
    OnResize = pnlMiddleResize
    object splLeft: TSplitter
      Left = 221
      Top = 1
      Width = 10
      Height = 256
      Color = clBtnShadow
      ParentColor = False
    end
    object splRight: TSplitter
      Left = 353
      Top = 1
      Width = 10
      Height = 256
      Align = alRight
      Color = clBtnShadow
      ParentColor = False
    end
    object pnlLeft: TPanel
      Left = 1
      Top = 1
      Width = 220
      Height = 256
      Align = alLeft
      Caption = 'pnlLeft'
      Constraints.MinWidth = 80
      ParentColor = True
      TabOrder = 0
      object pnlLeftTool: TPanel
        Left = 1
        Top = 1
        Width = 218
        Height = 60
        Align = alTop
        ParentColor = True
        TabOrder = 0
      end
      object lbLeft: TListBox
        Left = 1
        Top = 61
        Width = 218
        Height = 194
        Align = alClient
        Color = clWindowFrame
        ItemHeight = 13
        TabOrder = 1
      end
    end
    object pnlRight: TPanel
      Left = 363
      Top = 1
      Width = 220
      Height = 256
      Align = alRight
      Caption = 'pnlRight'
      Constraints.MinWidth = 80
      ParentColor = True
      TabOrder = 1
      object pnlRightTool: TPanel
        Left = 1
        Top = 1
        Width = 218
        Height = 60
        Align = alTop
        ParentColor = True
        TabOrder = 0
      end
      object lbRight: TListBox
        Left = 1
        Top = 61
        Width = 218
        Height = 194
        Align = alClient
        Color = clWindowFrame
        ItemHeight = 13
        TabOrder = 1
      end
    end
    object pnlMain: TPanel
      Left = 231
      Top = 1
      Width = 122
      Height = 256
      Align = alClient
      Constraints.MinHeight = 80
      Constraints.MinWidth = 80
      ParentColor = True
      TabOrder = 2
      object pbMain: TPaintBox
        Left = 1
        Top = 1
        Width = 120
        Height = 254
        Align = alClient
      end
    end
  end
  object Timer1: TTimer
    Left = 420
    Top = 399
  end
end
