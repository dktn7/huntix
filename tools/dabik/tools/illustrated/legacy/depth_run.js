// Pixel coordinates in the original 320 x 384 depth run cells. Each half
// starts with a passing pose. Source rear cell 4 repeats the left arm.
const front=[
 [[107,196],[216,198]],[[106,195],[189,158]],[[113,164],[177,118]],[[105,196],[184,158]]
]
const rear=[
 [[105,182],[197,150]],[[108,196],[199,164]],[[98,176],[201,158]],[[110,192],[196,165]]
]
function draw(c,i,back,shape,hand){
 const k=i%4,[[x,y],[u,v]]=(back?rear:front)[k]
 // Rebuild the second stride by reflecting the cleaned first half.
 if(i>=4){c.translate(320,0);c.scale(-1,1)}
 shape(c,`M0 110 H${x-14} L${x-11} ${y-22} L${x-7} ${y-8} L${x+11} ${y+4} L${x+9} ${y+18} H0Z`)
 if(back){
  shape(c,`M${u-8} ${v+9} Q${u+21} ${v+11} ${u+29} ${v-5} V${v+32} H${u-5}Z`)
 }else if(k===0){
  shape(c,'M225 145 L224 184 L206 205 L204 219 H260 V145Z')
 }else{
  shape(c,k===2?'M181 128 L191 127 L223 159 L219 168 L193 160 L189 143Z':
    `M${u+3} ${v+10} L${u+14} ${v+5} L${u+49} ${v+34} V${v+40} L${u+13} ${v+32}Z`)
  shape(c,`M${u-15} ${v-14} l8 -3 l10 10 l-9 6Z`,'#2b292f')
 }
 c.scale(2,2)
 hand(c,x/2,y/2,.12,.96)
 if(!back)hand(c,u/2,v/2,k===0?-.1:1,.97)
}
module.exports={draw,front,rear}
