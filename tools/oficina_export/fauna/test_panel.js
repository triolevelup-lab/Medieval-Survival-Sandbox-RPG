'use strict'
// Ensaio isolado. Só a execução com OFICINA2 usa o HTML humano oficial.
const {chromium}=require('playwright'), assert=require('assert/strict')
const fs=require('fs'),os=require('os'),path=require('path'),{execFileSync,spawnSync}=require('child_process')
const {PNG}=require('pngjs')
const {installer,extension,merge}=require('./install')
const rig=require('./rig'), db=require('../../../data/wildlife/species.json')
const temp=fs.mkdtempSync(path.join(os.tmpdir(),'painel-fauna-'))
const dest=process.env.CAPTURAS
if(dest)fs.mkdirSync(dest,{recursive:true})
const viewport='<meta name="viewport" content="width=device-width,initial-scale=1">'
const controls='<nav><button>Criador</button><button>Referência ao lado</button><button>Lateral</button>'+
  '<button>Coleta com machado</button><button>Gerar PNG 3×</button><select><option>Cena</option></select></nav>'
const empty='<!doctype html><html lang="pt-BR">'+viewport+'<body>'+controls+
  '<main>sentinela</main><script>{\n}\n</script>\n\n</body></html>'
const copy=path.join(__dirname,'../fazer_copia_de_trabalho.py')
function inject(name,src){
  const input=path.join(temp,name+'.html'),output=path.join(temp,name+'_export.html')
  fs.writeFileSync(input,src)
  execFileSync('python3',['-I',copy,input,output])
  assert.equal(fs.readFileSync(input,'utf8'),src)
  const target=fs.readFileSync(output,'utf8')
  const marker=src.indexOf('\n}\n</script>\n\n')
  assert.equal(target.slice(0,marker),src.slice(0,marker))
  assert.match(target.slice(marker),/^\n\/\* EXTENSÃO DE EXPORTAÇÃO[^\n]*\nwindow\.__oficina=\{renderer,models,/)
  assert(target.endsWith(src.slice(marker)))
  assert.notEqual(spawnSync('python3',['-I',copy,input,input]).status,0)
  assert.equal(fs.readFileSync(input,'utf8'),src)
  return target
}
async function inspect(page){
  assert.equal(await page.locator('dialog').evaluate(d=>d.scrollWidth<=d.clientWidth),true)
  assert.equal(await page.locator('.scroll').evaluate(d=>d.scrollWidth<=d.clientWidth),true)
}
async function capture(page,name){
  if(dest)await page.screenshot({path:path.join(dest,name+'.png')})
}
async function download(page,id,save=false){
  const [download]=await Promise.all([page.waitForEvent('download'),page.locator('#'+id).click()])
  assert.equal(await download.failure(),null)
  const file=await download.path()
  if(save&&dest)await download.saveAs(path.join(dest,download.suggestedFilename()))
  return {file,bytes:fs.readFileSync(file)}
}
async function official(page){
  const src=process.env.OFICINA2
  if(!src){console.log('Sem OFICINA2. Criação e exportação humanas não verificadas.');return}
  const target=path.join(temp,'integrada.html')
  execFileSync(process.execPath,[path.join(__dirname,'install.js'),src,target])
  await page.locator('#source').setInputFiles(src)
  const [dl]=await Promise.all([page.waitForEvent('download'),page.locator('#download').click()])
  assert.deepEqual(fs.readFileSync(await dl.path()),fs.readFileSync(target))
  const script=fs.readFileSync(target,'utf8')
  assert.equal(script,merge(fs.readFileSync(src,'utf8'),extension()))
  const integrated=inject('com-fauna',script)
  await page.setContent(integrated)
  assert.deepEqual(await page.evaluate(()=>[window.__oficina.models.length,Object.keys(window.__oficina.ANIMS).length]),[22,276])
  const host=page.locator('[data-oficina-fauna="2"]:not(script)')
  await host.locator('#open').tap()
  await host.locator('#back').tap()
  console.log('Original oficial conferido, cópias Node e navegador idênticas, 22 modelos e 276 animações expostos.')
}
async function test(){
  inject('original',empty)
  inject('anterior',merge(empty,'(function(){\n/* Módulo da Oficina 2. */\n})();'))
  inject('atual',merge(empty,extension()))
  const bad=path.join(temp,'desconhecida.html')
  fs.writeFileSync(bad,merge(empty,'').replace('data-oficina-fauna','data-qualquer'))
  assert.notEqual(spawnSync('python3',['-I',copy,bad,bad+'.out']).status,0)
  assert.notEqual(spawnSync(process.execPath,[path.join(__dirname,'install.js'),bad,bad+'.out']).status,0)
  assert(!fs.existsSync(bad+'.out'))
  console.log('Marcas do exportador original, anterior e atual OK. Arquivo inesperado recusado.')
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM||undefined})
  try{
    const page=await browser.newPage({viewport:{width:390,height:790},isMobile:true,hasTouch:true})
    page.setDefaultTimeout(10000)
    const errors=[]
    page.on('pageerror',err=>errors.push(err.message))
    // Contexto seguro para crypto.subtle. O documento inteiro é entregue em memória.
    await page.route('**/*',route=>route.request().url()==='https://localhost/instalador'?
      route.fulfill({contentType:'text/html; charset=utf-8',body:installer()}):route.abort())
    await page.goto('https://localhost/instalador')
    await capture(page,'instalador')
    assert.equal(await page.locator('#download').isVisible(),false)
    assert.equal(await page.evaluate(()=>typeof merge),'function')
    assert.equal(await page.evaluate(()=>'('+mount.toString()+')();'),extension())
    await page.locator('#source').setInputFiles(bad)
    await page.waitForFunction(()=>document.querySelector('#status').textContent.includes('não corresponde'))
    assert.equal(await page.locator('#download').isVisible(),false)
    await page.locator('#open').tap()
    await page.locator('#back').tap()
    await official(page)
    await page.setContent(merge(empty,extension()))
    const select=(id,val)=>page.locator('#'+id).selectOption(val)
    const tab=view=>page.locator('[data-view='+view+']').tap()
    const val=id=>page.locator('#'+id).evaluate(node=>node.value)
    const setRange=(id,v)=>page.locator('#'+id).evaluate((el,v)=>{
      el.value=v
      el.dispatchEvent(new Event('input'))
      el.dispatchEvent(new Event('change'))
    },v)
    for(const [width,height] of [[320,568],[360,800],[790,390],[1280,900],[390,790]]){
      await page.setViewportSize({width,height})
      const covers=await page.evaluate(()=>{
        const btn=document.querySelector('[data-oficina-fauna]').shadowRoot.getElementById('open')
        const a=btn.getBoundingClientRect()
        return [...document.querySelectorAll('nav>*')].some(n=>{
          const b=n.getBoundingClientRect()
          return a.left<b.right&&a.right>b.left&&a.top<b.bottom&&a.bottom>b.top
        })
      })
      assert.equal(covers,false,'O botão cobriu um controle em '+width)
      await page.locator('#open').tap()
      await inspect(page)
      await page.locator('#back').tap()
    }
    await page.locator('#open').click({timeout:2000})
    await page.locator('#play').click()
    assert.equal(await page.locator('#model option').count(),54)
    for(const id of Object.keys(db)){
      await select('model',id)
      assert.equal(await page.locator('#age').isDisabled(),db[id].category==='monster')
      if(db[id].category==='animal'){
        await select('age','1')
        assert.equal(await page.locator('#action option[value=attack]').count(),0)
        await select('age','0')
      }
    }
    for(const [group,count] of [['monster',18],['young',36],['animal',36],['mount',1]]){
      await select('group',group)
      assert.equal(await page.locator('#model option').count(),count)
      assert.equal(await val('age'),group==='young'?'1':'0')
    }
    await select('group','')
    await select('model','horse')
    await select('other','human')
    await select('action','gallop')
    for(let i=0;i<8;i++)await select('dir',String(i))
    await select('dir','2')
    await page.locator('#next').click()
    assert.equal(await page.locator('#n').textContent(),'2 / 8')
    await setRange('speed','1.5')
    await capture(page,'cavalo-390')
    await tab('guides')
    for(const id of ['bones','sockets','body'])await page.locator('#'+id).check()
    await capture(page,'guias-390')
    await tab('files')
    const data={}
    for(const id of ['png','meta','sheet','save']){
      const {file,bytes}=await download(page,id,true)
      if(id==='save'){
        await tab('modelos')
        await select('model','red_fox')
        await page.locator('#file').setInputFiles(file)
        await page.waitForFunction(()=>document.querySelector('div').shadowRoot.querySelector('#status').value==='Modelo restaurado.',null,{timeout:3000})
        assert.equal(await val('action'),'gallop')
        assert.equal(await val('speed'),'1.5')
        assert.equal(await val('model'),'horse')
      }
      data[id]=['png','sheet'].includes(id)?PNG.sync.read(bytes):JSON.parse(bytes)
    }
    const m=data.meta
    assert.deepEqual([m.fps,m.direction,m.cells.length,m.width,m.height],[16,2,8,data.sheet.width,data.sheet.height])
    assert.deepEqual(m.model,data.save)
    const s=db.horse
    for(const [i,cell] of m.cells.entries()){
      const f=rig.frame(s,false,'gallop',2,i,8,rig.units(s,false))
      const rgba=Buffer.from(f.pixels.buffer)
      if(i===1)assert.deepEqual(data.png.data,rgba)
      assert.deepEqual(cell.sockets,f.sockets)
      assert.equal(cell.bones.length,f.bones.length)
      const pose=new PNG({width:f.width,height:f.height})
      PNG.bitblt(data.sheet,pose,cell.x+cell.ox-f.ox,cell.y+cell.oy-f.oy,f.width,f.height,0,0)
      assert.deepEqual(pose.data,rgba)
    }
    console.log('PNG e 8 quadros da folha de galope idênticos ao rig. Encaixes, dimensões e configuração OK.')
    await tab('edit')
    await setRange('head','120')
    await setRange('muzzle','90')
    await setRange('scale','110')
    await select('material','bronze')
    await select('variant','Prata')
    await capture(page,'aparencia-390')
    await tab('files')
    const updated=JSON.parse((await download(page,'save')).bytes)
    const edited=PNG.sync.read((await download(page,'png')).bytes)
    assert(!edited.data.equals(data.png.data))
    assert.equal(edited.width>0&&edited.height>0,true)
    const put=async cfg=>{
      await page.locator('#file').setInputFiles({name:'modelo.json',mimeType:'application/json',buffer:Buffer.from(JSON.stringify(cfg))})
      await page.waitForFunction(()=>document.querySelector('div').shadowRoot.querySelector('#file').value==='')
    }
    for(const patch of [{model:'__proto__'},{model:'green_slime',age:'1'},{scale:'999'},{accent:'X'},{index:-1},{action:'foo'},{head:'80.1'},{version:70}]){
      await put({...updated,...patch})
      assert.equal(await val('status'),'Arquivo de modelo inválido.')
      assert.deepEqual(JSON.parse((await download(page,'save')).bytes),updated)
    }
    await put(Object.fromEntries(['model','age','variant','scale','base','accent','action','dir','other','zoom'].map(k=>[k,data.save[k]])))
    assert.equal(await val('head'),'100')
    assert.equal(await val('status'),'Modelo restaurado.')
    await put(updated)
    assert.equal(await val('status'),'Modelo restaurado.')
    assert.equal(await val('head'),'120')
    assert.deepEqual(JSON.parse((await download(page,'save')).bytes),updated)
    await tab('modelos')
    await select('model','ancient_devourer')
    await select('action','grab')
    await select('other','horse_young')
    assert.equal(await page.locator('#n').textContent(),'1 / 16')
    await page.setViewportSize({width:1280,height:900})
    await capture(page,'ancestral-1280')
    await page.locator('#play').tap()
    await page.waitForFunction(()=>document.querySelector('div').shadowRoot.querySelector('#n').textContent!=='1 / 16')
    await page.locator('#back').click()
    assert.deepEqual(errors,[])
    assert.equal(await page.locator('body>main').textContent(),'sentinela')
    console.log('Chromium '+browser.version()+' · 5 telas simuladas, 54 espécies e 36 filhotes, 8 direções, 8 recusas sem perda, restauração de 2 formatos e retorno OK')
  }finally{await browser.close()}
}
test().catch(error=>{console.error(error);process.exitCode=1})
