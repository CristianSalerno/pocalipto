/* CARTELES PINTADOS: cada cartel del juego que va horneado en assets/carteles/carteles.png.
   cartel(clave, ancho m, alto m, píxeles de ancho, unidades de ancho, (W,H)=>svg). La clave es la que usa scripts/3d/rotulos.gd.
   Hornear: python3 tools/letras/carteles.py */
const CR='#eadfbf',RJ='#a8231a',RO='#6d130e',NG='#23201d',OC='#d99a2b',AZ='#1f3f6e',VE='#2f5240';
const PLAN={sx:.95,sy:1.45,w:1.05,r:.62,cor:'chaflan',gap:1.55},OESTE={sx:1.12,sy:1.25,w:.88,r:.75,cor:'curva',gap:2.1,slab:.46},
CHAPA={sx:1.05,sy:1.5,w:.55,r:.9,cor:'curva',gap:1.3},GOST={sx:1,sy:1.25,w:.72,r:.5,cor:'chaflan',gap:1.35},
PAPEL={sx:1,sy:1.05,w:1.12,r:.5,cor:'chaflan',gap:1.7,jit:.32,seed:11,cap:'square',jn:'bevel'},ROTU={sx:1.05,sy:1.1,w:.62,r:.8,cor:'curva',gap:1.4,jit:.34,seed:5,cap:'round',jn:'round'},
GOOGIE={sx:1.15,sy:1,w:.82,r:.95,cor:'curva',gap:1.6,jit:.2,seed:3,cap:'butt'},GARRA={sx:1,sy:1.35,w:.55,r:.1,cor:'chaflan',gap:1.35,jit:.55,seed:8,cap:'butt',jn:'miter'};
const PT="'PTN'",YT="'Yellowtail'";
const L=[];const cartel=(k,w,h,px,W,f)=>{const H=Math.round(W*h/w);px=Math.round(px*.94);L.push([k,w,h,px,Math.round(px*h/w),`<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 ${W} ${H}" width="${px}" height="${Math.round(px*h/w)}">${f(W,H)}<rect width="${W}" height="${H}" filter="url(#grano)" opacity=".28"/></svg>`])};
/* renglón de imprenta que nunca se sale: mx = ancho máximo (Chrome lo aprieta con textLength solo si hace falta; ver carteles.py) */
const N=(t,x,y,s,c,mx,an='middle',fam=PT,mas='')=>`<text x="${x}" y="${y}" font-size="${s}" font-family="${fam}" font-weight="${fam==PT?700:400}" fill="${c}" text-anchor="${an}" data-mx="${mx}" ${mas}>${t}</text>`;
let NU=0;/* cada cartel toma otro trozo de la mancha: ninguno se gasta igual que otro */
const mancha=(W,H,f,op)=>{const x=(++NU*733)%5000,y=(NU*419)%4000;return `<svg width="${W}" height="${H}"><g transform="translate(${-x} ${-y})"><rect x="${x}" y="${y}" width="${W}" height="${H}" filter="url(#${f})" opacity="${op}"/></g></svg>`};
const usado=(W,H,s,f='oxido',op=1)=>s+mancha(W,H,f,op);
const marco=(W,H,m,c,g=5,r=0)=>`<rect x="${m}" y="${m}" width="${W-2*m}" height="${H-2*m}" rx="${r}" fill="none" stroke="${c}" stroke-width="${g}"/>`;
const tornillos=(W,H,m,r=7)=>[[m,m],[W-m,m],[m,H-m],[W-m,H-m]].map(p=>torn(...p,r)).join('');

