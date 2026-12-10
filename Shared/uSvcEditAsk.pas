/// Implements interactive price editor: Ask/AskInt/Ask100, y/N confirm
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.07                                       //
//      Copyright (C) 2026 Home Computres Inc.                          //
// Stats: lines=104 code=82 procs=6
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uSvcEditAsk;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    /// Common uses:
    SysUtils,
    Classes,

    /// Project uses:
    uConsts,
    uTypes,
    uToolsNum,
    uToolsStr,
    uSvcEdit;

function Ask(const APrompt, ADef: string): string; //func
function AskInt(const APrompt: string; ADef: Integer): Integer; //func
function Ask100(const APrompt: string; ADef: Integer): Integer; //func
procedure ShowFields(const AProd: TProduct); //proc
procedure FillProduct(var AProd: TProduct); //proc
function Confirmed(const AProd: TProduct): Boolean; //func

implementation

procedure ShowFields(const AProd: TProduct); //proc
begin
    WriteLn('Article   : ' + AProd.Article);
    WriteLn('Barcode   : ' + AProd.Barcode);
    WriteLn('Group     : ' + AProd.GroupName);
    WriteLn('Name      : ' + AProd.Name);
    WriteLn('PackValue : ' + LZ100(AProd.PackValue100));
    WriteLn('PackQty   : ' + IntToStr(AProd.PackQty));
    WriteLn('Weight    : ' + AProd.Weight);
    WriteLn('PriceBuy  : ' + LZ100(AProd.PriceBuy));
    WriteLn('PriceKZ   : ' + LZ100(AProd.PriceRetail));
    WriteLn('Wholesale : ' + LZ100(AProd.PriceWholesale100));
    WriteLn('URL       : ' + AProd.URL);
end;                                    //proc

function Ask(const APrompt, ADef: string): string; //func
var
    s                    : string;
begin
    Write(APrompt);
    if ADef <> '' then Write(' [' + ADef + ']');
    Write(' >');
    ReadLn(s);
    s := Trim(s);
    if s = '' then Result := ADef else Result := s;
end;                                    //func

function AskInt(const APrompt: string; ADef: Integer): Integer; //func
begin
    Result := SI0(Ask(APrompt, LZ(ADef, 1)));
end;                                    //func

function Ask100(const APrompt: string; ADef: Integer): Integer; //func
begin
    Result := SI100(Ask(APrompt, LZ100(ADef)));
end;                                    //func

procedure FillProduct(var AProd: TProduct); //proc
begin
    AProd.Article := Ask('Article', AProd.Article);
    AProd.Barcode := Ask('Barcode', AProd.Barcode);
    AProd.GroupName := Ask('Group', AProd.GroupName);
    AProd.Name := Ask('Name', AProd.Name);
    AProd.PackValue100 := Ask100('PV (1,00)', AProd.PackValue100);
    AProd.PackQty := AskInt('PackQty', AProd.PackQty);
    AProd.Weight := Ask('Weight', AProd.Weight);
    AProd.PriceBuy := Ask100('PriceBuy', AProd.PriceBuy);
    AProd.PriceRetail := Ask100('PriceKZ', AProd.PriceRetail);
    AProd.PriceWholesale100 := Ask100('Wholesale',
        AProd.PriceWholesale100);
    AProd.URL := Ask('URL', AProd.URL);
end;                                    //proc

function Confirmed(const AProd: TProduct): Boolean; //func
var
    s                    : string;
begin
    ShowFields(AProd);
    Write('Save to base? (y - yes, N - no) >');
    ReadLn(s);
    s := LowerCase(Trim(s));
    Result := (s = 'y') or (s = 'yes');
end;                                    //func

initialization
finalization
end. // ==== END ====
