/// Absolute path helpers (shared D7/FPC)
unit uPaths;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}

interface

uses SysUtils,
    StrUtils,
    Types,
    uConsts,
    uToolsStr;

function AbsPath(const APath, ABase: string): string;
function AbsDir(const APath, ABase: string): string;
function NormPath(const P: string): string;
function NormDir(const D: string): string;

implementation

function AbsPath(const APath, ABase: string): string;
var
    parts, keep          : TStringDynArray;
    i, n                 : integer;
    s, drive             : string;
    tail                 : boolean;
begin
    Result := '';
    if APath = '' then Exit;
    s := StringReplace(APath, '/', DirSep, [rfReplaceAll]);
    /// относительный -> достраиваем от базы ДО любой нормализации
    if not ((Copy(s, 1, 2) = '\\') or ((Length(s) >= 2) and (s[2] =
        ':'))) then
        s := IncludeTrailingPathDelimiter(ABase) + s;
    s := ExpandFileName(s);
    if Copy(s, 1, 2) = '\\' then Result := (s)
    else begin
        tail := s[Length(s)] = DirSep;
        drive := '';
        if (Length(s) >= 2) and (s[2] = ':') then begin
            drive := Copy(s, 1, 2);
            s := Copy(s, 3, Length(s));
        end;
        keep := nil;
        n := 0;
        parts := nil;
        SplitStr(s, DirSep, parts);
        for i := 0 to High(parts) do begin
            if (parts[i] = '') or (parts[i] = '.') then Continue;
            if parts[i] = '..' then begin
                if n > 0 then Dec(n);
                Continue;
            end;
            SetLength(keep, n + 1);
            keep[n] := parts[i];
            Inc(n);
        end;
        Result := drive;
        for i := 0 to n - 1 do Result := Result + DirSep + keep[i];
        if Result = '' then Result := DirSep;
        if tail then Result := IncludeTrailingPathDelimiter(Result);
    end;                                //else if ='//'
end;

function AbsDir(const APath, ABase: string): string;
begin
    Result := IncludeTrailingPathDelimiter(AbsPath(APath, ABase));
end;

function NormDir(const D: string): string;
begin
    Result :=
        IncludeTrailingPathDelimiter(NormPath(ExpandFileName(D)));
end;

function NormPath(const P: string): string;
var
    parts, keep          : TStringDynArray;
    i, n                 : integer;
    s, drive             : string;
    tail                 : boolean;
begin
    Result := ('');
    if P <> '' then begin
        s := StringReplace(P, '/', DirSep,
            [rfReplaceAll]);
        if Copy(s, 1, 2) = '\\' then
            Result := (s)               //Save comments
        else begin                      /// UNC не трогаем
            tail := s[Length(s)] = DirSep;
            drive := '';
            if (Length(s) >= 2) and (s[2] = ':') then begin
                drive := Copy(s, 1, 2);
                s := Copy(s, 3, Length(s));
            end;
            SplitStr(s, DirSep, parts);
            keep := nil;
            n := 0;
            for i := 0 to High(parts) do begin
                if (parts[i] = '') or (parts[i] = '.') then Continue;
                if parts[i] = '..' then begin
                    if n > 0 then Dec(n);
                    Continue;
                end;
                SetLength(keep, n + 1);
                keep[n] := parts[i];
                Inc(n);
            end;
            Result := drive;
            for i := 0 to n - 1 do
                Result := Result + DirSep + keep[i];
            if Result = '' then Result := DirSep;
            if tail then
                Result := IncludeTrailingPathDelimiter(Result);
        end;                            //else if Copy(s, 1, 2) ='\\'
    end;                                //if
end;                                    //func

end.

