'use strict'
// A cópia combinada é gerada localmente e só a partir da Oficina 2 oficial.
const fs=require('fs'), path=require('path'), {PNG}=require('pngjs'), {createHash}=require('crypto')
const digest='0b55c02f55665ab21009e7e258890a04978fed086672ca240830fb57d2f90e14'
const root=path.resolve(__dirname,'../../..')
const catalog=require('../../../data/wildlife/species.json')
const dataUrl=png=>'data:image/png;base64,'+PNG.sync.write(png).toString('base64')

function human(){
  const base=path.join(root,'assets/characters/player01')
  const frames=fs.readFileSync(path.join(base,'player01_base_frames.tres'),'utf8')
  const dims=re=>frames.match(re)[1].split(',').map(x=>Math.round(Number(x)))
  const [x,y,w,h]=dims(/region = Rect2\((.*?)\)/)
  const [l,t]=dims(/margin = Rect2\((.*?)\)/)
  const sheet=PNG.sync.read(fs.readFileSync(path.join(base,'atlas/player01_body_land_atlas_0.png')))
  // Desconte apenas a margem transparente do quadro 176 × 152. Conserva
  // a origem dos pés (88, 128) e todos os pixels do atlas, sem reamostrar.
  const pose=new PNG({width:w,height:h})
  PNG.bitblt(sheet,pose,x,y,w,h,0,0)
  return {src:dataUrl(pose),width:w,height:h,ox:88-l,oy:128-t}
}

function cover(){
  const rig=require('./rig'), horse=catalog.horse
  const f=rig.frame(horse,false,'idle',6,0,6,rig.units(horse,false))
  return dataUrl({width:f.width,height:f.height,data:Buffer.from(f.pixels.buffer)})
}

// O instalador e o painel usam o mesmo código, sem eval nem carregamento de scripts externos.
function moduleSource(){
  const read=name=>fs.readFileSync(path.join(__dirname,name+'.js'),'utf8')
  const clips=Object.fromEntries(require('./atlas.json').map(m=>[m.name,m.animations]))
  const args=JSON.stringify([catalog,human(),clips]).replace(/</g,'\\u003c')
  const code='function mountFauna(preview){\nconst module=undefined\n'+read('rig')+'\n'+read('panel')+
    '\ninstallFauna(Fauna,...'+args+',preview)\n}'
  if(/<\/script/i.test(code))throw Error('O painel contém um fechamento de script')
  return code
}
function extension(){
  return '('+moduleSource()+')();'
}
function merge(source,script){
  const pos=source.toLowerCase().lastIndexOf('</body>')
  if(pos<0)throw Error('Corpo HTML ausente')
  return source.slice(0,pos)+'<script data-oficina-fauna="2">'+script+'</scr'+'ipt>'+source.slice(pos)
}

function installer(){
  return `<!doctype html>
<html lang="pt-BR">
<meta charset="utf-8">
<meta name="viewport" content="width=device-width,initial-scale=1">
<title>Integrar fauna à Oficina 2</title>
<style>
*{box-sizing:border-box}
body{margin:0;background:#10201f;color:#faf2df;font:16px/1.5 system-ui}
main{margin:clamp(16px,9vh,100px) auto;max-width:620px;padding:0 20px}
header{display:flex;justify-content:space-between;align-items:center;border-bottom:1px solid #3b514b;padding-bottom:16px}
h1{font:normal clamp(35px,7vw,58px)/1.05 Georgia,serif;margin:12px 0;letter-spacing:-.03em}
img{image-rendering:pixelated;width:41%;max-width:228px}
small{font:600 12px/1.4 system-ui;letter-spacing:.11em;color:#9bd6be;text-transform:uppercase}
label,a{display:block;background:#efbd74;color:#251c12;border-radius:9px;font-weight:650;text-align:center;cursor:pointer;padding:13px 8px;overflow-wrap:anywhere}
input{position:absolute;opacity:0;width:1px;height:1px}
input:focus-visible+label{outline:2px solid white;outline-offset:3px}
a[hidden]{display:none}#status{color:#f6d7a5;overflow-wrap:anywhere}
footer{border-top:1px solid #3b514b;margin-top:24px;padding-top:16px;font-size:14px;color:#c1d6cb}
</style>
<main>
<header><div><small>Oficina de personagens 2</small><h1>Fauna e monstros</h1></div><img alt="" src="`+cover()+`"></header>
<p>Adicione animais, filhotes, montarias e monstros ao Criador. Selecione o arquivo original da Oficina 2 para gerar uma cópia. Tudo fica neste aparelho.</p>
<input type="file" accept=".html,text/html" id="source"><label for="source">Escolher Oficina_de_personagens_2.html</label>
<p id="status" role="status"></p>
<a hidden id="download" download="Oficina_de_personagens_2_com_fauna.html">Baixar a cópia com fauna</a>
<footer><small>Prévia sem o Criador humano</small>
<p>Veja as 54 espécies e exporte sprites antes de integrar a Oficina.</p><div id="preview"></div></footer>
</main>
<script>
const digest='`+digest+`', merge=`+merge.toString().replace(/<\//g,'<\\/')+`
const mount=`+moduleSource()+`
mount(true)
const source=document.getElementById('source'), link=document.getElementById('download'), note=document.getElementById('status')
source.onchange=async()=>{
  const file=source.files[0]
  if(link.href)URL.revokeObjectURL(link.href)
  link.hidden=true
  link.removeAttribute('href')
  note.textContent=''
  if(!file)return
  try{
    if(!window.crypto?.subtle)throw Error('Este navegador não oferece a conferência local. Abra com o Chrome ou use o instalador Node.')
    const bytes=await file.arrayBuffer()
    const hash=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',bytes)),b=>b.toString(16).padStart(2,'0')).join('')
    if(source.files[0]!==file)return
    if(hash!==digest)throw Error('O arquivo não corresponde à Oficina 2 oficial. Nenhuma cópia foi criada.')
    const result=merge(new TextDecoder('utf-8',{ignoreBOM:true}).decode(bytes),'('+mount.toString()+')();')
    link.href=URL.createObjectURL(new Blob([result],{type:'text/html'}))
    link.hidden=false
    note.textContent='Arquivo conferido. Salve a cópia, abra o HTML baixado e escolha Fauna e monstros.'
  }catch(error){note.textContent=error.message}
}
</script></html>`
}

if(require.main===module){
  const [input,output]=process.argv.slice(2)
  if(!output)throw Error('Informe --instalador ou o arquivo original e o caminho de saída novo')
  if(input==='--instalador')fs.writeFileSync(output,installer(),{flag:'wx'})
  else {
    const bytes=fs.readFileSync(input)
    if(createHash('sha256').update(bytes).digest('hex')!==digest)throw Error('Não é a Oficina 2 oficial')
    fs.writeFileSync(output,merge(bytes.toString(),extension()),{flag:'wx'})
  }
}
module.exports={extension,installer,merge}
