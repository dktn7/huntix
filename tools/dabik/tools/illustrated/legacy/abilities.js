// Usage: node abilities.js /path/to/huntix-legacy
const fs=require('node:fs'), path=require('node:path')
const folder=path.join(process.argv[2],'assets/sprites/hunters/dabik')
const sets=[
 ['Shadow Step','spell_minor','Minor · 15 mana. The shadow burst and disappearance are present.'],
 ['Shadow Clone','spell_advanced','Advanced · 40 mana. Several source frames cut off the legs. Check the full sheet before reuse.'],
 ["Monarch’s Domain",'ultimate','Ultimate · Full Surge. The sequence combines the aura, rapid movement and recovery.'],
 ['Jump','jump','Takeoff, flight and landing only. The planned airborne light attack needs new drawings.'],
 ['Weapon swap','weapon_swap','Four transition poses. The equipment is drawn into the character.']
].map(([label,key,note])=>({label,note,frames:fs.readdirSync(folder).filter(f=>f.startsWith(key+'_')&&f.endsWith('.png')).sort().map(f=>fs.readFileSync(path.join(folder,f)).toString('base64'))}))
const html=`<!doctype html><html lang=en><meta charset=utf-8><meta name=viewport content="width=device-width,initial-scale=1"><title>Huntix • Legacy abilities</title>
<style>body{background:#12111e;color:#f6f1ff;font:16px/1.5 system-ui;max-width:920px;margin:4vh auto;padding:0 4vw}small,output{color:#ffcb96;letter-spacing:.12em;font:bold 14px monospace}h1{margin:.2em 0 .6em}button,select{background:#2a263e;color:inherit;border:0;border-radius:8px;padding:10px 14px;font:inherit;cursor:pointer}button:hover,.on{background:#d1baff;color:#241f32}nav,footer{display:flex;gap:6px;flex-wrap:wrap}section{margin:16px 0;position:relative;background:linear-gradient(#a494a7,#edb982 78%,#b38371 78%);border-radius:14px;text-align:center}canvas{max-width:100%;max-height:49vh;object-fit:contain;vertical-align:bottom}input{width:100%;accent-color:#cb9dff}footer{align-items:center;margin-top:10px}output{margin-left:auto}p{color:#cdc6de}</style>
<small>HUNTIX &nbsp; / &nbsp; LEGACY &nbsp; / &nbsp; B02D573</small><h1>Dabik · Ability review</h1>
<nav></nav><section><canvas width=720 height=460></canvas></section><input type=range min=0 aria-label="Frame"><footer><button id=play>Pause</button><button id=prev>←</button><button id=next>→</button><select aria-label="Playback speed"><option value=6>6 fps</option><option selected value=12>12 fps</option><option value=24>24 fps</option><option value=60>60 fps</option></select><output></output></footer><p></p>
<script>
const data=${JSON.stringify(sets)},q=s=>document.querySelector(s),c=q('canvas').getContext('2d'),slider=q('input')
let imgs=[],idx=0,playing=true,time=0
function draw(n){
 idx=(+n+imgs.length)%imgs.length;slider.value=idx
 const im=imgs[idx]
 if(!im.bounds)return
 const b=im.bounds
 c.clearRect(0,0,720,460)
 const scale=Math.min(4,334/Math.max(...imgs.map(x=>x.bounds?x.bounds.b-x.bounds.top:0)))
 c.drawImage(im,360-scale*(b.l+b.r)/2,365-scale*b.b,160*scale,240*scale)
 q('output').textContent=(idx+1)+' / '+imgs.length
}
function pause(p){playing=!p;q('#play').textContent=p?'Play':'Pause'}
function load(set){
 imgs=set.frames.map(src=>{
 const im=new Image()
 im.onload=()=>{
 const ctx=document.createElement('canvas').getContext('2d');ctx.canvas.height=240;ctx.drawImage(im,0,0)
 const raw=ctx.getImageData(0,0,160,240).data
 let l=160,r=0,b=0,top=240
 for(let i=0;i<160*240;i++)if(raw[i*4+3]>80){top=Math.min(top,Math.floor(i/160));l=Math.min(l,i%160);r=Math.max(r,i%160);b=Math.floor(i/160)}
 im.bounds={l,r,b,top}
 if(imgs.every(x=>x.bounds))draw(idx)
 }
 im.src='data:image/png;base64,'+src;return im
 })
 slider.max=imgs.length-1;q('p').textContent=set.note+' Original PNGs centred for inspection. Playback speed is adjustable.';draw(0);pause(false)
}
data.forEach(set=>{const b=document.createElement('button');b.textContent=set.label;b.onclick=()=>{document.querySelectorAll('nav button').forEach(x=>x.classList.toggle('on',x===b));load(set)};q('nav').append(b)})
q('nav button').click()
q('#play').onclick=()=>pause(playing)
q('#prev').onclick=()=>{pause(true);draw(idx-1)}
q('#next').onclick=()=>{pause(true);draw(idx+1)}
slider.oninput=()=>{pause(true);draw(slider.value)}
function tick(t){if(playing&&t-time>=1000/+q('select').value){draw(idx+1);time=t}requestAnimationFrame(tick)}
requestAnimationFrame(tick)
</script></html>`
fs.writeFileSync(path.join(__dirname,'../../../docs/dabik/legacy-polish/abilities.html'),html)
