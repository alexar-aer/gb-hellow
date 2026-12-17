/// Common constants (shared D7/FPC, ASCII-only literals)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uConsts;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    Classes,
    SysUtils;

const
    DEBUG                = False;
    C_APP_VERSION        = '2026.12.15';

    IS_CONTROLLER        = True;
    C_SPACE              = ' ';
    C_WhiteSpace         = [#0..' '];
    C_DecimalSeparators  = [',', '.'];
    C_StringMaxLen       = 20;
    C_ZERO               = 0;
    C_DEFAULT            = -1;
    C_NEGATIVE100        = -100;
    CRLF                 = #13#10;

{$IFDEF FPC}
    DirSep               = DirectorySeparator;
{$ELSE}
    DirSep               = '\';         /// D7: PathDelim
{$ENDIF}

    STRING_SEPARATOR     = CRLF;
    CSV_SEPARATOR        = ';';
    C_KEY_VALUE_SEPARATOR = '=';
    C_SECRETS_FILE       = '_SECRETS' + DirSep + 'secrets.ini';
    CSV_FILE_NAME        = 'goods.csv';
    CART_FILE_NAME       = 'cart.txt';
    GOODS_ImageExt       = '.jpg';
    GOODS_ImageMask      = '*.jpg';
    CSV_URL_PREFIX       = 'https://kz.amway.com/p/';

    /// 8 Working folders (все пути Ч от Root, см. uWorkDirs)
    C_FOLDER_ROOT        = 'AmwayShop';
    C_FOLDER_TOOLS       = 'tools';
    C_FOLDER_LOGS        = 'logs';
    C_FOLDER_WEB         = 'web';
    C_FOLDER_IMAGES      = 'images';
    C_FOLDER_COMMENTS    = 'comments';
    C_FOLDER_PRICES      = 'prices';
    C_FOLDER_CARTS       = 'carts';
    C_WEB_GOODS_NAME     = 'amway_goods.csv';
    C_RATE_10000TENGE    = 2000;        //15.12.2026 = 1777
    C_FEE_COMISSION      = 10;          // 10%
    C_DELIVERY           = 0;           // RUR Delivery of order
    C_DELIVERY1000G      = 250;         // RUR Delivery of 1 kg
    C_RATE_WHOLESALE_PV  = 780;         // Rate by 1 PV
    CSV_CHECK_INTERVAL   = 30;          // 30sec
    C_Timer_Interval     = 100;         // 100ms MainTimer.Interval

    COL_GROUP            = 0;
    COL_ARTICULE         = 1;
    COL_NAME             = 2;
    COL_WEIGHT           = 3;
    COL_RETAIL           = 4;           // до регистрации
    COL_BUY              = 5;           // после регистрации
    COL_WHOLESALE        = 6;           // величина оборота, N100
    COL_PACKVALUE        = 7;           // баллы, N100
    COL_COMMENT          = 8;
    CSV_FIELDS_COUNT     = 9;           // minimal 10 fields
    COL_DEFAULT_MAP      = '0;1;2;3;4;5;6;7;8';
    CSV_HEADER           = 'GROUP;ARTICLE;NAME;WEIGHT;'
        + 'RETAIL;BUY;WHOLESALE;PACKVALUE;COMMENT;';

    /// ключи значений:
    C_WEB_SEPARATOR      = '&'; // разделитель KV-значений дл€ HTML
    C_X_SEP              = '|'; // разделитель KV в комментарии CSV
    C_X_GROUP            = 'group';     // группа товаров
    C_X_ARTICULE         = 'art';       // артикул товара
    C_X_NAME             = 'name';      // наименование
    C_X_WEIGHT           = 'weight';    // фасовка 1 шт
    C_X_RETAIL           = 'retail';    // до регистрации
    C_X_BUY              = 'buy';       // после регистрации
    C_X_WHOLESALE        = 'wholesale'; // величина оборота, N100
    C_X_PACKVALUE        = 'packvalue'; // баллы, N100
    C_X_TEXT             = 'text';      // текстовое описание
    C_X_BARCODE          = 'barcode';   // штрихкод штуки
    C_X_DELIVERY         = 'delivery';  // доставка единицы товара
    C_X_NETTO            = 'netto';     // вес в граммах единицы товара
    C_X_PACK             = 'pack';      // колво в упаковке
    C_X_RATE10000        = 'rate10000'; // курс 10000 тенге в рубл€х
    C_X_RUB_BUY          = 'rubbuy';    // цена по курсу в рубл€х
    C_X_RUB_RETAIL       = 'rubretail'; // закупка в рубл€х по курсу
    C_X_STOCK            = 'stock';     // остаток на складе
    C_X_URL              = 'url';       // ссылка на сайт
    C_X_RATE_WHOLESALE_PV = 'ratepv';   // Rate by PV
    /// all keys in line:
    C_CORE_KEYS          = C_X_SEP + C_X_GROUP + C_X_SEP + C_X_NAME
        + C_X_SEP + C_X_WEIGHT
        + C_X_SEP + C_X_RETAIL
        + C_X_SEP + C_X_BUY
        + C_X_SEP + C_X_WHOLESALE
        + C_X_SEP + C_X_PACKVALUE
        + C_X_SEP + C_X_TEXT
        + C_X_SEP + C_X_BARCODE
        + C_X_SEP + C_X_DELIVERY
        + C_X_SEP + C_X_NETTO
        + C_X_SEP + C_X_PACK
        + C_X_SEP + C_X_RATE10000
        + C_X_SEP + C_X_RUB_BUY
        + C_X_SEP + C_X_RUB_RETAIL
        + C_X_SEP + C_X_STOCK
        + C_X_SEP + C_X_URL
        + C_X_SEP + C_X_RATE_WHOLESALE_PV
        + C_X_SEP;

    /// Currency / header literals: byte-escapes per target codepage
{$IFDEF FPC}
    C_RUR                = #$D1#$80#$D1#$83#$D0#$B1; /// 'руб' UTF-8
    C_TG                 = #$D1#$82#$D0#$B3; /// 'тг'  UTF-8
    C_EUR                = #$D0#$B5#$D0#$B2#$D1#$80#$D0#$BE;  /// 'евро' UTF-8
    C_CSV_HEADER         = 'ARTICLE';
    // #$D0#$90#$D1#$80#$D1#$82#$D0#$B8#$D0#$BA#$D1#$83#$D0#$BB#$D1#$8C;
    C_DELIV              = #$D0#$B4#$D0#$BE#$D1#$81#$D1#$82;  /// 'дост' UTF-8
{$ELSE}
    C_RUR                = #240#243#225; /// 'руб' ANSI-1251
    C_TG                 = #242#227;    /// 'тг'  ANSI-1251
    C_EUR                = #229#226#240#238; /// 'евро' ANSI-1251
    C_CSV_HEADER         = 'ARTICLE'; //#192#240#242#232#234#243#235;  /// 'јртикул' ANSI-1251
    C_DELIV              = #228#238#241#242; /// 'дост' ANSI-1251
{$ENDIF}

    C_JOURNAL_FILE       = 'CartJournal.txt';
    C_CART_PREFIX        = 'Cart_';
    C_CLIENT_PREFIX      = 'client#';
    C_CLIENT_EXT         = '.csv';

    C_CLIENT_DIGITS      = 10;          // Client codes length
    C_RENEW_ARTICLE      = '254013';    // if none buys yearly
    C_RENEW_KZ           = 2800;        // Renew in 2026

{$IFDEF FPC}
    C_CLIENT             =
        #$D0#$9A#$D0#$BB#$D0#$B8#$D0#$B5#$D0#$BD#$D1#$82; ///  лиент
    C_RENEW              = #$D0#$9D#$D0#$B5#$D0#$BE#$D0#$B1#$D1#$85#$D0#$BE#$D0#$B4#$D0#$B8#$D0#$BC#$D0#$BE#$20
        + #$D0#$BF#$D1#$80#$D0#$BE#$D0#$B4#$D0#$BB#$D0#$B5#$D0#$BD#$D0#$B8#$D0#$B5;  /// Ќеобходимо продление
    C_FOR                = #$D0#$B7#$D0#$B0; /// за
    C_YEAR               = #$D0#$B3#$D0#$BE#$D0#$B4; /// год
    C_MONTH              = #$D0#$BC#$D0#$B5#$D1#$81#$D1#$8F#$D1#$86;  /// мес€ц
{$ELSE}
    C_CLIENT             = #202#235#232#229#237#242;
    C_RENEW              =
        #205#229#238#225#245#238#228#232#236#238#32#239#240#238#228#235#229#237#232#229;
    C_FOR                = #231#224;
    C_YEAR               = #227#238#228;
    C_MONTH              = #236#229#241#255#246;
{$ENDIF}

    /// 6 Currency / special symbols: raw UTF-8 bytes (compiler-independent)
    C_SYM_TG_UTF8        = #$E2#$82#$B8; /// T U+20B8
    C_SYM_RUB_UTF8       = #$E2#$82#$BD; /// P U+20BD
    C_SYM_EUR_UTF8       = #$E2#$82#$AC; /// И U+20AC
    C_SYM_BULLET_UTF8    = #$E2#$80#$A2; /// Х U+2022
    C_SYM_NBSP_UTF8      = #$C2#$A0;    /// неразрывный пробел
    C_SYM_ARROW_UTF8     = #$E2#$86#$92; /// > U+2192

    /// 6 HTML entities (ASCII-safe, дл€ shop.html и RTF-free вывода)
    C_SYM_TG_HTML        = '&#x20B8;';
    C_SYM_RUB_HTML       = '&#x20BD;';
    C_SYM_EUR_HTML       = '&#x20AC;';
    C_SYM_BULLET_HTML    = '&#x2022;';
    C_SYM_NBSP_HTML      = '&#x00A0;';
    C_SYM_ARROW_HTML     = '&#x2192;';

implementation

end.

