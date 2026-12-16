// Build fully registered ability cels. Keep the original green-screen sheets intact.
const {createCanvas,loadImage,Path2D}=require('@napi-rs/canvas')
const fs=require('node:fs'),assert=require('node:assert/strict')
process.chdir(__dirname)
const out='../../../docs/dabik/legacy-polish/', W=512,H=448
const ctx=(w=W,h=H)=>createCanvas(w,h).getContext('2d')
const sheet=ctx(W*8,H*6), frames=[]
function save(c,name,source){
 const id=frames.length
 frames.push({id,name,source})
 sheet.drawImage(c.canvas,id%8*W,Math.floor(id/8)*H)
}
async function run(){
 await require("./layers")(out)
 const old=await loadImage(out+'legacy.png')
 // Eight new composite frames. Keep the artwork's original pelvis and foot registration.
 for(const [phase,id] of [10,11,15,14,9,8,8,63].entries()){
  const c=ctx()
  const draw=()=>c.drawImage(old,id%8*W,Math.floor(id/8)*H,W,H,0,0,W,H)
  if(phase>=2 && phase<=5){
   for(const sign of [-1,1]){
    c.save();c.translate(256,0);c.scale(sign,1)
    const x=168-(phase-2)*12
    const y=phase===5?407:230+50*(phase-2)
    const p=new Path2D('M95 58 Q212 125 '+x+' '+y+' Q187 133 95 58')
    c.fillStyle='#7725aa';c.strokeStyle='#220b36';c.lineWidth=5;c.stroke(p);c.fill(p)
    c.restore()
   }
  }
  draw()
  if(phase>=5){
   c.globalAlpha=[1,.86,.62][phase-5]
   const r=134+(phase-5)*49
   c.save();c.translate(256,392);c.scale(1,.15)
   for(const [width,col] of [[38,'#271137'],[25,'#9136dd'],[9,'#fff0ff']]){
    c.strokeStyle=col;c.lineWidth=width*(1-(phase-5)*.29)
    c.beginPath();c.arc(0,0,r,-.37,Math.PI+.37);c.stroke()
   }
   c.restore()
   for(let k=-4;k<=4;k++){
    const x=256+k*47
    const y=390-10*(phase-5)-Math.abs(k)*4
    c.fillStyle=k%2?'#d697ff':'#641daa'
    c.fill(new Path2D('M'+x+' '+y+'l'+(k*8)+' -'+(20+Math.abs(k)*11)+'l'+(-k*8+7)+' 17Z'))
   }
  }
  save(c,'plunge',id)
 }
 const load=key=>loadImage('source/'+fs.readdirSync('source').find(f=>f.startsWith('dabik-'+key)))
 const [step,clone,domain,swap]=await Promise.all(['spell_minor','spell_advanced','ultimate','weapon-swap'].map(load))
 function cut(im,name,rect,height,anchor=.5){
  const [l,t,r,b]=rect.map(Math.round),w=r-l,h=b-t
  const a=ctx(w,h);a.drawImage(im,-l,-t)
  const img=a.getImageData(0,0,w,h),p=img.data
  let x1=w,x2=0,y1=h,y2=0
  for(let y=0;y<h;y++)for(let x=0;x<w;x++){
   const k=(y*w+x)*4,other=Math.max(p[k],p[k+2])
   const spill=p[k+1]-other
   if(name==="clone" && x<34 && y<24){p[k+3]=0;continue}
   p[k+3]=Math.max(0,Math.min(255,(140-spill)*2.1))
   p[k+1]=Math.min(p[k+1],other+3)
   if(name==="clone" && frames.length===17 && x<40 && y<70)p[k+3]=0
   if(name==="clone" && frames.length===16 && x>139 && y<70)p[k+3]=0
   if(p[k+3]>145){x1=Math.min(x,x1);x2=Math.max(x,x2);y1=Math.min(y,y1);y2=Math.max(y,y2)}
  }
  a.putImageData(img,0,0)
  const s=Math.min(height/(1+y2-y1),488/(x2-x1+1))
  const c=ctx()
  c.imageSmoothingQuality='high'
  c.drawImage(a.canvas,256-(name==="clone"?[68,75,104,98,90,90,87,86][frames.length-16]:(x1+(x2-x1)*anchor))*s,420-y2*s,w*s,h*s)
  save(c,name,rect)
 }
 const minor=[
 [0,0,218,282,352],[218,0,428,282,313],[428,0,645,282,295],[902,0,1110,282,250],
 [506,285,764,506,260],[765,284,1000,506,263],[1010,280,1369,507,288],[7,519,317,766,288]]
 for(const [x,y,r,b,h] of minor)cut(step,'step',[x,y,r,b],h)
 for(let i=0;i<8;i++){
  const edges=[0,172,343,516,687,858,1031,1204,1376],x=edges[i]
  cut(clone,'clone',[x+3,581,edges[i+1]-3,767],348)
 }
 const rows=[0,198,398,588,762,944]
 for(const n of [1,2,3,4,5,6,8,11,12,15,17,18,20,22,24,26,27,29,35,45]){
  const row=Math.floor(n/11),x=n%11*1666/11
  cut(domain,'domain',[x+5,rows[row]+5,x+147,rows[row+1]-5],n<3?274:n<11?388:n<28?306:364)
 }
 for(let i=0;i<4;i++)cut(swap,'swap',[i*543+3,2,(i+1)*543-3,720],350)
 assert.equal(frames.length,48)
 fs.writeFileSync(out+'skills.png',sheet.canvas.toBuffer('image/png'))
 fs.writeFileSync(out+'skills.json',JSON.stringify(frames,null,2))
 require('./skill_library')(out)
}
run()