/* ---------- dibujitos de oficio, en una caja de 100x100 centrada en 0,0 */
const ico={
 pan:(a,b)=>P('M-44 14Q-46 -26 0 -26T44 14Q44 28 0 28T-44 14Z',a)+[-22,0,22].map(x=>P(`M${x-9} -14L${x+5} 10`,'none',`stroke="${b}" stroke-width="7"`)).join(''),
 cruz:a=>P('M-14 -42H14V-14H42V14H14V42H-14V14H-42V-14H-14Z',a),
 copa:(a,b)=>P('M-26 -40H26L18 40H-18Z',a)+P('M-20 -14H20L15 32H-15Z',b),
 cucharon:(a,b)=>P('M-44 0H44Q42 36 0 38T-44 0Z',a)+[-18,0,18].map(x=>P(`M${x} -12Q${x-9} -22 ${x} -30T${x} -46`,'none',`stroke="${a}" stroke-width="6"`)).join(''),
 carta:(a,b)=>P('M-46 -30H46V30H-46Z',a)+P('M-44 -26L0 8L44 -26','none',`stroke="${b}" stroke-width="7"`),
 fuego:(a,b)=>P('M4 -48Q40 -10 32 16Q26 44 0 44T-32 14Q-32 -6 -14 -20Q-12 -4 -2 -6Q8 -20 4 -48Z',a)+P('M2 6Q18 18 12 32Q8 40 0 40T-13 28Q-13 16 2 6Z',b),
 rollo:(a,b)=>C(0,0,44,a)+[0,1,2,3,4].map(i=>C(Math.cos(i*1.257-1.57)*25,Math.sin(i*1.257-1.57)*25,10.5,b)).join('')+C(0,0,5,b),
 estrella:a=>est(0,2,46,a),
 libro:(a,b)=>P('M-46 -28Q-20 -38 0 -24Q20 -38 46 -28V28Q20 20 0 32Q-20 20 -46 28Z',a)+P('M0 -22V28','none',`stroke="${b}" stroke-width="6"`),
 gota:(a,b)=>[[-24,6],[24,6],[0,-10]].map(([x,y])=>P(`M${x} ${y-34}Q${x+22} ${y} ${x+18} ${y+14}Q${x+12} ${y+30} ${x} ${y+30}T${x-18} ${y+14}Q${x-22} ${y} ${x} ${y-34}Z`,a,`stroke="${b}" stroke-width="4"`)).join(''),
 ondas:(a,b)=>P('M-5 -10H5L14 46H-14Z',a)+C(0,-16,9,a)+[24,40].map(r=>P(`M${-r*.75} ${-16-r*.66}Q${-r*1.2} -16 ${-r*.75} ${-16+r*.66}M${r*.75} ${-16-r*.66}Q${r*1.2} -16 ${r*.75} ${-16+r*.66}`,'none',`stroke="${a}" stroke-width="7"`)).join(''),
 rueda:(a,b)=>C(0,0,44,a)+C(0,0,31,b)+C(0,0,10,a)+[0,1,2,3].map(i=>P('M-40 0H40','none',`stroke="${a}" stroke-width="7" transform="rotate(${i*45})"`)).join(''),
 metro:a=>P('M-46 38L-22 -40L0 6L22 -40L46 38H22L16 10L0 40L-16 10L-22 38Z',a),
 pescado:(a,b)=>P('M-46 0Q-14 -34 20 -4L46 -24V24L20 4Q-14 34 -46 0Z',a)+C(-26,-4,5,b),
 bala:(a,b)=>P('M-12 44V-14Q-10 -38 0 -46Q10 -38 12 -14V44Z',a)+R(-15,34,30,8,b)+P('M-12 -8H12','none',`stroke="${b}" stroke-width="5"`),
 sol:a=>C(0,0,22,a)+Array.from({length:12},(_,i)=>P('M0 -30L5 -46H-5Z',a,`transform="rotate(${i*30})"`)).join(''),
 espiga:a=>[-1,1].map(s=>[0,1,2,3].map(i=>`<ellipse cx="${s*15}" cy="${24-i*20}" rx="7" ry="15" fill="${a}" transform="rotate(${s*32} ${s*15} ${24-i*20})"/>`).join('')).join('')+R(-3,-46,6,92,a),
 jarra:(a,b)=>P('M-32 -34H18V40H-32Z',a)+P('M18 -20H38V22H18','none',`stroke="${a}" stroke-width="9"`)+R(-25,-14,36,46,b),
 casa:(a,b)=>P('M-36 42V-30H36V42Z',a)+[-20,4].map(x=>[-18,4].map(y=>R(x,y,16,14,b)).join('')).join('')+R(-7,26,14,16,b),
};
const oficio=(k,x,y,s,a,b)=>`<g transform="translate(${x} ${y}) scale(${s})">${ico[k](a,b)}</g>`;

/* ---------- SOVIÉTICOS: Plan quinquenal. Cuatro pinturas distintas, cada oficio con su dibujo */
const TINTAS={rojo:[RJ,CR,RO,CR,CR,RJ],negro:[NG,OC,'#7a1510',CR,RJ,CR],crema:[CR,RJ,'#d3bf8e',NG,RJ,CR],azul:[AZ,CR,'#0f2342',CR,CR,AZ],verde:[VE,CR,'#152b20',CR,OC,VE]};
/* fondo, letra, sombra, letra chica, cuña, dibujo */
const oficial=(ru,en,tinta,dib,lado='i')=>(W,H)=>{const [f,l,s,ch,cu,di]=TINTAS[tinta],q=H*1.02,m=H*.13;
 let fondo='',x0=m,x1=W-m,ix=0,yr=.37,yc=.87,hr=/[ЙЁ]/.test(ru)?.44:.5;
 if(lado=='i'){x0=q+H*.24;ix=q*.45;fondo=P(`M0 0H${q+H*.16}L${q-H*.2} ${H}H0Z`,cu)+P(`M${q+H*.2} 0h${H*.07}L${q-H*.09} ${H}h-${H*.07}Z`,cu)}
 if(lado=='d'){x1=W-q-H*.2;ix=W-q*.5;fondo=C(W-q*.5,H*.5,H*.72,cu)+C(W-q*.5,H*.5,H*.8,'none',`stroke="${cu}" stroke-width="${H*.025}"`)}
 if(lado=='f'){fondo=R(0,H*.7,W,H*.3,cu)+R(0,H*.655,W,H*.02,cu);yr=.36;yc=.92;hr=/[ЙЁ]/.test(ru)?.42:.48}
 const cx=(x0+x1)/2,mx=x1-x0;
 return usado(W,H,R(0,0,W,H,f)+fondo+`<g filter="url(#gasto)">${ix?oficio(dib,ix,H*.5,H/138,di,cu):''}${T(ru,cx,H*(hr<.45&&lado!='f'?.4:yr),H*hr,mx,PLAN,[...ext(6,H*.026,H*.03,s),{c:l}])}</g>${N(en,cx,H*yc,H*.2,lado=='f'?di:ch,mx*(lado=='d'?.93:1))}`+marco(W,H,H*.035,s,H*.018),'oxido',.6)};
