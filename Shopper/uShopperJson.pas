/// Minimal JSON parser / writer (UTF-8 <-> WideString), zero dependencies
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ShopperProject v. 2026.12.05.1                                //
//      Copyright (C) 2026 Home Computers Inc.                        //
//      _260 lines, _16 procs, __ consts, _2 types, __ globals.       //
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uShopperJson;

interface

uses
    SysUtils,
    Classes;

type
    TJsonKind = (jkNull, jkBool, jkNumber, jkString, jkArray,
        jkObject);

    TJsonNode = class
    public
        Kind: TJsonKind;
            Name: WideString;           /// key inside parent object
        Text: WideString;               /// jkString value
        Num: Double;                    /// jkNumber value
        Bool: Boolean;                  /// jkBool value
        Kids: TList;                    /// of TJsonNode

        constructor Create(AKind: TJsonKind);
        destructor Destroy; override;

        /// 6 Accessors
        function Child(const AName: WideString): TJsonNode;
        function Str(const AName: WideString;
            const ADef: WideString = ''): WideString;
        function Int(const AName: WideString; ADef: Integer = 0):
            Integer;
        function Item(AIndex: Integer): TJsonNode;
        function Count: Integer;
        function AsString: string;      /// ANSI for VCL captions

        /// 1 Mutator
        procedure SetStr(const AName, AValue: WideString);
    end;

    TJsonParser = class
    private
        W: WideString;
        P: Integer;
        FAll: TList; /// every node created, for cleanup
        function Ch: WideChar;
        procedure Need(C: WideChar);
        function Make(AKind: TJsonKind): TJsonNode;
        function StrRaw: WideString;
        function Val: TJsonNode;
    public
        function Run(const S: WideString): TJsonNode;
        procedure SkipBom;
        procedure Skip;
    end;

    /// 2 Public tools
function EscW(const W: WideString): WideString;
procedure BuildJson(N: TJsonNode; var O: WideString);
function JsonParseUtf8(const AUtf8: AnsiString): TJsonNode;
function JsonWriteUtf8(ANode: TJsonNode): AnsiString;
function JsonTryParseUtf8(const AUtf8: AnsiString; out ANode:
    TJsonNode): Boolean;

implementation // ==== ==== ==== ==== IMPLEMENTATION ==== ==== ==== ====
// ==== ==== ==== ==== Writer ==== ==== ==== ====

function EscW(const W: WideString): WideString;
var
    i                    : Integer;
    c                    : WideChar;
begin
    Result := '';
    for i := 1 to Length(W) do begin
        c := W[i];
        case c of
            '"': Result := Result + '\"';
            '\': Result := Result + '\\';
            #8: Result := Result + '\b';
            #9: Result := Result + '\t';
            #10: Result := Result + '\n';
            #12: Result := Result + '\f';
            #13: Result := Result + '\r';
            else
                if c < #32 then
                    Result := Result + '\u' + IntToHex(Ord(c), 4)
                else
                    Result := Result + c;
        end;
    end;
end;                                    //func

procedure BuildJson(N: TJsonNode; var O: WideString);
var
    i                    : Integer;
    k                    : TJsonNode;
    num                  : string;
begin
    if N = nil then begin
        O := O + 'null';
        Exit;
    end;
    case N.Kind of
        jkNull: O := O + 'null';
        jkBool: if N.Bool then O := O + 'true' else O := O + 'false';
        jkString: O := O + '"' + EscW(N.Text) + '"';
        jkNumber: begin
                if Abs(N.Num - Trunc(N.Num)) < 0.0000001 then
                    num := Format('%.0f', [N.Num])
                else begin
                    num := FloatToStr(N.Num);
                    num := StringReplace(num, DecimalSeparator, '.',
                        [rfReplaceAll]);
                end;
                O := O + num;
            end;
        jkArray: begin
                O := O + '[';
                for i := 0 to N.Kids.Count - 1 do begin
                    if i > 0 then O := O + ',';
                    BuildJson(TJsonNode(N.Kids[i]), O);
                end;
                O := O + ']';
            end;
        jkObject: begin
                O := O + '{';
                for i := 0 to N.Kids.Count - 1 do begin
                    if i > 0 then O := O + ',';
                    k := TJsonNode(N.Kids[i]);
                    O := O + '"' + EscW(k.Name) + '":';
                    BuildJson(k, O);
                end;
                O := O + '}';
            end;
    end;
