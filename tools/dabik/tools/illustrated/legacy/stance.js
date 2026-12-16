// Build a combat idle from Dabik's first coiled drawing. All joints use
// source-cell pixels. Only the upper body shifts fully, both boots stay fixed.
const {createCanvas}=require('@napi-rs/canvas')
const fs=require('node:fs')
const assert=require('node:assert/strict')
const W=512,H=448
const canvas=(w=W,h=H)=>createCanvas(w,h).getContext('2d')
const smooth=(a,b,x)=>{
 const u=Math.min(1,Math.max(0,(x-a)/(b-a)))
 return u*u*(3-2*u)
}
module.exports=function stance(atlas,out){
 const art=canvas(), sheet=canvas(4*W,3*H)
 art.drawImage(atlas,W,0,W,H,0,0,W,H)
 const source=art.getImageData(0,0,W,H).data
 // The ninth drawing is a closed-eye alternate for the low point.
 for(let i=0;i<9;i++){
  if(i===8){
   art.fillStyle='#493931'
   art.fillRect(273,133,10,4)
   art.fillRect(290,133,7,4)
   art.strokeStyle='#150f15'
   art.lineWidth=1.6
   art.beginPath()
   art.moveTo(273,134);art.lineTo(282,135)
   art.moveTo(290,135);art.lineTo(296,133)
   art.stroke()
  }
  const src=i===8?art.getImageData(0,0,W,H).data:source
  const frame=canvas(), pixels=frame.createImageData(W,H), dst=pixels.data
  const t=i*Math.PI/4, lift=(1-Math.cos(t))*.5, shift=6*Math.sin(t+.4)
  for(let y=72;y<H;y++){
   const hip=1-smooth(249,378,y),rib=1-smooth(170,258,y)
   const hair=1-smooth(96,123,y)
   const hands=smooth(171,201,y)*(1-smooth(223,251,y))
   for(let x=90;x<380;x++){
    const side=smooth(237,300,x)*2-1
    const knee=smooth(255,310,y)*(1-smooth(310,375,y))
    const dx=shift*hip+side*knee*3*(1-lift)+hair*Math.sin(t-.7)*2+
      side*hands*1.6*Math.sin(t-.4)
    const dy=hip*(5-5*lift)-rib*4*lift+hair*1.6*Math.cos(t-.8)+
      hands*2.5*Math.sin(t+.7)+side*hands*1.8*Math.cos(t)
    const u=x-dx,v=y-dy, k=(Math.floor(v)*W+Math.floor(u))*4
    const fx=u%1,fy=v%1
    const j=(y*W+x)*4
    let alpha=0,r=0,g=0,b=0
    for(let q=0;q<4;q++){
     const p=k+(q&1)*4+(q>>1)*4*W
     const a=src[p+3]*(q&1?fx:1-fx)*(q&2?fy:1-fy)
     alpha+=a;r+=src[p]*a;g+=src[p+1]*a;b+=src[p+2]*a
    }
    if(alpha){dst[j]=r/alpha;dst[j+1]=g/alpha;dst[j+2]=b/alpha;dst[j+3]=alpha}
   }
  }
  assert.deepEqual(dst.slice(380*W*4),source.slice(380*W*4))
  frame.putImageData(pixels,0,0)
  sheet.drawImage(frame.canvas,i%4*W,Math.floor(i/4)*H)
 }
 // Wider entry drawing also bridges the return to the street idle.
 sheet.drawImage(atlas,0,0,W,H,W,2*H,W,H)
 fs.writeFileSync(out+'guard.png',sheet.canvas.toBuffer('image/png'))
}