const portal=(ru,en,t,d,l)=>cartel(ru,2.9,.68,864,1200,oficial(ru,en,t,d,l));
const portico=(ru,en,t,d)=>cartel(ru,7.3,.54,1400,2400,(W,H)=>{const [f,l,s,ch,cu,di]=TINTAS[t],q=H*1.05,x1=W*.655;return usado(W,H,R(0,0,W,H,f)+P(`M0 0H${q}L${q-H*.36} ${H}H0Z`,cu)+P(`M${x1+H*.3} 0H${W}V${H}H${x1-H*.06}Z`,ch==CR?CR:NG)+P(`M${x1+H*.17} 0h${H*.07}L${x1-H*.12} ${H}h-${H*.07}Z`,cu)+
  `<g filter="url(#gasto)">${oficio(d,q*.42,H*.5,H/140,di,cu)}${T(ru,(q+x1)/2+H*.05,H*.49,H*.66,x1-q-H*.25,PLAN,[...ext(6,H*.026,H*.03,s),{c:l}])}${en.split('|').map((r,i,a)=>N(r,(x1+W)/2+H*.1,H*(a.length>1?.42+i*.38:.6),H*(a.length>1?[.34,.26][i]:.36),i?(ch==CR?NG:CR):(ch==CR?RJ:OC),W-x1-H*.55)).join('')}</g>`,'oxido',.8)});
portal('ПОДЪЕЗД №1','ENTRANCE 1 · FLATS 1–40','crema','casa');
portal('ПОДЪЕЗД №4','ENTRANCE 4 · LIFT: USE THE STAIRS','azul','casa','f');
portico('УПРАВЛЕНИЕ','PLANT OFFICES|passes at window 2','crema','rueda');
portico('ДОМ КУЛЬТУРЫ','HOUSE OF CULTURE|dancing Thursdays, 19 h','rojo','estrella');
portico('ДВОРЕЦ КОМИТЕТА','PALACE OF THE COMMITTEE|side door for petitions','rojo','espiga');
portal('МИЛИЦИЯ','MILITIA · POST 3','azul','estrella','d');
portal('АМБУЛАТОРИЯ','CLINIC · 8–14 · TAKE A NUMBER','crema','cruz');
portal('ПРОДУКТЫ','GROCERIES No. 12 · 8–20 · BREAK 13–14','rojo','pescado','d');
cartel('КОНТОРА',1.9,.5,640,1000,oficial('КОНТОРА','KOLKHOZ OFFICE · MON–FRI 9–17','verde','espiga'));
portal('АРСЕНАЛ','ARSENAL · FORM 27-B, STAMPED','negro','bala','f');
portal('ШКОЛА № 3','SCHOOL No. 3 · FIRST BELL 8:30','azul','libro');
portal('БОЛЬНИЦА','DISTRICT HOSPITAL · VISITS 16–18','crema','cruz','f');
portal('КИНО','16 · 18 · 20 H  TRACTOR LOVE, PART 2','negro','rollo','d');
portal('ПОЧТА','POST OFFICE · TELEGRAMS UNTIL 19','azul','carta');
portal('БАНЯ № 2','PUBLIC BATHS · MEN ODD DAYS, WOMEN EVEN','verde','gota','d');
portal('РЫНОК','COVERED MARKET · 7–15 · CLOSED MONDAY','verde','pescado','f');
portal('ПОЖАРНАЯ ЧАСТЬ','FIRE STATION No. 1 · KEEP GATE CLEAR','rojo','fuego','f');
portal('ВОКЗАЛ','RIVERDALE-PASSENGER · TICKETS, HALL 2','crema','rueda','f');
portal('ВХОД','METRO · 5 KOPECKS · KEEP RIGHT','rojo','metro');
portal('РАДИО','RADIO UNANIMITY · QUIET, ON AIR','negro','ondas','d');
portal('КАЗАРМА','BARRACKS No. 27 · SHOW YOUR PASS','verde','estrella','f');
portal('САНАТОРИЙ','SANATORIUM RED WAVE · REST HOUR 14–16','crema','sol','d');
portal('ИЗОБИЛИЕ № 4','SUPERMARKET · 8–21 · RETURN THE BASKET','rojo','espiga','f');
portal('АПТЕКА','PHARMACY · RING ONCE AND WAIT','crema','cruz');
portal('ХЛЕБ','BREAD, UNTIL IT RUNS OUT','negro','pan');
portal('РЮМОЧНАЯ','VODKA BAR · STANDING ONLY','negro','copa','d');
portal('СТОЛОВАЯ № 7','CANTEEN No. 7 · SOUP 12–15','rojo','cucharon');
portal('КИОСК № 1','PAPERS, MATCHES, STAMPS · 9–18','azul','carta','f');
cartel('ГАСТРОНОМ',4.6,.6,1100,1700,(W,H)=>usado(W,H,R(0,0,W,H,RJ)+P(`M${W*.66} 0H${W}V${H}H${W*.62}Z`,CR)+`<g filter="url(#gasto)">${T('ГАСТРОНОМ',W*.325,H*.5,H*.62,W*.57,PLAN,[...ext(6,5,6,RO),{c:CR}])}${N('GROCERIES No. 9',W*.82,H*.46,H*.33,RJ,W*.3)}${N('9–19 · break 13–14',W*.82,H*.8,H*.24,NG,W*.3)}</g>`+marco(W,H,8,RO,4),'oxido',.8));

