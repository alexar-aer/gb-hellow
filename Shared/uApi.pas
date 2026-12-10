/// Implements API helpers: MD5 response signing and line hash
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
//      ProjectShop v. 2026.12.07                                       //
//      Copyright (C) 2026 Home Computres Inc.                          //
// Stats: lines=46 code=20 procs=3
// ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ==== ====
unit uApi;
{$IFDEF FPC}{$MODE objfpc}{$H+}{$ENDIF}
interface
uses
    /// Common uses:
    SysUtils,

    /// Project uses:
    uConsts;

const
    C_API_SECRET         = 'AmwayShopSvc2026';
    C_LINEHASH_LEN       = 8;

function Md5Hex(const AText: string): string; //func
function SignResponse(const ABody: string): string; //func
function LineHash(const AArticle, AName: string; APriceKZ,
    AQty: Integer): string;             //func

implementation
uses
    IdHashMessageDigest;                //Indy 9

function Md5Hex(const AText: string): string; //func
var
    md5                  : TIdHashMessageDigest5;
begin
    Result := '';
    md5 := TIdHashMessageDigest5.Create;
    try
        Result := md5.AsHex(md5.HashValue(AText));
    finally
        md5.Free;
    end;
end;                                    //func

function SignResponse(const ABody: string): string; //func
begin
    Result := Md5Hex(ABody + '#' + C_API_SECRET);
end;                                    //func

function LineHash(const AArticle, AName: string; APriceKZ,
    AQty: Integer): string;             //func
begin
    Result := Copy(Md5Hex(AArticle + '|' + AName + '|' +
        IntToStr(APriceKZ) + '|' + IntToStr(AQty)), 1,
        C_LINEHASH_LEN);
end;                                    //func

initialization
finalization
end.                                    // ==== END ====

