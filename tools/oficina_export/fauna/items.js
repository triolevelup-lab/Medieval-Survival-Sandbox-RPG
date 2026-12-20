'use strict'
// Desenho dos ícones na grade do inventário. Coordenadas em pixels inteiros.
const {png}=require('./export'), fs=require('fs')
const db=require('../../../data/wildlife/species.json')
const ink='33212a', tan='d58541', gold='ffd279', cream='ffedbd'
let canvas
function dot(x,y,c,r=0){
  x=Math.round(x);y=Math.round(y)
  for(let j=-r;j<=r;j++)for(let i=-r;i<=r;i++){
    if(i*i+j*j>r*r||x+i<0||x+i>=32||y+j<0||y+j>=32)continue
    const k=parseInt(c,16)
    canvas[x+i+(y+j)*32]=0xff000000|((k&255)<<16)|(k&0xff00)|(k>>16)
  }
}
function line(x,y,u,v,c,r=0){
  const n=Math.max(1,Math.ceil(Math.hypot(x-u,y-v)))
  for(let i=0;i<=n;i++)dot(x+(u-x)*i/n,y+(v-y)*i/n,c,r)
}
function oval(x,y,w,h,c,r){
  for(let i=0;i<100;i++)dot(x+w*Math.cos(i*.063),y+h*Math.sin(i*.063),c,r)
}
function poly(vertices,c){
  for(let y=1;y<31;y++){
    const xs=[]
    vertices.forEach(([a,b],i)=>{
      const [u,v]=vertices[(i+1)%vertices.length]
      if((b>y)!==(v>y))xs.push(a+(y-b)*(u-a)/(v-b))
    })
    xs.sort((a,b)=>a-b)
    for(let i=0;i<xs.length;i+=2)line(xs[i],y,xs[i+1],y,c)
  }
}
function save(name){
  const mask=canvas.slice()
  for(let i=32;i<992;i++)if(!mask[i]&&(mask[i-1]||mask[i+1]||mask[i-32]||mask[i+32]))dot(i%32,i>>5,ink)
  png('assets/items/'+name+'.png',32,32,canvas)
}
function flesh(s,i){
  const strange=s.category==='monster', [main,edge]=s.palette
  const tint=strange?main:['e36c59','cd4144','ba4052','dc5252','ec8260','cb625a'][i%6]
  const fat=strange?edge:['ffd5a3','ffdeb2','ffaf83'][i%3]
  const base=strange?'452747':'8d2837'
  const bone=i%4===0||i%4===1
  if(bone){
    line(5,25,16,15,cream,2);dot(7,26,cream,2);dot(4,23,cream,2)
    line(7,24,12,19,'ae724f')
  }
  const x=bone?18:15,y=bone?13:14
  const w=8+i%4,h=6+Math.floor(i/4)%4
  const path=Array.from({length:18},(_,j)=>{
    const a=j*Math.PI/9,f=1+.19*Math.sin(a*(i%3+2)+i)
    return [x+w*f*Math.cos(a),y+h*f*Math.sin(a)-2*Math.cos(a)]
  })
  for(let d=5;d>=0;d--)poly(path.map(([u,v])=>[u,v+d]),d>=3?base:d===0?fat:tint)
  poly(path.map(([u,v])=>[x+(u-x)*.78,y+(v-y)*.76]),tint)
  line(x-w+4,y+2,x-1,y-3,base);line(x-1,y-3,x+2,y+1,base)
  line(x-1,y+2,x+4,y-2,fat);dot(x+4,y-2,cream)
  if(strange){
    if(s.rig_family==='gel'||s.rig_family==='spirit'){
      dot(x,y,edge,4);dot(x-2,y-2,'ffffff',1);dot(x+5,y+2,cream)
    }else if(['tree','snake','shell'].includes(s.rig_family)){
      for(let j=0;j<3;j++)line(x+j*2,10,x+4+j*3,3+j*2,edge,1)
    }else poly([[x-4,y],[x-2,3],[x+3,7],[x+1,y+3]],edge)
  }else if(!bone){
    dot(x-3,y+1,fat,2);dot(x-3,y+1,base)
    for(let j=0;j<i%5;j++)dot(x+1+j,y+4-j,fat)
  }
}
function equipment(id){
  if(id.endsWith('_club')){
    const rock=id==='stone_club',lo=rock?'555061':'764032',mid=rock?'8a8996':tan,hi=rock?'cfcfd4':gold
    line(6,26,21,11,lo,2);line(5,25,21,9,hi)
    poly([[11,18],[14,9],[21,3],[27,4],[29,10],[24,16],[15,19]],lo)
    poly([[11,18],[14,9],[21,3],[27,4],[24,12],[15,17]],mid)
    line(14,12,21,4,hi,1);line(18,14,22,11,lo);line(22,11,21,8,lo)
    if(!rock)oval(18,12,2,3,lo)
    return
  }
  if(id==='rope'||id==='horse_reins'){
    const rope=id==='rope'
    for(let i=0;i<3;i++){
      const y=18-i*3,w=11-i*2,h=7-i
      oval(15,y,w,h,ink,3);oval(15,y,w,h,rope?tan:'8d4330',2)
      oval(15,y-1,w,h,rope?gold:tan,1)
      if(rope)for(let a=0;a<6.28;a+=.45)line(15+w*Math.cos(a),y+h*Math.sin(a),16+w*Math.cos(a),y-2+h*Math.sin(a),'9f5834')
    }
    line(18,16,26,26,ink,2);line(18,16,26,26,rope?gold:tan,1)
    if(!rope)oval(23,21,3,3,gold,1)
    return
  }
  if(id==='plant_fiber'){
    for(let i=0;i<11;i++)line(3+i,23+i%6,15+i,4+(i*7)%5,[cream,'87944c',tan,gold][i%4],1)
    line(9,13,20,20,ink,2);line(9,13,20,20,tan,1);line(9,12,20,19,gold)
    return
  }
  for(let d=6;d>=0;d-=3){
    poly([[4,10+d],[10,4+d],[19,6+d],[25,4+d],[28,13+d],[22,21+d],[14,19+d],[5,21+d]],d===0?tan:'894331')
    line(5,20+d,14,18+d,gold)
  }
  if(id==='horse_saddle'){
    poly([[4,11],[6,4],[14,9],[23,9],[25,3],[27,11],[22,15],[10,14]],'692f26')
    line(7,5,13,10,gold);line(13,10,23,10,tan)
    line(15,13,15,23,ink,1);oval(15,25,4,3,'a8a7ad',1)
  }else line(10,6,19,8,cream)
}
function item(id,name,description,weapon=false){
  const text=`[gd_resource type="Resource" load_steps=3 format=3]

[ext_resource type="Script" path="res://scripts/data/item_data.gd" id="1"]
[ext_resource type="Texture2D" path="res://assets/items/${id}.png" id="2"]

[resource]
script = ExtResource("1")
item_id = "${id}"
display_name = "${name}"
description = "${description}"
icon = ExtResource("2")
item_type = ${weapon?1:0}
stackable = ${!weapon}
max_stack = ${weapon?1:99}
equip_slot = ${weapon?1:0}
stat_bonuses = ${weapon?'{"attack_damage": '+(id==='wooden_club'?2:5)+'}':'{}'}
`
  const withLayer = text.replace("load_steps=3","load_steps=4").replace("\n[resource]",'[ext_resource type="SpriteFrames" path="res://assets/equipment/player01/'+id+'_frames.tres" id="3"]\n\n[resource]')+'visual_layer = 2\nvisual_frames = ExtResource("3")\n'
  fs.writeFileSync('data/items/'+id+'.tres',weapon?withLayer:text)
  save(id)
}
Object.values(db).forEach((s,i)=>{
  canvas=new Uint32Array(1024)
  flesh(s,i)
  item(s.meat_item_id,s.meat_name,'Obtido de '+s.display_name+'. Material bruto, sem uso alimentar nesta versão.')
})
for(const [id,name,desc] of [
  ['raw_hide','Couro Cru','Pele para fabricar sela e rédeas.'],
  ['plant_fiber','Fibra Vegetal','Fibras resistentes extraídas do Capim Fibroso.'],
  ['rope','Corda','Trançada com 12 fibras. Permite conduzir um animal.'],
  ['wooden_club','Porrete de Madeira','Arma de captura. Pode desmaiar animais compatíveis.'],
  ['stone_club','Porrete de Pedra','Arma de captura pesada, de recuperação lenta.'],
  ['horse_saddle','Sela','Assento acolchoado para cavalo.'],
  ['horse_reins','Rédeas','Tiras de couro para cavalos.']
]){
  canvas=new Uint32Array(1024);equipment(id);item(id,name,desc,id.endsWith('_club'))
}
for(let n=0;n<3;n++)for(let cut=0;cut<2;cut++){
  canvas=new Uint32Array(1024)
  for(let i=0;i<=12+n*2;i++){
    const x=16+(i%5)-2,end=16+(i%2?-1:1)*(i%12+1)
    const y=cut?24+i%4:15-n*6+i%8
    line(x,29,end,y+1,'46552f',1);line(x,28,end,y,'90a442')
    line(end,y,end,y-2,i%3?'ced16b':cream,1)
  }
  save('fibrous_grass_'+n+(cut?'_cut':''))
}