/* ---------- LA PLANTA: plantilla de obra */
const plantilla=(t,x,y,h,mx,c,e=GOST)=>{const id='pl'+U++;const k=componer(t,e),hw=e.w/2,sc=Math.min(h/(4*e.sy+2*hw),mx/(k.w+2*hw)),x0=x-k.w*sc/2;return `<mask id="${id}">${R(0,0,3000,1500,'#fff')}${k.letras.filter(g=>!'ILГ1TТ.,:-7Л'.includes(g.c)).map(g=>R(f2(x0+(g.x+g.w/2)*sc-h*.028),y-h,f2(h*.056),h*2,'#000')).join('')}</mask><g mask="url(#${id})">${T(t,x,y,h,mx,e,[{c}])}</g>`};
const cebra=(W,y,h,a,b)=>R(0,y,W,h,a)+Array.from({length:Math.ceil(W/80)+1},(_,i)=>P(`M${i*80-20} ${y+h}l40-${h}h40l-40 ${h}z`,b)).join('');
const obra=(ru,rs,col,mas='')=>(W,H)=>usado(W,H,R(0,0,W,H,'#a9a698')+cebra(W,H*.49,H*.1,col,'#1d1c1a')+`<g filter="url(#gasto)">${plantilla(ru,W/2,H*.25,H*.34,W*.88,'#1d1c1a')}${rs.map((r,i)=>plantilla(r,W/2,H*(rs.length>1?.7+i*.17:.79),H*(rs.length>1?.115:.17),W*.88,'#1d1c1a')).join('')}</g>${mas}`+tornillos(W,H,26,10),'chorreo',.55)+mancha(W,H,'oxido',.6);
const placa=(k,ru,rs,col,mas)=>cartel(k,1.9,1.15,640,1000,obra(ru,rs,col,mas));
placa('СТОП','СТОП',['NO ENTRY','PASS OR TURN BACK'],'#b3392b');
placa('ВНИМАНИЕ','ВНИМАНИЕ',['WASH BOOTS','DO NOT EAT THE SNOW'],'#d8a91c');
placa('МАШИННЫЙ ЗАЛ','МАШИННЫЙ ЗАЛ',['TURBINE HALL','EAR PROTECTION'],'#d8a91c');
placa('РЕАКТОР','БЛОК 4',['SHIFT 3 ONLY'],'#d8a91c',`<g filter="url(#aero)">${T('5',522,478,120,90,ROTU,[{c:'#b3231b',w:.8}])}</g>`);
for(const [k,g] of [['→',0],['←',180],['↑',-90]])cartel('АЭС '+k,1.9,1.15,512,1000,(W,H)=>usado(W,H,R(0,0,W,H,'#a9a698')+cebra(W,H*.52,H*.08,'#d8a91c','#1d1c1a')+`<g filter="url(#gasto)">${plantilla('АЭС',W*.36,H*.27,H*.38,W*.55,'#1d1c1a')}<g transform="translate(${W*.79} ${H*.27}) rotate(${g})">${P('M-90 -22H10V-70L100 0L10 70V22H-90Z','#b3392b')}</g></g>`+tornillos(W,H,26,10),'chorreo',.55)+mancha(W,H*.6,'oxido',.6));
cartel('RADIACTIVO',1.0,.44,480,800,(W,H)=>usado(W,H,R(0,0,W,H,'#d8a91c')+`<g filter="url(#gasto)">${plantilla('DANGER',W/2,H*.32,H*.36,W*.8,'#1d1c1a')}${plantilla('RADIOACTIVE',W/2,H*.73,H*.22,W*.84,'#1d1c1a')}</g>`+marco(W,H,14,'#1d1c1a',6)));
/* la piscina del pueblo */
cartel('PISCINA 1',.98,.62,520,800,(W,H)=>usado(W,H,R(0,0,W,H,'#e9e4d2')+R(0,0,W,H*.3,AZ)+`<g filter="url(#gasto)">${T('БАССЕЙН',W/2,H*.15,H*.17,W*.8,PLAN,[{c:'#e9e4d2'}])}${['No running. No diving.','Shower first.','No private property.'].map((t,i)=>N(t,W/2,H*(.47+i*.19),H*.15,i==2?RJ:NG,W*.88)).join('')}</g>`,'oxido',.6));
cartel('PISCINA 2',.98,.62,520,800,(W,H)=>usado(W,H,R(0,0,W,H,'#e9e4d2')+R(0,0,W,H*.3,RJ)+`<g filter="url(#gasto)">${T('ЗАКРЫТО',W/2,H*.15,H*.17,W*.8,PLAN,[{c:'#e9e4d2'}])}${["This is the people's pool.",'Closed to the people','until the inspection.'].map((t,i)=>N(t,W/2,H*(.47+i*.19),H*.15,NG,W*.88)).join('')}</g>`,'oxido',.6));

