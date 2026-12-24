/// MicroShop data model: objects own their fields, lists own objects
unit uTypes;
interface
uses
    Classes,
    Contnrs,
    Graphics,
    SysUtils,
    uConsts;

type
    TValue = Int64;
    TCharSet = set of Char;

    TProduct = class
    public
        Articule, Group, GroupPath, Name, Weight,
            URL, Comment,GroupImage: string;
        Retail, Buy, Wholesale100, PackValue100: TValue;
        Rate10000, RubRetail, RubBuy, Netto, Delivery: TValue;
        Pack, Stock: Integer;
        ColorKV: string; /// сырой groupbackcolor из комментария
        BackColor: TColor;              /// разрешённый цвет строки
    end;

    TProductList = class(TObjectList)
    private
        function GetItem(AIndex: Integer): TProduct;
    public
        constructor Create;
        property Items[AIndex: Integer]: TProduct read GetItem;
        default;
        function ByArt(const AArt: string): TProduct;
    end;

    TCartItem = class
    public
        Articule: string;
        Qty: Integer;
    end;

    TCartItemList = class(TObjectList)
    private
        function GetItem(AIndex: Integer): TCartItem;
    public
        constructor Create;
        property Items[AIndex: Integer]: TCartItem read GetItem;
        default;
        function ByArt(const AArt: string): TCartItem;
    end;

    TCart = class
    public
        Key: string;                    /// стабильный ключ 'C1'/'J1'
        CartNo: Integer;                /// номер "новой корзины #N"
        ClientCode: string;
        OrderNo: Integer;
        IsRegistered: Boolean;
        Saved, Dirty, Seen: Boolean;
        FileName: string;
        Rate10000: TValue;
        Items: TCartItemList;
        constructor Create;
        destructor Destroy; override;
        function Caption: string;
    end;

    TCartList = class(TObjectList)
    private
        function GetItem(AIndex: Integer): TCart;
    public
        constructor Create;
        property Items[AIndex: Integer]: TCart read GetItem; default;
        function ByKey(const AKey: string): TCart;
        function ByClientOrder(const ACode: string; AOrder: Integer):
            TCart;
        function ByNo(ANo: Integer): TCart;
        function LastOrder(const ACode: string): Integer;
    end;

    TGroupNode = class
    public
        Name, Path, ImageKey: string;
        BackColor: TColor;
        Kids: TObjectList;              /// TGroupNode, владеет
        Products: TObjectList;          /// TProduct, НЕ владеет
        constructor Create;
        destructor Destroy; override;
        function FindKid(const AName: string): TGroupNode;
        function SubCount: Integer;
    end;

implementation

{ TProductList }

constructor TProductList.Create;
begin
    inherited Create(True);
end;

function TProductList.GetItem(AIndex: Integer): TProduct;
begin
    Result := TProduct(inherited Items[AIndex]);
end;

function TProductList.ByArt(const AArt: string): TProduct;
var
    i                    : Integer;
begin
    Result := nil;
    for i := 0 to Count - 1 do
        if SameText(Items[i].Articule, AArt) then begin
            Result := Items[i];
            Exit;
        end;
end;

{ TCartItemList }

constructor TCartItemList.Create;
begin
    inherited Create(True);
end;

function TCartItemList.GetItem(AIndex: Integer): TCartItem;
begin
    Result := TCartItem(inherited Items[AIndex]);
end;

function TCartItemList.ByArt(const AArt: string): TCartItem;
var
    i                    : Integer;
begin
    Result := nil;
    for i := 0 to Count - 1 do
        if SameText(Items[i].Articule, AArt) then begin
            Result := Items[i];
            Exit;
        end;
end;

{ TCart }

constructor TCart.Create;
begin
    inherited Create;
    Items := TCartItemList.Create;
    IsRegistered := True;
    Rate10000 := C_RATE_10000TENGE;
end;

destructor TCart.Destroy;
begin
    Items.Free;
    inherited Destroy;
end;

function TCart.Caption: string;
begin
    if ClientCode = '' then
        Result := 'новая корзина #' + IntToStr(CartNo)
    else
        Result := 'заказ #' + IntToStr(OrderNo);
    if Dirty then Result := Result + '*';
end;

{ TCartList }

constructor TCartList.Create;
begin
    inherited Create(True);
end;

function TCartList.GetItem(AIndex: Integer): TCart;
begin
    Result := TCart(inherited Items[AIndex]);
end;

function TCartList.ByKey(const AKey: string): TCart;
var
    i                    : Integer;
begin
    Result := nil;
    for i := 0 to Count - 1 do
        if SameText(Items[i].Key, AKey) then begin
            Result := Items[i];
            Exit;
        end;
end;

function TCartList.ByClientOrder(const ACode: string; AOrder:
    Integer): TCart;
var
    i                    : Integer;
begin
    Result := nil;
    for i := 0 to Count - 1 do
        if SameText(Items[i].ClientCode, ACode) and (Items[i].OrderNo
            = AOrder) then begin
            Result := Items[i];
            Exit;
        end;
end;

function TCartList.ByNo(ANo: Integer): TCart;
var
    i                    : Integer;
begin
    Result := nil;
    for i := 0 to Count - 1 do
        if (Items[i].ClientCode = '') and (Items[i].CartNo = ANo) then
            begin
            Result := Items[i];
            Exit;
        end;
end;

function TCartList.LastOrder(const ACode: string): Integer;
var
    i                    : Integer;
begin
    Result := 0;
    for i := 0 to Count - 1 do
        if SameText(Items[i].ClientCode, ACode) and (Items[i].OrderNo
            > Result) then Result := Items[i].OrderNo;
end;

{ TGroupNode }

constructor TGroupNode.Create;
begin
    inherited Create;
    Kids := TObjectList.Create(True);
    Products := TObjectList.Create(False);
    BackColor := clWindow;
end;

destructor TGroupNode.Destroy;
begin
    Products.Free;
    Kids.Free;
    inherited Destroy;
end;

function TGroupNode.FindKid(const AName: string): TGroupNode;
var
    i                    : Integer;
begin
    Result := nil;
    for i := 0 to Kids.Count - 1 do
        if SameText(TGroupNode(Kids[i]).Name, AName) then begin
            Result := TGroupNode(Kids[i]);
            Exit;
        end;
end;

function TGroupNode.SubCount: Integer;
var
    i                    : Integer;
begin
    Result := Products.Count;
    for i := 0 to Kids.Count - 1 do
        Inc(Result, TGroupNode(Kids[i]).SubCount);
end;

end.

