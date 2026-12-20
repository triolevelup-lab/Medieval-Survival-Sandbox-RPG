'use strict'
// A oficina humana exportou uma camada em 176×152 com pivô estável. Localiza a guarda
// e o eixo da lâmina em cada pose visível. Os pixels novos vêm dos volumes do porrete.
const fs=require('fs'),{PNG}=require('pngjs'),{png}=require('./export')
const base='assets/equipment/player01/'
const reference=fs.readFileSync(base+'player01_wooden_sword_frames.tres','utf8')
const sheet=PNG.sync.read(fs.readFileSync(base+'atlas/player01_weapons_atlas_0.png'))
const origin=[]
const coords=s=>s.split(',').map(v=>Math.round(Number(v)))
for(const m of reference.matchAll(/region = Rect2\((.*?)\)\nmargin = Rect2\((.*?)\)/g)){
  const [l,t,w,h]=coords(m[1]),[x,y]=coords(m[2])
  const guard=[],blade=[]
  for(let j=0;j<h;j++)for(let i=0;i<w;i++){
    const k=((t+j)*sheet.width+l+i)*4
    if(!sheet.data[k+3])continue
    const color=sheet.data.readUIntBE(k,3)
    if(color===0xa87344||color===0x674023)guard.push([x+i,y+j])
    if([0xc98c52,0xf0bd78,0x80532d,0x5f3f2a,0x4f311a].includes(color))blade.push([x+i,y+j])
  }
  // Uma pose oclusa pelo corpo conserva a oclusão.
  if(!guard.length||!blade.length){origin.push(null);continue}
  const mean=d=>guard.reduce((s,v)=>s+v[d],0)/guard.length
  const u=mean(0),v=mean(1)
  const dist=([a,b])=>Math.hypot(a-u,b-v)
  const [a,b]=blade.sort((a,b)=>dist(b)-dist(a))[0]
  origin.push([u,v,a-u,b-v])
}
if(origin.length!==84) throw Error('Camada humana de referência divergente')
const manifest={quadros:[],sha256:{}}
const dir='tools/texture_sources/wildlife/'
fs.mkdirSync(dir,{recursive:true})
for(const id of ['wooden_club','stone_club']){
  const stone=id==='stone_club',width=12*80,height=7*80,pixels=new Uint32Array(width*height)
  const logical=new Uint32Array(176*12*152*7)
  let i=0
  const text=reference.replace('player01_weapons_atlas_0',id)
    .replace(/region = Rect2\((.*?)\)\nmargin = Rect2\((.*?)\)/g,()=>{
      const x=i%12*80,y=Math.floor(i/12)*80,o=origin[i++]
      const [u,v,dx,dy]=o||[88,76,0,0],len=Math.max(1,Math.hypot(dx,dy))
      const l=Math.round(u-40),t=Math.round(v-40)
      if(o) for(let j=0;j<80;j++)for(let k=0;k<80;k++){
        const a=l+k-u,b=t+j-v,r=(a*dx+b*dy)/len,s=(b*dx-a*dy)/len
        const h=r/len
        const head=stone?Math.abs((h-.71)*2.85)**2+(s/7)**2:((h-.68)*3.16)**2+(s/5.8)**2
        if(r< -3||h>1.1)continue
        const wood=Math.abs(s)-(1.8+Math.max(0,h)*(stone?.4:2))
        let c=0
        if(wood<=1)c=wood>0?0x32202a:r<3?0x784129:s>0?0x85442a:0xda9b58
        if(head<1.28)c=head>1?0x30212d:stone?(s< -2?0xc6ccc7:s>2?0x515068:0x888ea1):(s< -2?0xe8b675:s>2?0x864a2d:0xbd7136)
        if(stone&&head<=1&&Math.abs(h-.55)<.056)c=0xa06439
        if(c)pixels[(y+j)*width+x+k]=0xff000000|((c&255)<<16)|(c&0xff00)|(c>>16)
      }
      const a=(i-1)%12*176,b=Math.floor((i-1)/12)*152
      for(let row=0;row<80;row++)for(let col=0;col<80;col++){
        const pix=pixels[(y+row)*width+x+col]
        if(!pix)continue
        if(col+l<0||col+l>=176||row+t<0||row+t>=152)throw Error('Fora do quadro '+id+' '+i)
        logical[(b+t+row)*176*12+a+l+col]=pix
      }
      manifest.quadros.push({spriteframes:base+id+'_frames.tres',sub:'AtlasTexture_'+(i-1),
        pagina:'res://'+base+'atlas/'+id+'.png',fonte:dir+id+'.png',fonte_regiao:[a,b,176,152],
        regiao_atlas:[x,y,80,80],regiao_tres:[x,y,80,80],margem:[l,t,96,72]})
      return 'region = Rect2('+[x,y,80,80]+')\nmargin = Rect2('+[l,t,96,72]+')'
    })
  png(base+'atlas/'+id+'.png',width,height,pixels)
  png(dir+id+'.png',176*12,152*7,logical)
  for(const file of [dir+id+'.png',base+'atlas/'+id+'.png'])
    manifest.sha256[file]=require('crypto').createHash('sha256').update(fs.readFileSync(file)).digest('hex')
  fs.writeFileSync(base+id+'_frames.tres',text)
}
fs.writeFileSync(dir+'layers.json',JSON.stringify(manifest)+'\n')
console.log(origin.filter(Boolean).length,'poses visíveis de',origin.length)
// Mantém a duração de cada estágio controlado pelo script original do slime.
const atlas=fs.readFileSync('assets/wildlife/green_slime.tres','utf8')
const clips=JSON.parse(atlas.match(/^animations = (.*)$/m)[1])
const table=atlas.match(/frames = PackedInt32Array\((.*?)\)/)[1].split(',').map(Number)
const stages={idle:['idle',4,5],walk:['walk',6,10],windup:['attack',4,8],strike:['attack',3,15,4],
  recovery:['attack',3,6,6],hurt:['hurt',2,10],death:['death',6,8]}
let resource='[gd_resource type="SpriteFrames" load_steps=30 format=3]\n\n'+
  '[ext_resource type="Texture2D" path="res://assets/wildlife/green_slime_0.png" id="page"]\n'
let total=0, animations=[]
for(const [name,[clip,n,speed,offset=0]] of Object.entries(stages)){
  let frames=[]
  for(let j=0;j<n;j++){
    const [start,count]=clips[clip]
    const idx=start+(clip==='attack'?Math.min(offset+j,count-1):Math.round(j*(count-1)/(n-1)))
    const [page,x,y,w,h,ox,oy]=table.slice(idx*13,idx*13+7)
    if(page!==0)throw Error('Revisar página do slime')
    const key='f'+total++
    resource+='\n[sub_resource type="AtlasTexture" id="'+key+'"]\natlas = ExtResource("page")\nregion = Rect2('+[x,y,w,h]+')\nmargin = Rect2('+[64+ox,64+oy,128-w,72-h]+')\n'
    frames.push('{"duration":1.0,"texture":SubResource("'+key+'")}')
  }
  animations.push('{"frames":['+frames+'],"loop":'+['idle','walk'].includes(name)+',"name":&"'+name+'","speed":'+speed+'.0}')
}
fs.writeFileSync('assets/enemies/slime_frames.tres',resource+'\n[resource]\nanimations = ['+animations.join(',\n')+']\n')
