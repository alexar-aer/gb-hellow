object ShopperForm: TShopperForm
  Left = 624
  Top = 227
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
  object splLeft: TSplitter
    Left = 0
    Top = 40
    Width = 8
    Height = 443
    Color = clScrollBar
    ParentColor = False
  end
  object splRight: TSplitter
    Left = 956
    Top = 40
    Width = 8
    Height = 443
    Align = alRight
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
      Font.Color = clAqua
      Font.Height = -11
      Font.Name = 'Tahoma'
      Font.Style = []
      ParentFont = False
    end
    object btnRefresh: TButton
      Left = 700
      Top = 8
      Width = 120
      Height = 25
      Anchors = [akTop, akRight]
      Caption = 'Refresh carts'
      TabOrder = 0
      OnClick = btnRefreshClick
    end
    object btnShop: TButton
      Left = 830
      Top = 8
      Width = 120
      Height = 25
      Anchors = [akTop, akRight]
      Caption = 'Open shop.html'
      TabOrder = 1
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
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Tahoma'
      Font.Style = []
      ParentFont = False
      Layout = tlCenter
      WordWrap = True
    end
  end
  object pnlCenter: TPanel
    Left = 8
    Top = 40
    Width = 948
    Height = 443
    Align = alClient
    BevelOuter = bvNone
    TabOrder = 2
    object mCart: TMemo
      Left = 220
      Top = 0
      Width = 528
      Height = 443
      Align = alClient
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -11
      Font.Name = 'Consolas'
      Font.Style = []
      ParentFont = False
      ReadOnly = True
      ScrollBars = ssBoth
      TabOrder = 0
      WordWrap = False
    end
    object pnlLeft: TPanel
      Left = 0
      Top = 0
      Width = 220
      Height = 443
      Align = alLeft
      BevelOuter = bvNone
      TabOrder = 1
      object lblCarts: TLabel
        Left = 0
        Top = 0
        Width = 220
        Height = 22
        Align = alTop
        AutoSize = False
        Caption = '  CARTS (..\carts)'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -11
        Font.Name = 'Tahoma'
        Font.Style = [fsBold]
        ParentFont = False
        Layout = tlCenter
      end
      object lstCarts: TListBox
        Left = 0
        Top = 22
        Width = 220
        Height = 421
        Align = alClient
        BorderStyle = bsNone
        ItemHeight = 13
        TabOrder = 0
        OnClick = lstCartsClick
      end
    end
    object pnlRight: TPanel
      Left = 748
      Top = 0
      Width = 200
      Height = 443
      Align = alRight
      BevelOuter = bvNone
      TabOrder = 2
      object lblStats: TLabel
        Left = 0
        Top = 0
        Width = 200
        Height = 22
        Align = alTop
        AutoSize = False
        Caption = '  CLIENT STATS'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -11
        Font.Name = 'Tahoma'
        Font.Style = [fsBold]
        ParentFont = False
        Layout = tlCenter
      end
      object lstStats: TListBox
        Left = 0
        Top = 22
        Width = 200
        Height = 421
        Align = alClient
        BorderStyle = bsNone
        ItemHeight = 13
        TabOrder = 0
        OnClick = lstStatsClick
      end
    end
  end
  object tmrShopper: TTimer
    OnTimer = tmrShopperTimer
    Left = 8
    Top = 8
  end
end
