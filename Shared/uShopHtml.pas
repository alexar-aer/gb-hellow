/// shop.html generator: OFFLINE_CSV embed + KZ/RUB currency (shared UTF-8)
unit uShopHtml;
interface
uses
    /// 2 Common uses:
    SysUtils,
    Classes,

    /// 9 Project uses:
    uConsts,
    uTypes,
    uToolsStr,
    uCalc,
    uConfig,
    uCSVparse,
    uPriceList,
    uHash,
    uShopperTools;

/// Перегенерация, если изменились источник/курс/комиссия (штамп в web\)
procedure RegenerateShopHtml;
implementation

function U(const S: string): string;    /// UI -> UTF-8 bytes
begin
{$IFDEF FPC}
    Result := S;
{$ELSE}
    Result := UTF8Encode(WideString(S));
{$ENDIF}
end;

function SourcePrices(out AIsAmway: Boolean): string;
begin
    Result := Config.PathPrices + C_WEB_GOODS_NAME;
    AIsAmway := FileExists(Result);
    if not AIsAmway then Result := Config.PathPrices + CSV_FILE_NAME;
    if not FileExists(Result) then
        Result := Config.PathBase + CSV_FILE_NAME;
end;

function StampOf(const ASrc: string): string;
begin
    Result := FileETag(ASrc) + '|' + LZ(Config.RatePer10000, 1) + '|'
        +
        LZ(Config.FeeComission, 1);
end;

procedure RegenerateShopHtml;
var
    src, stampFile, stamp: string;
    isAmway              : Boolean;
    prods                : TProductDynArray;
    sl                   : TStringList;
    i                    : Integer;
    fee, rate            : Int64;
