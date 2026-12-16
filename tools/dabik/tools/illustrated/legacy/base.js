const {createCanvas,loadImage,Path2D}=require('@napi-rs/canvas')
const fs=require('node:fs')
process.chdir(__dirname)
const out='../../../docs/dabik/legacy-polish/',dir=out+'base/'
fs.mkdirSync(dir,{recursive:true})
const maps=JSON.parse(fs.readFileSync(out+'layers/landmarks.json'))
function shape(c,d,colour){
 const p=new Path2D(d)
 if(!colour){c.save();c.globalCompositeOperation='destination-out';c.fillStyle='#000';c.fill(p);c.restore();return}
 c.fillStyle=colour;c.fill(p)
}
function hand(c,x,y,angle=0,size=1){
 c.save();c.translate(x,y);c.rotate(angle);c.scale(size,size)
 shape(c,'M-5 -4 Q-1 -7 4 -4 L6 0 L5 5 L1 7 L-4 5 L-6 1Z','#100e18')
 shape(c,'M-4 -3 Q-1 -5 3 -3 L4 0 L3 4 L0 5 L-4 3Z','#33213e')
 shape(c,'M-4 -2 Q0 -5 3 -2 L2 -1 L-4 0Z','#493252')
 shape(c,'M-4 1 L-2 3 L-2 1 L0 4 L1 1 L2 5 L0 6 L-4 4Z','#1b1223')
 c.restore()
}
function side(c,i){
 const [x,y]=maps.side[2][i]
 if(i>=14&&i<=17){
  shape(c,'M91 68 L96 69 L101 73 L122 79 L120 98 L101 97 L91 81Z')
  shape(c,'M81 53 L85 56 L89 73 L92 84 L87 84 L83 69Z','#25262d')
  hand(c,84,66,1,.87)
  return
 }
 shape(c,`M0 ${y-27} H${x-22} L${x-1} ${y-5} L${x+2} ${y+2} L${x-3} ${y+4} H0Z`)
 if(i===2||i===10)shape(c,`M30 78 L${x-6} 84 L${x-3} 91 L30 93Z`)
 if(i>=12)shape(c,`M20 ${y-24} H${x+1} L${x+1} ${y} H20Z`)
 hand(c,x+4,y+1,.18)
 if(i>=12 && i<=13 || i===22 || i===23)hand(c,120,y-1,1,.9)
}
function guard(c,i){
 if(i===9){
  shape(c,'M0 64 H55 L57 80 L54 87 H0Z')
  shape(c,'M89 67 L103 68 L112 87 L92 83 L87 73Z')
  shape(c,'M85 66 L90 70 L93 80 L88 78Z','#26262d')
  hand(c,61,83,.18,0.92);hand(c,86,63,1,0.92)
  return
 }
 const t=i*Math.PI/4
 c.save();c.translate(6*Math.sin(t+.4)/3.2,(2.5+2.5*Math.cos(t)+2.5*Math.sin(t+.7))/3.2)
 shape(c,'M88 69 L107 69 L113 86 L90 84 L86 75Z')
 shape(c,'M55 71 L68 71 L65 77 L62 81 L56 83Z')
 shape(c,'M72 66 L85 69 L84 78 L68 81 L61 83 L67 76Z','#12111a')
 shape(c,'M70 70 L80 72 L82 76 L68 79 L65 81Z','#2c2931')
 shape(c,'M67 78 L77 77 L77 80 L63 82Z','#1d1d24')
 shape(c,'M83 57 L90 60 L88 65 L82 64Z','#26262b')
 hand(c,88,64,-1,0.93);hand(c,79,67,1.1,0.96)
 c.restore()
}
function walk(c,i,rear){
 if(i>3){c.translate(160,0);c.scale(-1,1)}
 i%=4
 const [x,y]=maps[rear?'rear':'front'][2][i]
 shape(c,`M0 58 H${x-5} L${x-3} ${y-7} L${x+2} ${y+6} L${x-3} 110 H0Z`)
 hand(c,x+4,y+1,.15,.92)
 if(!rear && i===0){
  shape(c,'M116 63 H160 V113 H109 L113 93Z');hand(c,108,98,-.15,.93)
 }else if(!rear){
  if(i===2){shape(c,'M100 61 L118 69 L115 87 L105 80 L98 71Z');hand(c,88,62,1,.93)}
  else{shape(c,'M100 80 L125 88 L125 104 L104 99 L98 86Z');hand(c,94,79,1,.94)}
 }
}
function depth(c,i){
 const [x,y]=maps.city[2][i]
 shape(c,`M0 ${y-24} H${x-4} L${x} ${y-8} L${x+1} ${y+5} H0Z`)
 hand(c,x+4,y+1,0,.92)
 if(i>=40){
  const [a,b]=maps.city[2][i].slice(4)
  shape(c,`M${a-4} ${b+3} H150 V${b+24} H${a-9}Z`)
  hand(c,a,b-3,.2,.94)
 }else if(i<36){
  const [a,b]=maps.city[2][i].slice(4)
  shape(c,['M92 110 L99 109 L116 115 L116 127 L105 126 L94 119Z','M91 91 L97 91 L111 101 L111 108 L102 107 L92 101Z','M88 97 L93 98 L109 111 L91 108Z','M93 112 L100 112 L118 129 L96 123Z'][i-32])
  shape(c,`M${a-6} ${b-15} l5 1 l7 17 l-5 0Z`,'#302e35')
  hand(c,a-2,b-4,1,.9)
 }
}
async function build(){
 fs.copyFileSync('../../../docs/dabik/city-final/unarmed.png',dir+'idle.png')
 for(const [name,file,ids] of [['side','dabik',Array.from({length:24},(_,i)=>i)],['front','dabik-front',[0,1,2,3,4,5,6,7]],['rear','dabik-rear',[0,1,2,3,4,5,6,7]],['city','dabik-city',Array.from({length:16},(_,i)=>32+i)],['guard','guard',Array.from({length:10},(_,i)=>i)]]){
  const img=await loadImage(name==='guard'?out+'guard.png':'../../../art/'+file+'.png')
  const w=name==='guard'?512:320,h=name==='guard'?448:384,cols=name==='guard'?4:name==='side'?6:8
  const canvas=createCanvas(cols*w,Math.ceil(ids.length/cols)*h),dest=canvas.getContext('2d')
  for(const [n,i] of ids.entries()){
   const cel=createCanvas(w,h),c=cel.getContext('2d')
   c.drawImage(img,(i%cols)*w,Math.floor(i/cols)*h,w,h,0,0,w,h)
   c.scale(w/160,w/160)
   if(name==='guard')guard(c,i)
   else if(name==='side')side(c,i)
   else if(name==='city')depth(c,i)
   else walk(c,i,name==='rear')
   dest.drawImage(cel,(n%cols)*w,Math.floor(n/cols)*h)
  }
  fs.writeFileSync(dir+name+'.png',canvas.toBuffer('image/png'))
 }
}
build().then(()=>require("./base_combat")(dir)).then(()=>require("./base_library")(dir))