/* ---------- FORT MULLET: el rotulista del pueblo */
const tablon=(W,H,n,c,c2='#0003')=>R(0,0,W,H,c)+Array.from({length:n},(_,i)=>R(0,i*H/n,W,H/n-3,['#0000','#0000001a','#ffffff12'][i%3])+R(0,(i+1)*H/n-4,W,4,'#0007')).join('');
const cae=(n,d,c)=>ext(n,d,d,c);
const letrerista=(t,x,y,h,mx,cara,sombra,brillo,borde)=>T(t,x,y,h,mx,OESTE,[...cae(10,h*.075,sombra),...(borde?[{c:borde,w:1.22}]:[]),{c:cara},{c:brillo,w:.15}]);
const guino=(t,x,y,s,c,mx)=>N(t,x,y,s,c,mx,'middle',YT);
const filete=(W,H,m,c)=>P(`M${m*2.4} ${m}H${W-m*2.4}Q${W-m*2.2} ${m*2.2} ${W-m} ${m*2.4}V${H-m*2.4}Q${W-m*2.2} ${H-m*2.2} ${W-m*2.4} ${H-m}H${m*2.4}Q${m*2.2} ${H-m*2.2} ${m} ${H-m*2.4}V${m*2.4}Q${m*2.2} ${m*2.2} ${m*2.4} ${m}Z`,'none',`stroke="${c}" stroke-width="5"`);
const F={cr:'#f0e4c4',az:'#1f4a73',rj:'#b8241c',am:'#f2bd42',ve:'#28503b',ng:'#241a14'};
for(const n of [1,2])cartel(n==1?'FORT MULLET':'FORT MULLET SALIDA',4.6,1.0,1300,1400,(W,H)=>usado(W,H,tablon(W,H,4,n==1?F.cr:F.az)+filete(W,H,14,n==1?F.az:F.am)+`<g filter="url(#gasto)">`+(n==1?
  letrerista('FORT MULLET',W/2,H*.38,H*.42,W*.86,F.rj,F.az,F.am)+N('POP. 7',W*.15,H*.85,H*.2,F.az,W*.2)+`<g filter="url(#mano)">${T('+ DOG',W*.27,H*.78,H*.15,W*.13,ROTU,[{c:F.rj,w:.8}])}</g>`+guino('no soliciting, no Soviets',W*.68,H*.85,H*.2,F.az,W*.48)
  :guino('You are leaving',W/2,H*.27,H*.24,F.am,W*.6)+letrerista('FORT MULLET',W/2,H*.52,H*.3,W*.7,F.cr,F.ng,'#fff')+guino("y'all come back armed",W/2,H*.9,H*.2,F.am,W*.7))+`</g>`,'veta',.35));
cartel('EL RANCHO',8.1,1.4,1500,1800,(W,H)=>usado(W,H,tablon(W,H,4,F.ve)+filete(W,H,18,F.am)+`<g filter="url(#gasto)">${letrerista('EL RANCHO',W/2,H*.5,H*.58,W*.68,F.cr,F.ng,F.am)}${est(W*.085,H*.5,H*.2,F.am)}${est(W*.915,H*.5,H*.2,F.am)}</g>`,'veta',.35));
cartel('WHOLESTOCK',10.4,1.76,1800,2000,(W,H)=>usado(W,H,tablon(W,H,4,F.cr)+`<g filter="url(#gasto)">${letrerista('WHOLESTOCK',W/2,H*.36,H*.44,W*.84,F.rj,F.az,F.am)}${guino('Feed, Ammo &amp; Perms',W/2,H*.88,H*.27,F.az,W*.6)}${P(`M${W*.05} ${H*.8}H${W*.28}M${W*.72} ${H*.8}H${W*.95}`,'none',`stroke="${F.rj}" stroke-width="7"`)}</g>`,'veta',.3));
cartel("BOONE'S BBQ",5.95,1.23,1300,1600,(W,H)=>usado(W,H,tablon(W,H,3,'#7d1a18')+`<g filter="url(#gasto)">${letrerista("BOONE'S BBQ",W/2,H*.36,H*.42,W*.84,F.cr,'#2a0b08',F.am)}${guino("brisket, open till it's gone",W/2,H*.88,H*.27,F.am,W*.8)}</g>`,'veta',.35));
cartel("BERTHA'S GARAGE",8.8,1.05,1500,1900,(W,H)=>usado(W,H,tablon(W,H,3,F.az)+filete(W,H,12,F.cr)+`<g filter="url(#gasto)">${letrerista("BERTHA'S",W*.31,H*.5,H*.56,W*.5,F.am,F.ng,F.cr)}${letrerista('GARAGE',W*.755,H*.36,H*.36,W*.34,F.cr,F.ng,'#fff')}${guino('tires, torque &amp; opinions',W*.755,H*.86,H*.25,F.am,W*.4)}</g>`,'veta',.35));
cartel("RHONDA'S",2.3,.6,800,1200,(W,H)=>usado(W,H,tablon(W,H,2,F.cr)+`<g filter="url(#gasto)">${guino("Rhonda's",W*.3,H*.68,H*.62,F.rj,W*.48)}${R(W*.56,H*.16,5,H*.68,F.az)}${N('KNOCK.',W*.77,H*.45,H*.3,F.az,W*.36)}${N('THEN WAIT.',W*.77,H*.82,H*.3,F.az,W*.36)}</g>`,'veta',.4));

