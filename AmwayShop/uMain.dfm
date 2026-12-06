object MainForm: TMainForm
  Left = 830
  Top = 222
  Width = 834
  Height = 621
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
  OnKeyPress = FormKeyPress
  OnResize = FormResize
  PixelsPerInch = 96
  TextHeight = 13
  object splLeft: TSplitter
    Left = 185
    Top = 101
    Width = 11
    Height = 481
    Color = clBtnShadow
    ParentColor = False
  end
  object splRight: TSplitter
    Left = 607
    Top = 101
    Width = 11
    Height = 481
    Align = alRight
    Color = clBtnShadow
    ParentColor = False
  end
  object pnlUp: TPanel
    Left = 0
    Top = 0
    Width = 818
    Height = 101
    Align = alTop
    TabOrder = 0
    object lblProductInfo: TLabel
      Left = 1
      Top = 50
      Width = 816
      Height = 50
      Align = alBottom
      AutoSize = False
      Caption = 'lblProductInfo'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -21
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
      WordWrap = True
    end
    object lblRate: TLabel
      Left = 180
      Top = 6
      Width = 108
      Height = 38
      Hint = 
        'https://www.google.com/search?q=%D0%BA%D1%83%D1%80%D1%81+10000+%' +
        'D1%82%D0%B5%D0%BD%D0%B3%D0%B5+%D0%BA+%D1%80%D1%83%D0%B1%D0%BB%D1' +
        '%8E&oq=%D0%BA%D1%83%D1%80%D1%81+10000&sourceid=chrome&source=chr' +
        'ome.ob&ie=UTF-8'
      Caption = 'Rate by 10000'#1090#1077#1085#1075#1077' :'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
      WordWrap = True
    end
    object lblSearch: TLabel
      Left = 10
      Top = 16
      Width = 46
      Height = 19
      Caption = 'FIND:'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object lblFee: TLabel
      Left = 410
      Top = 6
      Width = 73
      Height = 38
      Caption = 'Fee by 10000'#1090#1075':'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
      WordWrap = True
    end
    object lblDelivery: TLabel
      Left = 610
      Top = 16
      Width = 73
      Height = 19
      Caption = 'Delivery:'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Tahoma'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object edtSearch: TEdit
      Left = 60
      Top = 10
      Width = 101
      Height = 33
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -21
      Font.Name = 'Tahoma'
      Font.Style = []
      ParentFont = False
      TabOrder = 0
      Text = '0001'
      OnChange = edtChange
    end
    object edtRate: TEdit
      Left = 290
      Top = 10
      Width = 101
      Height = 33
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -21
      Font.Name = 'Tahoma'
      Font.Style = []
      ParentFont = False
      TabOrder = 1
      Text = '0001'
      OnChange = edtChange
    end
    object edtFee: TEdit
      Left = 490
      Top = 10
      Width = 101
      Height = 33
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -21
      Font.Name = 'Tahoma'
      Font.Style = []
      ParentFont = False
      TabOrder = 2
      Text = '0001'
      OnChange = edtChange
    end
    object edtDelivery: TEdit
      Left = 690
      Top = 10
      Width = 101
      Height = 33
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -21
      Font.Name = 'Tahoma'
      Font.Style = []
      ParentFont = False
      TabOrder = 3
      Text = '0001'
      OnChange = edtChange
    end
  end
  object pnlLeft: TPanel
    Left = 0
    Top = 101
    Width = 185
    Height = 481
    Align = alLeft
    Caption = 'pnlLeft'
    TabOrder = 1
    object lbProducts: TListBox
      Left = 1
      Top = 1
      Width = 183
      Height = 479
      Align = alClient
      ItemHeight = 13
      TabOrder = 0
      OnClick = lbProductsClick
      OnDblClick = lbProductsDblClick
    end
  end
  object pnlRight: TPanel
    Left = 618
    Top = 101
    Width = 200
    Height = 481
    Align = alRight
    Caption = 'pnlRight'
    TabOrder = 2
    object pnlCart: TPanel
      Left = 1
      Top = 1
      Width = 198
      Height = 130
      Align = alTop
      Caption = 'pnlCartTools'
      TabOrder = 0
      DesignSize = (
        198
        130)
      object lblLink: TLabel
        Left = 0
        Top = 46
        Width = 196
        Height = 27
        Cursor = crHandPoint
        Alignment = taRightJustify
        Anchors = [akLeft, akTop, akRight]
        AutoSize = False
        Caption = 'https://kz.amway.com/p/'
        Color = clBtnFace
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clBlue
        Font.Height = -16
        Font.Name = 'Tahoma'
        Font.Style = [fsBold]
        ParentColor = False
        ParentFont = False
        OnClick = lblLinkClick
      end
      object lblStatus: TLabel
        Left = 1
        Top = 72
        Width = 196
        Height = 57
        Align = alBottom
        Anchors = [akLeft, akTop, akRight, akBottom]
        AutoSize = False
        Caption = 'Sum:'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -21
        Font.Name = 'Tahoma'
        Font.Style = [fsBold]
        ParentFont = False
        WordWrap = True
      end
      object btnSaveCart: TBitBtn
        Left = 4
        Top = 2
        Width = 110
        Height = 45
        Anchors = [akLeft, akTop, akRight, akBottom]
        Caption = '&SAVE CART'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -14
        Font.Name = 'Tahoma'
        Font.Style = [fsBold]
        ModalResult = 8
        ParentFont = False
        TabOrder = 0
        OnClick = btnSaveCartClick
        Glyph.Data = {
          F2010000424DF201000000000000760000002800000024000000130000000100
          0400000000007C01000000000000000000001000000000000000000000000000
          80000080000000808000800000008000800080800000C0C0C000808080000000
          FF0000FF000000FFFF00FF000000FF00FF00FFFF0000FFFFFF00333334433333
          3333333333388F3333333333000033334224333333333333338338F333333333
          0000333422224333333333333833338F33333333000033422222243333333333
          83333338F3333333000034222A22224333333338F33F33338F33333300003222
          A2A2224333333338F383F3338F33333300003A2A222A222433333338F8333F33
          38F33333000034A22222A22243333338833333F3338F333300004222A2222A22
          2433338F338F333F3338F3330000222A3A2224A22243338F3838F338F3338F33
          0000A2A333A2224A2224338F83338F338F3338F300003A33333A2224A2224338
          333338F338F3338F000033333333A2224A2243333333338F338F338F00003333
          33333A2224A2233333333338F338F83300003333333333A2224A333333333333
          8F338F33000033333333333A222433333333333338F338F30000333333333333
          A224333333333333338F38F300003333333333333A223333333333333338F8F3
          000033333333333333A3333333333333333383330000}
        NumGlyphs = 2
      end
      object btnClearCart: TBitBtn
        Left = 120
        Top = 2
        Width = 76
        Height = 45
        Anchors = [akTop, akRight, akBottom]
        Caption = '&CLEAR'
        Font.Charset = DEFAULT_CHARSET
        Font.Color = clWindowText
        Font.Height = -14
        Font.Name = 'Tahoma'
        Font.Style = [fsBold]
        ModalResult = 3
        ParentFont = False
        TabOrder = 1
        OnClick = btnClearCartClick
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
    object lbCart: TListBox
      Left = 1
      Top = 131
      Width = 198
      Height = 349
      Align = alClient
      ItemHeight = 13
      TabOrder = 1
    end
  end
  object pnlMain: TPanel
    Left = 196
    Top = 101
    Width = 411
    Height = 481
    Align = alClient
    Caption = 'pnlMain'
    TabOrder = 3
    OnResize = pnlMainResize
    object pbMain: TPaintBox
      Left = 1
      Top = 1
      Width = 409
      Height = 479
      Align = alClient
      OnDblClick = pbMainDblClick
      OnPaint = pbMainPaint
    end
  end
  object tmrStatus: TTimer
    OnTimer = tmrStatusTimer
    Left = 216
    Top = 121
  end
  object dlgSave: TSaveDialog
    Left = 252
    Top = 125
  end
  object dlgOpenPicture: TOpenPictureDialog
    Left = 392
    Top = 296
  end
end
