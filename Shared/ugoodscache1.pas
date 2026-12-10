/// Price cache: per-line hashes, fast lookup, inherited (overlay) price
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//                                                                    //
//      ProjectShop v. 2026.12.05   Shared                            //
//                                                                    //
//      Copyright (C) 2026 Home Computres Inc.                        //
//                                                                    //
//      198 lines, _9 procs, __ consts, _1 type, __ globals,          //
//       _9 uses.                                                     //
//                                                                    //
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uGoodsCache;

{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}

interface

uses
    /// 2 Common uses:
    Classes,
    SysUtils,

    /// 7 Project uses:
    uConsts,
    uTypes,
    uToolsStr,
    uToolsNum,
    uConfig,
    uCSVparse,
    uHash,
    uPriceList;

type
    TGoodsCache = class
    private
        /// 5 Data
        FBaseItems: TProductDynArray;   /// базовый прайс как есть
        FClientItems: TProductDynArray; /// индивидуальный (overlay)
        FItems: TProductDynArray;       /// слитый = база + overlay
        FByArt, FByBar, FLine: TStringList; /// индексы (Sorted)
        FBaseName, FClientName: string;
        FBaseSig, FClientSig, FCombined: string;

        /// 2 Internal
        procedure Reindex;
        function BuildSig(const AFileName: string): string;
    function GetCount: Integer;
    public
        /// 2 Lifecycle
        constructor Create;
        destructor Destroy; override;

        /// 1 Reload only what changed; False = nothing changed
        function Refresh(const ABaseName, AClientName: string):
            Boolean;

        /// 3 Lookup
        function Find(const ACode: string): Integer;
        function Product(const ACode: string): TProduct;
        function LineHash(const ACode: string): string;

        /// 4 Properties
        property Items: TProductDynArray read FItems;
        property Count: Integer read GetCount;
        property BaseHash: string read FBaseSig;
        property ClientHash: string read FClientSig;
        property CombinedHash: string read FCombined;
        property BaseFile: string read FBaseName;
        property ClientFile: string read FClientName;
    end;                                //TGoodsCache = class

implementation

// ==== ==== ==== ==== ==== ==== Lifecycle ==== ==== ==== ==== ==== ==== ==

constructor TGoodsCache.Create;
begin
    inherited Create;
    FByArt := TStringList.Create;
    FByArt.Sorted := True;
    FByArt.Duplicates := dupIgnore; /// первый дубликат Article побеждает
    FByArt.CaseSensitive := False;
    FByBar := TStringList.Create;
    FByBar.Sorted := True;
    FByBar.Duplicates := dupIgnore;
    FByBar.CaseSensitive := False;
    FLine := TStringList.Create;
    FLine.Sorted := True;
    FLine.Duplicates := dupIgnore;
    FLine.CaseSensitive := False;
    FBaseSig := '';
    FClientSig := '';
    FCombined := '';
end;                                    //constructor

destructor TGoodsCache.Destroy;
begin
    FLine.Free;
    FByBar.Free;
    FByArt.Free;
    inherited Destroy;
end;                                    //destructor

function TGoodsCache.GetCount: Integer;
begin
    Result := Length(FItems);
end;                                    //func

// ==== ==== ==== ==== ==== ==== File signature ==== ==== ==== ==== ==== ==

/// Проход "FNV-1a" по СЫРЫМ байтам файла (не через string: null-байты в D7 теряются)

function TGoodsCache.BuildSig(const AFileName: string): string;
var
    fs                   : TFileStream;
    b                    : TByteArr;
    i                    : Integer;
    h                    : Cardinal;
