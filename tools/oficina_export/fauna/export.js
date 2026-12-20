'use strict'
const fs=require('fs'), {deflateSync,crc32}=require('zlib'), {createHash}=require('crypto')
const Fauna=require('./rig')
const species=require('../../../data/wildlife/species.json')
function png(path,width,height,pixels){
  const number=n=>{const b=Buffer.alloc(4);b.writeUInt32BE(n);return b}
  function chunk(tag,bytes){
    const data=Buffer.concat([Buffer.from(tag),bytes])
    return Buffer.concat([number(bytes.length),data,number(crc32(data))])
  }
  const rgba=Buffer.from(pixels.buffer)
  const rows=Buffer.alloc((width*4+1)*height)
  for(let j=0;j<height;j++)rgba.copy(rows,j*(width*4+1)+1,j*width*4,(j+1)*width*4)
  fs.writeFileSync(path,Buffer.concat([Buffer.from('89504e470d0a1a0a','hex'),
    chunk('IHDR',Buffer.concat([number(width),number(height),Buffer.from([8,6,0,0,0])])),
    chunk('IDAT',deflateSync(rows,{level:8})),chunk('IEND',Buffer.alloc(0))]))
}
function trim(f){
  let l=f.width,r=0,u=f.height,b=0
  for(let y=0;y<f.height;y++)for(let x=0;x<f.width;x++)if(f.pixels[y*f.width+x]){
    l=Math.min(l,x);r=Math.max(r,x);u=Math.min(u,y);b=Math.max(b,y)
  }
  if(!l||!u||r>=f.width-1||b>=f.height-1||l>r)throw Error('Corte de pose')
  const w=r-l+1,h=b-u+1,rgba=new Uint32Array(w*h)
  for(let j=0;j<h;j++)rgba.set(f.pixels.subarray((j+u)*f.width+l,(j+u)*f.width+l+w),j*w)
  const key=w+':'+createHash('sha256').update(rgba).digest('hex')
  return {w,h,rgba,key,x:l-f.ox,y:u-f.oy}
}
function pack(model,frames){
  const unique=[...new Map(frames.map(f=>[f.key,f])).values()]
  // Uma animação ocupa páginas contíguas. O jogo só retém a página em exibição.
  if(!['ice_colossus','ancient_devourer','granite_golem'].includes(model))
    unique.sort((a,b)=>a.anim-b.anim||b.h-a.h)
  const routes=new Map(),pages=[]
  let x=1,y=1,h=0,w=0,queue=[]
  const edge=model==="green_slime"?2048:768
  const limit=Math.min(edge,Math.max(256,Math.ceil(Math.sqrt(unique.reduce((n,f)=>n+(f.w+2)*(f.h+2),0)))))
  function flush(){
    const height=y+h+1,width=w
    const page=new Uint32Array(height*width)
    for(const f of queue){
      const [,i,j]=routes.get(f.key)
      for(let row=0;row<f.h;row++)page.set(f.rgba.subarray(row*f.w,(row+1)*f.w),(row+j)*width+i)
    }
    const path='assets/wildlife/'+model+'_'+pages.length+'.png'
    png(path,width,height,page)
    pages.push({path,width,height})
    queue=[];x=y=1;h=w=0
  }
  for(const f of unique){
    if(x+f.w+1>limit){x=1;y+=h+2;h=0}
    if(f.h+2>edge||f.w+2>edge)throw Error(model+" excede a página")
    if(y+f.h+1>edge)flush()
    routes.set(f.key,[pages.length,x,y,f.w,f.h])
    x+=f.w+2;w=Math.max(x,w);h=Math.max(h,f.h);queue.push(f)
  }
  flush()
  return {routes,pages}
}
function render(s,young){
  const name=s.species_id+(young?'_young':'')
  const scale=Fauna.units(s,young), animations={},frames=[]
  const sockets=s.required_sockets.filter(k=>k!=='ground')
  let top=0,bottom=0,left=0,right=0
  for(const state of s.animation_set){
    if(young&&['gallop','attack','trot'].includes(state))continue
    const n=state==='grab'?16:['hurt','rest','idle','alert'].includes(state)?6:8
    const fps=({walk:10,run:14,trot:12,gallop:16,attack:10,grab:10,down:9,recover:9,hurt:12})[state]||6
    animations[state]=[frames.length,n,fps,state==='attack'?4:state==='grab'?6:-1]
    for(let dir=0;dir<8;dir++)for(let i=0;i<n;i++){
      const raw=Fauna.frame(s,young,state,dir,i,n,scale)
      const f=trim(raw)
      top=Math.min(top,f.y);bottom=Math.max(bottom,f.y+f.h)
      left=Math.min(left,f.x);right=Math.max(right,f.x+f.w)
      f.anim=animations[state][0]
      f.points=sockets.flatMap(k=>raw.sockets[k])
      if(!f.points.every(Number.isFinite))throw Error(name+' sockets')
      frames.push(f)
    }
  }
  const {routes,pages}=pack(name,frames)
  const table=frames.flatMap(f=>[...routes.get(f.key),f.x,f.y,...f.points])
  const file=['[gd_resource type="Resource" load_steps=2 format=3]',
    '[ext_resource type="Script" path="res://scripts/wildlife/atlas.gd" id="base"]',

    '[resource]','script = ExtResource("base")',
    'pages = PackedStringArray('+pages.map(p=>JSON.stringify('res://'+p.path)).join(', ')+')',
    'animations = '+JSON.stringify(animations),'sockets = PackedStringArray('+sockets.map(k=>JSON.stringify(k)).join(', ')+')',
    'stride = '+(7+3*sockets.length),'frames = PackedInt32Array('+table.join(',')+')']
  fs.writeFileSync('assets/wildlife/'+name+'.tres',file.join('\n')+'\n')
  return {name,pages,animations,logical:[-left,-top,right-left,bottom-top],frames:frames.length,unique:routes.size,
    raw:(right-left)*(bottom-top)*frames.length*4,bytes:pages.reduce((n,r)=>n+r.width*r.height*4,0)}
}
if(require.main===module){
  const results=[]
  for(const s of Object.values(species)){
    if(process.argv.length>2&&!process.argv.includes(s.species_id))continue
    results.push(render(s,false))
    if(s.category==='animal')results.push(render(s,true))
    console.log(s.species_id,results.at(-1).frames)
  }
  if(process.argv.length===2)fs.writeFileSync(__dirname+'/atlas.json',JSON.stringify(results,null,2)+'\n')
}
module.exports={png,trim}