end;                                    //proc
// ==== ==== ==== ==== Public ==== ==== ==== ====

function JsonParseUtf8(const AUtf8: AnsiString): TJsonNode;
var
    W                    : WideString;
    ps                   : TJsonParser;
begin
    Result := nil;
    W := UTF8Decode(AUtf8);
    /// Delete DOM:
    if (Length(W) > 0) and (W[1] = #$FEFF) then Delete(W, 1, 1);
    if (Length(W) > 0) and (W[1] = #$FFFE) then Delete(W, 1, 1);

    if W <> '' then begin
        ps := TJsonParser.Create;
        try
            Result := ps.Run(W);
        finally
            ps.Free;
        end;
    end;                                //if <>''
end;                                    //func

function JsonTryParseUtf8(const AUtf8: AnsiString; out ANode:
    TJsonNode): Boolean;
begin
    try
        ANode := JsonParseUtf8(AUtf8);
        Result := ANode <> nil;
    except
        Result := False; /// плохой файл не роняет таймер
    end;
end;

function JsonWriteUtf8(ANode: TJsonNode): AnsiString;
var
    w                    : WideString;
begin
    w := '';
    BuildJson(ANode, w);
    Result := UTF8Encode(w);
end;                                    //func

{ TJsonNode }

constructor TJsonNode.Create(AKind: TJsonKind);
begin
    inherited Create;
    Kind := AKind;
    Kids := TList.Create;
end;

destructor TJsonNode.Destroy;
var
    i                    : Integer;
begin
    for i := 0 to Kids.Count - 1 do
        TJsonNode(Kids[i]).Free;
    Kids.Free;
    inherited;
end;

function TJsonNode.Child(const AName: WideString): TJsonNode;
var
    i                    : Integer;
begin
    Result := nil;
    for i := 0 to Kids.Count - 1 do
        if TJsonNode(Kids[i]).Name = AName then begin
            Result := TJsonNode(Kids[i]);
            Exit;
        end;
end;                                    //func

function TJsonNode.Str(const AName, ADef: WideString): WideString;
var
    n                    : TJsonNode;
begin
    n := Child(AName);
    if (n <> nil) and (n.Kind = jkString) then
        Result := n.Text
    else
        Result := ADef;
end;                                    //func

function TJsonNode.Int(const AName: WideString; ADef: Integer):
    Integer;
var
    n                    : TJsonNode;
begin
    n := Child(AName);
    if (n <> nil) and (n.Kind = jkNumber) then
        Result := Trunc(n.Num)
    else
        Result := ADef;
end;                                    //func

function TJsonNode.Item(AIndex: Integer): TJsonNode;
begin
    if (AIndex >= 0) and (AIndex < Kids.Count) then
        Result := TJsonNode(Kids[AIndex])
    else
        Result := nil;
end;                                    //func

function TJsonNode.Count: Integer;
begin
    Result := Kids.Count;
end;                                    //func

function TJsonNode.AsString: string;
begin
    Result := Text;                     /// WideString -> ANSI (locale)
end;                                    //func

procedure TJsonNode.SetStr(const AName, AValue: WideString);
var
    n                    : TJsonNode;
begin
    n := Child(AName);
    if n = nil then begin
        n := TJsonNode.Create(jkString);
        n.Name := AName;
        Kids.Add(n);
    end;
    n.Kind := jkString;
    n.Text := AValue;
end;                                    //proc

// ==== ==== ==== ==== Parser ==== ==== ==== ====

procedure TJsonParser.Skip;
begin
    while (P <= Length(W)) and (W[P] <= #32) do Inc(P);
end;

procedure TJsonParser.SkipBom;
begin
    /// UTF-8 BOM после декодирования = U+FEFF (и зеркальный U+FFFE)
    while (P <= Length(W)) and ((W[P] = #$FEFF) or (W[P] = #$FFFE)) do
        Inc(P);
end;

function TJsonParser.Ch: WideChar;
begin
    if P <= Length(W) then Result := W[P] else Result := #0;
end;

procedure TJsonParser.Need(C: WideChar);
begin
    Skip;
    if Ch <> C then
        raise Exception.Create('JSON: expected "' + C + '"');
    Inc(P);
end;

function TJsonParser.Make(AKind: TJsonKind): TJsonNode;
begin
    Result := TJsonNode.Create(AKind);
    FAll.Add(Result);
end;

function TJsonParser.StrRaw: WideString;
var
    c                    : WideChar;
    code                 : Integer;
begin
    Need('"');
    Result := '';
    while True do begin
        c := Ch;
        if c = #0 then
            raise Exception.Create('JSON: unterminated string');
        Inc(P);
        if c = '"' then Break;
        if c = '\' then begin
            c := Ch;
            Inc(P);
            case c of
                '"': Result := Result + '"';
                '\': Result := Result + '\';
                '/': Result := Result + '/';
                'b': Result := Result + #8;
                'f': Result := Result + #12;
                'n': Result := Result + #10;
                'r': Result := Result + #13;
                't': Result := Result + #9;
                'u': begin
                        code := StrToIntDef('$' + string(Copy(W, P,
                            4)), -1);
                        if code < 0 then
                            raise
                                Exception.Create('JSON: bad \u escape');
                        Result := Result + WideChar(code);
                        Inc(P, 4);
                    end;
                else raise Exception.Create('JSON: bad escape');
            end;
        end else
            Result := Result + c;
    end;
end;                                    //func

function TJsonParser.Val: TJsonNode;
var
    c                    : WideChar;
    nm                   : WideString;
    kid                  : TJsonNode;
    start                : Integer;
    s                    : string;
begin
    Skip;
    c := Ch;
    if c = '{' then begin
        Result := Make(jkObject);
        Inc(P);
        Skip;
        if Ch = '}' then begin
            Inc(P);
            Exit;
        end;
        while True do begin
            nm := StrRaw;
            Need(':');
            kid := Val;
            kid.Name := nm;
            Result.Kids.Add(kid);
            Skip;
            if Ch = ',' then begin
                Inc(P);
                Continue;
            end;
            Need('}');
            Break;
        end;
    end else if c = '[' then begin
        Result := Make(jkArray);
        Inc(P);
        Skip;
        if Ch = ']' then begin
            Inc(P);
            Exit;
        end;
        while True do begin
            kid := Val;
            Result.Kids.Add(kid);
            Skip;
            if Ch = ',' then begin
                Inc(P);
                Continue;
            end;
            Need(']');
            Break;
        end;
    end else if c = '"' then begin
        Result := Make(jkString);
        Result.Text := StrRaw;
    end else if (c = '-') or ((c >= '0') and (c <= '9')) then begin
        start := P;
        while (P <= Length(W))
            and (Pos(string(W[P]), '-+.eE0123456789') > 0) do Inc(P);
        s := string(Copy(W, start, P - start));
        Result := Make(jkNumber);
        Result.Num := StrToFloatDef(
            StringReplace(s, '.', DecimalSeparator, [rfReplaceAll]),
            0);
    end else if Copy(W, P, 4) = 'true' then begin
        Result := Make(jkBool);
        Result.Bool := True;
        Inc(P, 4);
    end else if Copy(W, P, 5) = 'false' then begin
        Result := Make(jkBool);
        Result.Bool := False;
        Inc(P, 5);
    end else if Copy(W, P, 4) = 'null' then begin
        Result := Make(jkNull);
        Inc(P, 4);
    end else begin
        if P > Length(W) then
            raise Exception.Create('JSON: unexpected end of input at '
                +
                IntToStr(P))
        else
            raise
                Exception.CreateFmt('JSON: unexpected token #%d at %d: "%s"',
                [Ord(W[P]), P, Copy(W, P, 12)]);
    end;
end;                                    //func

function TJsonParser.Run(const S: WideString): TJsonNode;
var
    i                    : Integer;
begin
    W := S;
    P := 1;
    FAll := TList.Create;
    try
        try
            Result := Val;
        except
            /// Free every partially-built node, return nil
            for i := 0 to FAll.Count - 1 do
                TJsonNode(FAll[i]).Free;
            Result := nil;
        end;
    finally
        FAll.Free;
    end;
end;                                    //func

end. // ==== ==== ==== ==== ==== ==== ==== END. ==== ==== ==== ==== ====

