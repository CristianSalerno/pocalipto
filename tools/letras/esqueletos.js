// Pasa cada estilo a polígonos planos para fuentes.py:  node esqueletos.js > esqueletos.json
const fs=require('fs');const {ESQ,IG,componer}=new Function(fs.readFileSync(__dirname+'/letras.js','utf8')+';return{ESQ,IG,componer}')();
const E={
 Plan:{sx:.95,sy:1.45,w:1.05,r:.62,cor:'chaflan',gap:1.55},
 Cartilla:{sx:1.05,sy:1.35,w:.74,r:.8,cor:'chaflan',gap:1.35},
 Chapa:{sx:1.05,sy:1.5,w:.5,r:.9,cor:'curva',gap:1.25},
 Plantilla:{sx:1,sy:1.25,w:.72,r:.5,cor:'chaflan',gap:1.35,corte:.24},
 Oeste:{sx:1.1,sy:1.25,w:.8,r:.75,cor:'curva',gap:2.05,slab:.46},
 Papel:{sx:1,sy:1.05,w:1.12,r:.5,cor:'chaflan',gap:1.7,jit:.32,jn:'bevel'},
 Rotulador:{sx:1.05,sy:1.1,w:.62,r:.8,cor:'curva',gap:1.4,jit:.3,cap:'round',jn:'round'},
 Parador:{sx:1.15,sy:1,w:.86,r:.95,cor:'curva',gap:1.6,jit:.2,cap:'butt'},
 Garra:{sx:1,sy:1.35,w:.62,r:.1,cor:'chaflan',gap:1.35,jit:.5,cap:'butt'}};
const o={};for(const n in E){const e=E[n],g={};let i=0;for(const c of [...Object.keys(ESQ),...Object.keys(IG)]){const k=componer(c,{...e,seed:31+(++i)*17});if(!k.letras.length)continue;const l=k.letras[0];g[c]={w:l.w,d:l.d,slab:l.slab}}o[n]={e,g}}
console.log(JSON.stringify(o));
