// All frames occupy one logical 512 x 448 canvas. Pad by metadata so the
// foot contact stays at (256,420) without resampling the original pixels.
const fs = require('node:fs')
const assert = require('node:assert/strict')
const seq = (first, n) => Array.from({length:n},(_,i)=>first+i)
module.exports = function makeLibrary(dir) {
  const sheets = {idle:[8,24], side:[6,24], front:[8,8], rear:[8,8], city:[8,16], guard:[4,10], combat:[4,24]}
  let text='[gd_resource type="SpriteFrames" format=3]\n\n'
  for(const name in sheets) text+='[ext_resource type="Texture2D" path="res://base/'+name+'.png" id="'+name+'"]\n'
  for(const [name,[cols,count]] of Object.entries(sheets)){
    const [w,h]=(name==='guard'||name==='combat')?[512,448]:[320,384]
    for(let i=0;i<count;i++){
      text+='\n[sub_resource type="AtlasTexture" id="'+name+i+'"]\natlas = ExtResource("'+name+'")\n'
      text+='region = Rect2('+[i%cols*w,Math.floor(i/cols)*h,w,h].join(', ')+')\n'
      if(w===320) text+='margin = Rect2(96, 46, 192, 64)\n'
      text+='filter_clip = true\n'
    }
  }
  const animations=[]
  function clip(name,sheet,ids,fps,loop=false,weights=[]){
    const frames=ids.map((id,i)=>{
      assert(id>=0 && id<sheets[sheet][1])
      return '{"duration": '+(weights[i]??1)+', "texture": SubResource("'+sheet+id+'")}'
    })
    animations.push('{"frames": ['+frames+'], "loop": '+loop+', "name": &"'+name+'", "speed": '+fps+'}')
  }
  for(const [i,dir] of ['front','quarter','back'].entries())clip('idle_'+dir,'idle',seq(i*8,8),2.5,true)
  clip('run_side','side',[0,3,10,8,9,7,4,5],8,true)
  clip('jump_side','side',[12,13,14,15,16,18,19,20,21,22],15)
  clip('land_side','side',[23,22],16)
  clip('blink_side','side',[0,3,10,8],28)
  for(const [i,dir] of ['front','back'].entries()){
    clip('run_'+dir,i?'rear':'front',seq(0,8),8,true)
    clip('jump_'+dir,'city',seq(4*i,3),6)
    clip('land_'+dir,'city',[4*i+3],8)
    clip('blink_'+dir,'city',seq(8+4*i,4),28)
  }
  clip('guard_enter','guard',[9],10)
  clip('guard','guard',[...seq(0,8),8,...seq(0,8)],10,true,[...Array(8).fill(2),1,1,...Array(7).fill(2)])
  // Weights are physics ticks at 60 Hz. Keep extension readable at 30 fps.
  clip('jab','combat',[0,1,2,3,4,0],60,false,[2,3,2,4,3,3])
  clip('cross','combat',[5,6,7,8,9,10,0],60,false,[3,2,2,4,2,3,3])
  clip('heavy','combat',[11,12,13,14,15,16,17,0],60,false,[5,6,3,2,4,5,4,4])
  clip('air_strike','combat',[18,19,20,21],60,false,[4,4,3,5])
  clip('strike_land','combat',[22,17,23,0],60,false,[5,4,3,3])
  const library=text+'\n[resource]\nanimations = ['+animations.join(',\n')+']\n'
  fs.writeFileSync(dir+'unarmed.tres',library)
  for(const variant of ['steel','frost']){
    fs.writeFileSync(dir+variant+'.tres',library.replaceAll('res://base/','res://base/'+variant+'/'))
  }
}