/* ---------- VILLA CONSIGNA: papel recortado */
const PC=['#e4472f','#2456b8','#1f9c85','#6b3fa0','#e87ba6','#f5b51b'],PB='#f3ead8',TI='#1d2240';
const trozos=(W,H,cs,sd=3)=>{const r=azar(sd);return Array.from({length:7},(_,i)=>{const x=W*(i/6)+(r()-.5)*W*.1,w=W*(.1+r()*.12);return P(`M${f2(x-w)} ${f2(r()*H*.3)}L${f2(x+w*.8)} ${f2(-H*.1)}L${f2(x+w)} ${f2(H*(.6+r()*.5))}L${f2(x-w*.6)} ${f2(H*1.05)}Z`,cs[i%cs.length],'filter="url(#somc)"')}).join('')};
const recorte=(t,x,y,h,mx,cs,sd=11,halo=PB)=>{const r=azar(sd),g=Array.from({length:40},()=>(r()-.5)*9);return T(t,x,y,h,mx,{...PAPEL,seed:sd},[...(halo?[{c:halo,w:1.75,jn:'bevel',f:'som'}]:[]),{c:TI,cs}],{tr:i=>`rotate(${f2(g[i])} 1 2)`})};
const tira=(t,x,y,h,mx,c=TI,f=PB)=>{const k=componer(t,{...PAPEL,w:.95,jit:.2}),w=Math.min(mx,(k.w+1)*h/5.2),q=h*.42;return `<g filter="url(#somc)">${P(`M${f2(x-w/2-q)} ${f2(y-h*.8)}L${f2(x+w/2+q*.8)} ${f2(y-h*.9)}L${f2(x+w/2+q)} ${f2(y+h*.82)}L${f2(x-w/2-q*.7)} ${f2(y+h*.9)}Z`,f)}</g>`+T(t,x,y,h,mx,{...PAPEL,w:.95,jit:.2},[{c}])};
const villa=(k,w,h,px,W,fondo,pedazos,f)=>cartel(k,w,h,px,W,(W,H)=>R(0,0,W,H,fondo)+trozos(W,H,pedazos,k.length*7)+f(W,H));
villa('VILLA CONSIGNA',9.3,1.06,1700,2000,'#e87ba6',['#f5b51b','#e87ba6','#2456b8','#f5b51b'],(W,H)=>recorte('VILLA CONSIGNA',W/2,H*.38,H*.5,W*.8,PC.slice(0,4),11)+tira('WE SUPPORT YOU FROM HERE',W/2,H*.83,H*.16,W*.6));
villa('VILLA CONSIGNA SALIDA',9.3,1.06,1700,2000,'#1f9c85',['#e4472f','#1f9c85','#f5b51b','#1f9c85'],(W,H)=>recorte('THEY SHALL NOT PASS',W/2,H*.38,H*.46,W*.84,['#e4472f','#2456b8','#6b3fa0'],23)+tira('nor us, the march turns here',W/2,H*.83,H*.15,W*.6));
villa('LATTE',6.4,1.2,1200,1500,'#2456b8',['#e87ba6','#2456b8','#f5b51b','#2456b8'],(W,H)=>recorte("PEOPLE'S LATTE",W/2,H*.38,H*.42,W*.88,['#e4472f','#2456b8','#1f9c85'],7)+tira('OAT 9 · ALMOND 9 · COW: ASK',W/2,H*.82,H*.14,W*.7));
villa('COMMON HOUSE',4.6,.95,1000,1300,'#f5b51b',['#f5b51b','#e4472f','#e87ba6','#f5b51b'],(W,H)=>recorte('COMMON HOUSE',W/2,H*.38,H*.42,W*.88,['#6b3fa0','#e4472f','#2456b8'],19)+tira('shoes off, dishes yours',W/2,H*.82,H*.14,W*.7));
villa('TALLER',6.3,.98,1100,1400,'#e4472f',['#e4472f','#f5b51b','#2456b8','#e4472f'],(W,H)=>recorte('SLOGAN WORKSHOP',W/2,H*.38,H*.4,W*.88,['#2456b8','#e4472f','#1f9c85','#6b3fa0'],31)+tira('banners by the metre',W/2,H*.82,H*.15,W*.7));
villa('NODO',4.4,1.05,1000,1300,'#6b3fa0',['#1f9c85','#6b3fa0','#f5b51b','#6b3fa0'],(W,H)=>recorte('THE NODE',W/2,H*.38,H*.44,W*.8,['#2456b8','#1f9c85','#e4472f'],5)+tira('wi-fi or death',W/2,H*.83,H*.15,W*.7));
cartel('2 KM',2.7,1.0,700,1100,(W,H)=>R(0,0,W,H,PB)+P(`M0 0H${W*.34}L${W*.27} ${H}H0Z`,'#e4472f')+recorte('2',W*.105,H*.5,H*.62,W*.2,[PB],4,null)+recorte('KM',W*.225,H*.62,H*.26,W*.12,[PB],4,null)+recorte('REAL COMMUNISM',W*.65,H*.36,H*.25,W*.6,['#e4472f'],9,null)+`<g filter="url(#mano)">${T('we are waiting for the bus',W*.65,H*.72,H*.13,W*.56,ROTU,[{c:TI}])}</g>`);
/* pancartas: pintura sobre cartón o tela */
const mano=(t,x,y,h,mx,c,sd=5,w=.72)=>T(t,x,y,h,mx,{...ROTU,seed:sd},[{c,w},{c,w:w*.7,dx:h*.03,dy:-h*.03,op:.7}]);
const panc=(k,w,h,rs,f,cs,px=420)=>cartel(k,w,h,px,800,(W,H)=>usado(W,H,R(0,0,W,H,f)+`<g filter="url(#mano)">${rs.map((r,i)=>{const p=rs.length>2?[.24,.55,.84][i]:[.3,.71][i],a=rs.length>2?[.24,.24,.15][i]:.27;return mano(r,W/2,H*p,H*a,W*.86,cs[i%cs.length],7+i*5+r.length)}).join('')}</g>`,'veta',.14));
const MA=[1.9,.9],TA=[2.1,.68];
panc('HANDS OFF\nTHE PARTY',...MA,['HANDS OFF','THE PARTY','and my yoghurt'],'#c79a66',['#1a1a1a','#a81f16','#1a1a1a']);
panc('FEWER BULLETS\nMORE GLITTER',...MA,['FEWER BULLETS','MORE GLITTER'],'#f4f0e6',['#2456b8','#d6397f']);
panc('WE SUPPORT YOU\n(from here)',...MA,['WE SUPPORT YOU','(from here)'],'#f2d13c',['#1a1a1a','#a81f16']);
[['HANDS OFF\nTHE PARTY','#e87ba6',['#1a1a1a','#8d1c1a']],['THEY SHALL\nNOT PASS','#f4f0e6',['#a81f16','#1a1a1a']],['LONG LIVE COMMUNISM\n(theirs)','#c79a66',['#a81f16','#1a1a1a']],['STOP THE ATTACKS\n(it\'s nap time)','#f2d13c',['#1a1a1a','#2456b8']],['THE BREAD LINE\nUNITES YOU','#8fc3d6',['#1a1a1a','#a81f16']],['REVOLUTION YES\nBUT WITH WI-FI','#f4f0e6',['#a81f16','#2456b8']]].forEach(([t,f,c])=>panc('TALLER '+t,...TA,t.split('\n'),f,c,400));

