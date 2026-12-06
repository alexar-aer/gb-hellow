/// Receipt (incoming invoice) parsing / applying (shared)
unit uReceipt;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    Classes,
    SysUtils,
    uConsts,
    uTypes,
    uToolsStr,
    uCSVparse,
    uPriceList;

type
    TReceiptRow = record
        Article: string;
        Qty, PriceKZ, SumKZ: Int64;
    end;
    TReceiptRows = array of TReceiptRow;

    /// 1 Чтение: строки "артикул;кол-во;ценаKZ;суммаKZ",
    ///   комментарии '#' и '//' игнорируются
function LoadReceipt(const AFileName: string;
    out ARows: TReceiptRows): Boolean;

/// 1 Применение: Stock += Qty, PriceBuy := PriceKZ; пропуски -> AMissing
procedure ApplyReceipt(var AProducts: TProductDynArray;
    const ARows: TReceiptRows;
    out AUpdated: Integer; AMissing: TStringList);

implementation

function IsCommentLine(const S: string): Boolean;
var
    t                    : string;
begin
    t := Trim(S);
    Result := (t = '') or (t[1] = '#') or (Pos('//', t) = 1);
end;                                    //func

function LoadReceipt(const AFileName: string;
    out ARows: TReceiptRows): Boolean;
var
    sl, cols             : TStringList;
    i, n                 : Integer;
begin
    Result := False;
    SetLength(ARows, 0);
    if not FileExists(AFileName) then Exit;
    sl := TStringList.Create;
    cols := TStringList.Create;
    try
        sl.LoadFromFile(AFileName);
        SetLength(ARows, sl.Count);
        n := 0;
        for i := 0 to sl.Count - 1 do begin
            if IsCommentLine(sl[i]) then Continue;
            cols.Clear;
            Explode(Trim(sl[i]), cols, CSV_SEPARATOR);
            if cols.Count < 2 then Continue;
            ARows[n].Article := Trim(cols[0]);
            ARows[n].Qty := SI0(cols[1], 0);
            ARows[n].PriceKZ := SI0(IfThen(cols.Count > 2, cols[2],
                ''), 0);
            ARows[n].SumKZ := SI0(IfThen(cols.Count > 3, cols[3], ''),
                0);
            if (ARows[n].Article = '') or (ARows[n].Qty <= 0) then
                Continue;
            Inc(n);
        end;
        SetLength(ARows, n);
        Result := n > 0;
    finally
        cols.Free;
        sl.Free;
    end;
end;                                    //func

procedure ApplyReceipt(var AProducts: TProductDynArray;
    const ARows: TReceiptRows;
    out AUpdated: Integer; AMissing: TStringList);
var
    i, k                 : Integer;
begin
    AUpdated := 0;
    for i := 0 to High(ARows) do begin
        k := FindProduct(AProducts, ARows[i].Article);
        if k < 0 then begin
            if AMissing <> nil then AMissing.Add(ARows[i].Article);
            Continue;
        end;
        SetStock(AProducts[k], GetStock(AProducts[k]) + ARows[i].Qty);
        if ARows[i].PriceKZ > 0 then
            AProducts[k].PriceBuy := ARows[i].PriceKZ;
        Inc(AUpdated);
    end;                                //for rows
end;                                    //proc

end.

