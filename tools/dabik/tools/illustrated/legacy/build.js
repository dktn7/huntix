const {createCanvas,loadImage,Path2D}=require('@napi-rs/canvas')
const fs=require('node:fs'), assert=require('node:assert/strict')
process.chdir(__dirname)
const W=512,H=448, ground=420
const ctx=(w,h)=>createCanvas(w,h).getContext('2d')
const atlas=ctx(8*W,9*H)
const out='../../../docs/dabik/legacy-polish/'
const input={}, cels=[]
async function read(name){
 const im=await loadImage('source/dabik-'+name+'_202604250050.jpeg')
 const c=ctx(im.width,im.height)
 c.drawImage(im,0,0)
 const image=c.getImageData(0,0,im.width,im.height),p=image.data
 for(let k=0;k<p.length;k+=4){
  const spill=p[k+1]-Math.max(p[k],p[k+2])
  p[k+3]=Math.max(0,Math.min(255,(161-spill)*1.85))
  p[k+1]=Math.min(p[k+1],Math.max(p[k],p[k+2])+3)
 }
 c.putImageData(image,0,0)
 input[name]=c.canvas
 if(process.env.BOUNDS) console.log(name,regions(c,350).map(a=>a.slice(0,4).join(',')).join(' / '))
}
// Connected components distinguish stray JPEG specks and adjoining poses.
function regions(c,min=1){
 const {width:w,height:h}=c.canvas,p=c.getImageData(0,0,w,h).data, seen=new Uint8Array(w*h),parts=[]
 for(let i=0;i<w*h;i++){
  if(seen[i]||p[4*i+3]<32)continue
  let x0=w,x1=0,y0=h,y1=0
  const pixels=[i];seen[i]=1
  for(let j=0;j<pixels.length;j++){
   const n=pixels[j],x=n%w,y=Math.floor(n/w)
   x0=Math.min(x0,x);x1=Math.max(x1,x);y0=Math.min(y0,y);y1=Math.max(y1,y)
   for(const k of [n-1,n+1,n-w,n+w]){
    if(!seen[k]&&p[4*k+3]>=32&&Math.abs(k%w-x)<=1){pixels.push(k);seen[k]=1}
   }
  }
  if(pixels.length>=min)parts.push([x0,y0,x1,y1,pixels])
 }
 return parts.sort((a,b)=>b[4].length-a[4].length)
}
// Source rectangles are uneven. Centre on the pelvis, not the effects.
function add(name,boxes){
 return boxes.map(([x,y,x2,y2,anchor,scale,mask])=>{
  const c=ctx(x2-x,y2-y)
  c.save()
  c.translate(-x,-y)
  if(mask)c.clip(new Path2D(mask))
  c.drawImage(input[name],0,0)
  c.restore()
  const {width:w,height:h}=c.canvas
  const parts=regions(c), img=c.getImageData(0,0,w,h)
  const keep=new Uint8Array(w*h)
  for(const [l,t,r,b,pixels] of parts){
   if(pixels.length<35 || (name==='attack_heavy' && pixels.length<1200))continue
   if(pixels.length<650&&(l===0||r===w-1||b===h-1||t===0))continue
   for(const k of pixels)keep[k]=1
  }
  let bottom=0
  for(let k=0;k<keep.length;k++){
   if(!keep[k])img.data[4*k+3]=0
   else if(img.data[4*k+3]>150) bottom=Math.max(bottom,Math.floor(k/w))
  }
  c.putImageData(img,0,0)
  const id=cels.length, col=id%8,row=Math.floor(id/8)
  const a=ctx(W,H)
  a.imageSmoothingQuality='high'
  a.drawImage(c.canvas,256+(x-anchor)*scale,ground-(bottom+1)*scale,w*scale,h*scale)
  const bounds=regions(a,20)
  assert(bounds.length && bounds[0][4].length>8000,name+' empty '+id)
  for(const [l,t,r,b] of bounds)assert(l>1&&r<W-2&&t>1&&b<=ground+2,name+' clipped '+id+' '+[l,t,r,b])
  atlas.drawImage(a.canvas,col*W,row*H)
  cels.push({id,name,source:[x,y,x2,y2],anchor,scale})
  return id
 })
}
async function build(){
 await Promise.all(['hurt','downed','dead','revive','attack_light','attack_heavy'].map(read))
 const light=add('attack_light',[
  [20,20,265,395,150,.99],[269,30,517,390,411,1],[758,30,998,390,880,1],
  [995,40,1350,379,1142,1.02,'M995 40H1350V325H1200V379H995Z'],
  [4,395,430,758,168,1],[432,396,742,755,587,1],[745,374,957,758,858,.94],[1149,345,1350,760,1260,.89]])
 const heavy=add('attack_heavy',[
  [5,65,240,247,125,1.57],[243,44,468,247,349,1.57],[470,20,685,247,568,1.55],
  [687,18,905,255,788,1.54],[1139,22,1353,258,1237,1.53],
  [0,289,274,510,132,1.53],[277,292,530,512,408,1.52],
  [530,257,805,514,673,1.42,'M530 257H768L803 298L775 387L765 514H530Z'],
  [757,254,1040,513,894,1.38,'M813 254H1040V392L1000 444L1010 453L962 448L956 510H790L757 419L853 388L790 298Z'],
  [1006,255,1345,511,1154,1.36,'M1040 255H1345V488H1290L1170 501L1037 514L1006 476V445L1040 409Z'],
  [10,515,245,766,119,1.39,'M10 515H223V607L245 674L216 710V766H10Z'],
  [399,514,593,766,501,1.38],[790,511,980,768,887,1.36],[1178,490,1334,768,1262,1.32]])
 const hurt=add('hurt',[
  [10,30,263,380,136,1.02],[295,30,527,380,418,1.02],[550,42,829,380,677,1.03],[830,61,1105,380,974,1.06],
  [1120,38,1342,380,1238,1.03],[32,400,246,766,143,1],[310,395,515,766,412,1],[1135,389,1322,767,1241,.99]])
 const fall=add('downed',[
  [43,5,200,236,117,1.63],[260,8,423,237,351,1.6],[497,10,648,235,570,1.6],[719,12,893,235,806,1.6],
  [946,34,1135,231,1017,1.56],[1173,38,1356,232,1246,1.56],
  [34,240,200,430,105,1.57],[262,240,425,430,335,1.57],[491,240,655,430,565,1.57],[711,241,883,430,795,1.57,'M711 270H760V241H883V430H711Z'],
  [939,259,1128,430,1017,1.57],[1150,265,1355,430,1243,1.57],
  [10,457,231,603,102,1.57],[246,475,457,603,335,1.6],[480,470,695,603,567,1.63],[700,500,910,603,798,1.72]])
 const prone=add('dead',[[0,0,1376,768,686,.278]])[0]
 const rise=add('revive',[
  [1,65,277,176,139,1.32],[280,66,556,176,420,1.32],[557,65,830,176,692,1.32],
  [836,32,1095,185,954,1.31],[1111,8,1369,186,1221,1.31],
  [10,245,269,382,135,1.31],[287,223,555,384,422,1.31],[563,195,839,385,695,1.3],[843,207,1094,383,963,1.3],
  [1154,188,1317,387,1232,1.25],[26,501,218,768,123,1.15],[263,492,452,768,358,1.15],[485,487,679,768,582,1.15],
  [691,425,910,768,803,1.08],[913,393,1134,768,1024,1.08],[1145,385,1364,768,1250,1.08]])
 // A full-body bend from the City Breach landing drawing bridges the
 // upright stance and the lowest crouch without distorting the torso.
 const city = await loadImage('source/city.png')
 const bend = cels.length
 assert.equal(bend,63)
 atlas.drawImage(city,1280,1152,320,384,7*W+96,7*H+46,320,384)
 cels.push({id:bend,name:'city_landing',source:[1280,1152,1600,1536]})
 // Carry the returning hand through a low crescent. Keep the face and
 // planted feet clear and narrow the tail into the next crouch.
 for(const phase of [0,1,2]){
  const a=ctx(W,H)
  const base=[light[5],heavy[2],heavy[4]][phase]
  a.drawImage(atlas.canvas,base%8*W,Math.floor(base/8)*H,W,H,0,0,W,H)
  const trail=new Path2D('M404 119 C583 272 301 333 66 217 C284 283 518 253 404 119Z')
  const core=new Path2D('M442 167 C517 288 266 301 111 235 C285 289 495 267 442 167Z')
  if(phase===0){a.translate(195,-14);a.scale(.59,1)}
  if(phase===1)a.translate(0,32)
  if(phase===2){a.translate(0,52);a.globalAlpha=.65}
  const ink=a.createLinearGradient(65,0,462,0)
  ink.addColorStop(0,'#140926')
  ink.addColorStop(.52,'#8d36de')
  ink.addColorStop(1,'#2c1141')
  a.fillStyle=ink
  a.strokeStyle='#160b26'
  a.lineWidth=4
  a.stroke(trail)
  a.fill(trail)
  a.fillStyle='#fff2ff'
  a.fill(core)
  const id=cels.length
  atlas.drawImage(a.canvas,phase*W,8*H)
  cels.push({id,name:'return_arc',base,phase})
 }
 // Move the crossing point towards contact, away from the head.
 for(const phase of [0,1,2]){
  const a=ctx(W,H), base=phase===0?heavy[7]:heavy[11]
  a.drawImage(atlas.canvas,base%8*W,Math.floor(base/8)*H,W,H,0,0,W,H)
  const arcs=[
   'M157 104 Q299 253 492 318 Q340 302 157 104Z',
   'M155 350 Q394 262 470 92 Q435 272 155 350Z']
  for(let i=0;i<2;i++){
   if(phase===0 && i===1)continue
   if(phase===2 && i===0)continue
   a.save()
   if(phase===2){a.translate(-12,22);a.globalAlpha=.68}
   const path=new Path2D(arcs[i])
   const ink=a.createLinearGradient(160,0,490,0)
   ink.addColorStop(0,'#211033')
   ink.addColorStop(.65,'#e5b0ff')
   ink.addColorStop(1,'#7132b5')
   a.lineJoin='round'
   for(const [width,color] of [[12,'#160924'],[6,'#8326be']]){
    a.lineWidth=width
    a.strokeStyle=color
    a.stroke(path)
   }
   a.fillStyle=ink
   a.fill(path)
   a.strokeStyle='#fff3ff'
   a.lineWidth=3
   a.stroke(new Path2D(i?'M220 325 Q393 252 457 132':'M210 158 Q321 266 464 311'))
   a.restore()
  }
  atlas.drawImage(a.canvas,(3+phase)*W,8*H)
  cels.push({id:cels.length,name:'cross',base,phase})
 }
 save(light,heavy,hurt,fall,prone,rise,bend)
}
function save(light,heavy,hurt,fall,prone,rise,bend){
 fs.mkdirSync(out,{recursive:true})
 require("./stance")(atlas.canvas,out)
 fs.writeFileSync(out+'legacy.png',atlas.canvas.toBuffer('image/png'))
 // A collapse plays once. Only the subtle grounded poses loop. Hold the
 // last drawing of death rather than playing the reversed source row.
 const clips={
  attack_light:light, attack_heavy:heavy, hurt,
  collapse:fall, downed:[rise[0],rise[0],rise[1],rise[1],rise[2],rise[2],rise[2],rise[1],rise[1],rise[0],rise[0],rise[0]],
  dead:[...fall,...Array(8).fill(prone)],
  revive:[0,1,2,5,3,4,6,7,8,9,10,11,12,13,14,15,14,13].map(i=>rise[i])
 }
 const legacyClips={...clips}
 clips.attack_chain=[light[1],light[2],light[3],light[4],64,65,66,heavy[6],heavy[7],67,68,69,...heavy.slice(11)]
 // Replace two near-static wind-up repeats with a descending transition.
 clips.attack_heavy=[heavy[12],bend,...heavy.slice(0,4),heavy[5],...heavy.slice(7)]
 // Holds measured in physics ticks. Leave the passing smear brief.
 const rates={attack_chain:60,attack_light:60,attack_heavy:60,hurt:28,collapse:26,downed:8,dead:26,revive:18}
 const weights={
  attack_chain:[4,2,2,6,2,4,2,4,2,2,6,2,2,4,2],
  attack_light:[4,4,6,2,6,4,4,6],
  attack_heavy:[4,4,6,4,4,6,2,2,2,6,4,4,6,6],
  hurt:[1.4,.6,1,.8,1,1,1,1.2]
 }
 for(const [name,ticks] of Object.entries({attack_light:36,attack_heavy:60,attack_chain:46})){
  assert.equal(weights[name].length,clips[name].length)
  assert.equal(weights[name].reduce((a,b)=>a+b),ticks)
 }
 for(const [name,ids] of Object.entries(clips)) for(const id of ids) assert(cels[id],name+' '+id)
 for(const original of [false,true]){
  let text='[gd_resource type="SpriteFrames" format=3]\n\n[ext_resource type="Texture2D" path="res://legacy/legacy.png" id="sheet"]\n'
  for(const {id} of cels) text+='\n[sub_resource type="AtlasTexture" id="c'+id+'"]\natlas = ExtResource("sheet")\nregion = Rect2('+id%8*W+', '+Math.floor(id/8)*H+', '+W+', '+H+')\nfilter_clip = true\n'
  const anim=Object.entries(original?legacyClips:clips).map(([name,ids])=>{
   const fps=original&&name!=='downed'?60:rates[name]
   const frames=ids.map((id,i)=>'{"duration": '+(original?1:weights[name]?.[i]??1)+', "texture": SubResource("c'+id+'")}')
   return '{"frames": ['+frames+'], "loop": '+(name==='downed')+', "name": &"'+name+'", "speed": '+fps+'}'
  })
  fs.writeFileSync(out+(original?'legacy_timing':'polished')+'.tres',text+'\n[resource]\nanimations = ['+anim+']\n')
 }
 fs.writeFileSync(out+'clips.json',JSON.stringify({clips,legacyClips,rates,weights},null,2))
 fs.writeFileSync(out+"review.html",fs.readFileSync("review.html","utf8").replace("__DATA__",JSON.stringify({clips,legacyClips,rates,weights})).replace("__PNG__",fs.readFileSync(out+"legacy.png").toString("base64")))
 fs.writeFileSync(out+'cells.json',JSON.stringify(cels,null,2))
}
build()
