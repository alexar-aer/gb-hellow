/// URL encoding & HTML POST parsing
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//                                                                    //
//      ProjectShop v. 2026.12.05   Shared                            //
//                                                                    //
//      Copyright (C) 2026 Home Computres Inc.                        //
//                                                                    //
//      158 lines, _9 procs, __ consts, __ types, __ globals,         //
//       _5 uses.                                                     //
//                                                                    //
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uHttpCode;

{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}

interface

uses
    /// 2 Common uses:
    Classes,
    SysUtils,

    /// 3 Project uses:
    uTypes,
    uToolsStr,
    uToolsSys;

/// 2 Percent-decoding (+ -> space). Вход: application/x-www-form-urlencoded.
/// Не-ASCII приходит как %XX UTF-8 байты -> результат в кодировке UI.
function UrlDecode(const S: string): string;

/// 1 Обратная операция: UTF-8 байты -> %XX, пробел -> '+'.
function UrlEncode(const S: string): string;

/// 1 Разбор тела POST / query-string в пары "name=value".
/// Имена приводятся к LowerCase (регистронезависимый поиск),
/// значения сохраняются как есть. Повторяющиеся ключи НЕ схлопываются.
procedure ParsePost(const S: string; APairs: TStringList);

/// 2 Скаляры
function PostVal(APairs: TStringList; const AKey, ADef: string): string;
function PostInt(APairs: TStringList; const AKey: string;
    ADef: Int64): Int64;

/// 3 Повторяющиеся ключи (item=0001:2&item=0002:1)
function PostHas(APairs: TStringList; const AKey: string): Boolean;
function PostKeyCount(APairs: TStringList; const AKey: string): Integer;
function PostNth(APairs: TStringList; const AKey: string;
    AIndex: Integer): string;

/// 1 Сборка обратно: пары -> urlencoded строка (для подписи/теста)
function BuildPost(APairs: TStringList): string;

implementation

const
    C_Hex                = '0123456789ABCDEF';

/// Символы, не требующие экранирования в query-строке (RFC 3986 unreserved
/// + подмножество зарезервированных, безопасных в значении поля формы)
function SafeCh(C: Char): Boolean;
begin
    Result := C in ['A'..'Z', 'a'..'z', '0'..'9', '-', '_', '.', '~'];
end;                                    //func

function HexVal(C: Char): Integer;
begin
    case C of
        '0'..'9': Result := Ord(C) - Ord('0');
        'A'..'F': Result := Ord(C) - Ord('A') + 10;
        'a'..'f': Result := Ord(C) - Ord('a') + 10;
        else Result := -1;
    end;                                //case
end;                                    //func

// ==== ==== ==== ==== ==== ==== Codec ==== ==== ==== ==== ==== ==== ====

function UrlDecode(const S: string): string;
var
    i, n, h1, h2         : Integer;
    raw                  : string;
    had                  : Boolean;
begin
    SetLength(raw, Length(S));
    n := 0;
    had := False;
    i := 1;
    while i <= Length(S) do begin
        if (S[i] = '%') and (i + 2 <= Length(S)) then begin
            h1 := HexVal(S[i + 1]);
            h2 := HexVal(S[i + 2]);
            if (h1 >= 0) and (h2 >= 0) then begin
                Inc(n);
                raw[n] := Chr(h1 * 16 + h2);   /// байт как есть
                Inc(i, 3);
                had := True;
                Continue;
            end;
        end;                            //if valid %XX
        Inc(n);
        if S[i] = '+' then raw[n] := ' '
        else raw[n] := S[i];
        Inc(i);
    end;                                //while
    SetLength(raw, n);
    /// Без %XX строка гарантированно ASCII (браузер обязан экранировать
    /// не-ASCII), поэтому перекодировка не нужна и была бы вредна.
    if not had then begin
        Result := raw;
        Exit;
    end;                                //if not had
    Result := FileLineToUI(raw, feUTF8);
end;                                    //func

