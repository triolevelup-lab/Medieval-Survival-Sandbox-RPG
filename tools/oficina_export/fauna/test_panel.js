'use strict'
// Superfície vazia em memória, apenas para ensaio isolado. Não contém a oficina humana.
const {chromium}=require('playwright'), assert=require('assert/strict')
const {installer,extension,merge}=require('./install')
async function test(){
  const browser=await chromium.launch({executablePath:process.env.CHROMIUM||undefined})
  try{
    const page=await browser.newPage({viewport:{width:390,height:790}})
    const errors=[]
    page.on('pageerror',err=>errors.push(err.message))
    await page.setContent(installer())
    assert.equal(await page.locator('#download').isVisible(),false)
    assert.equal(await page.evaluate(()=>typeof merge),'function')
    await page.setContent(merge('<html><body><main>sentinela</main></body></html>',extension()))
    await page.locator('#open').click({timeout:2000})
    await page.locator('#play').click()
    const select=(id,val)=>page.locator('#'+id).selectOption(val)
    for(const id of Object.keys(require('../../../data/wildlife/species.json')))await select('model',id)
    await select('model','horse')
    await select('other','human')
    await select('action','gallop')
    await select('dir','2')
    await page.locator('#next').click()
    for(const id of ['bones','sockets','body'])await page.locator('#'+id).check()
    for(const id of ['png','meta','sheet','save']){
      const [download]=await Promise.all([page.waitForEvent('download',{timeout:3000}),page.locator('#'+id).click()])
      assert.equal(await download.failure(),null)
      if(id==='save'){
        await select('model','red_fox')
        await page.locator('#file').setInputFiles(await download.path())
        await page.waitForFunction(()=>document.querySelector('div').shadowRoot.querySelector('#status').value==='Modelo restaurado.',null,{timeout:3000})
        assert.equal(await page.locator('#action').inputValue(),'gallop')
      }
    }
    await page.locator('#back').click()
    assert.deepEqual(errors,[])
    assert.equal(await page.locator('body>main').textContent(),'sentinela')
    console.log('Painel isolado em 390×790, 54 espécies, exportações, restauração e retorno OK')
  }finally{await browser.close()}
}
test().catch(error=>{console.error(error);process.exitCode=1})
