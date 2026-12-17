// Original legacy body cells, in 512 x 448 coordinates. Clip at the sleeve
// seams so the far arm can pass behind the torso and the near arm over it.
const {createCanvas,loadImage,Path2D}=require('@napi-rs/canvas')
const fs=require('node:fs')
const bodies={
 ready:[20,[241,147],[298,161],
  'M220 0H450V171H316L293 193L278 211L280 227L291 236L317 261L339 281L390 306V448H0V267L183 260L198 251L216 217L223 176L236 154L246 130L262 119Z'],
 drive:[19,[259,151],[307,167],
  'M271 0H490V191H320L306 202L285 216L286 236L301 241L336 264L400 276V448H0V214H224L245 165L258 144L269 135L288 124Z'],
 leap:[15,[269,160],[316,172],
  'M286 103L342 103L352 124L361 146L352 197L450 253V448H0V212H245L255 175L269 156L283 145L298 133Z'],
 low:[8,[254,244],[343,251],
  'M276 120H369L366 215L360 238L344 260L337 267L303 295L388 307L404 327V448H182L182 366L190 342L211 310L230 287L239 264L255 243L269 222L289 209Z']
}
const ink='#100f17'
function paint(c,d,color,line=0){
 const p=new Path2D(d)
 c.fillStyle=color;c.fill(p)
 if(line){c.strokeStyle=ink;c.lineWidth=line;c.stroke(p)}
}
function limb(c,a,b,fore){
 const dx=b[0]-a[0],dy=b[1]-a[1],len=Math.hypot(dx,dy)
 c.save();c.translate(...a);c.rotate(Math.atan2(dy,dx));c.scale(len/60,1)
 if(fore){
  paint(c,'M-9 -9 Q0 -20 23 -16 L57 -11 L60 11 L22 15 Q-9 18 -9 -9Z','#222229',3)
  paint(c,'M0 -9 Q8 -17 27 -13 L52 -9 L52 8 L23 11 Q-2 12 0 -9Z','#34323d',2)
  paint(c,'M1 -6 Q18 3 50 3 L51 8 L18 10 Q3 11 1 -6','#241d32')
  paint(c,'M3 -8 Q11 -16 38 -10 Q13 -11 3 -5','#625f69')
  paint(c,'M47 -11 L54 -10 L55 10 L48 11Z','#191820',1.5)
 }else{
  paint(c,'M-6 -15 Q19 -24 47 -13 Q72 -14 69 4 Q65 19 45 14 Q8 23 -6 15Z','#212126',3)
  paint(c,'M7 -14 Q34 -19 53 -10 L43 -3 L22 -1Z','#34363c')
  paint(c,'M23 -18 L37 -16 L34 16 L23 17Z','#33302f',2)
  paint(c,'M-20 -6 Q-17 -24 7 -21 L26 -15 L26 15 Q-4 27 -17 11Z','#36353c',3)
  paint(c,'M-17 -6 Q-11 -27 21 -15 Q-5 -19 -17 -2','#696770')
  paint(c,'M-17 2 Q-2 14 23 6 L24 14 Q-12 25 -17 2','#24242c')
  paint(c,'M-10 -9 L-4 -9 L-1 -2 L5 -2 L2 -9 L8 -9 L15 8 L9 8 L6 2 H1 L4 8 H-2Z',ink)
 }
 c.restore()
}
function arm(c,shoulder,[x,y,u,v],far){
 c.save()
 if(far)c.filter='brightness(80%)'
 limb(c,shoulder,[x,y],false)
 limb(c,[x,y],[u,v],true)
 c.translate(u,v);c.rotate(Math.atan2(v-y,u-x))
 paint(c,'M-5 -11 L10 -16 Q17 -17 20 -12 L24 1 L21 10 L12 15 L-5 11Z','#30203c',3)
 paint(c,'M-3 -9 L11 -14 L17 -12 L7 -10 L2 -2 L-3 -1Z','#493453')
 paint(c,'M-4 6 L4 4 L19 -3 L21 6 L12 13 L-3 10Z','#20152b')
 paint(c,'M12 -11 L21 -8 L13 -8Z M14 -5 L23 -2 L14 -2Z M14 1 L22 4 L14 4Z',ink)
 paint(c,'M1 6 Q9 -4 15 2 L10 8 L4 10Z','#392643',1.7)
 c.restore()
}
// Each row records body, camera-side elbow and wrist, then far elbow and wrist.
const poses=[
 ['ready',[210,197,264,184],[332,206,303,166]],
 ['ready',[192,188,237,196],[337,192,348,146]],
 ['drive',[231,202,281,191],[364,159,411,151]],
 ['drive',[239,198,294,174],[369,165,428,161]],
 ['ready',[214,199,265,181],[349,181,386,152]],
 ['ready',[189,190,224,214],[339,197,317,153]],
 ['ready',[241,203,297,185],[329,210,307,171]],
 ['drive',[317,179,377,166],[346,211,315,200]],
 ['drive',[321,175,389,164],[345,211,305,193]],
 ['drive',[317,167,381,150],[345,212,307,192]],
 ['ready',[284,190,335,160],[330,208,302,174]],
 ['ready',[190,176,203,121],[338,191,327,150]],
 ['ready',[207,111,262,86],[340,158,326,110]],
 ['drive',[291,107,348,111],[350,145,375,109]],
 ['drive',[319,182,371,216],[344,204,366,237]],
 ['drive',[305,197,345,245],[344,207,358,263]],
 ['drive',[286,207,327,251],[349,207,356,250]],
 ['drive',[225,199,274,222],[345,213,329,184]],
 ['leap',[226,117,263,78],[364,159,394,195]],
 ['leap',[287,104,339,91],[362,196,339,229]],
 ['leap',[323,158,372,194],[346,219,307,220]],
 ['leap',[312,203,355,251],[353,216,345,262]],
 ['low',[226,299,264,346],[384,292,371,338]],
 ['ready',[194,189,176,231],[334,209,351,246]]
]
// A combat cel has one silhouette and no effects. Reject detached remnants
// from legacy art before packing. Ignore tiny flecks at antialiased edges.
function checkSilhouette(c,index){
 const {data}=c.getImageData(index%4*512,Math.floor(index/4)*448,512,448)
 let bodies=0
 for(let k=3;k<data.length;k+=4){
  if(data[k]<=64)continue
  const stack=[k]
  let pixels=0
  while(stack.length){
   const p=stack.pop()
   if(!(data[p]>64))continue
   data[p]=0
   pixels++
   const x=(p>>2)%512
   if(x===0||x===511||p<2048||p>=data.length-2048)throw Error('Clipped combat cell '+index)
   stack.push(p+4,p-4,p-2048,p+2048)
  }
  if(pixels>5)bodies++
 }
 if(bodies!==1)throw Error('Expected a single silhouette in combat cell '+index)
}
module.exports=async function(dir){
 const src=await loadImage(dir+'../legacy.png')
 const sheet=createCanvas(512*4,448*6),c=sheet.getContext('2d')
 c.lineJoin='round'
 poses.forEach(([name,near,far],i)=>{
  const [id,s1,s2,mask]=bodies[name]
  c.save();c.translate(i%4*512,Math.floor(i/4)*448)
  arm(c,s2,far,true)
  c.save();c.clip(new Path2D(mask))
  c.drawImage(src,id%8*512,Math.floor(id/8)*448,512,448,0,0,512,448)
  c.restore()
  arm(c,s1,near,false)
  c.restore()
  checkSilhouette(c,i)
 })
 fs.writeFileSync(dir+'combat.png',sheet.toBuffer('image/png'))
}
module.exports.poses=poses
