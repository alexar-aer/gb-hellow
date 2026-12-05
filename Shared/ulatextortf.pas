/// LaTeX-like -> RTF / plain (shared)
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uLaTeXToRTF;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    SysUtils;

function LaTeXToRTF(const S: string): string;
function LaTeXToPlain(const S: string): string;

implementation

function LaTeXToRTF(const S: string): string;
var
    i                    : Integer;
    Res                  : string;

    procedure Add(const Txt: string);
    begin
        Res := Res + Txt;
    end;

    procedure EmitUntilClose;
    begin
        while (i <= Length(S)) and (S[i] <> '}') do begin
            Add(S[i]);
            Inc(i);
        end;
        Inc(i);
    end;

begin
    Res := '{\rtf1\ansi\deff0 {\fonttbl {\f0 Tahoma;}} \fs20 ';
    i := 1;
    while i <= Length(S) do begin
        if (S[i] = '\') and (i < Length(S)) then begin
            if Copy(S, i, 8) = '\textbf{' then begin
                Inc(i, 8);
                Add('\b ');
                EmitUntilClose;
                Add('\b0 ');
            end else if Copy(S, i, 8) = '\textit{' then begin
                Inc(i, 8);
                Add('\i ');
                EmitUntilClose;
                Add('\i0 ');
            end else if Copy(S, i, 11) = '\underline{' then begin
                Inc(i, 11);
                Add('\ul ');
                EmitUntilClose;
                Add('\ul0 ');
            end else if Copy(S, i, 4) = '\par' then begin
                Add('\par ');
                Inc(i, 4);
            end else begin
                Add(S[i]);
                Inc(i);
            end;
        end else if S[i] = #13 then begin
            Add('\par ');
            Inc(i);
            if (i <= Length(S)) and (S[i] = #10) then Inc(i);
        end else if S[i] = #10 then begin
            Add('\par ');
            Inc(i);
        end else begin
            if S[i] in ['{', '}', '\'] then Add('\' + S[i]) else
                Add(S[i]);
            Inc(i);
        end;
    end;
    Result := Res + '}';
end;

function LaTeXToPlain(const S: string): string;
var
    i                    : Integer;
begin
    Result := '';
    i := 1;
    while i <= Length(S) do begin
        if (S[i] = '\') and (i < Length(S)) then begin
            if Copy(S, i, 8) = '\textbf{' then Inc(i, 8)
            else if Copy(S, i, 8) = '\textit{' then Inc(i, 8)
            else if Copy(S, i, 11) = '\underline{' then Inc(i, 11)
            else if Copy(S, i, 4) = '\par' then begin
                Result := Result + #13#10;
                Inc(i, 4);
            end else begin
                Result := Result + S[i];
                Inc(i);
            end;
        end else if S[i] = #13 then begin
            Result := Result + #13#10;
            Inc(i);
            if (i <= Length(S)) and (S[i] = #10) then Inc(i);
        end else if S[i] = #10 then begin
            Result := Result + #13#10;
            Inc(i);
        end else begin
            if S[i] <> '}' then Result := Result + S[i];
            Inc(i);
        end;
    end;
end;

end.

