/* Construído pelo instalador junto ao corpo original da Oficina 2. Sem rede ou armazenamento externo. */
function installFauna(renderer, db, human) {
  const host=document.createElement('div')
  document.body.append(host)
  const root=host.attachShadow({mode:'open'})
  root.innerHTML=`<style>
  :host{position:fixed;inset:0;pointer-events:none;z-index:2147483646;font:15px system-ui;color:#f4e6ca}
  *{box-sizing:border-box}button,input,select,a{font:inherit;cursor:pointer}
  button,select,a,input:not([type=checkbox]){min-height:39px;border:1px solid #82735b;border-radius:7px;background:#282734;color:inherit;padding:7px;max-width:100%}
  button:focus,select:focus,input:focus,button:hover{outline:2px solid #e5b564}
  #open{position:absolute;bottom:12px;right:12px;pointer-events:auto;background:#663729}
  dialog{position:absolute;inset:0;width:100%;height:100%;max-width:none;max-height:none;background:#191921;color:inherit;border:0;overflow:auto;pointer-events:auto;margin:0;padding:14px}
  main{margin:auto;max-width:1050px}header,footer,.bar{display:flex;align-items:center;gap:8px;flex-wrap:wrap}
  header{justify-content:space-between}h2{font-size:21px;margin:0;color:#ffd78d}
  section{display:grid;grid-template-columns:minmax(0,1fr) 290px;gap:14px;margin:14px 0}
  aside{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:10px}
  aside label{display:grid;gap:3px;font-size:13px;color:#ccbfae}
  .wide{grid-column:1/-1}
  canvas{display:block;width:100%;background:linear-gradient(45deg,#343440 25%,transparent 25% 75%,#343440 75%) 0 0 / 28px 28px,linear-gradient(45deg,#343440 25%,#2e2e39 25% 75%,#343440 75%) 14px 14px / 28px 28px;image-rendering:pixelated;border-radius:10px}
  .bar{margin:9px 0}small,output{color:#ffdb93}footer{border-top:1px solid #48404b;padding:11px 0}input[type=color]{width:100%;padding:1px}
  @media(max-width:720px){section{grid-template-columns:minmax(0,1fr)}dialog{padding:10px}}
  </style>
  <button id="open">Fauna e monstros</button>
  <dialog><main><header><h2>Oficina 2 · Fauna</h2><button id="back">Voltar aos humanos</button></header>
  <section><div><canvas width="660" height="430"></canvas>
  <div class="bar"><button id="prev" aria-label="Anterior">◀</button><button id="play">Pausar</button><button id="next" aria-label="Próximo">▶</button>
  <output id="n"></output><label>Velocidade <input type="range" min=".2" step=".1" max="2" value="1" id="speed"></label></div>
  <div class="bar"><label><input type="checkbox" id="bones"> Ossos</label><label><input type="checkbox" id="sockets"> Encaixes</label>
  <label><input type="checkbox" id="body"> Colisão</label><label><input type="checkbox" id="feet" checked> Apoio</label></div>
  <small id="info"></small></div>
  <aside><label class="wide">Família<select id="family"></select></label><label class="wide">Espécie<select id="model"></select></label>
  <label>Idade<select id="age"><option value="0">Adulto</option><option value="1">Filhote</option></select></label>
  <label>Variante<select id="variant"><option>Original</option><option>Outono</option><option>Prata</option></select></label>
  <label>Base<input type="color" id="base"></label><label>Detalhe<input type="color" id="accent"></label>
  <label>Movimento<select id="action"></select></label><label>Direção<select id="dir"></select></label>
  <label>Escala (%)<input type="number" min="50" max="150" value="100" id="scale"></label>
  <label>Ampliação<select id="zoom"><option value=".5">Jogo ×1</option><option value="1">Arte ×1</option><option value="2" selected>Arte ×2</option><option value="4">Arte ×4</option></select></label>
  <label class="wide">Comparar com<select id="other"></select></label></aside></section>
  <footer><button id="png">Quadro PNG</button><button id="sheet">Folha da direção</button><button id="meta">Metadados JSON</button><button id="save">Salvar modelo</button><button id="import">Importar modelo</button><input hidden id="file" type="file" accept=".json"></footer>
  <output id="status"></output></main></dialog>`
  const el=id=>root.getElementById(id), dlg=root.querySelector('dialog')
  const list=Object.values(db)
  const names={idle:'Parado',walk:'Andar',run:'Correr',hurt:'Ferido',death:'Morte',attack:'Ataque',alert:'Alerta',rest:'Descanso',eat:'Comer',grab:'Agarrar',down:'Desmaio',recover:'Levantar',trot:'Trote',gallop:'Galope'}
  const option=(id,v,l=v)=>el(id).add(new Option(l,v))
  option('family','','Todas as famílias')
  for(const family of new Set(list.map(s=>s.rig_family)))option('family',family)
  option('other','','Sem comparação')
  option('other','human','Protagonista')
  for(const s of list)option('other',s.species_id,s.display_name)
  ;['Sul','Sudeste','Leste','Nordeste','Norte','Noroeste','Oeste','Sudoeste'].forEach((v,i)=>option('dir',i,v))
  let current,index=0,playing=true,t0=0,unit=1,ref=null
  const cvs=root.querySelector('canvas'),ctx=cvs.getContext('2d')
  const actor=new Image()
  actor.src=human
  const young=()=>el('age').value==='1'
  const clip=()=>el('action').value
  const steps=()=>clip()==='grab'?16:['hurt','rest','idle','alert'].includes(clip())?6:8
  const fps=()=>({walk:10,run:14,trot:12,gallop:16,attack:10,grab:10,down:9,recover:9,hurt:12})[clip()]||6
  const setPlay=v=>{playing=v;el('play').textContent=v?'Pausar':'Reproduzir'}
  function change(){
    current={...db[el('model').value],palette:[el('base').value.slice(1),el('accent').value.slice(1)]}
    unit=renderer.units(current,young())*Math.min(150,Math.max(50,+el('scale').value))/100
    const other=db[el('other').value]
    ref=other?renderer.frame(other,false,'idle',+el('dir').value,0,6,renderer.units(other,false)):null
    el('info').textContent=current.display_name+' · '+current.species_id+' · '+current.rig_family+' · '+fps()+' qps'
    index=0;draw()
  }
  function movements(){
    const old=clip()
    el('action').length=0
    for(const a of db[el('model').value].animation_set)if(!young()||!['attack','trot','gallop'].includes(a))option('action',a,names[a]||a)
    if(Array.from(el('action').options).some(o=>o.value===old))el('action').value=old
    change()
  }
  function paint(){
    const pal=[db[el('model').value].palette,['8f482d','edd6a2'],['9598a7','f4f2df']][el('variant').selectedIndex]
    el('base').value='#'+pal[0];el('accent').value='#'+pal[1]
    change()
  }
  function model(){
    const s=db[el('model').value]
    el('age').disabled=s.category==='monster'
    if(el('age').disabled)el('age').value='0'
    el('variant').selectedIndex=0
    movements();paint()
  }
  function filter(){
    el('model').length=0
    for(const s of list)if(!el('family').value||s.rig_family===el('family').value)option('model',s.species_id,s.display_name)
    model()
  }
  const frame=i=>renderer.frame(current,young(),clip(),+el('dir').value,i,steps(),unit)
  function canvas(f){
    const c=document.createElement('canvas');c.width=f.width;c.height=f.height
    c.getContext('2d').putImageData(new ImageData(new Uint8ClampedArray(f.pixels.buffer),c.width,c.height),0,0)
    return c
  }
  function draw(){
    const f=frame(index),z=+el('zoom').value,other=el('other').value
    ctx.imageSmoothingEnabled=false
    ctx.clearRect(0,0,cvs.width,cvs.height)
    ctx.save();ctx.translate(other?180:330,322)
    if(other==='human'&&actor.complete)ctx.drawImage(actor,310-88*z,-128*z,176*z,152*z)
    if(ref)ctx.drawImage(canvas(ref),310-ref.ox*z,-ref.oy*z,ref.width*z,ref.height*z)
    ctx.drawImage(canvas(f),-f.ox*z,-f.oy*z,f.width*z,f.height*z)
    const mark=(x,y,s,color)=>{ctx.fillStyle=color;ctx.fillRect(x*z-3,y*z-3,6,6);ctx.fillText(s,x*z+6,y*z-5)}
    if(el('bones').checked){
      ctx.strokeStyle='#92ebff';ctx.beginPath()
      for(const [a,b] of f.bones){ctx.moveTo(a[0]*z,a[1]*z);ctx.lineTo(b[0]*z,b[1]*z)}
      ctx.stroke()
    }
    if(el('sockets').checked)for(const [key,[x,y]] of Object.entries(f.sockets))mark(x,y,key,'#f6c455')
    if(el('feet').checked)mark(0,0,'','white')
    if(el('body').checked){ctx.beginPath();ctx.strokeStyle='#ff7878';ctx.arc(0,0,current.radius*2*z*(young()?.65:1),0,2*Math.PI);ctx.stroke()}
    ctx.restore();el('n').value=(index+1)+' / '+steps()
  }
  function loop(t){
    if(!dlg.open)return
    if(playing&&t-t0>1000/fps()/+el('speed').value){index=(index+1)%steps();draw();t0=t}
    requestAnimationFrame(loop)
  }
  function download(ext,blob){
    const a=document.createElement('a');a.download=current.species_id+'_'+clip()+'_'+el('dir').value+ext
    a.href=URL.createObjectURL(blob);a.click();setTimeout(()=>URL.revokeObjectURL(a.href),30000)
  }
  function sheet(meta){
    const frames=Array.from({length:steps()},(_,i)=>frame(i))
    const ox=Math.max(...frames.map(f=>f.ox)),oy=Math.max(...frames.map(f=>f.oy))
    const w=ox+Math.max(...frames.map(f=>f.width-f.ox)),h=oy+Math.max(...frames.map(f=>f.height-f.oy))
    const cols=Math.min(steps(),Math.max(1,Math.floor(2048/w)))
    const c=document.createElement('canvas');c.width=w*cols;c.height=h*Math.ceil(steps()/cols)
    const cells=frames.map((f,i)=>{
      const x=(i%cols)*w,y=Math.floor(i/cols)*h
      c.getContext('2d').drawImage(canvas(f),x+ox-f.ox,y+oy-f.oy)
      return {x,y,w,h,ox,oy,sockets:f.sockets}
    })
    if(meta)download('.json',new Blob([JSON.stringify({species:current.species_id,young:young(),direction:+el('dir').value,animation:clip(),fps:fps(),cells})]))
    else c.toBlob(b=>download('_folha.png',b))
  }
  el('family').onchange=filter;el('model').onchange=model;el('age').onchange=movements;el('variant').onchange=paint
  for(const id of ['action','scale','base','accent','dir','other','zoom'])el(id).onchange=change
  for(const id of ['sockets','bones','feet','body'])el(id).onchange=draw
  el('open').onclick=()=>{dlg.showModal();draw();requestAnimationFrame(loop)}
  el('back').onclick=()=>dlg.close()
  el('play').onclick=()=>setPlay(!playing)
  for(const [id,d] of [['prev',-1],['next',1]])el(id).onclick=()=>{setPlay(false);index=(index+steps()+d)%steps();draw()}
  el('png').onclick=()=>canvas(frame(index)).toBlob(b=>download('.png',b))
  el('sheet').onclick=()=>sheet(false);el('meta').onclick=()=>sheet(true)
  const ids=['model','age','variant','scale','base','accent','action','dir','other','zoom']
  el('save').onclick=()=>download('_modelo.json',new Blob([JSON.stringify(Object.fromEntries(ids.map(id=>[id,el(id).value])))]))
  el('import').onclick=()=>el('file').click()
  el('file').onchange=async e=>{
    try{
      const cfg=JSON.parse(await e.target.files[0].text())
      if(!Object.hasOwn(db,cfg.model)||ids.some(k=>typeof cfg[k]!=='string'))throw Error()
      el('family').value='';filter();el('model').value=cfg.model;model()
      for(const id of ids.slice(1)){
        if(el(id).type==='select-one'&&![...el(id).options].some(o=>o.value===cfg[id]))throw Error()
        if(id==='age'&&el(id).disabled&&cfg[id]==='1')throw Error()
        el(id).value=cfg[id]
        if(id==='age')movements()
      }
      change();el('status').value='Modelo restaurado.'
    }catch{el('status').value='Arquivo de modelo inválido.'}
    el('file').value=''
  }
  filter()
}
