'use strict'
// Não distribui nem substitui o arquivo do criador. Somente a Oficina 2 oficial pode receber a extensão.
const fs=require('fs'),{PNG}=require('pngjs'),{createHash}=require('crypto')
const digest='0b55c02f55665ab21009e7e258890a04978fed086672ca240830fb57d2f90e14'
function human(){
  const frames=fs.readFileSync('assets/characters/player01/player01_base_frames.tres','utf8')
  const dims=re=>frames.match(re)[1].split(',').map(x=>Math.round(Number(x)))
  const [x,y,w,h]=dims(/region = Rect2\((.*?)\)/)
  const [l,t]=dims(/margin = Rect2\((.*?)\)/)
  const sheet=PNG.sync.read(fs.readFileSync('assets/characters/player01/atlas/player01_body_land_atlas_0.png'))
  const pose=new PNG({width:176,height:152})
  PNG.bitblt(sheet,pose,x,y,w,h,l,t)
  return 'data:image/png;base64,'+PNG.sync.write(pose).toString('base64')
}
function extension(){
  const read=name=>fs.readFileSync(__dirname+'/'+name+'.js','utf8')
  const catalog=require('../../../data/wildlife/species.json')
  return '(function(){\n'+read('rig')+'\n'+read('panel')+'\ninstallFauna(Fauna,'+
    JSON.stringify(catalog)+','+JSON.stringify(human())+')\n})();'
}
function merge(source,script){
  const pos=source.toLowerCase().lastIndexOf('</body>')
  if(pos<0)throw Error('Corpo HTML ausente')
  return source.slice(0,pos)+'<script>'+script+'</scr'+'ipt>'+source.slice(pos)
}
function installer(){
  return `<!doctype html><html lang="pt-BR"><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Integrar fauna à Oficina 2</title>
  <style>body{background:#1b1d26;color:#f0e5cf;font:17px/1.6 system-ui;margin:10vh auto;padding:20px;max-width:540px}h1{line-height:1.1}input,a{display:block;padding:12px;border-radius:8px;background:#3b3e49;color:#ffc46e;max-width:95%}a[hidden]{display:none}small{color:#8ee2ba}</style>
  <small>OFICINA DE PERSONAGENS 2</small><h1>Adicionar fauna e monstros</h1>
  <p>Escolha a Oficina_de_personagens_2.html original. A conferência e a montagem acontecem neste aparelho. Seu original fica intacto.</p>
  <input type="file" accept=".html" id="source"><p id="status"></p><a hidden id="download" download="Oficina_de_personagens_2_com_fauna.html">Baixar a cópia com fauna</a>
  <script>
  const digest='`+digest+`', merge=`+merge.toString().replace(/<\//g,'<\\/')+`
  const link=document.getElementById('download'),note=document.getElementById('status')
  document.getElementById('source').onchange=async event=>{
    if(link.href)URL.revokeObjectURL(link.href)
    link.hidden=true
    try{
      if(!window.crypto?.subtle)throw Error('Este navegador não oferece a conferência local. Abra com o Chrome ou use o instalador Node.')
      const bytes=await event.target.files[0].arrayBuffer()
      const hash=Array.from(new Uint8Array(await crypto.subtle.digest('SHA-256',bytes)),b=>b.toString(16).padStart(2,'0')).join('')
      if(hash!==digest)throw Error('O arquivo não corresponde à Oficina 2 oficial. Nenhuma cópia foi criada.')
      const result=merge(new TextDecoder().decode(bytes),`+JSON.stringify(extension()).replace(/</g,'\\u003c')+`)
      link.href=URL.createObjectURL(new Blob([result],{type:'text/html'}))
      link.hidden=false
      note.textContent='Arquivo conferido. Salve a cópia e abra a opção Fauna e monstros.'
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
