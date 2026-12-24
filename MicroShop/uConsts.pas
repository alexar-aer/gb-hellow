/// MicroShop project constants
unit uConsts;

interface

{$IFDEF MSWINDOWS}
const
    /// в D7 Windows.pas этой константы нет Ч объ€вл€ем сами
    EXCEPTION_EXECUTE_HANDLER = 1;
{$ENDIF}

const
    C_COMMENT            = '//';
    C_SPACE              = ' ';
    C_WhiteSpace         = [#0..' '];
    C_DecimalSeparators  = [',', '.'];
    C_DECIMAL_SEP        = '.';
    C_Numbers            = ['0'..'9'];
    C_StringMaxLen       = 20;
    C_ZERO               = 0;
    C_DEFAULT            = -1;
    C_NEGATIVE100        = -100;
    CRLF                 = #13#10;
    C_DIR_SEP            = '\';
    C_KEY_VALUE_SEP      = '=';
    C_UNDERSCORE         = '_';
    CSV_SEPARATOR        = ';';
    C_X_SEP              = '|';
    C_WEB_SEP            = '&';
    C_STRINGS_SEPARATORS = [C_UNDERSCORE,
        CSV_SEPARATOR, C_X_SEP, C_WEB_SEP];
    C_URL_PREFIX         = 'https://kz.amway.com/p/';

    C_FOLDER_ROOT        = 'data';
    C_FOLDER_TOOLS       = 'tools';
    C_FOLDER_LOGS        = 'logs';
    C_FOLDER_WEB         = 'web';
    C_FOLDER_IMAGES      = 'images';
    C_FOLDER_COMMENTS    = 'comments';
    C_FOLDER_PRICES      = 'prices';
    C_FOLDER_CARTS       = 'carts';

    CSV_FILE_NAME        = 'goods.csv';
    CART_FILE_NAME       = 'cart.txt';
    GOODS_ImageMask      = '*.jpg';
    C_WEB_GOODS_NAME     = 'web_goods.csv';
    C_JOURNAL_FILE       = 'CartJournal.txt';
    C_SESSION_FILE       = 'Session.txt';
    C_YMD_FORMAT         = 'YYYYMMDD-HHNNSS';
    C_LOG_CRITICAL       = 0;
    C_LOG_ERROR          = 1;
    C_LOG_DEBUG          = 2;
    C_LOG_INFO           = 3;
    C_LOG_LEVEL          : Word = C_LOG_INFO;
    C_LOG_PREFIX         = 'log_';
    C_LOG_EXT            = '.log';
    C_LOG_MAX_LINES      = 500;
    C_RATE_10000TENGE    = 2000;
    C_FEE_COMISSION      = 10;
    C_DELIVERY           = 0;
    C_DELIVERY1000G      = 250;
    C_RATE_WHOLESALE_PV  = 780;
    CSV_CHECK_INTERVAL   = 30;
    C_Timer_Interval     = 100;

    C_X_GROUP            = 'group';
    C_X_ARTICULE         = 'art';
    C_X_NAME             = 'name';
    C_X_WEIGHT           = 'weight';
    C_X_RETAIL           = 'retail';
    C_X_BUY              = 'buy';
    C_X_WHOLESALE        = 'wholesale';
    C_X_PACKVALUE        = 'packvalue';
    C_X_BARCODE          = 'barcode';
    C_X_DELIVERY         = 'delivery';
    C_X_NETTO            = 'netto';
    C_X_PACK             = 'pack';
    C_X_RATE10000        = 'rate10000';
    C_X_RUB_BUY          = 'rubbuy';
    C_X_RUB_RETAIL       = 'rubretail';
    C_X_STOCK            = 'stock';
    C_X_URL              = 'url';
    C_X_RATE_WHOLESALE_PV = 'ratepv';
    C_X_TEXT             = 'text';
    C_X_ORDER            = 'order';
    C_X_VIP              = 'vip';
    C_X_GROUP_IMAGE='groupimage';
    C_X_GROUP_BACK_COLOR = 'groupbackcolor';
    C_CORE_KEYS          = C_X_SEP + C_X_GROUP
        + C_X_SEP + C_X_ARTICULE
        + C_X_SEP + C_X_NAME
        + C_X_SEP + C_X_WEIGHT
        + C_X_SEP + C_X_RETAIL
        + C_X_SEP + C_X_BUY
        + C_X_SEP + C_X_WHOLESALE
        + C_X_SEP + C_X_PACKVALUE
        + C_X_SEP + C_X_URL
        + C_X_SEP + C_X_RATE10000
        + C_X_SEP;
    C_EXT_KEYS           = C_CORE_KEYS + C_X_BARCODE
        + C_X_SEP + C_X_DELIVERY
        + C_X_SEP + C_X_NETTO
        + C_X_SEP + C_X_PACK
        + C_X_SEP + C_X_RUB_BUY
        + C_X_SEP + C_X_RUB_RETAIL
        + C_X_SEP + C_X_STOCK
        + C_X_SEP + C_X_RATE_WHOLESALE_PV
        + C_X_SEP + C_X_TEXT
        + C_X_SEP + C_X_ORDER
        + C_X_SEP + C_X_VIP
        + C_X_SEP + C_X_GROUP_BACK_COLOR
        + C_X_SEP + C_X_GROUP_IMAGE
        + C_X_SEP;

    C_NO_DATA            = '- - -';
    C_CART_PREFIX        = 'cart_';
    C_CLIENT_PREFIX      = 'client';
    C_CLIENT_EXT         = '.csv';      //exclusive client prices
    C_CLIENT_DIGITS      = 10;          //если начало кода='+', то +2
    C_RENEW_ARTICULE     = '254013';
    C_RENEW_TENGE        = 2800;

    CSV_HEADER           = 'GROUP;ARTICULE;NAME;WEIGHT'
        + ';RETAIL;BUY;WHOLESALE;PACKVALUE;COMMENT';
    COL_GROUP            = 0;
    COL_ARTICULE         = 1;
    COL_NAME             = 2;
    COL_WEIGHT           = 3;
    COL_RETAIL           = 4;
    COL_BUY              = 5;
    COL_WHOLESALE        = 6;
    COL_PACKVALUE        = 7;
    COL_COMMENT          = 8;
    CSV_FIELDS_COUNT     = 9;

    C_GROUP_PREFIX       = '[+] ';
    C_GROUP_OPEN_PREFIX  = '[-] ';
    C_INDENT             = '   ';
implementation

// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
end.

