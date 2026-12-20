'use strict'
// Na raiz do projeto: node tools/oficina_export/fauna/proofs.js <pasta nova fora do projeto>
const fs=require('fs'), path=require('path'), {png}=require('./export'), rig=require('./rig')
const db=require('../../../data/wildlife/species.json'), atlas=require('./atlas.json')
const output=process.argv[2]
if(!output)throw Error('Forneça a pasta externa para as pranchas')
fs.mkdirSync(output)
const refs={
  A:'rabbit_field sheep horse cattle green_slime field_maw',
  B:'deer red_fox wild_boar squirrel thorn_walker',
  C:'gray_wolf brown_bear moose badger moss_eater',
  D:'jaguar jungle_monkey tapir tropical_snake jungle_jaws living_vine',
  E1:'lynx caribou forest_hare pine_watcher',
  E2:'arctic_fox polar_bear arctic_hare ice_slime ice_colossus',
  F:'coyote armadillo sun_lizard marmot rock_scorpion crimson_burrower rock_breaker',
  G:'mountain_goat wild_ram mountain_eagle granite_golem',
  H:'peacock golden_deer raccoon pheasant prism_guardian petal_spirit',
  I:'cave_bat blind_salamander abyss_slime deep_spider cave_devourer',
  K:'ancient_devourer'
}
const names={plains:'Planícies',temperate_forest:'Floresta temperada',dense_forest:'Floresta densa',
  tropical_forest:'Floresta tropical',pine_forest:'Pinheiros',cold:'Neve',dry:'Seca',mountains:'Montanhas',
  rocky_highlands:'Terras rochosas',colorful_grove:'Bosque colorido',pink_blossom_grove:'Cerejeiras',cave:'Cavernas'}
const records=[],ecology=[]
let html=`<!doctype html><html lang="pt-BR"><meta charset="utf-8"><title>Fauna · Provas de produção</title><meta name="viewport" content="width=device-width,initial-scale=1">
<style>body{background:#ece3cc;color:#24312d;font:16px/1.5 Georgia,serif;margin:4vw auto;max-width:1100px;padding:18px}
h1{font-size:clamp(34px,6vw,62px);letter-spacing:-.04em;margin:4px 0}h2{margin:0;font-size:23px}small{color:#834427;font:600 12px/2 system-ui;letter-spacing:.08em;text-transform:uppercase}
main{display:grid;gap:18px;grid-template-columns:repeat(auto-fit,minmax(min(410px,100%),1fr))}article{background:#fff9e9;border-radius:8px;padding:19px;break-inside:avoid}img{width:100%;image-rendering:pixelated}p{margin-top:6px}header{margin-bottom:26px}footer{font:14px/1.45 system-ui;color:#61584a}</style><header><small>Bestiário de desenvolvimento · 0.11.0</small><h1>Fauna e monstros</h1><p>Prévia do gerador de sprites. Cada ficha amplia a espécie para facilitar a inspeção. Para comparar a altura com o personagem, use o percentual indicado. A segunda linha mostra o filhote ou uma ação do monstro.</p></header><main>`
for(const [key,s] of Object.entries(db)){
  const ref=Object.keys(refs).find(k=>refs[k].split(' ').includes(key))
  if(!ref)throw Error(key)
  const animal=s.category==='animal', clips=atlas.filter(m=>m.name===key||m.name===key+'_young')
  if(clips.length!==(animal?2:1))throw Error(key)
  const frames=[]
  for(let row=0;row<2;row++){
    const juvenile=row===1&&animal
    const action=juvenile||!row?'idle':key==='ancient_devourer'?'grab':s.animation_set.includes('attack')?'attack':'walk'
    const n=clips[+juvenile].animations[action][1]
    for(const dir of [0,2,4,6])frames.push(rig.frame(s,juvenile,action,dir,row&&!animal?n>>1:0,n,rig.units(s,juvenile)))
  }
  const w=Math.max(...frames.map(f=>f.width))+12,h=Math.max(...frames.map(f=>f.height))+10
  const rgba=new Uint32Array(w*4*h*2)
  for(const [k,f] of frames.entries()){
    const x=k%4*w+Math.floor((w-f.width)/2),y=Math.floor(k/4)*h+h-f.height-4
    for(let i=0;i<f.height;i++)rgba.set(f.pixels.subarray(i*f.width,(i+1)*f.width),x+4*w*(i+y))
  }
  png(path.join(output,key+'.png'),w*4,h*2,rgba)
  const data=fs.readFileSync(path.join(output,key+'.png')).toString('base64')
  const pct=Math.round(s.visual_scale*100)
  const habitats=[s.primary_biome,...s.secondary_biomes].map(t=>names[t])
  if(habitats.includes(undefined))throw Error(key)
  html+=`<article><small>`+String(records.length+1).padStart(2,'0')+' · '+habitats[0]+' · '+pct+'%</small><h2>'+s.display_name+'</h2><img alt="'+s.display_name+'" src="data:image/png;base64,'+data+'"><footer>'+s.meat_name+' · '+s.health+' PV · '+s.xp+' XP<br>'+habitats.join(' / ')+'</footer></article>'
  records.push({...s,size_class:pct<30?'pequeno':pct<95?'médio':pct<170?'grande':'gigante',adult_reference:ref+'.png',
    juvenile_reference:animal?ref+'.png':null,production_status:'INTEGRATED',art_approved:false,
    models:clips.map(c=>({id:c.name,frames:c.frames,distinct:c.unique,pages:c.pages.length,bytes_rgba:c.bytes}))})
  ecology.push('| '+[s.display_name,'`'+key+'`',habitats.join(', '),pct+'%',s.health,s.attack,s.xp,s.capturable?'sim':'não',s.meat_name,s.additional_drops.join(', ')||'—',s.prey.map(v=>db[v].display_name).join(', ')||'—'].join(' | ')+' |')
}
const text=['# Catálogo de fauna e monstros','',
  'O primeiro habitat é o principal. A escala é uma meta do gerador em relação à altura de referência do player01. A projeção, a direção e a postura alteram a caixa visível.',
  'Os valores são de adultos. Filhotes não dão experiência. O Slime verde dos marcadores usa a vida, o dano, o gel, o cristal e a experiência históricos da cena e do GameConfig. A ficha de arte dele não substitui esses atributos.',
  'Apenas o cavalo adulto aceita domesticação e montaria. Os valores de balanceamento ainda precisam de revisão em jogo.','',
  '| Nome | ID | Habitats | Escala | Vida | Ataque | XP | Captura | Carne | Extra | Presas |','|---|---|---|---:|---:|---:|---:|---|---|---|---|',...ecology,''].join('\n')
fs.writeFileSync('docs/0110_ESPECIES.md',text)
fs.writeFileSync(path.join(output,'Bestiario.html'),html+'</main></html>')
fs.writeFileSync(__dirname+'/WILDLIFE_ASSET_MANIFEST.json',JSON.stringify(records,null,2)+'\n')