begin
    Result := '';
    if (AFileName <> '') and FileExists(AFileName) then begin
        fs := nil;
        try
            fs := TFileStream.Create(AFileName, fmOpenRead or
                fmShareDenyWrite);
            SetLength(b, fs.Size);
            if fs.Size > 0 then fs.ReadBuffer(b[0], fs.Size);
        except
            if fs <> nil then fs.Free;
            Exit; /// файл занят/нет доступа -> пустая сигнатура
        end;                            //try
        if fs <> nil then fs.Free;
        // BASE Magic number: "2166136261"="10000001000111001001110111000101"
        h := 2166136261;
        for i := 0 to High(b) do begin
            h := h xor b[i];            // XOR(Base, Byte)
            // Rebase by Magic number: "16777619"="1000000000000000110010011"
            h := h * 16777619;
        end;                            //for bytes
        Result := IntToHex(h, 8);
    end;                                //if <> ''
end;                                    //func

// ==== ==== ==== ==== ==== ==== Reindex ==== ==== ==== ==== ==== ==== ====

procedure TGoodsCache.Reindex;
var
    i                    : Integer;
begin
    FByArt.Clear;
    FByBar.Clear;
    FLine.Clear;
    for i := 0 to High(FItems) do begin
        FByArt.AddObject(UpperCase(FItems[i].Article), TObject(i));
        if FItems[i].Barcode <> '' then
            FByBar.AddObject(UpperCase(FItems[i].Barcode),
                TObject(i));
        /// каноническая строка прайса = тот же ProductRow, что и при записи
        FLine.Add(UpperCase(FItems[i].Article) + '=' +
            HashHex(ProductRow(FItems[i], Config.RatePer10000)));
    end;                                //for items
end;                                    //proc

// ==== ==== ==== ==== ==== ==== Refresh ==== ==== ==== ==== ==== ==== ==== ==

function TGoodsCache.Refresh(const ABaseName, AClientName: string):
    Boolean;
var
    bs, cs               : string;
    baseChanged, cliChanged: Boolean;
begin
    Result := False;
    bs := BuildSig(ABaseName);
    cs := BuildSig(AClientName); /// '' для пустого имени / отсутствующего файла
    baseChanged := (ABaseName <> FBaseName) or (bs <> FBaseSig);
    cliChanged := (AClientName <> FClientName) or (cs <> FClientSig);
    if not baseChanged and not cliChanged then Exit;  /// ничего не изменилось

    if baseChanged then begin
        FBaseName := ABaseName;
        FBaseSig := bs;
        FBaseItems := nil;
        LoadGoods(ABaseName, FBaseItems);
    end;                                //if base
    if cliChanged then begin
        FClientName := AClientName;
        FClientSig := cs;
        FClientItems := nil;
        if AClientName <> '' then
            LoadGoods(AClientName, FClientItems);
    end;                                //if client

    /// копия базы (records со string -> глубокое присваивание массива)
    FItems := FBaseItems;
    MergeInto(FItems, FClientItems); /// overlay: своё перекрывает, чужое наследуется
    Reindex;
    FCombined := HashHex(FBaseSig + '|' + FClientSig);
    Result := True;
end;                                    //func

// ==== ==== ==== ==== ==== ==== Lookup ==== ==== ==== ==== ==== ==== ==== ==

function TGoodsCache.Find(const ACode: string): Integer;
var
    i                    : Integer;
    s                    : string;
begin
    Result := -1;
    s := UpperCase(Trim(ACode));
    if s = '' then Exit;
    if FByArt.Find(s, i) then begin
        Result := Integer(FByArt.Objects[i]);
        Exit;
    end;                                //if art
    if FByBar.Find(s, i) then
        Result := Integer(FByBar.Objects[i]);
end;                                    //func

function TGoodsCache.Product(const ACode: string): TProduct;
var
    i                    : Integer;
begin
    i := Find(ACode);
    if i >= 0 then Result := FItems[i]
    else Result := EmptyProduct;
end;                                    //func

function TGoodsCache.LineHash(const ACode: string): string;
var
    i                    : Integer;
begin
    Result := '';
    i := FLine.IndexOfName(UpperCase(Trim(ACode)));
    if i >= 0 then Result := FLine.ValueFromIndex[i];
end;                                    //func

end.

