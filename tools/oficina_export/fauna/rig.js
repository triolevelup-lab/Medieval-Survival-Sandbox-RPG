/* Módulo da Oficina 2. Coordenadas locais: avanço, lateral e altura.
 * O mesmo renderizador roda no exportador Node e na cópia HTML, nunca no jogo. */
const Fauna = (() => {
  const {sin,cos,PI,sqrt,max,min,round,abs} = Math, tau = PI*2
  const dark='261d29', milk='fff1cf', gold='f4b842'
  const clamp=x=>min(1,max(0,x))
  // Poses de antecipação, contato e retorno. A duração e o evento continuam
  // no exportador. A interpolação cobre também a prévia da Oficina.
  function keys(values,p) {
    const f=clamp(p)*(values.length-1),i=Math.floor(f)
    return values[i]+(values[min(i+1,values.length-1)]-values[i])*(f-i)
  }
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
    const [baseColor,trim]=s.palette
    const fur=young&&is('gray_wolf')?'968779':young&&is('arctic_fox')?'afb4ba':young&&is('red_fox')&&baseColor==='cb5e24'?'7c4530':baseColor
    const angle=dir*PI/4, sn=sin(angle), cs=cos(angle)
    const t=index/count, a=t*tau, p=index/(count-1)
    const moving=['walk','run','gallop','trot'].includes(action)
    const fast=['run','gallop'].includes(action)
    const stride=moving?(fast?1.55:1):0
    const alert=action==='alert', eating=action==='eat', resting=action==='rest'
    const slumped=action==='down'||action==='recover'
    const prone=action==='death'?keys([0,.11,.34,.64,.89,1,.98,1],p):
      slumped?keys([0,.07,.24,.5,.76,.88,.82,.8],action==='recover'?1-p:p):resting?.35:0
    // O golpe coincide com o quadro 4. A cabeça recua antes do avanço.
    const strike=action==='attack'?keys([0,-.16,-.25,.32,1,.62,.12,0],p):0
    const lean=eating?.72+.085*cos(a)+.034*sin(2*a):alert?-.15-.04*sin(a):0
    const yaw=action==='hurt'?-.16*sin(p*PI):0
    const strideBob=action==='trot'?2.8-3.1*cos(2*a-.35):
      fast?2.1+3.9*sin(a-.8):1.55-1.6*cos(2*a-.25)
    const breath=1.1*cos(a)+.38*sin(a*2)
    const bob=(moving?strideBob:alert?3.4+.6*sin(a):resting?.67*breath:
      eating?breath*.64-2:breath+8*yaw)*(1-prone)
    const bodies=[], sockets={}, bones=[]
    let lift=0
    const tilt=family==='gel'?0:prone,roll=tilt*1.38,cr=cos(roll),sr=sin(roll)
    function project(x,y,z){
      const h=z*cos(roll)+y*sin(roll)+tilt*17+lift
      const w=y*cos(roll)-z*sin(roll)*.59
      const v=x*cs-w*sn
      return [(x*sn+w*cs)*scale,(v*.48-h*.877)*scale,(h*.48+v*.877)*scale]
    }
    function point(name,x,y,z){sockets[name]=project(x,y,z).map(round)}
    // A superfície se inclina junto com o eixo da criatura. Projetar só os raios
    // achatava o focinho nas diagonais e deixava os olhos por baixo do pelo.
    const U=[sn,cs*cr,-cs*sr*.59]
    const V=[.48*cs,-.48*sn*cr-.877*sr,.48*sn*sr*.59-.877*cr]
    const D=[.877*cs,-.877*sn*cr+.48*sr,.877*sn*sr*.59+.48*cr]
    function ball(x,y,z,rx,ry,rz,color,axis=null){
      const [u,v,d]=project(x,y,z)
      const a=max(.61,rx*scale)**2,b=max(.61,ry*scale)**2,c=max(.61,rz*scale)**2
      const dot=(p,q)=>p[0]*q[0]*a+p[1]*q[1]*b+p[2]*q[2]*c
      // Fator triangular da elipsoide projetada. O eixo de profundidade
      // varia dentro do recorte, inclusive quando o animal está deitado.
      const w=sqrt(dot(U,U)),h=sqrt(dot(V,V)),skew=dot(U,V)/w
      const sy=sqrt(max(.12,h*h-skew*skew)),dx=dot(U,D)/w,dy=(dot(V,D)-dx*skew)/sy
      const r=sqrt(max(.12,dot(D,D)-dx*dx-dy*dy))
      let material=color
      if(typeof color==='function'){
        const inv=1/((.48**2+.877**2)*scale), rollInv=1/(cr*cr+.59*sr*sr)
        material=(i,j,k)=>{
          const l=(j*.48+k*.877)*inv, up=(k*.48-j*.877)*inv, side=i*cs/scale-l*sn
          return color(x+i*sn/scale+l*cs,y+(side*cr+.59*up*sr)*rollInv,z+(up*cr-side*sr)*rollInv)
        }
      }
      bodies.push([u,v,d,w,h,r,material,axis,skew,sy,dx,dy])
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
      const side=Math.sign(y)
      // Preserva a pupila nas miniaturas sem substituir o olho pelo brilho.
      r=max(r,.93/scale)
      ball(x,y,z,r,r,r*1.19,col)
      if(r*scale>1.6)ball(x+r*.63,y+side*r*.62,z+r*.5,r*.35,r*.35,r*.37,'fffafa')
    }
    // Aresta clara e ponta afiada nos cristais.
    function crystal(base,tip,r,col=trim){
      const mid=base.map((v,i)=>v*.6+tip[i]*.4)
      limb(base,mid,r*.85,r,col)
      limb(mid,tip,r,.45,col)
      limb([mid[0]+r*.68,mid[1]-r*.45,mid[2]+r*.38],tip,r*.34,.35,'eafaff')
    }
    function flower(x,y,z,r,petals,center){
      for(let i=0;i<5;i++){
        const a=i*tau/5
        ball(x+r*.7*sin(a),y+r*.7*cos(a),z+sin(2*a),r*.55,r*.55,r*.55,petals)
      }
      ball(x,y,z+r*.4,r*.37,r*.37,r*.46,center)
    }
    function gait(side,front){
      if(!moving)return [0,0]
      // Passo em quatro tempos, trote em pares diagonais e galope assimétrico.
      // A pata recua linearmente no apoio. No ar ela dobra e avança em arco.
      const horse=family==='equine', hop=family==='hare'
      const gallop=action==='gallop', trot=action==='trot'
      let phase=(side>0?.5:0)+(front?.24:0)
      let support=.61
      if(trot||fast){
        phase=(side>0?.5:0)+(front?.5:0)
        support=trot?.4:.29
        if(fast&&(horse||family==='stag'||family==='fox'||family==='cat'||family==='wolf')){
          phase=(side>0?(gallop?.12:.085):0)+(front?.45:0)
          support=gallop?.32:.26
        }
      }
      if(hop){phase=front?.41:0;support=fast?.21:.37}
      const f=(t+phase)%1, swing=clamp((f-support)/(1-support))
      const speed=(gallop?158.4:trot?132:fast?s.run_speed:s.speed)*(young?.75:1)
      const fps=gallop?16:trot?12:fast?14:10
      const length=min(horse?70:hop?29:fast?50:43,2*speed*support*count/(fps*scale))
      const step=f<support?.5-f/support:swing*swing*(3-2*swing)-.5
      const dz=(fast?16:trot?13:10)*sin(PI*swing)*(1+.22*cos(PI*swing))
      return [length*step,dz]
    }
    sockets.ground=[0,0,0]
    if(family==='gel'){
      const ice=is('ice_slime'),abyss=is('abyss_slime'),green=is('green_slime')
      const spring=ice?.58:abyss?1.22:1
      // Comprime antes do impulso e alarga no pouso sem trocar o volume de uma vez.
      const elastic=moving?keys([-.14,-.21,.08,.19,.1,.03,-.08,-.18,-.14],t)*(fast?1:.66):
        alert?.16+.034*sin(a):eating?-.17+.1*sin(2*a):.07*sin(a)
      const k=1+spring*elastic-.2*strike-.59*prone+yaw
      lift=moving?keys([0,0,.23,.72,1,.79,.31,0,0],t)*(fast?32:16)*sqrt(spring):0
      const r=44/sqrt(max(.68,k)),z=27*k
      const rim=green?'b0f393':ice?'c8f7ff':'9250db'
      const gel=(x,y,h)=>h<11*k?rim:ice&&h>(19-3*sin(y*.13))*k&&h<(60+x*.08)*k?'285591':h>54*k&&x<7?trim:fur
      ball(0,0,z,r,r,40*k,gel)
      ball(0,0,13*k,r*1.12,r*1.12,16*k,gel)
      // Bolhas e reflexos acompanham a superfície, inclusive quando comprimida.
      for(let i=0;i<7;i++){
        const q=i*tau/7,x=r*cos(q),y=r*sin(q)
        if(abyss||ice)ball(x,y,8*k,abyss?17:9,abyss?14:8,10*k,fur)
        if(ice&&i>1&&i<6)crystal([x*.77,y*.77,26*k],[x*1.12,y*1.12,(47+i%3*5)*k],6)
        if(abyss){
          ball(x*.88,y*.88,41*k,6,6,7,'425dc5')
          ball(x*.91,y*.91,47*k,3,3,3,'a9ddff')
        }
      }
      if(abyss){
        ball(r*.9,0,35*k,8,13,13,trim)
        ball(r*1.01,0,36*k,5,7,8,'ebbafa')
        for(let i=0;i<7;i++){
          const x=sin(i*tau/7),y=cos(i*tau/7)
          chain([[r,0,35*k],[r*.94,y*15,(36+x*13)*k],[r*.78,y*25,(35+x*23)*k]],[2.1,1.7,.4],trim)
        }
      }else{
        // A folha histórica traz pupilas verticais, boca reta, sobrancelhas
        // fechadas ao atacar e olhos em cruz ao sofrer dano.
        const hurt=action==='death'||action==='hurt', angry=action==='attack'||action==='alert'
        for(const side of [-1,1]){
          const y=side*r*.33
          if(hurt)for(const kx of [-1,1])
            limb([r*.92,y-5,(43-5*kx)*k],[r*.92,y+5,(43+5*kx)*k],1.8,1.8,dark)
          else if(ice){
            ball(r*.92,y,43*k,5,6,8*k,'55efff')
            ball(r*.99,y,44*k,2.7,3.4,5*k,'edfeff')
          }else ball(r*.89,y,43*k,4.6,4.9,7.3*k,dark)
          if(angry)limb([r*.78,y+side*6,55*k],[r*.85,y-side*5,51*k],2.4,2,dark)
          if(green)ball(r*.82,side*r*.59,32*k,3.4,3.5,2,'bdf38f')
        }
        if(green){
          if(hurt||action==='eat'||strike>.35){
            ball(r,0,26*k,4,8,5.5*k,dark)
            ball(r*1.08,0,24*k,2,4,2.8*k,'ed7b7c')
          }else{
            const edge=(angry?23:27)*k
            chain([[r,-7,edge],[r*1.04,0,27*k],[r,7,edge]],[2,2,2],dark)
          }
        }else for(let i=0;i<6;i++)limb([r*1.05,0,22*k],[r*1.05,12*sin(i*tau/6),(22+12*cos(i*tau/6))*k],1.7,1,trim)
      }
      ball(r*.44,-r*.41,59*k,9,6,5*k,'faffeb')
      ball(r*.6,-r*.54,50*k,3,3,3*k,milk)
      ball(r*.45,r*.74,47*k,4,4,4*k,rim)
      point('mouth',r,0,25*k)
    } else if(['spider','scorpion'].includes(family)){
      const sc=family==='scorpion',size=young?.8:1
      const pulse=sin(a)*.78+sin(a*2)*.22
      const raise=(alert?10:eating?-6:0)+3*pulse
      const spread=alert?8:4*pulse
      ball(-20*size,0,24+bob,31*size,sc?19:25,sc?16:24,fur)
      ball(18,0,27+bob,19,18,14,fur)
      for(let i=0;i<4;i++){
        const x=-11*i*size
        if(sc)ball(x,0,30+bob,8,21-i,13,i%2?'976342':fur)
        else for(let side of [-1,1])ball(x,side*10,44+bob-i,5,4,3,'9d7d70')
      }
      for(const side of [-1,1]){
        for(let i=0;i<4;i++){
          const q=a+i*PI+(side>0?PI:0),x=21-i*13
          const knee=[x*1.75,side*(32+sin(i)*8),(sc?31:47)+4*sin(q)*stride]
          const heel=[x*2.3+stride*7*cos(q),side*54,26+stride*9*max(0,sin(q))]
          chain([[x,side*10,23+bob],knee,heel,
            [x*2.9+stride*9*cos(q),side*64,1+stride*11*max(0,sin(q))]],[6,5,4,.7],fur)
          ball(...knee,5,6,6,sc?trim:'b49679')
          if(!sc)limb(heel,[heel[0]-5,heel[1]+side*6,heel[2]+6],2,.5,dark)
        }
        for(let i=0;i<(sc?1:3);i++)eye(34-i*2,side*(4+5*i),33,3.2,trim)
        chain([[32,side*9,20],[41+strike*12,side*10,17],[39+strike*12,side*5,5]],[6,4,.4],sc?dark:'c36d36')
        if(sc){
          const claw=[53+strike*9,side*(44+spread),31+raise]
          limb([20,side*12,24+bob-1.1],claw,5,11,fur)
          for(let i of [-1,1])chain([claw,[72+strike*11,side*(44+spread+i*14),31+raise],
            [95+strike*12,side*(44+spread+i*(6+spread*.63)),31+raise]],[9,5,1],i===1?trim:fur)
        }
      }
      if(sc){
        const wag=sin(a)*(young?19:12),tip=-18+strike*76+wag+(alert?13:0)
        const arch=raise+wag*.56+(young?21:0)
        const pts=[[-39,0,21+bob-1.1],[-85,0,52],[-72+strike*22,0,(young?122:102)+(raise+wag*.56)*.4],
          [tip,0,106+arch-strike*36],[tip+13,0,83+arch-strike*60]]
        chain(pts,[7,7,7,8,1],trim)
        for(let j=1;j<4;j++)ball(...pts[j],10,9,10,fur)
      }
      point('mouth',36,0,25)
    } else if(family==='snake'){
      const vine=is('living_vine'),body=young?trim:fur,mark=vine?'82732e':young?fur:trim
      const coil=fast?26:moving?19:alert?9:16
      const rise=(alert?12:eating?-14:0)+bob-1.1+strike*5
      for(let i=0;i<52;i++){
        const f=i/52,bend=sin(f*11-a)*coil
        const h=8+max(0,.27-f)*(vine?210:132)+rise*clamp(1-f*3.6)
        const x=64-(young?124:158)*f+strike*16*clamp(1-f*3.6)
        ball(x,bend,h,10*(1-f)+2,10*(1-f)+2,9*(1-f)+2,i%6<2?mark:body)
        if(vine){
          const y=bend+10*cos(f*28),z=h+7*sin(f*28)
          ball(x,y,z,6,5,6,i%10?'4b692c':'673d25')
          if(i%4===0)limb([x,y,z],[x-10,y+21*sin(i),z+7],6,.5,'91bd39')
          if(i%13===6){
            const dir=i%2?1:-1
            let base=[x,y,z]
            for(let j=1;j<10;j++){
              const q=j*.66,next=[x-17*sin(q),y+dir*j*4,z+19*(1-cos(q))]
              limb(base,next,5-j*.43,5-j*.47,body)
              if(j===3||j===6)limb(next,[next[0]+17,next[1]+dir*12,next[2]+8],6,.5,'94bd46')
              if(j===4)flower(...next,9,trim,gold)
              base=next
            }
          }
          if(i%11===3)flower(x,y,z+7,10,trim,'ffbb42')
        }
      }
      const z=(vine?66:44)+rise,cy=-sin(a)*coil,hx=71+strike*16
      ball(hx,cy,z,18,14,10,body)
      for(let i of [-1,1]){
        if(vine)chain([[hx+2,cy,z],[hx+19,cy+i*16,z+10],[hx+31,cy+i*12,z-4]],[5,3,.5],'9db640')
        else{
          eye(hx+10,cy+i*10,z+5,3,dark)
          chain([[hx+15,cy,z-3],[hx+25,cy,z-4],[hx+31+4*sin(2*a),cy+i*4,z-6]],[2,1,.4],'cf3f35')
        }
      }
      if(vine)flower(hx+5,cy,z+7,13,trim,gold)
      point('mouth',hx+16,cy,z)
    } else if(family==='tree'){
      // Tronco arqueado, duas raízes dianteiras e duas traseiras.
      const pine=is('pine_watcher'),z=(pine?77:46)+bob
      const hx=51+strike*18,hz=z-10-lean*22
      const bark=pine?'6a4c37':'84603e'
      ball(0,0,z,39,16,pine?11:18,fur)
      limb([24,0,z],[hx,0,hz],14,pine?8:12,fur)
      limb([hx,0,hz],[hx+9,0,hz-(pine?24:11)],9,.8,bark)
      point('mouth',hx+8,0,hz-13)
      if(!pine)ball(10,0,z,21,21,17,'f3a437')
      for(const side of [-1,1]){
        eye(hx+9,side*7,hz+1,3.1,'ffe874')
        limb([hx+8,side*3,hz+3],[hx-8,side*15,hz+11],2,4,bark)
        if(pine){
          const stem=[hx-8,side*17,hz+27]
          chain([[hx-4,side*6,hz],stem,[hx-13,side*26,hz+38],[hx-8,side*26,hz+54]],[4,2.4,1.6,.5],bark)
          chain([stem,[hx+5,side*26,hz+31],[hx+12,side*26,hz+45]],[2,1.4,.5],bark)
        }
        for(let front of [false,true]){
          const [step,dz]=gait(side,front),k=front?1:-1,x=k*32+step
          const shoulder=[k*21,side*11,z],knee=[k*35+step*.41,side*22,z*.63+dz*.4]
          const wrist=[k*26+step*.65,side*24,z*.32+dz*.72],ankle=[x,side*28,4+dz]
          chain([shoulder,knee,wrist,ankle],pine?[6,4,2.5,2]:[11,8,5,4],fur)
          chain([shoulder,[knee[0]+3,knee[1]+side*3,knee[2]],wrist],[4,2.7,1],bark)
          limb(knee,[knee[0]-9,knee[1]+side*3,knee[2]+9],2,.3,fur)
          for(let j=-1;j<=1;j++)
            limb(ankle,[x+10-abs(j)*5,side*28+j*9,dz+1],pine?2:3,.4,bark)
        }
        for(let j=0;j<9;j++){
          const x=j*9-36,y=side*(9+6*sin(j)),h=z+11+sin(j*3)*4
          const leaf=pine?j%2?'425836':'79903c':j%2?'8d9c3c':'557632'
          if(!pine){
            const thorn=[x-7,y*1.72,h+13]
            chain([[x,y,h],thorn,[x-14,y,h-4]],[3,2,1],'993d32')
            limb(thorn,[x-5,y*2,h+20],2,.3,'9f372b')
            if(j%3===0)flower(x,y,h+8,6,'f59695',gold)
          }
          for(let i=-1;i<=1;i++)limb([x,y,h],[x-11,y+side*(6+i*5),h-9+i*6],4,.5,leaf)
        }
        if(pine)for(let j=0;j<5;j++)limb([j*12-21,side*14,z+4],[j*12-24,side*19,z-14+sin(j)*7],3,.4,'728846')
      }
    } else if(family==='spirit'){
      // Pétalas em camadas. A figura flutua sem pernas ou punhos de golem.
      const z=58+bob
      lift=9+sin(a)*(fast?7:4)+strike*7
      ball(0,0,z,12,12,19,fur)
      ball(2,0,z+19,11,11,12,'ffd0da')
      point('mouth',11,0,z+15)
      for(let side of [-1,1]){
        eye(11,side*5,z+21,2,'a93c7a')
        chain([[0,side*9,z+7],[7+strike*8,side*25,z+4],[19+strike*19,side*35,z+9+strike*6]],[4,3,.7],trim)
        for(let i=0;i<8;i++){
          const q=PI*i/8, x=cos(q),y=side*sin(q)
          const spread=25+17*cos(q*3+a)+(alert?8:0)+strike*9,h=22+15*sin(q*3+a)+bob-1.1
          chain([[0,0,z],[x*spread*.6,y*spread*.6,z-12],[x*spread,y*spread,h],
            [x*spread-8,y*(spread+9),h-12]],[3,9,6,.5],i%3===0?trim:i%2?fur:'bc3a80')
          chain([[0,0,z+24],[-9+x*12,y*15,z+22],[-24+x*15,y*23,z+9]],[7,5,.5],i%2?'ad296d':fur)
          ball(36*sin(a+i),side*36*cos(a+i),18+i*11,2,3,3,trim)
        }
        flower(3,side*9,z+29,5,trim,gold)
      }
      flower(10,0,z+1,7,trim,'ffeeb5')
    } else if(family==='giant'){
      const ancient=is('ancient_devourer'),ice=is('ice_colossus'),z=70+bob+6*strike
      const shadow=ancient?'402b25':ice?'273e80':'41384b'
      const highlight=ancient?'99663c':ice?'94ccfc':'a69485'
      const moss='758039',fang=ancient?'d3b47f':ice?'cef8ff':'c5b28f'
      // Cada lasca tem uma face iluminada. A casca mantém sulcos longitudinais.
      function bark(x,y,h){
        const line=sin(y*.7+sin(h*.26+x*.4)+x*.56+sin(y*.85+h*.13))
        return line<-.86?'4c3329':line>.88?'865c3d':fur
      }
      function rock(x,y,h){
        const l=x*.085+y*.037-h*.047+.22*sin(y*.41-h*.19),u=y*.064+h*.084+.17*cos(x*.4+h*.34)
        const v=l-Math.floor(l),w=u-Math.floor(u)
        if(v<.055||w<.048)return !ice&&cos(y*.27-h*.19)>.73?trim:shadow
        if(v+w>1.51)return highlight
        return (Math.floor(l)+Math.floor(u))%3===0?ice?'4578b3':'615962':fur
      }
      const hide=ancient?bark:rock
      function plate(x,y,h,r,variant){
        ball(x,y,h,r,r*.93,r,variant===0?highlight:hide)
        if(ancient)limb([x+r*.46,y,h+r*.44],[x+r*.8,y,h-r],r*.57,.5,variant?bark:highlight)
        else{
          limb([x,y,h+r*.67],[x+r*.76,y,h-r*.42],r*.5,r*.39,variant?fur:highlight)
          if(variant===0)limb([x+r*.78,y,h+r*.68],[x+r,y,h-r*.45],.75,.33,trim)
        }
      }
      function knot(x,y,h,r){
        ball(x,y,h,r,2,r,'4d3024')
        ball(x,y+Math.sign(y),h,r*.88,2,r*.88,'a96f41')
        let prev=[x,y+Math.sign(y)*3,h]
        for(let j=1;j<=21;j++){
          const q=j*.55,u=r*j/26
          const next=[x+u*sin(q),prev[1],h+u*cos(q)]
          limb(prev,next,.55,.45,'523122')
          prev=next
        }
      }
      // O dorso sobressai acima da máscara para manter a silhueta curvada.
      ball(-4,0,z-15,18,21,25,shadow)
      ball(-3,0,z+4,25,30,22,hide)
      ball(-7,0,z+15,20,23,14,hide)
      for(let i=-2;i<=2;i++)plate(14,i*8,z+4-abs(i)*2,9,(i+2)%3)
      for(let i=0;i<8;i++){
        const x=8-i*4,y=sin(i*2)*11,h=z+26-i*.73
        if(ancient){
          ball(x,y,h,7,7,5,i%3?moss:'526635')
          limb([x,y,h+4],[x-9,y+cos(i)*7,h+10],2,.3,'a2ad4b')
          limb([x-6,y,h],[x-13,y+3,h-17],3,.5,'50652f')
        }else{
          plate(x,y,h-2,8,i%3)
          if(i%2===1)crystal([x,y,h-2],[x-7,y*1.4,h+(ice?14:9)],4,ice?trim:'eecfaf')
        }
      }
      const face=ancient?27:21,fz=z+11
      const jaw=fz-6-(action==='grab'?3:0)-4*strike
      ball(face,0,fz,14,16,15,hide)
      if(ancient)ball(face+9,0,jaw,9,13,6,shadow)
      ball(face+8,0,jaw-4,9,13,4,hide)
      point('mouth',face+16,0,jaw)
      if(!ancient){
        const glow=ice?'1abbff':'ffad2b'
        // Cristal peitoral à frente das costelas, sob o queixo.
        for(const side of [-1,1]){
          chain([[14,side*16,z-9],[21,side*10,z-15],[23,0,z-19]],[1,2.7,1.5],glow)
          if(!ice)crystal([-19,side*12,z+11],[-34,side*15,z+23],6,'f4ccae')
        }
        if(ice){
          ball(22,0,z-15,5,6,7,'235ce9')
          crystal([26,0,z-11],[27,0,z-21],4,'58ecff')
        }else crystal([face+11,0,fz+11],[face+18,0,fz+18],4,'fecc7a')
        crystal([face+9,0,fz+6],[face+17,0,fz-3],4,highlight)
      }
      for(let side of [-1,1]){
        const [dx,dz]=gait(side,false),x=dx*.5
        const knee=[7+x*.6,side*15,25+dz*.4]
        chain([[-5,side*11,z-23],knee,[x,side*17,6+dz]],[12,9,8],hide)
        plate(...knee,10,1)
        ball(3+x,side*17,6+dz,13,11,7,hide)
        for(let j=-1;j<=1;j++){
          const y=side*17+j*6
          ball(x+11,y,5+dz,6,3.5,5,hide)
          limb([x+13,y,5+dz],[x+17,y,1+dz],2.8,.6,fang)
        }
        eye(face+14,side*6,fz+3,2.5,ancient?'ffc947':trim)
        limb([face+15,side*2,fz+5],[face+5,side*15,fz+10],2.6,4,hide)
        if(ancient)for(let j=0;j<3;j++)limb([face+16,side*(3+j*3.6),jaw-4],
          [face+18,side*(3+j*3.6),jaw+(j===2?5:0)],1.8,.4,fang)
        if(ancient)limb([face+5,side*15,fz+3],[face-2,side*18,fz-7],4,.7,highlight)
        // No quadro de índice 6, as mãos envolvem a presa. A palma sobe enquanto
        // o cotovelo flexiona. Após o contato com a boca ela abre e retorna.
        const grabbing=action==='grab'
        const reach=grabbing?keys([0,-.06,-.09,.05,.37,.69,.93,.94,.9,.81,.73,.65,.52,.36,.17,0],p):0
        const feed=grabbing?keys([0,0,0,0,0,0,0,.11,.28,.47,.65,.79,.68,.46,.22,0],p):0
        const grip=grabbing?keys([0,0,0,0,0,.2,.78,1,1,1,1,.82,.50,.27,.12,0],p):0
        const hand=[14-x+reach*44+strike*34,side*(37-feed*21-grip*19),z-49+feed*62+strike*17]
        const shoulder=[2,side*26,z+6],elbow=[-7+reach*24,side*(38-feed*4),z-20+feed*14]
        const wrist=hand.map((v,i)=>v*.76+elbow[i]*.24)
        chain([shoulder,elbow,wrist,hand],[15,11,7.4,8.6],hide)
        ball(...wrist,8,8,8,shadow)
        if(ancient){
          for(let j=0;j<4;j++){
            const hx=3-j*5,hy=side*(38-j),hz=z+7-j*3
            limb([hx,hy,hz+12],[hx-5,hy+side*6,hz-14],3.5,.5,j%2?moss:'5d662e')
          }
          for(let i=0;i<4;i++){
            const k=i*.25,at=elbow.map((v,j)=>(1-k)*v+k*hand[j])
            limb([at[0]+9,at[1]+side*6,at[2]+5],[at[0]+12,at[1]+side*6,at[2]-10],4,.7,i%2?bark:highlight)
          }
        }else{
          plate(elbow[0],elbow[1]+side*3,elbow[2],13,1)
          plate(hand[0]+4,hand[1],hand[2]+7,13,2)
        }
        if(side===1)point('hand',...hand)
        const [px,py,pz]=hand
        if(ancient){
          // Palma aberta, polegar em oposição e quatro garras curvas.
          ball(px,py,pz,11,13,10,hide)
          chain([[px+3,py-side*8,pz+3],[px+9,py-side*17,pz+5],[px+15,py-side*18,pz+2]],[5,4,3],hide)
          limb([px+15,py-side*18,pz+2],[px+19,py-side*15,pz-3],2.5,.35,fang)
          for(let j=0;j<4;j++){
            const f=j-1.5,y=py+side*(f*(6-grip*2)+2),h=pz-10+abs(f)*2+grip*6
            const knuckle=[px+12+5*reach,y,h+4]
            chain([[px+5,py+side*f*5,pz-2],knuckle,[px+16+5*reach,y+side*f,h-3]],[4.8,3.9,2.9],hide)
            chain([[px+16+5*reach,y+side*f,h-3],[px+16+4*reach,y+side*f,h-7],[px+12+3*reach-grip*6,y,h-10+grip*4]],[3,2,.35],fang)
          }
        }else{
          ball(...hand,15,15,13,hide)
          for(let f=-2;f<=2;f++)plate(px+9,py+f*5,pz-3+abs(f),5.5,f%2)
        }
        for(let i=0;i<5;i++){
          const f=i/6,u=elbow.map((v,i)=>v*(1-f)+hand[i]*f)
          const sx=12-i*6,sy=side*(23+7*sin(i*.8)),sh=z+15-abs(i-2)
          plate(sx,sy,sh,10,i%3)
          plate(u[0]+4*sin(i*2),u[1]+side*7,u[2],7,(i+2)%3)
          if(ancient){
            const m=i%2?'95a043':moss
            ball(sx,sy,sh+8,8,9,5,m)
            limb([sx,sy+side*4,sh+8],[sx-4,sy+side*11,sh-9+9*cos(i)],3,.4,m)
            limb([sx,sy,sh+7],[sx-7,sy*1.24,sh+15-6*sin(i*3)],1.5,.4,m)
            limb([sx,sy,sh+7],[sx-14,sy*1.32,sh-19+cos(i)*7],1.2,.4,'50382c')
          }else if(ice||i===1){
            const col=ice?trim:'f5e0c4'
            crystal([sx,sy,sh],[sx-7,sy*1.25,sh+(ice?18:11)+4*cos(i*3)],ice?6:3,col)
            crystal(u,[u[0]-8,u[1]+side*14,u[2]+11],ice?6:3,col)
            if(ice)ball(sx,sy,sh+6,9,10,4,'dbf7ff')
          }
        }
        if(ancient){
          knot(4,side*40,z+9,8)
          knot(hand[0],hand[1]+side*11,hand[2]+4,5)
        }
      }
    } else if(family==='bird'||family==='bat'){
      const bat=family==='bat',eagle=is('mountain_eagle'),fan=is('peacock')&&!young
      const pheasant=is('pheasant')&&!young,fly=(bat||eagle)&&moving
      // O corpo sobe depois da batida, não junto com as pontas das asas.
      lift=fly?27+sin(a-1.25)*(bat?4:2.8):0
      const z=36+bob,body=young&&!bat?eagle?'efe6ce':is('peacock')?'e6c998':'efae56':fur
      const face=pheasant?trim:fan?'254797':eagle?young?'fff6d6':'d78c31':body
      const neck=bat?7:young?14:fan?39:23
      const head=[(bat?17:25)+lean*20,0,z+neck-lean*(neck+27)]
      const [hx,,hz]=head,beak=hx+(bat?15:young?22:25),size=bat||young?14:11
      ball(0,0,z,bat?20:young?24:30,18,20,body)
      limb([14,0,z],head,12,8,fan||pheasant?face:body)
      if(pheasant)ball(hx-3,0,hz-10,11,12,4,milk)
      ball(...head,size,size,size*1.06,face)
      // Bico curvo da águia, máscara vermelha do faisão e penacho do pavão.
      if(eagle){
        chain([[hx+7,0,hz],[beak-4,0,hz-1],[beak,0,hz-9]],[6,4,.7],young?dark:gold)
      }else if(bat){
        ball(hx+10,0,hz-3,7,9,7,'9e5c51')
        ball(hx+15,0,hz,3,4,3,dark)
      }else limb([hx+7,0,hz],[beak,0,hz-3],5,.5,fan?milk:gold)
      if(fan)for(let i=-2;i<=2;i++){
        const tip=[hx-6,i*4,hz+24-abs(i)]
        limb([hx-3,0,hz+9],tip,1,.6,dark)
        ball(...tip,2.5,3,3,face)
      }
      point('mouth',beak,0,hz-4)
      for(let side of [-1,1]){
        if(young&&is('pheasant'))limb([hx+11,side*11,hz+1],[hx-11,side*12,hz+6],3.7,4.2,'662e21')
        if(pheasant||fan)ball(hx+3,side*9,hz+1,8,4,4,pheasant?'cd3522':milk)
        eye(hx+size*.62,side*size*.72,hz+3,3.4,bat?'ecaa6d':dark)
        if(bat){
          const base=[hx-3,side*8,hz+4],tip=[hx+1,side*18,hz+(young?29:35)]
          limb(base,tip,8,.8,fur)
          limb([hx+3,side*12,hz+8],[hx+4,side*17,hz+26],4,.7,trim)
          limb([hx+14,side*5,hz-5],[hx+15,side*4,hz-11],2,.4,milk)
        }
        const [dx,dz]=gait(side,false)
        const foot=[dx*.45,side*9,fly?22:dz+2]
        chain([[0,side*7,z],[6,side*8,18],foot],[5,2.2,1.9],bat?dark:gold)
        for(let f=-1;f<=1;f++)
          limb(foot,[foot[0]+8,foot[1]+4*f,foot[2]-(fly?5:1)],1.8,.6,bat?dark:gold)
        const flap=u=>(fast?.54:.36)*sin(a-u*.67)
        const span=fly?75:bat?young?19:34:8
        if(bat){
          // Membrana entre os dedos longos, com recortes na borda posterior.
          for(let j=0;j<=30;j++){
            const u=j/30,y=side*(10+u*span)
            const h=z+3+(fly?flap(u)*u*span:13*u)
            const peak=sin(PI*u)
            const hinge=[11+16*peak-u*22,y,h+14*peak]
            const end=[hinge[0]-14-17*peak+7*abs(sin(u*PI*3)),y,h-13+8*abs(sin(u*PI*3))]
            limb(hinge,end,3,1.7,trim)
            if(j%10===0)limb(hinge,end,4,2,fur)
            if(j>0)limb([13,side*10,z],hinge,5,2,fur)
          }
        }else if(fly){
          for(let j=0;j<15;j++){
            const u=j/14,y=side*(15+u*span),arch=sin(u*PI)
            const hinge=[6+arch*15-u*25,y,z+8+flap(u)*u*span+arch*14]
            const length=21+arch*18+(j%2)*5,outer=max(0,u-.62)*75
            const tip=[hinge[0]-length,y+side*(9+outer),hinge[2]-15+9*cos(a-.5)-u*u*14]
            limb([12,side*12,z],hinge,7,5,j%2?body:face)
            limb(hinge,tip,6.5,.6,j%3?body:'4b2923')
            limb(hinge,hinge.map((v,i)=>v*.52+tip[i]*.48),5,2,j%2?body:face)
          }
        }else{
          for(let j=0;j<7;j++){
            const u=j/6,feather=fan?j%2?trim:'3384be':pheasant?j%2?'bf5c27':'e6ab57':
              young?j%2?body:'c59352':j%2?body:'552d26'
            const x=12-7*u,y=side*(14+4*sin(u*PI)),h=z+6-u*13
            limb([x,y,h],[-27-8*u,y,h-2+u*6],6,1,feather)
            if(young&&is('pheasant')&&j===2)limb([x,y+side*4,h],[-22,y+side*3,h],3,1,'76452b')
            if(young&&is('peacock')&&j%2===0)ball(x-4,y+side*5.5,h,2.8,2.5,2.8,'945927')
            if(fan||pheasant)ball(x-5,y+side*5,h+1,3,2,2,fan?'5ee9d7':milk)
          }
        }
      }
      if(!bat){
        if(fan){
          for(let i=-4;i<=4;i++){
            const tip=[-96+abs(i)*7,i*6,19+cos(a+i*.3)*3]
            limb([-15,0,z],tip,6,4,i%2?trim:'277a53')
            for(let j=0;j<2;j++){
              const x=tip[0]+j*18,y=tip[1]*(1-.22*j),h=tip[2]+4+j*5
              ball(x,y,h,7,4,3,gold)
              ball(x,y,h+2,4,3,2,'234090')
            }
          }
        }else if(pheasant){
          for(let i=-1;i<=1;i++){
            const bars=(x,y,z)=>cos(x*.49)>.55?dark:'d59254'
            limb([-17,i*4,z+1],[-103+abs(i)*8,i*6,z+2],5,.6,bars)
          }
        }else for(let i=-3;i<=3;i++)limb([-17,0,z],[young?-34:-52,i*4,z-6+abs(i)],5,2,body)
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
      const horse=is('horse'),cow=is('cattle'),deer=family==='stag',bear=family==='bear'
      const hoof=['bovine','equine','stag','goat','wool'].includes(family)
      const bunny=family==='hare', shell=family==='shell', reptile=family==='lizard'
      const monster=s.category==='monster',burrow=is('crimson_burrower'),blind=is('blind_salamander','cave_devourer')
      const mane=young?'673622':trim
      len*=young?.79:1
      w*=young?.9:1
      hip*=young?hoof?.97:.79:1
      neck*=young?.74:1
      if(horse){neck-=5;muzzle-=4;ear+=young?16:7}
      if(is('polar_bear')){neck+=4;muzzle+=4}
      if(is('moose')){neck+=6;muzzle+=8;w+=3}
      if(is('lynx'))ear+=7
      if(is('coyote'))w*=.86
      if(is('arctic_hare'))ear-=7
      if(is('forest_hare')){ear+=6;neck+=9}
      if(is('sheep'))neck-=2
      if(is('squirrel')){w*=.93;neck-=5}
      if(is('marmot')){neck+=9;len*=.82}
      if(is('wild_boar'))ear+=6
      if(is('mountain_goat'))ear+=3
      if(is('raccoon')){hip+=4;ear+=4}
      if(is('jungle_monkey')){hip+=3;w*=.9}
      if(is('armadillo','rock_breaker'))muzzle+=9
      if(is('armadillo')){ear+=5;hip-=3;neck-=4}
      if(is('prism_guardian'))neck+=14
      if(is('sun_lizard')){ear=0;hip-=5;w*=.81}
      if(is('field_maw','moss_eater')){hip+=3;muzzle+=7}
      if(is('cave_devourer')){hip+=8;w*=.75}
      if(is('blind_salamander')){w*=.7;hip*=.6}
      const shape=s.shape||{}
      len*=shape.length??1;w*=shape.width??1;hip*=shape.height??1
      neck*=shape.neck??1;muzzle*=shape.muzzle??1;ear*=shape.ear??1
      if(bunny&&moving)lift=(fast?15:7)*max(0,sin(a-.42))
      const z=hip+bob+strike*3, headSize=w*(horse?.68:deer?.62:hoof?.57:.74)*(young?1.26:1)*(shape.head??1)
      const chest=len*.36
      const HX=len*.65+(is('sheep')?14:cow?8:monster&&!deer?11:0)+max(0,neck*.27)+lean*18+strike*12+yaw*25
      const nod=moving?(fast?3.7*sin(a-1.1):1.65*sin(a*2-.9)):2*sin(a)
      const HZ=z+neck-(neck+hip-headSize)*lean+nod-strike*6
      const nose=HX+muzzle*(young?.76:1),nz=HZ-(horse?17:hoof?10:4)-lean*5
      const face=is('sheep')?trim:is('squirrel')?'da7734':fur
      point('rider',0,0,z+w*.86)
      point('saddle',0,0,z+w*.84)
      point('mouth',nose+6,0,nz-4)
      point('rope',chest+9,0,z+neck*.46)
      // As marcas acompanham o volume nas oito direções.
      const patched=is('cattle','jaguar','lynx','deer','golden_deer','caribou','moose','tapir','wild_boar','armadillo')
      function coat(x,y,h){
        const v=(h-z)/w, l=x/len
        if(cow)return (v<-.62||sin(l*13+v*1.7)+.45*cos(y*.3-v*9)+.22*sin(35*l-v)> .64)?trim:fur
        if(is('armadillo'))return cos(l*39)>.35?trim:fur
        if(is('wild_boar','tapir')){
          if(!young)return fur
          return cos(v*12+l*2+sin(l*14)*.4)>.3&&(!is('tapir')||sin(l*47-v*15)<.85)?milk:fur
        }
        if(v<-.59)return milk
        if(is('caribou')&&l>.19)return trim
        if(!young&&is('moose','caribou'))return fur
        const j=Math.round(v*2.55),u=8*l+.42*j
        const f=(u-Math.round(u))**2+(v*2.55-j+.11*sin(l*27))**2
        if(is('jaguar','lynx'))return f<.112&&(!is('jaguar')||f>.03)?trim:fur
        return v>-.07&&f<.052?milk:fur
      }
      const body=patched?coat:fur
      // Gaits offset the hind pair, with separate hock and carpal flexion.
      for(const side of [-1,1])for(const front of [false,true]){
        const [step,dz]=gait(side,front), root=chest*(front?1:-1)
        const x=root+step+(front?2:-1)+side*3,y=w*.58*side
        const claw=reptile||shell
        const foot=[x+(monster&&claw&&front?12:0),claw?y*(is('cave_devourer')?3.1:2):y,dz+4]
        const thigh=hoof?w*.46:w*(bear?.59:.55),shin=hoof?3.1:w*(bear?.36:.29)
        const flex=dz*(front?.65:-.36)
        const knee=[root+step*.28+(front?-1:hoof?2:6)+flex,claw?foot[1]*1.14:y,hip*.55+dz*.42]
        const heel=[foot[0]+(front?0:hoof?-1:-5)-flex*.5,foot[1],hip*.26+dz*.72]
        const distal=horse?young?milk:'453034':is('red_fox','wild_boar','jungle_monkey')?dark:
          cow||is('gray_wolf','coyote','jaguar','lynx','moose','caribou')?milk:face
        const paw=hoof?'503a34':is('red_fox','wild_boar','jungle_monkey')?dark:distal
        chain([[root,y,z],knee],[thigh,hoof?thigh*.57:thigh*.69],is('sheep')?trim:cow||is('jaguar','lynx')?coat:fur)
        chain([knee,heel,foot],[hoof?4.6:thigh*.6,shin,shin*.8],distal)
        if(hoof){
          ball(x+.5,y,dz+5,4.4,4,3.3,distal)
          ball(x+2,y,dz+2.6,5,4.3,3.3,paw)
          ball(x+5,y,dz+2,2.4,3.5,2,'816653')
        }else{
          ball(foot[0]+2,foot[1],dz+3,bunny&&!front?14:7,shin+1,4,paw)
          if(monster||bear||reptile||is('jaguar','armadillo','badger'))for(let i=-1;i<=1;i++){
            const toe=[foot[0]+7,foot[1]+i*shin*.8,dz+3]
            limb(toe,[foot[0]+12+(monster?4:0),toe[1]+i*2,dz+1],2.5,.55,monster?milk:dark)
          }
        }
      }
      if(is('prism_guardian'))for(const side of [-1,1]){
        const [step,dz]=gait(-side,true), y=w*.67*side
        const foot=[step*.72,y,dz+4]
        chain([[0,y,z],[5+step*.24,y,hip*.54+dz*.4],foot],[w*.39,5,3.5],'ede6d4')
        ball(foot[0]+1,y,dz+3,6,4.6,4,'634478')
      }
      ball(0,0,z,len*.6,w*.96,w*.9,body)
      if(is('coyote'))ball(0,0,z+w*.73,len*.47,w*.58,w*.25,'715340')
      if(is('wild_ram')&&!young)ball(-chest-w*.91,0,z+w*.14,9,w*.78,w*.71,milk)
      ball(-chest,0,z,w*1.14,w,w,body)
      ball(chest,0,z,w*1.09,w,w*1.03,body)
      limb([chest,0,z],[HX-4,0,HZ],w*(horse?1.04:.87),headSize*(horse?.98:.78),cow?coat:fur)
      // Pelagens mais densas na cernelha e tufos na face. As pontas
      // são deslocadas entre fileiras para evitar riscos paralelos no perfil.
      if(bear||is('moose','caribou','wild_ram','mountain_goat','gray_wolf','coyote','arctic_fox')){
        const light=is('caribou')?trim:is('polar_bear','arctic_fox','mountain_goat')?milk:
          is('brown_bear')?'a26a42':is('coyote')?'674536':is('wild_ram')?'80543f':is('moose')?'482b24':fur
        const radius=w*(bear?1.11:1)
        ball(chest-3,0,z+w*.23,radius,radius*.94,radius,light)
        for(let q=0;q<12;q++){
          const angle=tau*q/12,y=cos(angle),h=sin(angle)
          const x=chest+(HX-chest)*.43
          const top=z+(HZ-z)*.44
          limb([x,y*w*.63,top+h*w*.67],[x-13,y*w*1.25,top+h*w*1.04-7],w*.26,.6,light)
        }
      }
      if(is('sheep','brown_bear','polar_bear','gray_wolf','mountain_goat')||shell){
        for(let i=0;i<7;i++)for(let j=-2;j<=2;j++){
          const x=(i-3)*len/7,y=sin(j*.67)*w*.86
          const h=z+cos(j*.67)*w*(.92+.08*cos(i+j*7))
          if(shell){
            const plate=burrow?i%2?'7a2136':fur:is('armadillo')?i%2?trim:fur:i%3?fur:trim
            if(is('armadillo')){
              ball(x,y,h,w*.31,w*.4,w*.4,plate)
              ball(x,y,h+6,w*.28,w*.29,w*.25,i%2?'784a42':'ca8b5e')
            }else ball(x,y,h,w*.42,w*.45,w*.42,plate)
            if(monster)limb([x,y,h+3],[x-13,y*1.18,h+8],7,.45,plate)
            if(is('field_maw','moss_eater')&&abs(j)<2){
              if(is('moss_eater')){
                ball(x,y,h+8,9,8,6,'658138')
                limb([x,y,h+7],[x-13,y*1.73,h-18],3,.7,'75842b')
                if(j===0){
                  limb([x,y,h+7],[x-5,y,h+18],1.7,.4,'83512c')
                  ball(x-4,y+4,h+17,5,4,2,'a69b37')
                }
              }else{
                for(let u of [-1,1])limb([x,y,h+6],[x+u*6-9,y+u*7,h+20+4*sin(x)],1.8,.4,u>0?'af731e':'f7ce63')
              }
              limb([x,y,h+6],[x-8,y+4*cos(i),h+17+5*sin(j+i)],2,.38,is('field_maw')?'efbe53':'9ab847')
            }
            if(is('rock_breaker')&&i>3&&abs(j)<2)crystal([x,y,h],[x-12,y*1.6,h+19+7*j],6,gold)
          }else if(is('sheep')){
            const dx=4*sin(5*i+2*j),dy=3*cos(3*i+j*6),dh=4*cos(3*i+j)
            const curl=w*(.36+.05*sin(4*i-2*j))
            ball(x+dx,y+dy,h+dh,curl,curl,curl,fur)
            if(abs(j)===2)ball(x-dx,y-dy,h-13-dh,curl,curl,curl,fur)
          }else{
            if(bear){
              ball(x,y,h-w*.28,w*.48,w*.38,w*.31,fur)
              continue
            }
            const tuft=[x+4*sin(i*5+j*7),y+3*cos(i+j),h+3*cos(i*2-j*4)]
            const drop=is('mountain_goat')?17:9
            limb(tuft,[x-10,y*1.31,h-drop+7*cos(i*4+j)],w*.35,.8,is('gray_wolf')&&j===0?dark:fur)
          }
        }
      }
      if(is('horse')){
        // Mechas com raízes sobre a crista do pescoço e pontas dos dois lados.
        for(let i=0;i<10;i++){
          const f=i/9,dx=HX-4-chest,dz=HZ-z
          const offset=(w*1.04*(1-f)+headSize*f)/Math.hypot(dx,dz)
          const x=chest+dx*f-dz*offset,h=z+dz*f+dx*offset
          const side=i%2?1:-1
          chain([[x,0,h-5],[x-3,side*6,h+1],[x-9-(fast?4:0),side*(young?8:15),h-(young?6:18)-3*sin(i)+(moving?3*sin(a-f*2):0)]],
            [5,4.5,.7],i%3?mane:young?'8f502d':'4f3741')
        }
        for(let side of [-1,1])limb([HX,side*3,HZ+12],[HX+14,side*6,HZ+2],4.6,.65,mane)
      }
      if(is('wild_boar','jungle_jaws','sun_lizard','cave_devourer'))for(let i=0;i<12;i++){
        const x=i*len/12-len/2
        limb([x,0,z+w*.76],[x-10,0,z+w+(young?3:9)+sin(i)*3],5,.4,is('wild_boar')?dark:trim)
      }
      if(is('wild_boar')&&!young)for(let i=0;i<8;i++)for(let j of [-1,1]){
        const x=chest-9*i,h=z+w*.95-i*1.2
        limb([x,j*8,h],[x-20,j*15,h+13-i],6,.6,i%3?fur:'ac7347')
      }
      if(is('sun_lizard','jungle_jaws','cave_devourer')){
        for(let i=0;i<8;i++)for(let side of [-1,1]){
          const x=(i-3.5)*len/8,h=z+w*.63
          if(is('cave_devourer'))limb([x,side*4,h+3],[x-4,side*w,z-6],3,.8,trim)
          else{
            const col=is('sun_lizard')?trim:i%2?'607d40':'455b2c'
            ball(x,side*w*.83,h-4,6,4,4,col)
            limb([x,side*w*.62,h],[x-11,side*w*.92,h+7],4,.4,col)
          }
        }
      }
      if(is('prism_guardian')){
        for(let side of [-1,1])for(let i=0;i<7;i++){
          const x=chest-i*8,c=i%2?'b386ff':trim
          crystal([x,side*12,z+7],[x-17,side*20,z+23+sin(i)*6],6,c)
          limb([HX-7-i*3,side*6,HZ-i*5],[HX-21-i*3,side*15,HZ-i*6+3],6,.45,i%2?'a462c5':milk)
        }
        crystal([chest+16,0,z+9],[chest+15,0,z-10],6,'de80d4')
      }
      if(cow&&!young)ball(-chest+7,0,z-w*.83,12,12,8,'eea895')
      for(let side of [-1,1]){
        const vent=side*w*.43
        if(is('jaguar','raccoon','badger','red_fox','arctic_fox','gray_wolf','lynx','coyote','deer','caribou','mountain_goat','marmot','squirrel','jungle_monkey')||bunny){
          const light=is('jaguar','lynx','raccoon','arctic_fox','mountain_goat','marmot','squirrel','arctic_hare')?milk:trim
          ball(HX+headSize*.34,side*headSize*.69,HZ-3,headSize*.65,headSize*.43,headSize*.51,light)
          limb([chest+4,side*w*.71,z],[chest+5,side*w*.32,z-w*.88],w*.4,2,light)
          limb([HX-4,vent,HZ-3],[chest+12,vent,z-w*(is('caribou')?.50:.87)],w*.36,2,light)
        }
        if(is('caribou','moose')&&!young){
          const tone=is('caribou')?trim:'482b24'
          for(let j=0;j<5;j++)limb([HX-11-j*3,side*9,HZ-(is('caribou')?6+j*1.3:10+j*5)],[HX-15-j*4,side*15,HZ-(is('caribou')?17-6*lean+j*2:32+j*5)],6,1,tone)
        }
        if(is('mountain_goat','moose')&&!young)limb([nose,side*3,nz-2],[nose-3,side*3,nz-16],4,1,is('moose')?fur:milk)
        if(is('wild_boar','field_maw','cave_devourer','jungle_jaws')&&!young){
          chain([[nose,side*headSize*.65,nz-6],[nose+8,side*headSize*.81,nz-2],[nose+6,side*headSize*.89,nz+9]],[3,2.2,.4],milk)
        }
        if(!young&&['stag','goat','bovine'].includes(family)){
          const h=deer?36:cow?6:20,antler=is('deer','caribou')?'78472d':is('golden_deer')?'f9be46':trim
          const base=[HX-4,vent,HZ+7]
          const tip=[HX-18,side*(13+h*.48),HZ+h+7]
          if(cow){
            chain([base,[HX,side*17,HZ+16],[HX+4,side*20,HZ+24]],[4.5,3,.6],'e9c598')
          }else if(is('wild_ram')){
            let last=base
            for(let k=0;k<=15;k++){
              const r=15-.64*k, th=k*.44
              const end=[HX-7+cos(th)*r,side*(18+k*.57),HZ+9+sin(th)*r]
              limb(last,end,6.4-.32*k,6.1-.32*k,k%3===0?'a48363':'d2ae80')
              last=end
            }
          }else if(is('prism_guardian')){
            crystal(base,tip,5,'e1bcff')
            crystal(base,[HX+7,side*21,HZ+32],4)
          }else if(deer){
            const palm=[HX-12,side*23,HZ+22]
            chain([base,palm,tip],[3.8,is('moose')?8:3,.8],antler)
            if(is('moose')){
              ball(HX-9,side*24,HZ+26,15,8,10,antler)
              limb([HX+7,side*14,HZ+18],[HX-19,side*33,HZ+32],5,5,antler)
            }
            const n=is('moose','caribou')?5:3
            for(let i=0;i<n;i++){
              const u=i/(n-1)
              const twig=[HX+10-34*u,side*(18+21*u),HZ+28+10*u]
              chain([palm,twig,[twig[0]+5,twig[1]+side*3,twig[2]+7+4*sin(i)]],[is('moose')?6:3,2,.6],antler)
            }
          }else chain([base,[HX-4,side*14,HZ+h*.76+6],tip],[4,2.7,.5],antler)
        }
        if(!reptile&&!monster){
          const base=[HX-5,side*headSize*.53,HZ+headSize*.48]
          const tip=[HX-9+sin(a)*2,side*(headSize*.75+(is('sheep','cattle')?15:3)),HZ+headSize*.6+(cow?-.25:1)*ear*(young?.69:1)]
          if(cow||is('sheep')){
            base[0]=HX+2;tip[0]=HX+4;tip[1]=side*(headSize+ear*1.85);tip[2]=HZ+2
          }
          // Raiz parada, pontas com atraso. As orelhas do láparo se separam no salto.
          if(moving||alert){
            tip[0]+=(alert?4:fast?-4:0)+sin(a+side*.7)*2
            tip[1]+=side*(bunny?young?7:4:1.6)*(.8+.2*cos(a))
            tip[2]+=(bunny?4:0)+sin(a+side*.9)*(fast?3:1.5)
          }
          const mid=base.map((v,i)=>(v+tip[i])*.5)
          if(bear||is('jaguar','jungle_monkey','marmot','tapir')){
            mid[1]*=1.16
            mid[2]+=bear?4:2
            limb(base,mid,4,4,fur)
            ball(...mid,6,6,7,is('tapir')?milk:fur)
            ball(mid[0]+3,mid[1],mid[2],3,3,4,is('jungle_monkey')?trim:dark)
          }else{
            chain([base,mid,tip],[4,bunny||cow?6:4.5,.65],face)
            limb([mid[0]+3,mid[1],mid[2]],[tip[0]+1,tip[1],tip[2]-2],2.6,.7,bunny||horse?'cb8476':dark)
            if(is('lynx','squirrel'))limb(tip,[tip[0]-3,tip[1],tip[2]+6],1.8,.4,dark)
          }
        }
      }
      const whiteFace=(x,y,h)=>abs(y)<(x>HX+7?horse?2.1:5:horse?3.8:8)&&h>HZ-(x-HX)*(horse?.95:.47)?milk:face
      const skin=horse||cow?whiteFace:is('jungle_monkey')?trim:face
      ball(HX,0,HZ,headSize,headSize,headSize*1.06,skin)
      limb([HX+3,0,HZ],[nose,0,nz],headSize*.82,headSize*.57,skin)
      if(bear){
        ball(nose-3,0,nz+1,10,12,8,is('polar_bear')?'ede2cd':'dda468')
      }
      const snout=is('wild_boar','cattle')?'df9881':horse?'684039':reptile||shell?fur:dark
      ball(nose+headSize*.33,0,nz,headSize*.43,headSize*.57,headSize*.38,snout)
      if(is('tapir'))chain([[nose-6,0,nz+4],[nose+6,0,nz],[nose+10,0,nz-10],[nose+9,0,nz-20+8*lean]],[10,8,6,4],trim)
      if(is('prism_guardian'))ball(chest+5,0,z-w*.31,w*1.08,w*.94,w*.84,'efe7ce')
      if(is('moss_eater')){
        for(let i=-6;i<=6;i++){
          const tip=13+9*sin(i*11)+4*cos(i*2)
          const moss=i%2?'677628':'899943'
          for(let side of [-1,1]){
            const x=i*len*.077
            chain([[x,side*w*.82,z+w*.46],[x-2,side*w*1.05,z],[x-4,side*w*.98,z-tip]],[4.7,4,1],moss)
          }
          limb([HX+6,i*2,HZ-5],[HX+4+sin(a)*3,i*2.2,HZ-15-tip*.55],4.2,.55,moss)
        }
      }
      if(is('rock_breaker')){
        limb([HX+7,0,HZ+4],[nose+20,0,nz-9-strike*5],headSize*.88,1,'ad8156')
        limb([HX+8,0,HZ-6],[nose+15,0,nz-13-strike*4],headSize*.72,1,'664738')
        for(let side of [-1,1])for(let i=0;i<3;i++)
          crystal([HX-i*8,side*7,HZ+11],[HX+4-i*8,side*(9+i*4),HZ+27+4*i],6,gold)
      }
      if(is('sheep'))for(let i=-2;i<=2;i++)ball(HX+1,i*5,HZ+headSize*.95-abs(i)*2,9,6,6,fur)
      if(is('badger'))chain([[HX-6,0,HZ+headSize],[HX+6,0,HZ+headSize],[nose,0,nz+7]],[5,5,3],milk)
      if(is('raccoon'))limb([HX,0,HZ+headSize*.9],[nose,0,nz+3],4,2,milk)
      for(let side of [-1,1]){
        if(is('raccoon','badger')){
          limb([HX-1,side*headSize*.74,HZ+9],[HX+7,side*headSize*.68,HZ+4],5,6,milk)
          const mask=is('raccoon')
          if(mask){
            limb([HX+headSize*.54,side*headSize*.99,HZ+6],[HX+headSize*1.18,side*headSize*.4,HZ+5],5.1,4,'25212b')
            eye(HX+headSize*1.02,side*headSize*.81,HZ+5.4,2.2,'151521')
          }
          limb([HX-3,side*headSize*.8,HZ+(mask?4:10)],[HX+headSize*.94,side*headSize*.57,HZ+1],mask?6:4,5,'231f27')
          if(!mask)limb([HX+headSize*.82,side*7,HZ+4],[nose,side*5,nz+3],4,2,'231f27')
        }
        if(is('lynx','jaguar','gray_wolf','coyote')){
          limb([HX+4,side*headSize*.72,HZ-3],[HX-8,side*headSize*1.42,HZ-10],6,.7,milk)
          limb([HX+3,side*headSize*.79,HZ+6],[HX+10,side*headSize*.54,HZ+4],3.2,1.5,dark)
        }
        if(!blind)eye(HX+headSize*.73,side*headSize*.81,HZ+headSize*.21,max(2,headSize*.2),monster?gold:dark)
        if(is('wild_boar','cattle','horse'))ball(nose+headSize*.61,side*headSize*.38,nz+1,1.9,1.7,2,dark)
        if(is('blind_salamander'))for(let i=0;i<3;i++){
          const tip=[HX-17,side*(18+6*i),HZ+18-8*i]
          limb([HX-3,side*10,HZ],tip,3,1,trim)
          for(let j=0;j<3;j++)limb([tip[0]+j*3,tip[1]-side*j*2,tip[2]-j*2],
            [tip[0]+j*3,tip[1]+side*5,tip[2]-j*2+4],1.3,.4,trim)
        }
        if(monster&&!is('crimson_burrower','rock_breaker')){
          const gap=is('jungle_jaws','cave_devourer')?10:5
          const jaw=nz-6
          ball(nose+4,0,jaw-2,9,headSize*.65,gap*.75,'601d2b')
          limb([HX,side*headSize*.55,HZ-5],[nose+5,side*headSize*.5,jaw],6,4,'461d2b')
          limb([HX-2,side*headSize*.5,HZ-8],[nose+4,side*headSize*.45,jaw-gap-strike*7],5,3,fur)
          for(let i=0;i<6;i++){
            const u=i/5,y=side*headSize*(.84-.13*u)
            limb([HX+u*muzzle+3,y,HZ-3-4*u],[HX+u*muzzle+5,y,HZ-9-4*u-i%2*3],2.2,.38,milk)
            if(gap===10)limb([nose+4,side*(i*2),nz-1],[nose+6,side*(i*2),nz-8],1.7,.4,milk)
          }
        }
        if(burrow){
          const claw=[HX+8,side*35,HZ-4]
          limb([chest,side*18,z],claw,6,11,fur)
          for(let i of [-1,1])chain([claw,[HX+24,side*(34+i*11),HZ-6],[HX+42,side*(30+i*4),HZ-8]],[9,6,.5],trim)
          limb([HX+7,side*9,HZ+9],[HX+19,side*15,HZ+24],2.7,.3,dark)
        }
      }
      const tail=is('squirrel')?58:is('raccoon','red_fox','arctic_fox','gray_wolf','coyote')?57:
        is('horse','cattle','jaguar','jungle_monkey')||reptile||shell?hip*1.1+(reptile?55:shell?13:0):12
      const tailScale=shape.tail??1,length=tail*(young?.6:1)*tailScale
      const tailRoot=cow||bunny?-chest-w*1.09:-len*.54
      let prev=[tailRoot,0,z+6]
      if(bunny)ball(tailRoot-3,0,z+11,10,10,11,milk)
      for(let j=1;j<=12;j++){
        const f=j/12, swing=sin(a-f*2)
        const x=is('jungle_monkey')?-length*(.66*f+.33*sin(5.3*f)+.35*sin(PI*f)):is('squirrel')?-(sin(f*PI)*33+f*12)*tailScale:hoof?-16*tailScale*sin(f*1.85):-length*f
        const h=is('squirrel')?length*f:is('jungle_monkey')?length*(.41-.41*cos(f*5.3)):hoof?-length*.8*f:
          is('jaguar')?-sin(f*4)*12:-hip*(bunny?.04:.48)*sin(f*2)
        const trail=fast?(horse?17:6):0
        const flick=moving?sin(a-f*2.5)*(fast?6:3):0
        const end=[tailRoot+(cow?x*.43:x)-trail*f,swing*9*f,z+6+h+(bunny?f*4:0)+f*(flick+trail*.46)]
        let r=is('squirrel','red_fox','arctic_fox','raccoon','gray_wolf','coyote')?6+6*sin(f*PI):
          horse?5:reptile||shell?13*(1-f)+1:bunny?7:3
        if(is('armadillo'))r*=.66
        if(is('squirrel'))r*=1.72
        if(is('jungle_monkey'))r=4.5
        if(is('raccoon'))r*=1.25
        const tint=is('coyote')&&j>8?dark:is('jaguar','raccoon')&&j%4<2?trim:horse?mane:bunny||is('red_fox','cattle')&&j>9?milk:fur
        limb(prev,end,r,r*.92,is('armadillo','sun_lizard')&&j%2?trim:tint)
        if(is('jungle_jaws')&&j<10)limb(end,[end[0]-9,end[1],end[2]+r*1.66],4,.5,trim)
        if(cow&&j>9)ball(...end,4.5,4.5,5,milk)
        if(horse&&j%2===0)for(let side of [-1,1])
          limb([prev[0],prev[1]+side*3,prev[2]],[end[0]-4,end[1]+side*6,end[2]-9],3,.5,mane)
        if(is('prism_guardian'))crystal(prev,[end[0]-f*49,end[1]+sin(j)*8,end[2]-f*15],7,j%2?trim:'ad6ed6')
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
    for(const [x,y,d,w,h,r,col,axis,skew,sy,dx,dy] of parts){
      const u=x+ox,v=y+oy
      for(let j=Math.ceil(v-h);j<=v+h;j++){
        for(let i=Math.ceil(u-w);i<=u+w;i++){
          const l=(i-u)/w,b=(j-v-skew*l)/sy,q=1-l*l-b*b
          if(q<0)continue
          const m=sqrt(q),dz=m*r+dx*l+dy*b,z=d+dz,k=j*width+i
          if(z<=depth[k])continue
          depth[k]=z
          const nz=m/r,ny=(b-dy*nz)/sy,nx=(l-skew*ny-dx*nz)/w
          let light=(.48*nz-.44*nx-.74*ny)/sqrt(nx*nx+ny*ny+nz*nz)
          if(axis){
            const along=l*axis[0]+b*axis[1]+m*axis[2]
            light=(light-along*(.48*axis[2]-.44*axis[0]-.74*axis[1]))/sqrt(max(.2,1-along*along))
          }
          const pigment=typeof col==='function'?col(i-u,j-v,dz):col
          pixels[k]=shade(pigment,hurt?4:light<-.18?1:light<.15?2:light<.56?3:light<.935?4:5)
        }
      }
    }
    // Filete escuro no plano de trás separa as patas e outros volumes
    // sobrepostos. As cores internas mantêm o tom do material.
    for(let i=width;i<pixels.length-width;i++){
      const near=max(depth[i-1],depth[i+1],depth[i-width],depth[i+width])
      if(depth[i]===-Infinity){
        if(near>-Infinity)pixels[i]=shade(dark,3)
      }else if(near-depth[i]>5.5){
        pixels[i]=0xff000000|((pixels[i]>>>1)&0x7f7f7f)+((pixels[i]>>>2)&0x3f3f3f)
      }
    }
    return {width,height,ox,oy,pixels,sockets,bones}
  }
  function units(s,young){
    const base=frame(s,young,'idle',1,0,8,1)
    return 98*s.visual_scale*(young?(s.mountable?.68:.59):1)/(base.height-6)
  }
  return {frame,units}
})()
if(typeof module!=='undefined')module.exports=Fauna
