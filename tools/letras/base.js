const S=[];let U=0;
/* texto propio: T('ХЛЕБ',x,y(centro),alto,ancho máx,estilo,[capas de trazo]) ; capas {c,w,dx,dy,op,cap,dash,f} */
function T(t,x,y,h,mx,e,capas,o={}){const k=componer(t,e),hw=(e.w||1)/2,H=4*(e.sy||1)+2*hw,sc=Math.min(h/H,mx/(k.w+2*hw+(e.slab?e.slab*2-hw:0)));
 const x0=o.an=='l'?x+hw*sc:x-k.w*sc/2,y0=y-2*(e.sy||1)*sc;
 const gs=k.letras.map((g,i)=>{const tr=o.tr?o.tr(i,g):'';return{g,tr:`translate(${f2(g.x)} 0) ${tr}`}});
 return capas.map(c=>`<g transform="translate(${f2(x0+(c.dx||0))} ${f2(y0+(c.dy||0))}) scale(${f2(sc*1000)/1000})" fill="none" stroke="${c.c}" stroke-width="${c.w??e.w??1}" stroke-linecap="${c.cap||e.cap||'square'}" stroke-linejoin="${c.jn||e.jn||'miter'}" ${c.dash?`stroke-dasharray="${c.dash}"`:''} ${c.op?`opacity="${c.op}"`:''} ${c.f?`filter="url(#${c.f})"`:''}>`+gs.map(({g,tr},i)=>`<path transform="${tr}" d="${g.d}${g.slab}" ${c.cs?`stroke="${c.cs[i%c.cs.length]}"`:''}/>`).join('')+'</g>').join('')}
