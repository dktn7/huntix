// Export per-cell, transparent equipment layers. Coordinates use the raw
// sheet, before SpriteFrames margins or horizontal runtime reflection.
const {createCanvas,Path2D,loadImage}=require('@napi-rs/canvas')
const fs=require('node:fs')
const assert=require('node:assert/strict')
const run=require('./depth_run')
const {poses}=require('./base_combat')
const lead=[[232,205,42],[247,178,-27],[240,161,-30],[229,197,42],[218,207,51],[252,161,-29],
 [244,203,42],[235,199,45],[249,156,-31],[244,202,42],[243,154,-27],[254,156,-29]]
const reach=[[-140,39],[-135,15],[-130,-26],[-135,-22],[-140,-15],
 [-132,25],[-55,40],[-40,80],[-32,75],[-38,65],[-45,65],
 [-125,10],[-43,-31],[-53,-22],[10,46],[27,61],[42,70],[-135,34],
 [-104,20],[-48,50],[5,60],[24,68],[144,40],[210,-42]]
function grips(name,i,maps){
 if(name==='combat')return poses[i].slice(1).map(([x,y,u,v],j)=>{
  const a=Math.atan2(v-y,u-x)
  return [u+9*Math.cos(a),v+9*Math.sin(a),reach[i][j]]
 })
 if(name==='guard'){
  if(i===9)return [[195,266,210],[275,202,41]]
  const t=i*Math.PI/4,dx=6*Math.sin(t+.4),dy=2.5+2.5*Math.cos(t)+2.5*Math.sin(t+.7)
  return [[253+dx,214+dy,145],[282+dx,205+dy,36]]
 }
 if(name==='idle')return [
  [[115,212,212],[207,212,-32]],[[124,212,206],[204,212,-42]],[[111,212,212],[209,212,-32]]
 ][Math.floor(i/8)]
 if(name==='front'||name==='rear'){
  const [[x,y],[u,v]]=run[name][i%4]
  const p=[[x,y,215],[u,v,i%4===0?-35:40]]
  if(name==='rear')p.pop() // far hand is tucked behind the elbow
  return i>=4?p.map(([x,y,a])=>[320-x,y,180-a]):p
 }
 if(name==='side'&&i>=14&&i<=17)return [[168,132,39]]
 const [x,y,,,a,b]=maps[name][2][name==='side'?i:i+32]
 const p=[[2*x+8,2*y+2,211]]
 if(name==='side'){
  if(i<12)p.push(lead[i])
  if([12,13,22,23].includes(i))p.push([240,2*y-2,-38])
 }else if(i>=8)p.push([2*a,2*b-6,i===8||i===12?105:63])
 else if(i<4)p.push([2*a-4,2*b-8,41])
 return p
}
function blade(c,frost,scale){
 function draw(path,color,stroke=0){
  const p=new Path2D(path)
  c.fillStyle=color;c.fill(p)
  if(stroke){c.strokeStyle='#0e0c17';c.lineWidth=stroke;c.stroke(p)}
 }
 c.scale(scale,scale)
 c.lineJoin='round'
 const edge=frost?'#befaff':'#e2e0d9',metal=frost?'#4f9ed2':'#83838e'
 draw('M-21 -4H21V4H-21Z','#413e46',2)
 draw('M-19 -3L-15 3M-12 -3L-8 3M9 -3L13 3','#171420',1.5)
 draw('M-25 0L-21 -6L-16 -4V4L-21 6Z',metal,2)
 draw(frost?'M15 -6 L33 -9 L28 -5 L50 -8 L44 -4 L74 -1 L49 6 L21 7Z':
  'M15 -5 Q48 0 70 -16 Q58 2 30 7 L19 10Z',metal,2.6)
 draw(frost?'M20 0 L64 0 L46 4 L21 6Z':'M21 3 Q44 1 64 -11 Q53 2 24 7Z',edge)
 draw('M12 -14 Q24 -8 22 0 Q24 8 12 14 L16 4 L16 -4Z',metal,2.2)
 draw('M16 -6 L21 0 L16 6 L13 0Z',frost?'#99ffff':'#8854ad',1.4)
 // A closed, articulated grip obscures the middle of the hilt.
 draw('M-10 -8 L-5 -12 L7 -10 L11 -6 L10 7 L6 11 L-8 10 L-11 4Z','#32213f',2.3)
 draw('M-9 0 L-6 6 L8 5 L7 9 L-6 9Z','#1b1326')
 draw('M-6 -8 L-3 -9 L-2 2 L-5 4Z M-1 -9 L2 -9 L3 2 L0 3Z M4 -8 L7 -7 L8 1 L5 3Z','#513659')
 draw('M-10 -4 Q-9 -12 2 -11 L8 -7 L4 -4 L-3 -6 L-7 -1Z','#41294e',1.6)
}
module.exports=async function generate(dir,maps){
 const anchors={}
 for(const [name,count] of Object.entries({idle:24,front:8,rear:8,side:24,city:16,guard:10,combat:24})){
  const src=await loadImage(dir+name+'.png')
  const big=name==='guard'||name==='combat',w=big?512:320,h=big?448:384,cols=src.width/w
  const cells=Array.from({length:count},(_,i)=>grips(name,i,maps))
  anchors[name]={w,h,cols,cells}
  const canvas=createCanvas(src.width,src.height),c=canvas.getContext('2d')
  c.drawImage(src,0,0)
  const pixels=c.getImageData(0,0,src.width,src.height).data
  for(const type of ['steel','frost']){
   c.clearRect(0,0,src.width,src.height)
   cells.forEach((points,i)=>{
    const left=i%cols*w,top=Math.floor(i/cols)*h
    for(const [x,y,deg] of points){
     const a=deg*Math.PI/180,s=big?1.28:.95
     assert(pixels[((top+Math.round(y))*src.width+left+Math.round(x))*4+3]>100,`${name} ${i} detached grip`)
     const len=Math.min(s*75,(w-x-6)/Math.max(.01,Math.cos(a)),(y-6)/Math.max(.01,-Math.sin(a)))
     c.save();c.translate(left+x,top+y);c.rotate(a)
     c.scale(len/(s*75),1)
     blade(c,type==='frost',s)
     c.restore()
    }
   })
   // A transparent border prevents a tip leaking into the next pose.
   const data=c.getImageData(0,0,src.width,src.height).data
   for(let y=0;y<src.height;y++){
    const step=y%h===0||y%h===h-1?1:w
    for(let x=0;x<src.width;x+=step){
     const p=4*(y*src.width+x)+3
     assert(!data[p] && !data[p+4*(step-1)],type+' border in '+name+' at '+x+','+y)
    }
   }
   fs.mkdirSync(dir+type,{recursive:true})
   fs.writeFileSync(dir+type+'/'+name+'.png',canvas.toBuffer('image/png'))
  }
 }
 fs.writeFileSync(dir+'grips.json',JSON.stringify(anchors,null,1)+'\n')
}
module.exports.lead=lead