begin
    src := SourcePrices(isAmway);
    if not FileExists(src) then Exit;
    stampFile := Config.PathWeb + 'shop.html.stamp';
    stamp := StampOf(src);
    if FileExists(Config.PathWeb + 'shop.html')
        and FileExists(stampFile)
        and (ReadFileRaw(stampFile) = AnsiString(stamp)) then Exit;

    fee := Config.FeeComission;
    rate := Config.RatePer10000;
    LoadGoods(src, prods);

    sl := TStringList.Create;
    try
        /// ---- head / style ----
        sl.Add('<!doctype html><html lang="ru"><head><meta charset="utf-8">');
        sl.Add('<meta name="viewport" content="width=device-width,initial-scale=1">');
        sl.Add('<title>Shopper</title><style>');
        sl.Add('body{margin:0;font:14px Tahoma;background:#f2efe9;color:#1d2b23}');
        sl.Add('header{background:#123f2e;color:#fff;padding:10px 16px;display:flex;gap:12px;align-items:center}');
        sl.Add('#grid{display:grid;grid-template-columns:repeat(auto-fill,minmax(210px,1fr));gap:12px;padding:16px}');
        sl.Add('.card{background:#fff;border-radius:10px;padding:10px;box-shadow:0 1px 3px #0002}');
        sl.Add('.price{font-size:18px;font-weight:700}.btn{background:#f0b429;border:0;border-radius:8px;padding:8px 12px;font-weight:700;cursor:pointer}');
        sl.Add('#cart{position:fixed;right:12px;top:64px;width:300px;background:#123f2e;color:#fff;border-radius:12px;padding:12px}');
        sl.Add('</style></head><body>');
        sl.Add('<header><b>Shopper</b><span id=src>' +
            U(ExtractFileName(src)) + '</span>'
            + '<button class=btn data-cur=KZ>' + C_SYM_TG_UTF8 +
            '</button>'
            + '<button class=btn data-cur=RUB>' + C_SYM_RUB_UTF8 +
            '</button>'
            + '<span id=queue></span></header>');
        sl.Add('<main><input id=q placeholder="Поиск / артикул" style="width:60%;padding:8px;margin:12px 16px 0">'
            + '<div id=grid></div></main>');
        sl.Add('<aside id=cart><b>Корзина</b><div id=items></div>'
            +
            '<div id=total></div><button class=btn id=send>Заказать</button></aside>');
        /// ---- настройки цен: KZ = розница + комиссия; RUB = из Amway_goods или пересчёт ----
        sl.Add('<script>const ADJ={fee:' + LZ(fee, 1) + ',rate:' +
            LZ(rate, 1)
            + ',amway:' + IfThen(isAmway, 'true', 'false') + '};'
            + 'const CUR={KZ:"' + C_SYM_TG_UTF8 + '",RUB:"' +
            C_SYM_RUB_UTF8 + '"};let cur="KZ";</script>');
        /// ---- OFFLINE_CSV: содержимое прайса (канонические строки COL_*) ----
        sl.Add('<script id="OFFLINE_CSV" type="text/plain">');
        sl.Add('GROUP;' + C_CSV_HEADER +
            ';PRODUCT;VOLUME;RETAIL;BUY;WHOLESALE;PV;BARCODE;URL;COMMENT');
        for i := 0 to High(prods) do
            sl.Add(U(ProductRow(prods[i], rate)));
        sl.Add('</script>');
        /// ---- app js ----
        sl.Add('<script>');
        sl.Add('let rows=[],cart={};');
        sl.Add('function extra(c,k){const m=c.match(new RegExp("(?:^|;)"+k+"=([^;]*)"));return m?+m[1]:0;}');
        sl.Add('function parse(t){return t.trim().split(/\r?\n/).filter(l=>l&&l.indexOf("' + C_CSV_HEADER +
            '")<0&&/^\d/.test(l.split(";")[1]||l.split(";")[0]))');
        sl.Add(' .map(l=>{const c=l.split(";");const retail=+c[4]||0;');
        sl.Add('  const kz=Math.round(retail*(100+ADJ.fee)/100);');
        sl.Add('  const rubr=extra(c[10]||"","RUBr");');
        sl.Add('  const rub=rubr?Math.round(rubr*(100+ADJ.fee)/100):Math.round(kz*ADJ.rate/10000);');
        sl.Add('  return{g:c[0],a:c[1],n:c[2],w:c[3],kz,rub,pv:(+c[7]||0)/100,img:c[8]+".jpg",u:c[9]};});}');
        sl.Add('async function load(){try{const r=await fetch("/api/prices");if(!r.ok)throw 0;rows=parse(await r.text());}');
        sl.Add('catch(e){rows=parse(document.getElementById("OFFLINE_CSV").textContent);}render();}');
        sl.Add('function render(){const q=document.getElementById("q").value.toLowerCase();');
        sl.Add(' document.getElementById("grid").innerHTML=rows.filter(r=>(r.a+r.n).toLowerCase().includes(q)).map(r=>');
        sl.Add('  `<div class=card><img src="/images/${r.img}" width=120 height=120 onerror="this.style.visibility=''hidden''">');
        sl.Add('   <div>${r.n}</div><div class=price>${cur=="KZ"?r.kz:r.rub} ${CUR[cur]}</div>');
        sl.Add('   <button class=btn onclick="add(''${r.a}'')">В корзину</button></div>`).join("");}');
        sl.Add('function add(a){cart[a]=(cart[a]||0)+1;showCart();}');
        sl.Add('function showCart(){const e=document.getElementById("items");let t=0;');
        sl.Add(' e.innerHTML=Object.keys(cart).map(a=>{const r=rows.find(x=>x.a==a);if(!r)return"";');
        sl.Add('  const p=cur=="KZ"?r.kz:r.rub;t+=p*cart[a];return `<div>${r.n} x${cart[a]} = ${p*cart[a]} ${CUR[cur]}</div>`;}).join("");');
        sl.Add(' document.getElementById("total").textContent="Итого: "+t+" "+CUR[cur];}');
        sl.Add('document.getElementById("send").onclick=async()=>{const user=prompt("Код клиента:");if(!user)return;');
        sl.Add(' const body=JSON.stringify({user,items:Object.keys(cart).map(id=>({id,qty:cart[id]}))});');
        sl.Add(' try{const r=await fetch("/api/order",{method:"POST",body});const j=await r.json();');
        sl.Add('  alert(j.ok?"Заказ принят: "+j.file:"Ошибка: "+j.error);if(j.ok){cart={};showCart();}}');
        sl.Add(' catch(e){localStorage.setItem("queue",body);document.getElementById("queue").textContent="Очередь: 1";} };');
        sl.Add('document.getElementById("q").oninput=render;');
        sl.Add('document.querySelectorAll("[data-cur]").forEach(b=>b.onclick=()=>{cur=b.dataset.cur;render();showCart();});');
        sl.Add('load();');
        sl.Add('</script></body></html>');
        WriteFileAtomic(Config.PathWeb + 'shop.html',
            AnsiString(sl.Text));
        WriteFileAtomic(stampFile, AnsiString(stamp));
    finally
        sl.Free;
    end;
end;                                    //proc

end.

