/* Módulo da Oficina 2. Coordenadas locais: avanço, lateral e altura.
 * O mesmo renderizador roda no exportador Node e na cópia HTML, nunca no jogo. */
const Fauna = (() => {
  const {sin,cos,PI,sqrt,max,min,round,abs} = Math, tau = PI*2
  const dark='261d29', milk='fff1cf', gold='f4b842'
  const clamp=x=>min(1,max(0,x))
  // Sombreamento em degraus e tinta de borda da própria cor.
  const colors=new Map()
  function shade(hex,t) {
    if (!colors.has(hex)) {
      const c=parseInt(hex,16)
      colors.set(hex,[.37,.59,.78,.95,1.12,1.34].map(k=>{
        const channel=x=>min(255,round(x*k+max(0,k-1)*62))
        return (255<<24)|(channel(c&255)<<16)|(channel(c>>8&255)<<8)|channel(c>>16)
      }))
    }
    return colors.get(hex)[t]
  }
  function frame(s,young,action,dir,index,count,scale) {
    const id=s.species_id, family=s.rig_family, is=(...names)=>names.includes(id)
    const [fur,trim]=s.palette, juvenile=young?1:0
    const angle=dir*PI/4, sn=sin(angle), cs=cos(angle)
    const t=index/count, a=t*tau, p=index/(count-1)
    const moving=['walk','run','gallop','trot'].includes(action)
    const fast=['run','gallop'].includes(action)
    const stride=moving?(fast?1.55:1):0
    const prone=action==='down'||action==='death'?clamp(p*1.45):action==='recover'?1-p:action==='rest'?.42:0
    const strike=action==='attack'?sin(PI*p)*(-cos(tau*p)):0
    const lean=action==='eat'?.78+.12*cos(a):action==='alert'?-.18:0
    const yaw=action==='hurt'?-.16*sin(p*PI):0
    const bob=(moving?3*abs(sin(a)):1.1*cos(a))*(1-prone)
    const bodies=[], sockets={}, bones=[]
    let lift=0
    function project(x,y,z){
      const roll=prone*1.38
      const h=z*cos(roll)+y*sin(roll)+prone*17+lift
      const w=y*cos(roll)-z*sin(roll)*.59
      const v=x*cs-w*sn
      return [(x*sn+w*cs)*scale,(v*.48-h*.877)*scale,(h*.48+v*.877)*scale]
    }
    function point(name,x,y,z){sockets[name]=project(x,y,z).map(round)}
    // Projected ellipsoids with a per-pixel depth buffer, no canvas filtering.
    function ball(x,y,z,rx,ry,rz,color,axis=null){
      const [u,v,d]=project(x,y,z)
      const rw=Math.hypot(sn*rx,cs*ry)*scale, rd=Math.hypot(cs*rx,sn*ry)*scale
      const rh=Math.hypot(rd*.48,rz*scale*.877)
      bodies.push([u,v,d,max(.56,rw),max(.56,rh),max(.5,rd),color,axis])
    }
    function limb(A,B,start,end,col){
      const [x,y,z]=A, [i,j,k]=B
      const n=max(1,Math.ceil(Math.hypot(i-x,j-y,k-z)/max(1.4,(start+end)*.34)))
      const v0=project(...A),v1=project(...B)
      bones.push([v0,v1])
      // Componente axial da normal no trecho cilíndrico. As duas pontas continuam arredondadas.
      const d=v1.map((x,i)=>x-v0[i]),length=Math.hypot(...d)||1
      const axis=d.map(x=>x/length)
      for(let h=0;h<=n;h++){
        const f=h/n,r=start+(end-start)*f
        ball(x+(i-x)*f,y+(j-y)*f,z+(k-z)*f,r,r,r,col,h===0||h===n?null:axis)
      }
    }
    function chain(points,widths,col){
      for(let i=1;i<points.length;i++)limb(points[i-1],points[i],widths[i-1],widths[i],col)
    }
    function eye(x,y,z,r,col=dark){
      ball(x,y,z,r,r,r*1.24,col)
      ball(x+r*.65,y+Math.sign(y)*r*.58,z+r*.52,r*.39,r*.39,r*.39,'fffafa')
    }
    function gait(side,front){
      let phase=(side>0?.5:0)+(front?.24:0)
      if(action==='trot'||action==='run')phase=(side>0?.5:0)+(front?.5:0)
      if(action==='gallop'||(fast&&family==='equine'))phase=(side>0?.13:0)+(front?.43:0)
      if(family==='hare')phase=front?.37:0
      const f=(t+phase)%1, support=fast?.38:.6
      return [stride*(f<support?.5-f/support:(f-support)/(1-support)-.5)*32,
        f<support?0:stride*11*sin(PI*(f-support)/(1-support))]
    }
    sockets.ground=[0,0,0]
    if(family==='gel'){
      const spring=is('ice_slime')?.58:is('abyss_slime')?1.22:1
      const k=1+spring*(moving?.23:.07)*sin(a)-.2*strike-.59*prone
      lift=moving?max(0,sin(a))*39:0
      const r=41/sqrt(k)
      ball(0,0,33*k,r,r,39*k,fur)
      ball(0,0,14*k,r*1.12,r*1.12,18*k,fur)
      ball(0,0,42*k,r*.92,r*.92,29*k,trim)
      ball(0,0,48*k,r*.69,r*.67,20*k,fur)
      for(const side of [-1,1]){
        eye(r*.87,side*r*.35,33*k,6)
        if(is('ice_slime'))limb([0,side*19,54*k],[-7,side*31,86*k],10,1,milk)
      }
      ball(22,-17,60*k,10,6,7,'faffeb')
      ball(35,13,49*k,3,3,4,milk)
      point('mouth',r,0,22*k)
    } else if(['spider','scorpion'].includes(family)){
      const sc=family==='scorpion'
      ball(-20,0,24+bob,33,22,21,fur)
      ball(18,0,27+bob,19,18,14,fur)
      for(const side of [-1,1]){
        for(let i=0;i<4;i++){
          const q=a+i*PI+(side>0?PI:0),x=21-i*13
          chain([[x,side*10,23+bob],[x*1.6,side*(34+sin(i)*9),47+4*sin(q)*stride],
            [x*2.3+stride*9*cos(q),side*59,1+stride*11*max(0,sin(q))]],[5,4,1],i%2?fur:trim)
        }
        for(let i=0;i<3;i++)eye(34-i*2,side*(4+4*i),31,2.5,trim)
        limb([32,side*9,20],[41+strike*12,side*7,10],5,1,milk)
        if(sc)limb([20,side*12,24],[51,side*32,28],4,11,trim)
      }
      if(sc)chain([[-39,0,21],[-60,0,46],[-45,0,75],[-22+strike*50,0,78],[-15+strike*50,0,62]],[8,7,6,9,1],trim)
      point('mouth',36,0,25)
    } else if(family==='snake'){
      const vine=is('living_vine')
      for(let i=0;i<52;i++){
        const f=i/52, bend=sin(f*11-a)*(moving?24:16)
        const h=8+max(0,.27-f)*(vine?210:132)+strike*18
        ball(64-158*f,bend,h,10*(1-f)+2,10*(1-f)+2,9*(1-f)+2,i%6===2?trim:fur)
        if(vine)ball(64-158*f,bend+10*cos(f*28),h+7*sin(f*28),6,5,6,i%10?'4b692c':trim)
      }
      const z=(vine?66:44)+strike*18
      ball(71,-sin(a)*(moving?24:16),z,18,14,10,fur)
      for(let i of [-1,1])eye(81,i*9-sin(a)*(moving?24:16),z+5,3,gold)
      point('mouth',87,-sin(a)*(moving?24:16),z)
    } else if(['giant','tree','spirit'].includes(family)){
      const ancient=is('ancient_devourer'), tree=family==='tree', ghost=family==='spirit'
      const bulk=tree? .52:1, z=70+bob+6*strike
      if(ghost)lift=9+sin(a)*4
      ball(0,0,z-14,17*bulk,20*bulk,24,fur)
      ball(5,0,z,21*bulk,31*bulk,19,fur)
      ball(24*bulk,0,z,6,7,9,trim)
      const face=ancient?25:14
      ball(face,0,z+17,14,14,tree?22:15,fur)
      ball(face+6,0,z+9-strike*5,10,11,6,dark)
      point('mouth',face+14,0,z+11)
      for(let side of [-1,1]){
        const [dx,dz]=gait(side,false), x=dx*.5
        if(!ghost){
          chain([[0,side*10,z-23],[6+x,side*13,24+dz*.4],[x,side*15,6+dz]],[10*bulk,8*bulk,6*bulk],fur)
          ball(4+x,side*15,4+dz,10,7,5,fur)
        }
        eye(face+11,side*6,z+20,2.3,trim)
        limb([face+12,side*7,z+13],[face+14,side*7,z+7],1.6,.3,milk)
        const reach=action==='grab'?sin(PI*p):0, feed=action==='grab'?clamp((p-.48)*3):0
        const hand=[14-x+reach*44+strike*34,side*(37*bulk-feed*22),z-49+feed*62+strike*17]
        const arm=[[2,side*24*bulk,z+3],[-6,side*39*bulk,z-24],hand]
        chain(arm,[14*bulk,9*bulk,11*bulk],fur)
        if(side===1)point('hand',...hand)
        for(let f=-2;f<=2;f++)limb([hand[0]+6,hand[1]+f*3,hand[2]],[hand[0]+10,hand[1]+f*4,hand[2]-10+abs(f)],2.4,1,fur)
        for(let i=0;i<5;i++){
          const x=i*7-12,y=side*(i*4+12)*bulk
          if(tree||is('ice_colossus'))limb([x,y,z+11],[x-9,y*1.5,z+25+i*4],tree?3:6,.6,i%2?fur:trim)
          else ball(x,y,z+12,10,7,6,ancient?'61713b':fur)
          if(ancient||tree)limb([x,y,z+12],[x-8,y*1.6,z-20+cos(i)*9],2.4,.6,'493934')
        }
        if(ghost)for(let i=0;i<9;i++)ball(31*sin(a+i),side*28*cos(a+i),44+i*7,3,4,6,trim)
      }
    } else if(family==='bird'||family==='bat'){
      const bat=family==='bat',eagle=is('mountain_eagle'),fan=is('peacock')&&!young
      const fly=(bat||eagle)&&moving
      lift=fly?26+bob*3:0
      const z=36+bob
      ball(0,0,z,31,18,20,fur)
      const neck=bat?6:young?15:fan?46:23
      const head=[26+lean*20,0,z+neck-lean*(neck+27)]
      limb([14,0,z],head,10,7,fan?'17518c':fur)
      ball(...head,11,11,12,fur)
      limb([head[0]+7,0,head[2]],[head[0]+(bat?13:25),0,head[2]-4],6,1,bat?trim:gold)
      point('mouth',head[0]+19,0,head[2])
      for(let side of [-1,1]){
        eye(head[0]+5,side*9,head[2]+2,2.4)
        if(bat)limb([25,side*6,z+12],[19,side*14,z+32],6,.7,trim)
        const [dx,dz]=gait(side,false)
        chain([[0,side*7,z],[6,side*8,18],[dx*.45,side*9,fly?22:dz+2],[dx*.45+8,side*9,fly?17:dz+1]],[4,2,1.8,1],bat?dark:gold)
        const flap=.8*sin(a), span=fly?75:14
        for(let j=0;j<13;j++){
          const u=j/12,y=side*(19+u*span)
          const hinge=[11-u*25,y,z+9+(fly?flap*u*span:0)]
          limb([12,side*12,z],hinge,5,4,fur)
          limb(hinge,[hinge[0]-33+u*16,y+side*span*.25,hinge[2]-14+(fly?16*cos(a):0)],5,1.4,bat?trim:j%3?fur:trim)
        }
      }
      if(!bat)for(let i=-5;i<=5;i++){
        const tail=[young?-38:fan?-92:-63,i*(fan?7:2),fan?52+cos(a+i*.3)*3:z-3]
        limb([-17,0,z],tail,6,3,trim)
        if(fan)ball(...tail,4,3,6,i%2?gold:'1d4383')
      }
    } else {
      // Comprimento do tronco, meia largura, altura do quadril, nuca, focinho e orelha.
      const sizes={
        hare:[43,22,29,19,7,37], wool:[59,25,43,9,15,9], equine:[74,19,58,32,23,11],
        bovine:[84,28,54,6,20,9], stag:[62,17,58,32,13,14], goat:[54,18,40,20,14,11],
        fox:[66,15,38,9,19,19], wolf:[76,19,44,14,20,14], cat:[80,19,42,9,10,8],
        boar:[72,25,37,-2,24,11], badger:[63,19,24,1,12,7], bear:[80,30,46,9,14,8],
        squirrel:[45,17,27,22,8,12], marmot:[53,22,26,12,9,6], tapir:[73,27,43,1,18,8],
        shell:[72,27,26,1,15,6], lizard:[81,23,23,4,23,1], monkey:[44,16,38,17,6,7]
      }
      let [len,w,hip,neck,muzzle,ear]=sizes[family]
      len*=young?.78:1
      w*=young?.91:1
      hip*=young&&family!=='equine'?.83:1
      neck*=young?.72:1
      if(is('polar_bear'))neck+=10
      if(is('moose'))neck+=9
      if(is('lynx'))ear+=9
      if(is('coyote'))w*=.86
      if(is('arctic_hare'))ear-=7
      if(is('forest_hare'))ear+=7
      const hoof=['bovine','equine','stag','goat','wool'].includes(family)
      const bunny=family==='hare', shell=family==='shell', reptile=family==='lizard'
      if(bunny&&moving)lift=13*max(0,sin(a))
      const z=hip+bob+strike*3, headSize=w*(hoof?.57:.74)*(young?1.18:1)
      const chest=len*.36
      const HX=len*.65+max(0,neck*.27)+lean*18+strike*12+yaw*25
      const HZ=z+neck-(neck+hip-headSize)*lean+2*sin(a)-strike*6
      const nose=HX+muzzle*(young?.74:1),nz=HZ-(hoof?11:4)-lean*5
      const face=is('sheep')?trim:fur
      point('rider',0,0,z+w*.86)
      point('saddle',0,0,z+w*.84)
      point('mouth',nose+6,0,nz-4)
      point('rope',chest+9,0,z+neck*.46)
      // Gaits offset the hind pair, with separate hock and carpal flexion.
      for(const side of [-1,1])for(const front of [false,true]){
        const [step,dz]=gait(side,front), root=chest*(front?1:-1)
        const x=root+step, y=w*.58*side
        const claw=reptile||shell
        const foot=[x,claw?y*2:y,dz+4]
        const thigh=hoof?w*.41:w*.5, shin=hoof?3:w*.27
        chain([[root,y,z],[root+step*.28+(front?-5:10),foot[1],hip*.52+dz*.42],
          [x+(front?1:-7),foot[1],hip*.23+dz*.72],foot],
          [thigh,thigh*.72,shin,shin*.8],is('sheep')?trim:fur)
        ball(x+2,foot[1],dz+3,bunny&&!front?14:7,shin+1,4,hoof||is('red_fox')?dark:fur)
      }
      ball(0,0,z,len*.57,w*.94,w*.87,fur)
      ball(-chest,0,z,w*1.14,w,w,fur)
      ball(chest,0,z,w*1.09,w,w*1.03,fur)
      limb([chest,0,z],[HX-4,0,HZ],w*.87,headSize*.78,fur)
      if(is('sheep','brown_bear','gray_wolf')||shell){
        for(let i=0;i<8;i++)for(let j=-2;j<=2;j++){
          const x=(i-3.5)*len/8,y=sin(j*.65)*w*.86
          const top=z+cos(j*.65)*w*.9
          ball(x,y,top,w*.43,w*.39,w*(young?.18:.36),i%2&&shell?trim:fur)
          if(is('field_maw','moss_eater')&&i%2===0)
            limb([x,y,top], [x-9,y+3,top+9+i],3,.4,trim)
        }
      }
      if(is('cattle','jaguar','wild_boar','deer','tapir','golden_deer','prism_guardian')){
        for(let side of [-1,1])for(let i=0;i<13;i++){
          const x=(i-6)*len/14, h=z+w*.53*sin(i*7)
          if(is('cattle')&&i%4<2)ball(x,side*w*.86,h,12,5,11,trim)
          if((is('tapir','wild_boar')&&young))limb([-chest,side*w,z+i%3*6],[chest,side*w,z+i%3*6],1.5,1.2,milk)
          if(is('jaguar','golden_deer')||is('deer')&&young)ball(x,side*w,h,2.7,2,2.7,trim)
          if(is('prism_guardian'))limb([x,side*w*.6,z+9],[x-9,side*w,z+22+i%4*5],5,.2,trim)
        }
      }
      if(is('horse','wild_boar','jungle_jaws'))for(let i=0;i<12;i++){
        const cx=is('horse')?chest+(HX-11-chest)*i/11:i*len/12-len/2
        const cz=is('horse')?z+(HZ-z)*i/11:z+w
        limb([cx,0,cz+5],[cx-11+2*cos(a+i),2*sin(a+i),cz+(young?9:17)],5,1,trim)
      }
      for(let side of [-1,1]){
        const vent=side*w*.48
        if(is('jaguar','raccoon','badger','red_fox','arctic_fox','gray_wolf','lynx')||bunny){
          const light=is('jaguar','lynx')?milk:is('arctic_fox')?'fafaff':is('raccoon','badger')?'dccebc':trim
          ball(HX+headSize*.34,side*headSize*.69,HZ-3,headSize*.65,headSize*.43,headSize*.51,light)
          limb([chest+4,side*w*.71,z],[chest+5,side*w*.32,z-w*.88],w*.4,2,light)
        }
        if(is('jaguar','lynx','deer','wild_boar')){
          for(let j=0;j<16;j++){
            const x=len*(j%8-3.5)/7.5, dz=5+9*Math.floor(j/8)+2*sin(j)
            if(is('jaguar','lynx')||young)ball(x,side*w*.87,z+dz,2.9,2.6,2.4,young&&is('deer')?milk:trim)
          }
        }
        if(is('goat','mountain_goat')&&!young)limb([nose,side*3,nz-2],[nose-3,side*3,nz-16],4,1,milk)
        if(is('wild_boar','field_maw','rock_breaker','crimson_burrower','cave_devourer','jungle_jaws')&&!young){
          limb([nose,side*headSize*.6,nz-6],[nose+8,side*(headSize*.75),nz+5],3,.4,milk)
        }
        if(!young&&['stag','goat','bovine'].includes(family)){
          const h=family==='stag'?39:family==='bovine'?10:22
          const base=[HX-4,vent,HZ+7]
          const tip=[HX-18,side*(13+h*.38),HZ+h+7]
          if(is('wild_ram'))chain([base,[HX-7,side*15,HZ+22],[HX-14,side*21,HZ+10],[HX,side*20,HZ]],[6,6,4,2],trim)
          else limb(base,tip,is('moose')?7:4,1,trim)
          if(family==='stag')for(let i=0;i<(is('caribou')?5:3);i++){
            const f=.32+i*.14
            limb([HX-4-f*14,side*(w*.48+f*(13+h*.38-w*.48)),HZ+7+h*f],
              [HX+10-i*6,side*(16+i*5),HZ+35+i*6],is('moose')?5:2.5,.55,trim)
          }
        }
        if(!reptile){
          const base=[HX-5,side*headSize*.53,HZ+headSize*.48]
          const tip=[HX-9+sin(a)*2,side*(headSize*.75+(family==='wool'?11:2)),HZ+headSize*.6+ear*(young?.69:1)]
          limb(base,tip,ear>16?5:4,1.7,face)
          if(bunny)limb([base[0]+4,base[1],base[2]+4],[tip[0]+1,tip[1],tip[2]-3],2,1,'dd9890')
        }
      }
      ball(HX,0,HZ,headSize,headSize,headSize*1.06,face)
      limb([HX+3,0,HZ],[nose,0,nz],headSize*.82,headSize*.53,face)
      ball(nose+headSize*.33,0,nz,headSize*.43,headSize*.57,headSize*.38,is('cattle')?'df9881':dark)
      if(is('tapir'))limb([nose,0,nz],[nose+6,0,nz-9],6,3,fur)
      for(let side of [-1,1]){
        if(is('raccoon','badger'))ball(HX+headSize*.55,side*headSize*.66,HZ+1,6,5,5,is('badger')?milk:trim)
        eye(HX+headSize*.64,side*headSize*.78,HZ+2,max(1.8,headSize*.18),s.category==='monster'?gold:dark)
        if(is('wild_boar')&&!young)ball(nose+6,side*4,nz+1,2,2,2,'a87864')
      }
      const tail=is('squirrel')?80:is('raccoon','red_fox','arctic_fox','gray_wolf','coyote')?59:
        is('horse','cattle','jaguar','jungle_monkey')||reptile?hip*1.14+(reptile?49:0):12
      let prev=[-len*.54,0,z+6]
      for(let j=1;j<=12;j++){
        const f=j/12, swing=sin(a-f*2)
        const x=is('squirrel')?-sin(f*PI)*26:hoof?-12*sin(f*2):-(young?.67:1)*f*tail
        const h=is('squirrel')?tail*f:is('jungle_monkey')?sin(f*4)*24:hoof?-tail*.8*f:-hip*.6*sin(f*2)
        const end=[-len*.54+x,swing*9*f,z+6+h]
        let r=is('squirrel','red_fox','arctic_fox','raccoon')?6+6*sin(f*PI):is('horse')?5:reptile?13*(1-f)+1:bunny?7:3
        limb(prev,end,r,r*.92,is('raccoon')&&j%4<2||is('horse')?trim:bunny||is('red_fox')&&j>9?milk:fur)
        prev=end
      }
    }
    if(!sockets.rope)sockets.rope=sockets.mouth
    return raster(bodies,sockets,bones,action==='hurt')
  }
  function raster(parts,sockets,bones,hurt){
    let x0=0,y0=0,x1=0,y1=0
    for(const [x,y,d,w,h] of parts) {
      x0=min(x0,x-w);y0=min(y0,y-h);x1=max(x1,x+w);y1=max(y1,y+h)
    }
    const ox=3-Math.floor(x0),oy=3-Math.floor(y0)
    const width=ox+Math.ceil(x1)+4,height=oy+Math.ceil(y1)+4
    const pixels=new Uint32Array(width*height),depth=new Float32Array(width*height).fill(-Infinity)
    for(const [x,y,d,w,h,r,col,axis] of parts){
      const u=x+ox,v=y+oy
      for(let j=Math.ceil(v-h);j<=v+h;j++){
        const b=(j-v)/h,q=1-b*b
        for(let i=Math.ceil(u-w);i<=u+w;i++){
          const l=(i-u)/w
          if(l*l>q)continue
          const m=sqrt(q-l*l),z=d+m*r,k=j*width+i
          if(z<=depth[k])continue
          depth[k]=z
          let light=.48*m-.44*l-.74*b
          if(axis){
            const along=l*axis[0]+b*axis[1]+m*axis[2]
            light=(light-along*(.48*axis[2]-.44*axis[0]-.74*axis[1]))/sqrt(max(.2,1-along*along))
          }
          pixels[k]=shade(col,hurt?4:light<-.18?1:light<.19?2:light<.59?3:light<.91?4:5)
        }
      }
    }
    for(let i=width;i<pixels.length-width;i++)if(depth[i]===-Infinity&&
      (depth[i-1]>-Infinity||depth[i+1]>-Infinity||depth[i-width]>-Infinity||depth[i+width]>-Infinity))
      pixels[i]=shade(dark,3)
    return {width,height,ox,oy,pixels,sockets,bones}
  }
  function units(s,young){
    const base=frame(s,young,'idle',1,0,8,1)
    return 98*s.visual_scale*(young?(s.mountable?.68:.59):1)/(base.height-6)
  }
  return {frame,units}
})()
if(typeof module!=='undefined')module.exports=Fauna