/* ---------- LA RUTA: parador atómico */
cartel('GASOLINERA',14.2,.9,1800,2400,(W,H)=>usado(W,H,R(0,0,W,H,'#e04b2d')+P(`M0 ${H}Q${W*.3} ${H*.45} ${W*.62} ${H*.86}T${W} ${H*.5}V${H}Z`,'#f2c13d')+[...'GAS'].map((c,i)=>`<g transform="translate(${W*(.06+i*.062)} ${H*.5}) rotate(${i%2?7:-6}) scale(${H/210})" filter="url(#somc)">${P('M-88 -78Q0 -100 84 -84Q98 0 80 84Q0 98 -84 78Q-100 0 -88 -78Z',i%2?'#2fb3a6':'#f3e7c8')}${T(c,0,0,118,110,GOOGIE,[{c:i%2?'#f3e7c8':'#1a2f38'}])}</g>`).join('')+T('BAIT · ICE · PIE',W*.45,H*.46,H*.5,W*.36,GOOGIE,[{c:'#8d2413',dx:6,dy:6},{c:'#f3e7c8'}])+
 `<g transform="translate(${W*.71} ${H*.46})">${P('M0 -88V88M-88 0H88M-55 -55L55 55M55 -55L-55 55','none','stroke="#f3e7c8" stroke-width="7"')}${est(0,0,44,'#f3e7c8')}</g>`+guino('open 24 hours',W*.86,H*.62,H*.5,'#1a2f38',W*.2),'oxido',.6));