function UrlEncode(const S: string): string;
var
    i                    : Integer;
    src                  : string;
    c                    : Char;
begin
{$IFDEF FPC}
    src := S;                           /// LCL/FPC строки уже UTF-8
{$ELSE}
    src := UTF8Encode(WideString(S));   /// D7: ANSI-1251 -> UTF-8 байты
{$ENDIF}
    Result := '';
    for i := 1 to Length(src) do begin
        c := src[i];
        if SafeCh(c) then Result := Result + c
        else if c = ' ' then Result := Result + '+'
        else Result := Result + '%' + C_Hex[Ord(c) shr 4]
            + C_Hex[Ord(c) and 15];
    end;                                //for
end;                                    //func

// ==== ==== ==== ==== ==== ==== POST ==== ==== ==== ==== ==== ==== ====

procedure ParsePost(const S: string; APairs: TStringList);
var
    i, p                 : Integer;
    item, nm, vl         : string;
begin
    APairs.Clear;
    i := 1;
    while i <= Length(S) do begin
        p := i;
        while (p <= Length(S)) and (S[p] <> '&') and (S[p] <> ';') do Inc(p);
        item := Copy(S, i, p - i);
        i := p + 1;
        if Trim(item) = '' then Continue;
        p := Pos('=', item);
        if p > 0 then begin
            nm := LowerCase(Trim(Copy(item, 1, p - 1)));
            vl := UrlDecode(Copy(item, p + 1, Length(item)));
        end else begin
            nm := LowerCase(Trim(item));   /// чекбокс/флаг без значения
            vl := '1';
        end;                            //if p>0
        if nm = '' then Continue;
        APairs.Add(nm + '=' + vl);
    end;                                //while
end;                                    //proc

function PostVal(APairs: TStringList; const AKey, ADef: string): string;
var
    i                    : Integer;
begin
    Result := ADef;
    if APairs = nil then Exit;
    i := APairs.IndexOfName(LowerCase(AKey));
    if i >= 0 then Result := APairs.ValueFromIndex[i];
end;                                    //func

function PostInt(APairs: TStringList; const AKey: string;
    ADef: Int64): Int64;
begin
    Result := SI0(PostVal(APairs, AKey, ''), ADef);
end;                                    //func

// ==== ==== ==== ==== ==== ==== Repeated keys ==== ==== ==== ==== ==== ==

function PostHas(APairs: TStringList; const AKey: string): Boolean;
begin
    Result := (APairs <> nil) and
        (APairs.IndexOfName(LowerCase(AKey)) >= 0);
end;                                    //func

function PostKeyCount(APairs: TStringList; const AKey: string): Integer;
var
    i                    : Integer;
    k                    : string;
begin
    Result := 0;
    if APairs = nil then Exit;
    k := LowerCase(AKey);
    for i := 0 to APairs.Count - 1 do
        if LowerCase(APairs.Names[i]) = k then Inc(Result);
end;                                    //func

function PostNth(APairs: TStringList; const AKey: string;
    AIndex: Integer): string;
var
    i, n                 : Integer;
    k                    : string;
begin
    Result := '';
    if APairs = nil then Exit;
    n := 0;
    k := LowerCase(AKey);
    for i := 0 to APairs.Count - 1 do
        if LowerCase(APairs.Names[i]) = k then begin
            if n = AIndex then begin
                Result := APairs.ValueFromIndex[i];
                Break;
            end;                        //if n=AIndex
            Inc(n);
        end;                            //if match
end;                                    //func

// ==== ==== ==== ==== ==== ==== Build ==== ==== ==== ==== ==== ==== ====

function BuildPost(APairs: TStringList): string;
var
    i                    : Integer;
begin
    Result := '';
    if APairs = nil then Exit;
    for i := 0 to APairs.Count - 1 do begin
        if i > 0 then Result := Result + '&';
        Result := Result + UrlEncode(APairs.Names[i]) + '=' +
            UrlEncode(APairs.ValueFromIndex[i]);
    end;                                //for
end;                                    //func

end.