const ext=(n,dx,dy,c,w)=>Array.from({length:n},(_,i)=>({c,w,dx:dx*(n-i)/n,dy:dy*(n-i)/n}));
const R=(x,y,w,h,f,a='')=>`<rect x="${x}" y="${y}" width="${w}" height="${h}" fill="${f}" ${a}/>`;
const P=(d,f,a='')=>`<path d="${d}" fill="${f}" ${a}/>`;
const C=(x,y,r,f,a='')=>`<circle cx="${x}" cy="${y}" r="${r}" fill="${f}" ${a}/>`;
const X=(t,x,y,s,fam,f,a='')=>`<text x="${x}" y="${y}" font-size="${s}" font-family="${fam}" fill="${f}" ${a}>${t}</text>`;
const est=(x,y,r,f)=>P('M'+Array.from({length:10},(_,i)=>{const a=-Math.PI/2+i*Math.PI/5,q=i%2?r*.39:r;return f2(x+Math.cos(a)*q)+' '+f2(y+Math.sin(a)*q)}).join('L')+'Z',f);
const torn=(x,y,r=7)=>C(x+1.5,y+2,r,'#0007')+C(x,y,r,'#8d8a80')+P(`M${x-r*.6} ${y-r*.3}L${x+r*.6} ${y+r*.3}`,'none','stroke="#3b3a36" stroke-width="2"');
const mat=(id,x,y,w,h,col,a='')=>`<g ${a}>${R(x,y,w,h,col)}<rect x="${x}" y="${y}" width="${w}" height="${h}" filter="url(#${id})"/></g>`;
const DEFS=`<defs>
<filter id="yeso" x="0" y="0" width="1" height="1"><feTurbulence type="fractalNoise" baseFrequency=".012 .02" numOctaves="6" seed="4"/><feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  .95 0 0 0 -.4"/></filter>
<filter id="grano" x="0" y="0" width="1" height="1"><feTurbulence type="fractalNoise" baseFrequency=".7" numOctaves="2" seed="2"/><feColorMatrix values="0 0 0 0 0  0 0 0 0 0  0 0 0 0 0  .9 0 0 0 -.33"/></filter>
<filter id="veta" x="0" y="0" width="1" height="1"><feTurbulence type="fractalNoise" baseFrequency=".004 .11" numOctaves="5" seed="9"/><feColorMatrix values="0 0 0 0 .08  0 0 0 0 .04  0 0 0 0 .02  2.4 0 0 0 -.85"/></filter>
<filter id="oxido" x="0" y="0" width="1" height="1"><feTurbulence type="fractalNoise" baseFrequency=".013" numOctaves="6" seed="21"/><feColorMatrix values="0 0 0 0 .34  0 0 0 0 .16  0 0 0 0 .07  9 0 0 0 -5.75"/></filter>
<filter id="chorreo" x="0" y="0" width="1" height="1"><feTurbulence type="fractalNoise" baseFrequency=".05 .004" numOctaves="4" seed="8"/><feColorMatrix values="0 0 0 0 .12  0 0 0 0 .08  0 0 0 0 .05  2.2 0 0 0 -1"/></filter>
<filter id="gasto" x="-.02" y="-.1" width="1.04" height="1.2"><feTurbulence type="fractalNoise" baseFrequency=".03" numOctaves="6" seed="13" result="n"/><feColorMatrix in="n" values="0 0 0 0 0 0 0 0 0 0 0 0 0 0 0 -12 0 0 0 9.6" result="m"/><feComposite in="SourceGraphic" in2="m" operator="in" result="s"/><feTurbulence type="fractalNoise" baseFrequency=".04" numOctaves="2" result="t"/><feDisplacementMap in="s" in2="t" scale="3"/></filter>
<filter id="mano" x="-.05" y="-.2" width="1.1" height="1.4"><feTurbulence type="fractalNoise" baseFrequency=".018" numOctaves="3" seed="5" result="t"/><feDisplacementMap in="SourceGraphic" in2="t" scale="7" xChannelSelector="R" yChannelSelector="G"/></filter>
<filter id="quema" x="-.05" y="-.2" width="1.1" height="1.4"><feTurbulence type="fractalNoise" baseFrequency=".05" numOctaves="3" result="t"/><feDisplacementMap in="SourceGraphic" in2="t" scale="6" result="d"/><feGaussianBlur in="d" stdDeviation="9" result="b"/><feColorMatrix in="b" values="0 0 0 0 .1 0 0 0 0 .04 0 0 0 0 .01 0 0 0 .8 0" result="h"/><feMerge><feMergeNode in="h"/><feMergeNode in="d"/></feMerge></filter>
<filter id="aero" x="-.1" y="-.2" width="1.2" height="1.5"><feTurbulence type="fractalNoise" baseFrequency=".5" numOctaves="2" result="t"/><feGaussianBlur in="SourceGraphic" stdDeviation="2.4" result="g"/><feDisplacementMap in="g" in2="t" scale="13" result="d"/><feMerge><feMergeNode in="d"/><feMergeNode in="g"/></feMerge></filter>
<filter id="luz" x="-.3" y="-.6" width="1.6" height="2.2"><feGaussianBlur stdDeviation="26" result="a"/><feGaussianBlur in="SourceGraphic" stdDeviation="8" result="b"/><feMerge><feMergeNode in="a"/><feMergeNode in="a"/><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge></filter>
<filter id="som" x="-.2" y="-.3" width="1.4" height="1.7"><feDropShadow dx="7" dy="10" stdDeviation="6" flood-opacity=".5"/></filter>
<filter id="somc" x="-.2" y="-.3" width="1.4" height="1.7"><feDropShadow dx="3" dy="4" stdDeviation="2" flood-opacity=".45"/></filter>
<filter id="relieve" x="-.05" y="-.2" width="1.1" height="1.4"><feGaussianBlur in="SourceAlpha" stdDeviation="3" result="b"/><feSpecularLighting in="b" surfaceScale="4" specularConstant=".7" specularExponent="16" lighting-color="#fff" result="s"><feDistantLight azimuth="235" elevation="42"/></feSpecularLighting><feComposite in="s" in2="SourceAlpha" operator="in" result="k"/><feMerge><feMergeNode in="SourceGraphic"/><feMergeNode in="k"/></feMerge></filter>
<radialGradient id="vi" cx=".5" cy=".42" r=".75"><stop offset=".5" stop-color="#000" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".5"/></radialGradient>
<linearGradient id="cen" x2="0" y2="1"><stop stop-color="#fff" stop-opacity=".22"/><stop offset=".5" stop-color="#fff" stop-opacity="0"/><stop offset="1" stop-color="#000" stop-opacity=".3"/></linearGradient>
</defs>`;
const esc=(id,s,h=750,v=1)=>S.push([id,h,`<svg id="${id}" viewBox="0 0 1200 ${h}" width="1200" height="${h}">${DEFS}${s}${v?R(0,0,1200,h,'url(#vi)'):''}<rect width="1200" height="${h}" filter="url(#grano)" opacity=".35"/></svg>`]);
