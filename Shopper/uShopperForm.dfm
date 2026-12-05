object ShopperForm: TShopperForm
  Left = 680
  Top = 218
  Width = 980
  Height = 562
  Caption = 'Shopper'
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -11
  Font.Name = 'Tahoma'
  Font.Style = []
  KeyPreview = True
  OldCreateOrder = False
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  OnKeyPress = FormKeyPress
  PixelsPerInch = 96
  TextHeight = 13
  object splTop: TSplitter
    Left = 0
    Top = 40
    Width = 964
    Height = 10
    Cursor = crVSplit
    Align = alTop
    Color = clScrollBar
    ParentColor = False
  end
  object splBottom: TSplitter
    Left = 0
    Top = 473
    Width = 964
    Height = 10
    Cursor = crVSplit
    Align = alBottom
    Color = clScrollBar
    ParentColor = False
  end
  object pnlUp: TPanel
    Left = 0
    Top = 0
    Width = 964
    Height = 40
    Align = alTop
    BevelOuter = bvNone
    Color = 3030287
    Constraints.MinHeight = 40
    TabOrder = 0
    DesignSize = (
      964
      40)
    object lblHeader: TLabel
      Left = 12
      Top = 11
      Width = 67
      Height = 19
      Caption = 'Shopper'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWhite
      Font.Height = -16
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object lblServer: TLabel
      Left = 110
      Top = 14
      Width = 31
      Height = 13
      Caption = 'server'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = 13231039
      Font.Height = -11
      Font.Name = 'Tahoma'
      Font.Style = []
      ParentFont = False
    end
    object btnShop: TButton
      Left = 836
      Top = 8
      Width = 118
      Height = 25
      Anchors = [akTop, akRight]
      Caption = 'Open shop.html'
      TabOrder = 0
      OnClick = btnShopClick
    end
  end
  object pnlBottom: TPanel
    Left = 0
    Top = 483
    Width = 964
    Height = 40
    Align = alBottom
    BevelOuter = bvNone
    Constraints.MinHeight = 40
    TabOrder = 1
    object lblStatus: TLabel
      Left = 0
      Top = 0
      Width = 964
      Height = 40
      Align = alClient
      AutoSize = False
      Caption = '  Ready'
      Layout = tlCenter
      WordWrap = True
    end
  end
  object pnlCenter: TPanel
    Left = 0
    Top = 50
    Width = 964
    Height = 423
    Align = alClient
    BevelOuter = bvNone
    TabOrder = 2
    object splLeft: TSplitter
      Left = 181
      Top = 0
      Width = 10
      Height = 423
      Color = clScrollBar
      ParentColor = False
    end
    object splRight: TSplitter
      Left = 774
      Top = 0
      Width = 10
      Height = 423
      Align = alRight
      Color = clScrollBar
      ParentColor = False
    end
    object pnlLeft: TPanel
      Left = 0
      Top = 0
      Width = 181
      Height = 423
      Align = alLeft
      BevelOuter = bvNone
      Constraints.MinHeight = 40
      Constraints.MinWidth = 180
      TabOrder = 0
      object lblCarts: TLabel
        Left = 0
        Top = 0
        Width = 181
        Height = 22
        Align = alTop
        AutoSize = False
        Caption = '  CARTS'
        Color = clBtnFace
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -11
        Font.Name = 'Tahoma'
        Font.Style = [fsBold]
        ParentColor = False
        ParentFont = False
        Layout = tlCenter
      end
      object lstCarts: TListBox
        Left = 0
        Top = 22
        Width = 181
        Height = 401
        Style = lbOwnerDrawFixed
        Align = alClient
        BorderStyle = bsNone
        ItemHeight = 26
        TabOrder = 0
        OnClick = lstCartsClick
        OnDrawItem = lstCartsDrawItem
      end
    end
    object pnlRight: TPanel
      Left = 784
      Top = 0
      Width = 180
      Height = 423
      Align = alRight
      BevelOuter = bvNone
      Constraints.MinHeight = 40
      Constraints.MinWidth = 180
      TabOrder = 1
      object lblItems: TLabel
        Left = 0
        Top = 0
        Width = 180
        Height = 22
        Align = alTop
        AutoSize = False
        Caption = '  CART ITEMS'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -11
        Font.Name = 'Tahoma'
        Font.Style = [fsBold]
        ParentFont = False
        Layout = tlCenter
      end
      object lstItems: TListBox
        Left = 0
        Top = 22
        Width = 180
        Height = 401
        Style = lbOwnerDrawFixed
        Align = alClient
        BorderStyle = bsNone
        ItemHeight = 24
        TabOrder = 0
        OnClick = lstItemsClick
        OnDrawItem = lstItemsDrawItem
      end
    end
    object pnlMain: TPanel
      Left = 191
      Top = 0
      Width = 583
      Height = 423
      Align = alClient
      BevelOuter = bvNone
      Color = 2104086
      Constraints.MinHeight = 40
      Constraints.MinWidth = 40
      TabOrder = 2
      object pbMain: TPaintBox
        Left = 0
        Top = 0
        Width = 583
        Height = 423
        Align = alClient
        Constraints.MinHeight = 40
        OnPaint = pbMainPaint
      end
    end
  end
  object tmrShopper: TTimer
    OnTimer = tmrShopperTimer
    Left = 8
    Top = 8
  end
end
