// Standalone SpriteFrames and frame-by-frame inspection tool for the power atlas.
const fs=require('node:fs')
module.exports=function library(out){
 const range=(a,b)=>Array.from({length:b-a+1},(_,i)=>a+i)
 const clips={plunge:range(0,7),step:range(8,15),clone:[23,21,16,17,18,19,22,23],domain:range(24,29),swap:range(44,47)}
 const weights={plunge:[2,2,2,2,6,5,5,4],step:[3,3,3,3,3,3,3,5],clone:[4,4,4,4,4,4,4,2],domain:Array(6).fill(6),swap:[6,6,6,6]}
 for(let i=0;i<6;i++){
  clips.domain.push(31,32,33,34+i%7,34+(i+1)%7,34+(i+2)%7)
  weights.domain.push(4,4,4,6,6,6)
 }
 clips.domain.push(40,41,42,43)
 weights.domain.push(6,6,6,6)
 const rates=Object.fromEntries(Object.keys(clips).map(k=>[k,60]))
 let text='[gd_resource type="SpriteFrames" format=3]\n\n[ext_resource type="Texture2D" path="res://legacy/skills.png" id="sheet"]\n'
 for(let id=0;id<48;id++)text+='\n[sub_resource type="AtlasTexture" id="f'+id+'"]\natlas = ExtResource("sheet")\nregion = Rect2('+id%8*512+', '+Math.floor(id/8)*448+', 512, 448)\nfilter_clip = true\n'
 const anim=Object.entries(clips).map(([name,ids])=>{
  const frames=ids.map((id,i)=>'{"duration": '+weights[name][i]+', "texture": SubResource("f'+id+'")}')
  return '{"frames": ['+frames+'], "loop": false, "name": &"'+name+'", "speed": 60.0}'
 })
 fs.writeFileSync(out+'skills.tres',text+'\n[resource]\nanimations = ['+anim+']\n')
 const html=fs.readFileSync(__dirname+'/review.html','utf8')
  .replace(/<p>Chain.*?<\/p>/,'<p>Pose review only. Ground contact controls plunge timing in Godot. The duel adds travel, the decoy and brief disappearances during the ultimate.</p>')
  .replace("clip='attack_chain'","clip='plunge'")
  .replace("disabled=clip==='attack_chain'","disabled=true")
  .replace(/const names=.*/,"const names=['Plunge','Shadow Step','Shadow Clone','Monarch’s Domain','Swap']")
  .replace('Dabik · Legacy','Dabik · Abilities')
  .replace('__DATA__',JSON.stringify({clips,weights,rates}))
  .replace('__PNG__',fs.readFileSync(out+'skills.png').toString('base64'))
 fs.writeFileSync(out+'powers.html',html)
}
