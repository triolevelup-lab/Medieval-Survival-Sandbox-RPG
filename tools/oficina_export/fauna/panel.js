/* Mesmo painel no instalador (prévia isolada) e na cópia verificada da Oficina 2. */
function installFauna(renderer, db, human, atlas, preview) {
  // O botão participa do fluxo, fora dos controles humanos. Nunca flutua sobre a tela.
  const host=document.createElement('div')
  host.dataset.oficinaFauna='2'
  if(preview)document.getElementById('preview').append(host)
  else {
    const creator=[...document.querySelectorAll('button,[role=tab],a')].find(n=>/\bCriador\b/i.test(n.textContent))
    const tabs=creator?.closest('nav,[role=tablist]')||creator?.parentElement
    if(tabs&&tabs!==document.body)tabs.before(host)
    else document.body.prepend(host)
  }
  const root=host.attachShadow({mode:'open'})
  root.innerHTML=`<style>
  :host{display:block;position:static;box-sizing:border-box;flex:none;grid-column:1/-1;min-width:0;padding:4px 0;text-align:center}
  *{box-sizing:border-box;min-width:0}
  [hidden]{display:none!important}
  button,input,select{font:inherit;color:inherit;cursor:pointer;accent-color:#94dbbb}
  button,select{border:1px solid #45635b;border-radius:9px;background:#1e3531;min-height:44px;padding:7px 10px;max-width:100%}
  select{width:100%;font-size:16px;color:#fff6e2}
  button{font-weight:600}
  :focus-visible{outline:2px solid #f6c585;outline-offset:-2px}
  button:hover,button[aria-pressed=true]{background:#38554c;color:#fff4d9}
  #open{background:#295245;color:#fff5df;font:600 15px system-ui;padding-inline:18px}
  dialog{position:fixed;inset:0;width:100%;height:100%;max-width:none;max-height:none;background:#10201f;color:#faf2df;
    color-scheme:dark;text-align:left;font:15px/1.4 system-ui;border:none;margin:0;padding:0;overscroll-behavior:contain}
  main{max-width:1200px;margin:auto;display:grid;grid-template-rows:auto minmax(0,1fr);gap:15px;height:100%;padding:16px}
  header,.line{display:flex;align-items:center;gap:8px}
  header{justify-content:space-between}
  h2{font:normal 28px/1 Georgia,serif;letter-spacing:-.02em;margin:0}
  h3{font-size:15px;margin:0;color:#efc389}
  p{margin:0}
  section{display:grid;grid-template-columns:minmax(0,1fr) 356px;gap:20px;min-height:0}
  article{display:grid;grid-template-rows:minmax(120px,1fr) auto auto;gap:8px}
  .stage{position:relative;overflow:hidden;border-radius:13px;border:1px solid #3b5750;
    background:linear-gradient(#6ca29114 1px,transparent 1px) 50% 50% / 24px 24px,
    linear-gradient(90deg,#6ca29114 1px,transparent 1px) 50% 50% / 24px 24px,radial-gradient(ellipse,#354c44,#1b302d)}
  canvas{display:block;position:absolute;width:100%;height:100%;image-rendering:pixelated}
  #name,#info{position:absolute;inset:10px 10px auto;font-weight:650;font-size:15px;overflow:hidden;text-overflow:ellipsis;white-space:nowrap}
  #info{inset:auto 10px 8px;font-size:12px;color:#d6e5d6;font-weight:500;font-variant-numeric:tabular-nums}
  #prev,#next{width:44px}
  #play,#png{background:#efbd74;border-color:#efbd74;color:#291e11}
  #play{min-width:104px}
  #n{font-variant-numeric:tabular-nums;text-align:center;margin-left:auto}
  input[type=range]{margin:0;height:38px;flex:1;width:100%}
  input[type=color]{width:100%;min-height:44px;padding:2px;border:1px solid #405852;border-radius:8px;background:transparent}
  input[type=checkbox]{height:22px;width:22px;margin:0}
  .rate{color:#c5d9cd;font-size:14px}
  aside{display:grid;grid-template-rows:auto minmax(0,1fr);min-height:0}
  nav{display:flex;justify-content:space-between;border-bottom:1px solid #405852}
  nav button{background:none;border:none;border-radius:0;padding:6px;font-size:14px;color:#bbd0c5}
  nav button[aria-pressed=true]{color:#ffcf87;background:none;box-shadow:inset 0 -3px #f5bd74}
  .scroll{overflow:auto;overscroll-behavior:contain;padding:14px 3px 20px;scrollbar-width:thin}
  .grid{display:grid;grid-template-columns:repeat(2,minmax(0,1fr));gap:12px}
  .wide{grid-column:1/-1}
  label{display:grid;gap:4px;font-size:14px;color:#d1e1d6}
  label.line{min-height:44px;font-size:15px}
  small,.note{font-size:13px;color:#afc6ba}
  output{color:#a5e5c8}
  #status{overflow-wrap:anywhere}
  #markers{white-space:pre-wrap;font:13px/1.6 monospace;color:#ecd7ab}
  .value{display:flex;justify-content:space-between}
  @media(max-width:720px) and (orientation:portrait), (max-width:580px){
    main{padding:10px;gap:8px}
    section{grid-template-columns:1fr;grid-template-rows:auto minmax(0,1fr);gap:2px}
    article{grid-template-rows:clamp(142px,31dvh,320px) auto auto;gap:3px}
    h2{font-size:23px}
    #back{font-size:14px}
    nav button{font-size:13px}
    .line{gap:6px}
    .grid{gap:9px}
    .scroll{padding-top:9px}
    @media(max-height:565px){main{height:auto}aside{display:block}.scroll{overflow:visible}}
  }
  @media(min-width:581px) and (max-height:510px){
    main{padding:5px 10px;gap:4px}
    section{grid-template-columns:1fr min(43%,350px);gap:10px}
    article{gap:2px}
    nav button{font-size:12px;padding:4px}
  }
  </style>
  <button id="open">Fauna e monstros</button>
  <dialog aria-labelledby="title"><main><header><h2 id="title">Oficina · Fauna</h2><button id="back">Voltar aos humanos</button></header>
  <section>
  <article>
    <div class="stage"><canvas aria-label="Prévia do modelo em pixel art"></canvas><span id="name"></span><span id="info"></span></div>
    <div class="line">
      <button id="prev" aria-label="Quadro anterior">◀︎</button><button id="play">Pausar</button>
      <button id="next" aria-label="Próximo quadro">▶︎</button><span id="n"></span>
    </div>
    <label class="line rate">Velocidade<input type="range" min=".2" step=".1" max="2" value="1" id="speed"><output id="rate">1,0×</output></label>
  </article>
  <aside>
    <nav aria-label="Ferramentas da fauna">
      <button data-view="modelos" aria-pressed="true">Modelo</button><button data-view="edit">Aparência</button>
      <button data-view="guides">Guias</button><button data-view="files">Arquivos</button>
    </nav>
    <div class="scroll">
      <div class="grid" id="modelos">
        <label>Grupo<select id="group"><option value="">Todos</option><option value="animal">Animais</option><option value="young">Filhotes</option><option value="monster">Monstros</option><option value="mount">Montarias</option></select></label>
        <label>Família<select id="family"></select></label>
        <label class="wide">Espécie<select id="model"></select></label>
        <label>Idade<select id="age"><option value="0">Adulto</option><option value="1">Filhote</option></select></label>
        <label>Direção<select id="dir"></select></label>
        <label>Movimento<select id="action"></select></label>
        <label>Ampliação<select id="zoom"><option value="fit">Ajustar</option><option value=".5">Jogo ×1</option><option value="1">Arte ×1</option><option value="2">Arte ×2</option><option value="4">Arte ×4</option><option value="8">Arte ×8</option></select></label>
        <label class="wide">Comparar com<select id="other"></select></label>
        <small id="desc" class="wide"></small>
      </div>
      <div class="grid" id="edit" hidden>
        <label>Variante<select id="variant"><option>Original</option><option>Outono</option><option>Prata</option></select></label>
        <label>Material<select id="material"><option value="natural">Natural</option><option value="matte">Fosco</option><option value="pearl">Perolado</option><option value="bronze">Bronze</option></select></label>
        <label>Cor de base<input type="color" id="base"></label><label>Detalhes<input type="color" id="accent"></label>
        <h3 class="wide">Proporções</h3>
        <label class="wide"><span class="value">Escala do modelo <output id="vscale"></output></span><input type="range" id="scale" min="50" max="150" value="100"></label>
        <div id="shape" class="wide grid"></div>
        <small class="wide" id="shapeInfo"></small>
        <button class="wide" id="reset">Restaurar aparência</button>
      </div>
      <div class="grid" id="guides" hidden>
        <label class="line"><input type="checkbox" id="bones"> Esqueleto</label>
        <label class="line"><input type="checkbox" id="sockets"> Encaixes</label>
        <label class="line"><input type="checkbox" id="body"> Colisão</label>
        <label class="line"><input type="checkbox" id="feet" checked> Apoio</label>
        <p class="wide note">O apoio é a origem. Os encaixes usam coordenadas X, Y e profundidade em pixels da arte. O raio de colisão vem da ficha do jogo.</p>
        <div class="wide" id="markers"></div>
      </div>
      <div class="grid" id="files" hidden>
        <h3 class="wide">Exportar para o jogo</h3>
        <button id="png">Quadro PNG</button><button id="sheet">Folha da direção</button>
        <button class="wide" id="meta">Metadados JSON</button>
        <small class="wide">A folha e os dados usam a direção atual. A velocidade da prévia, as guias e a comparação ficam fora da arte exportada.</small>
        <h3 class="wide">Arquivo de trabalho</h3>
        <button id="save">Salvar modelo</button><button id="import">Importar modelo</button>
        <input hidden id="file" type="file" accept=".json,application/json">
        <output class="wide" role="status" id="status"></output>
      </div>
    </div>
  </aside>
  </section></main></dialog>`

  const el=id=>root.getElementById(id), value=id=>el(id).value
  const dlg=root.querySelector('dialog'), cvs=root.querySelector('canvas'), ctx=cvs.getContext('2d')
  const actor=new Image()
  actor.src=human.src
  if(preview){
    el('back').textContent='Voltar ao instalador'
    el('open').textContent='Explorar a fauna'
  }
  // Atalhos e comandos delegados da página original não recebem eventos do editor.
  for(const event of ['click','keydown','keyup','input','change','pointerdown','pointerup','touchstart'])
    root.addEventListener(event,e=>e.stopPropagation())
  const tabs=root.querySelectorAll('[data-view]')
  for(const button of tabs)button.onclick=()=>{
    for(const b of tabs){
      el(b.dataset.view).hidden=b!==button
      b.setAttribute('aria-pressed',String(b===button))
    }
    root.querySelector('.scroll').scrollTop=0
  }

  const list=Object.values(db)
  const actions={idle:'Parado',walk:'Andar',run:'Correr',hurt:'Ferido',death:'Morte',attack:'Ataque',alert:'Alerta',rest:'Descanso',eat:'Comer',grab:'Agarrar',down:'Desmaio',recover:'Levantar',trot:'Trote',gallop:'Galope'}
  const families={hare:'Lebres',wool:'Ovinos',equine:'Equinos',bovine:'Bovinos',stag:'Cervídeos',fox:'Raposas',boar:'Javalis',squirrel:'Esquilos',wolf:'Canídeos',bear:'Ursos',badger:'Texugos',cat:'Felinos',monkey:'Primatas',tapir:'Antas',snake:'Serpentes',shell:'Couraças',lizard:'Lagartos',goat:'Caprinos',bird:'Aves',marmot:'Marmotas',scorpion:'Escorpiões',bat:'Morcegos',gel:'Slimes',tree:'Árvores',giant:'Gigantes',spirit:'Espíritos',spider:'Aranhas'}
  const labels={ground:'Apoio',rider:'Cavaleiro',saddle:'Sela',mouth:'Boca',rope:'Corda',hand:'Mão'}
  const option=(id,v,l=v)=>el(id).add(new Option(l,v))
  option('other','','Sem comparação')
  option('other','human','Protagonista · de frente')
  for(const s of list){
    option('other',s.species_id,s.display_name)
    if(s.category==='animal')option('other',s.species_id+'_young','Filhote · '+s.display_name)
  }
  ;['Sul','Sudeste','Leste','Nordeste','Norte','Noroeste','Oeste','Sudoeste'].forEach((v,i)=>option('dir',i,v))

  const shapes={length:'Tronco',width:'Largura',height:'Quadril',head:'Cabeça',neck:'Pescoço',muzzle:'Focinho',ear:'Orelhas',tail:'Cauda'}
  for(const [key,title] of Object.entries(shapes)){
    const label=document.createElement('label')
    label.innerHTML='<span class="value">'+title+' <output id="v'+key+'"></output></span><input id="'+key+'" type="range" min="75" max="125" value="100">'
    el('shape').append(label)
  }
  const model=()=>db[value('model')], young=()=>value('age')==='1'
  const key=()=>value('model')+(young()?'_young':'')
  const clips=()=>atlas[key()], action=()=>value('action'), seq=()=>clips()[action()]
  const steps=()=>seq()[1], fps=()=>seq()[2], dir=()=>Number(value('dir'))
  const radius=()=>Math.max(2,model().radius*(young()?.65:1))
  const shapeKeys=s=>{
    if(['gel','spider','scorpion','snake','giant','tree','spirit','bird','bat'].includes(s.rig_family))return []
    return Object.keys(shapes).filter(k=>k!=='ear'||(s.rig_family!=='lizard'&&!(s.rig_family==='shell'&&s.category==='monster')))
  }
  let index=0,playing=true,t0=0,loopId=0,frames=[],bounds,ref
  function setPlay(v){
    playing=v
    t0=0
    el('play').textContent=v?'Pausar':'Reproduzir'
  }
  function paint(){
    const pal=[model().palette,['8f482d','edd6a2'],['9598a7','f4f2df']][el('variant').selectedIndex]
    el('base').value='#'+pal[0]
    el('accent').value='#'+pal[1]
  }
  function reset(){
    el('variant').selectedIndex=0
    el('material').selectedIndex=0
    for(const id of ['scale',...Object.keys(shapes)])el(id).value=100
    paint()
  }
  function movements(){
    const old=action()
    el('action').length=0
    for(const a of Object.keys(clips()))option('action',a,actions[a]||a)
    if(Object.hasOwn(clips(),old))el('action').value=old
    index=0
  }
  function choose(){
    const s=model(), group=value('group')
    el('age').disabled=s.category==='monster'||group==='young'||group==='mount'
    if(el('age').disabled)el('age').value=group==='young'?'1':'0'
    const keys=shapeKeys(s)
    for(const k of Object.keys(shapes))el(k).parentNode.hidden=!keys.includes(k)
    el('shape').hidden=!keys.length
    el('shapeInfo').textContent=keys.length?'100% conserva as proporções da espécie.':'Esta família permite ajustar a escala geral.'
    reset()
    movements()
  }
  function filter(newGroup=false){
    const g=value('group')
    const available=list.filter(s=>!g||(g==='mount'?s.mountable:s.category===(g==='young'?'animal':g)))
    if(newGroup){
      el('family').length=0
      option('family','','Todas')
      for(const f of new Set(available.map(s=>s.rig_family)))option('family',f,families[f]||f)
      el('age').value=g==='young'?'1':'0'
    }
    el('model').length=0
    for(const s of available)if(!value('family')||s.rig_family===value('family'))option('model',s.species_id,s.display_name)
    choose()
  }


  // A escala de referência é medida no modelo original. Mudar a cabeça ou
  // o quadril não deve redimensionar as outras partes automaticamente.
  function editedModel(){
    const palette=[value('base').slice(1),value('accent').slice(1)]
    const shape=Object.fromEntries(shapeKeys(model()).map(k=>[k,Number(value(k))/100]))
    return {...model(),palette,shape}
  }
  function surface(f,material='natural'){
    const c=document.createElement('canvas')
    c.width=f.width
    c.height=f.height
    const bytes=new Uint8ClampedArray(f.pixels.buffer)
    // Acabamento sobre os tons discretos do gerador. Mantém o alfa binário.
    if(material!=='natural')for(let i=0;i<bytes.length;i+=4){
      if(!bytes[i+3])continue
      const v=(bytes[i]*.3+bytes[i+1]*.6+bytes[i+2]*.1)
      if(material==='bronze'){
        bytes[i]=v*1.4
        bytes[i+1]=v*.85
        bytes[i+2]=v*.48
      }else if(material==='pearl'){
        const shine=Math.max(0,v-112)*.53
        bytes[i]=bytes[i]*.84+shine
        bytes[i+1]=bytes[i+1]*.92+shine
        bytes[i+2]=bytes[i+2]+v*.22+shine
      }else for(let j=i;j<i+3;j++)bytes[j]=bytes[j]*.74+v*.09+19
    }
    c.getContext('2d').putImageData(new ImageData(bytes,c.width,c.height),0,0)
    return {width:f.width,height:f.height,ox:f.ox,oy:f.oy,bones:f.bones,sockets:f.sockets,image:c}
  }
  function compare(){
    const id=value('other')
    ref=null
    if(id==='human')ref={image:actor,...human}
    else if(id){
      const junior=id.endsWith('_young'), s=db[junior?id.slice(0,-6):id]
      ref=surface(renderer.frame(s,junior,'idle',dir(),0,atlas[id].idle[1],renderer.units(s,junior)))
    }
    draw()
  }
  function rebuild(){
    const s=editedModel(), scale=renderer.units(model(),young())*Number(value('scale'))/100
    for(const k of ['scale',...Object.keys(shapes)])el('v'+k).value=value(k)+'%'
    el('name').textContent=(young()?'Filhote · ':'')+s.display_name
    el('desc').textContent=key()+' · '+(s.mountable&&!young()?'Montaria':s.category==='monster'?'Monstro':'Animal')+
      ' · '+fps()+' quadros/s · '+Math.round(1000*steps()/fps())+' ms'
    frames=Array.from({length:steps()},(_,i)=>surface(renderer.frame(s,young(),action(),dir(),i,steps(),scale),value('material')))
    // Uma única caixa para toda a sequência evita deslocar a origem a cada quadro.
    bounds={
      ox:Math.max(...frames.map(f=>f.ox)),oy:Math.max(...frames.map(f=>f.oy)),
      right:Math.max(...frames.map(f=>f.width-f.ox)),bottom:Math.max(...frames.map(f=>f.height-f.oy))
    }
    t0=0
    compare()
  }
  function draw(){
    if(!dlg.open||!frames.length||!cvs.clientWidth)return
    const f=frames[index], W=cvs.clientWidth,H=cvs.clientHeight
    const dpr=window.devicePixelRatio||1
    if(cvs.width!==Math.round(W*dpr)||cvs.height!==Math.round(H*dpr)){
      cvs.width=Math.round(W*dpr)
      cvs.height=Math.round(H*dpr)
    }
    ctx.setTransform(dpr,0,0,dpr,0,0)
    ctx.imageSmoothingEnabled=false
    ctx.clearRect(0,0,W,H)
    const r=el('body').checked?radius()*2:0
    const ox=Math.max(bounds.ox,r), right=Math.max(bounds.right,r)
    const top=Math.max(bounds.oy,ref?.oy||0,r),bottom=Math.max(bounds.bottom,ref?ref.height-ref.oy:0,r)
    const gap=ref?16:0,width=ox+right+(ref?.width||0)
    const fit=Math.min((W-20-gap)/width,(H-62)/(top+bottom))
    const wanted=value('zoom')==='fit'?12:Number(value('zoom'))
    const z=Math.min(wanted,fit>=1?Math.floor(fit):fit>=.5?.5:Math.max(.05,fit))
    const x=Math.round((W-width*z-gap)/2+ox*z)
    const y=Math.round((H-(top+bottom)*z)/2+top*z+3)
    ctx.save()
    ctx.translate(x,y)
    ctx.fillStyle='#accdb435'
    ctx.fillRect(-x,0,W,1)
    if(ref&&(ref.image!==actor||actor.naturalWidth))
      ctx.drawImage(ref.image,right*z+gap,-ref.oy*z,ref.width*z,ref.height*z)
    ctx.drawImage(f.image,-f.ox*z,-f.oy*z,f.width*z,f.height*z)
    function mark(x,y,color){
      ctx.fillStyle=color
      ctx.strokeStyle='#17221b'
      ctx.beginPath()
      ctx.arc(x*z,y*z,3,0,Math.PI*2)
      ctx.fill()
      ctx.stroke()
    }
    if(el('bones').checked){
      ctx.strokeStyle='#87e6f5'
      ctx.beginPath()
      for(const [a,b] of f.bones){ctx.moveTo(a[0]*z,a[1]*z);ctx.lineTo(b[0]*z,b[1]*z)}
      ctx.stroke()
    }
    if(r){
      ctx.beginPath()
      ctx.strokeStyle='#ff8572'
      ctx.arc(0,0,r*z,0,2*Math.PI)
      ctx.stroke()
    }
    const markers=['Origem no quadro  '+f.ox+', '+f.oy+' px','Raio no jogo  '+Number(radius().toFixed(2))+' px']
    if(el('bones').checked&&!f.bones.length)markers.push('Sem ossos articulados nesta pose.')
    for(const id of model().required_sockets){
      const p=f.sockets[id]
      markers.push((labels[id]||id)+'  '+p.join(', '))
      if(el('sockets').checked)mark(p[0],p[1],'#ffc05b')
    }
    if(el('feet').checked)mark(0,0,'#f7fbf7')
    ctx.restore()
    el('markers').textContent=markers.join('\n')
    el('n').textContent=(index+1)+' / '+steps()
    el('info').textContent=f.width+' × '+f.height+' px · '+fps()+' qps · '+Number(z.toFixed(2)).toLocaleString('pt-BR')+'×'+
      (value('zoom')!=='fit'&&z<wanted?' ajustado':'')
  }
  actor.onload=draw
  new ResizeObserver(draw).observe(cvs)
  function loop(t){
    if(!dlg.open)return
    if(playing){
      if(!t0)t0=t
      const interval=1000/fps()/Number(value('speed'))
      const elapsed=Math.floor((t-t0)/interval)
      if(elapsed>0){
        index=(index+elapsed)%steps()
        t0+=elapsed*interval
        draw()
      }
    }
    loopId=requestAnimationFrame(loop)
  }
  el('open').onclick=()=>{
    dlg.showModal()
    if(!frames.length)rebuild()
    else draw()
    t0=0
    cancelAnimationFrame(loopId)
    loopId=requestAnimationFrame(loop)
  }
  el('back').onclick=()=>dlg.close()
  dlg.onclose=()=>{if(!dlg.open)cancelAnimationFrame(loopId)}
  el('play').onclick=()=>setPlay(!playing)
  for(const [id,d] of [['prev',-1],['next',1]])el(id).onclick=()=>{
    setPlay(false)
    index=(index+steps()+d)%steps()
    draw()
  }
  el('speed').oninput=()=>{
    t0=0
    el('rate').value=Number(value('speed')).toFixed(1).replace('.',',')+'×'
  }
  el('group').onchange=()=>{filter(true);rebuild()}
  el('family').onchange=()=>{filter();rebuild()}
  el('model').onchange=()=>{choose();rebuild()}
  el('age').onchange=()=>{movements();rebuild()}
  el('variant').onchange=()=>{paint();rebuild()}
  el('action').onchange=()=>{index=0;rebuild()}
  el('reset').onclick=()=>{reset();rebuild()}
  el('other').onchange=compare
  for(const id of ['dir','material','base','accent'])el(id).onchange=rebuild
  for(const id of ['scale',...Object.keys(shapes)]){
    el(id).oninput=()=>{el('v'+id).value=value(id)+'%'}
    el(id).onchange=rebuild
  }
  for(const id of ['sockets','bones','feet','body','zoom'])el(id).onchange=draw
  filter(true)


  const ids=['model','age','variant','scale','base','accent','action','dir','other','zoom']
  const flags=['sockets','bones','feet','body']
  const fields=[...ids,'speed','material',...Object.keys(shapes)]
  function config(){
    const cfg={format:'oficina-2-fauna',version:2,index,playing}
    for(const id of fields)cfg[id]=value(id)
    for(const id of flags)cfg[id]=el(id).checked
    return cfg
  }
  const prefix=()=>key()+'_'+action()+'_'+dir()
  function download(name,blob){
    if(!blob){el('status').value='Não foi possível criar o arquivo.';return}
    const a=document.createElement('a')
    a.download=name
    a.href=URL.createObjectURL(blob)
    a.click()
    setTimeout(()=>URL.revokeObjectURL(a.href),30000)
    el('status').value='Arquivo gerado · '+name
  }
  const json=(name,data)=>download(name,new Blob([JSON.stringify(data,null,2)],{type:'application/json'}))
  function sheet(meta){
    const {ox,oy,right,bottom}=bounds, w=ox+right,h=oy+bottom
    const cols=Math.min(steps(),Math.max(1,Math.floor(2048/w)))
    const width=w*cols,height=h*Math.ceil(steps()/cols)
    const cells=frames.map((f,i)=>({
      x:(i%cols)*w,y:Math.floor(i/cols)*h,w,h,ox,oy,sockets:f.sockets,bones:f.bones,
      frame:{width:f.width,height:f.height,ox:f.ox,oy:f.oy}
    }))
    const name=prefix()+'_folha'
    if(meta){
      json(name+'.json',{
        species:model().species_id,young:young(),direction:dir(),animation:action(),fps:fps(),impact:seq()[3],
        image:name+'.png',width,height,cols,cells,gameScale:.5,collisionRadius:radius(),
        coordinates:'Encaixes e ossos em pixels relativos ao apoio (ox, oy). Eixos X, Y e profundidade.',
        model:config()
      })
    }else{
      const c=document.createElement('canvas')
      c.width=width
      c.height=height
      const pen=c.getContext('2d')
      pen.imageSmoothingEnabled=false
      for(const [i,f] of frames.entries())pen.drawImage(f.image,cells[i].x+ox-f.ox,cells[i].y+oy-f.oy)
      c.toBlob(blob=>download(name+'.png',blob))
    }
  }
  el('png').onclick=()=>{
    const name=prefix()+'_q'+(index+1)+'.png'
    frames[index].image.toBlob(blob=>download(name,blob))
  }
  el('sheet').onclick=()=>sheet(false)
  el('meta').onclick=()=>sheet(true)
  el('save').onclick=()=>json(prefix()+'_modelo.json',config())
  el('import').onclick=()=>el('file').click()

  // Valide tudo antes de aplicar, inclusive a idade e a animação compatíveis.
  // Receitas da prévia não trazem formato, materiais ou tempos.
  function validate(raw){
    const check=ok=>{if(!ok)throw Error('Modelo inválido')}
    check(ids.every(k=>typeof raw[k]==='string')&&Object.hasOwn(db,raw.model))
    let cfg=raw
    if(!Object.hasOwn(raw,'format')&&!Object.hasOwn(raw,'version')){
      cfg={index:0,playing:false,speed:'1',material:'natural'}
      for(const id of ids)cfg[id]=raw[id]
      for(const id of flags)cfg[id]=id==='feet'
      for(const k of Object.keys(shapes))cfg[k]='100'
    }else check(raw.format==='oficina-2-fauna'&&raw.version===2)
    const library=atlas[cfg.model+(cfg.age==='1'?'_young':'')]
    check(library&&Object.hasOwn(library,cfg.action))
    check(Number.isInteger(cfg.index)&&cfg.index>=0&&cfg.index<library[cfg.action][1])
    check(typeof cfg.playing==='boolean'&&flags.every(k=>typeof cfg[k]==='boolean'))
    for(const id of fields){
      const v=cfg[id],input=el(id)
      check(typeof v==='string')
      if(id==='model'||id==='action')continue
      if(input.type==='select-one')check([...input.options].some(o=>o.value===v))
      if(input.type==='color')check(/^#[0-9a-f]{6}$/i.test(v))
      if(input.type==='range'){
        const x=Number(v),steps=(x-Number(input.min))/Number(input.step||1)
        check(/^\d*\.?\d+$/.test(v)&&x>=Number(input.min)&&x<=Number(input.max)&&Math.abs(steps-Math.round(steps))<1e-6)
      }
    }
    return cfg
  }
  el('file').onchange=async event=>{
    try{
      const file=event.target.files[0]
      if(!file)return
      if(file.size>65536)throw Error('Modelo grande demais')
      const cfg=validate(JSON.parse(await file.text()))
      el('group').value=''
      filter(true)
      el('model').value=cfg.model
      choose()
      el('age').value=cfg.age
      movements()
      for(const id of fields)el(id).value=cfg[id]
      for(const id of flags)el(id).checked=cfg[id]
      index=cfg.index
      el('speed').oninput()
      setPlay(cfg.playing)
      rebuild()
      el('status').value='Modelo restaurado.'
    }catch{
      el('status').value='Arquivo de modelo inválido.'
    }
    el('file').value=''
  }
}
