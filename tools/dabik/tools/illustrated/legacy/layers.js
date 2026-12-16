// Pixel landmarks on half-size movement cells and 160 x 140 combat thumbnails.
// The visible item runs from the glove edge to the tip. Occluded items are omitted.
const {createCanvas,loadImage}=require('@napi-rs/canvas')
const fs=require('node:fs')
const assert=require('node:assert/strict')
const side=[
 [64,96,40,80],[51,94,29,79],[65,91,42,85],[66,91,49,78],
 [65,96,41,80],[69,95,43,86],[57,94,37,75],[54,94,33,76],
 [59,90,38,81],[54,93,34,74],[69,95,42,82],[58,89,40,73],
 [50,120,34,101],[50,120,34,101],[88,72,105,91],[88,71,105,90],
 [88,71,105,90],[88,71,105,90],[58,100,42,78],[58,100,42,78],
 [56,99,40,75],[55,99,38,75],[52,122,34,103],[52,125,35,107],
 [58,103,40,89,97,75,114,90],[58,103,40,89,97,75,114,90],[50,104,40,90,109,104,119,90]]
const back=[50,104,39,87,109,104,120,87]
const front=[[49,97,43,82,112,97,118,82],[49,96,43,81,97,83,114,96],
 [54,82,49,70,91,64,109,79],[49,96,43,81,97,83,113,96]]
const rear=[[48,89,43,73],[49,92,45,78],[45,87,39,72],[51,92,46,77]]
const mirror=a=>a.map((v,i)=>i%2?v:160-v)
const city=[...Array(16).fill(side[24]),...Array(16).fill(back),[50,131,36,113,91,108,106,125],
 [46,115,32,101,91,93,105,108],[46,120,30,108,89,101,104,114],[51,138,35,122,91,113,107,126],
 [50,132,38,117],[47,115,34,100],[48,120,33,107],[51,138,35,122],
 [36,89,30,73,114,84,106,98],[39,98,33,82,122,79,127,96],[34,89,28,74,122,79,127,96],[44,101,34,89,118,81,124,99],
 [41,90,35,76,123,89,116,106],[40,90,32,76,123,70,130,87],[39,97,32,82,128,80,132,98],[46,91,36,81,119,75,124,90]]
const coil=[77,71,62,81,92,70,104,81]
const legacy={
 0:[56,82,45,73,89,69,101,80],1:coil,2:coil,5:[76,71,62,81,94,69,113,71],
 6:[60,80,49,68],7:[64,83,50,70,87,62,100,72],
 8:[46,106,31,81,126,89,114,73],9:[40,67,57,43,126,68,105,46],
 10:[44,54,72,35,128,54,100,37],11:[41,48,71,25,126,45,96,26],
 12:[45,47,67,30,121,46,102,30],13:[31,61,69,35,133,60,105,36],
 14:[31,55,55,36,129,58,104,36],15:[49,33,21,52,121,34,103,22],
 19:[51,38,70,26],20:[53,72,45,56,107,78,118,67],21:[59,77,48,69,88,62,102,73]}
for(const [i,n] of [5,5,14,15,19,19].entries())legacy[64+i]=legacy[n]
const powers={8:legacy[0],16:[63,84,49,77],17:[67,83,52,75],24:[56,105,45,97],
 35:[73,62,50,69],44:[62,81,49,74,99,81,112,91],45:[64,61,81,58,99,81,112,91],
 46:[88,53,96,39,80,71,68,67],47:[62,81,49,74,99,81,112,91]}
for(const [i,n] of [10,11,15,14,9,8,8].entries())powers[i]=legacy[n]
for(let i=19;i<=23;i++)powers[i]=[63,84,49,76]
const guard={9:legacy[0]}
for(let i=0;i<9;i++){
 const t=i*Math.PI/4
 guard[i]=coil.map((x,j)=>x+(j%2?(2.5+2.5*Math.cos(t)+2.5*Math.sin(t+.7)):6*Math.sin(t+.4))/3.2)
}
const layouts={side:[6,5,side],city:[8,6,city],front:[8,1,[...front,...front.map(mirror)]],
 rear:[8,1,[...rear,...rear.map(mirror)]],depth:[8,2,[...Array(8).fill(back),...Array(8).fill(side[24])]],
 legacy:[8,9,legacy],skills:[8,6,powers],guard:[4,3,guard]}
module.exports=async function build(out){
 const assets=out+'layers/'
 fs.mkdirSync(assets,{recursive:true})
 for(const [name,[cols,rows,map]] of Object.entries(layouts)){
  const scale=['guard','skills','legacy'].includes(name)?3.2:2
  const w=160*scale,h=scale===2?384:448
  const canvas=createCanvas(w*cols,h*rows),c=canvas.getContext('2d')
  for(const [i,coords] of Object.entries(map)){
   assert(i<cols*rows && coords.length%4===0)
   for(let j=0;j<coords.length;j+=4){
    const [x,y,u,v]=coords.slice(j,j+4)
    const length=Math.hypot(u-x,v-y)
    c.save()
    c.translate(i%cols*w+x*scale,Math.floor(i/cols)*h+y*scale)
    c.rotate(Math.atan2(v-y,u-x))
    c.scale((length+2)*scale/24,(u<x?1:-1)*scale)
    const g=c.createLinearGradient(0,-3,0,3)
    g.addColorStop(0,'#edfaff');g.addColorStop(.45,'#43dcff');g.addColorStop(1,'#284994')
    c.fillStyle=g;c.strokeStyle='#11112a';c.lineWidth=1.25
    c.beginPath();c.moveTo(-1,-2);c.lineTo(10,-2);c.lineTo(24,-4);c.lineTo(15,1);c.lineTo(2,3);c.closePath()
    c.stroke();c.fill();c.restore()
   }
  }
  fs.writeFileSync(assets+name+'.png',canvas.toBuffer('image/png'))
 }
 fs.writeFileSync(assets+'landmarks.json',JSON.stringify(layouts,null,2))
}