cartel('PRECIOS',2.6,2.2,600,1000,(W,H)=>usado(W,H,R(0,0,W,H,'#e04b2d')+P(`M0 0H${W}V${H*.3}Q${W*.5} ${H*.44} 0 ${H*.3}Z`,'#f2c13d')+guino('Last Gas',W*.5,H*.24,H*.2,'#1a2f38',W*.8)+[['REGULAR','7.65'],['PREMIUM','-.--'],['PIE','.40']].map(([a,b],i)=>{const y=H*(.42+i*.185);return R(W*.07,y,W*.86,H*.155,'#f3e7c8','rx="10"')+N(a,W*.11,y+H*.108,H*.095,'#1a2f38',W*.4,'start')+T(b,W*.74,y+H*.078,H*.1,W*.3,GOST,[{c:'#c33a20'}])}).join(''),'oxido',.7));
cartel('THORNVILLE',1.9,.6,640,1000,(W,H)=>usado(W,H,R(0,0,W,H,'#e9e4d2')+marco(W,H,14,'#1b2a24',7,14)+T('THORNVILLE',W/2,H*.4,H*.36,W*.84,CHAPA,[{c:'#1b2a24'}])+N('POP. 1,204',W*.42,H*.84,H*.2,'#1b2a24',W*.6)+`<g filter="url(#mano)">${P(`M${W*.4} ${H*.79}L${W*.54} ${H*.75}`,'none','stroke="#a3271d" stroke-width="11"')}${T('9',W*.62,H*.76,H*.2,60,ROTU,[{c:'#a3271d',w:.8}])}</g>`,'oxido',.9));

/* ---------- LAS BANDAS */
cartel('CUERVOS',1.36,.72,640,1100,(W,H)=>usado(W,H,Array.from({length:12},(_,i)=>R(i*W/12,0,W/12,H,i%2?'#59686a':'#4a5759')).join(''),'oxido')+`<rect width="${W}" height="${H}" filter="url(#chorreo)" opacity=".7"/><g filter="url(#aero)">${T('CROWS',W/2,H*.37,H*.5,W*.86,GARRA,[{c:'#0c0c0d',w:.85},{c:'#0c0c0d'}])}${[.2,.38,.55,.76].map((x,i)=>P(`M${W*x} ${H*.6}v${[60,110,40,80][i]}`,'none','stroke="#0c0c0d" stroke-width="8" stroke-linecap="round"')).join('')}${T('WE COUNT YOU',W*.62,H*.84,H*.14,W*.5,GARRA,[{c:'#dfe3df'}])}</g>`+Array.from({length:9},(_,i)=>P(`M${70+i*19+(i/5|0)*24} ${H*.77}l${i%5==4?-88:4} ${i%5==4?42:74}`,'none','stroke="#dfe3df" stroke-width="7" stroke-linecap="round"')).join(''));
const tablero=(t,x,y,h,mx,cols,seed=4)=>{const e={sx:1.15,sy:1.15,r:0,gap:1.7,jit:.25,seed},viejo=ESQ.S,k=(ESQ.S='2;0 0,0 0,2 2,2 2,4 0;4',componer(t,e)),sc=Math.min(h/(4*1.15+.9),mx/(k.w+.9)),rn=azar(seed+3);ESQ.S=viejo;let s='';for(const g of k.letras)for(const{p,z}of g.L){const q=z?[...p,p[0]]:p;for(let i=0;i+1<q.length;i++){const a=q[i],b=q[i+1],L=Math.hypot(b.x-a.x,b.y-a.y);if(L<.2)continue;const an=Math.atan2(b.y-a.y,b.x-a.x)*57.3+(rn()-.5)*5,c=cols[rn()*cols.length|0];s+=`<g transform="translate(${f2(x-k.w*sc/2+(g.x+a.x)*sc)} ${f2(y-2.3*sc+a.y*sc)}) rotate(${f2(an)})" filter="url(#somc)">${R(f2(-.5*sc),f2(-.4*sc),f2((L+1)*sc),f2(.8*sc),c)}${R(f2(-.5*sc),f2(-.4*sc),f2((L+1)*sc),f2(.14*sc),'#ffffff2e')}${C(0,0,f2(.11*sc),'#2a2623')}${C(f2(L*sc),0,f2(.11*sc),'#2a2623')}</g>`}}return s};
cartel('CARROÑEROS',1.36,.72,640,1100,(W,H)=>usado(W,H,tablon(W,H,4,'#4d4335'),'veta',.6)+tablero('SCAVENGERS',W/2,H*.29,H*.36,W*.92,['#c07a38','#d6c296','#8d9c98','#b8452f','#d8a62a','#6b8795'])+`<g transform="rotate(-1.5 ${W/2} ${H*.75})">${R(W*.1,H*.55,W*.8,H*.38,'#c9c2ae','filter="url(#somc)"')}${plantilla('TOLL',W*.26,H*.74,H*.22,W*.26,'#1b1613')}${plantilla('1 BATTERY',W*.65,H*.66,H*.12,W*.42,'#a33a24')}${plantilla('OR 2 SHOES',W*.65,H*.83,H*.12,W*.42,'#1b1613')}</g>`);
