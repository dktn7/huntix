const fs=require('node:fs')
const code=fs.readFileSync('../../../hunter.gdshader','utf8')
const effect=`
 if (frost) {
  // Only energy trails change hue. The item layer has its own silhouette.
  if (ink.b>0.12 && ink.b>ink.g*1.55 && ink.r>ink.g*1.12) {
   ink.rgb = mix(ink.rgb,vec3(0.09,0.8,1.0)*ink.b,0.9);
  }
  vec4 layer=texture(item_layer,UV);
  ink.rgb=mix(ink.rgb,layer.rgb,layer.a);
  ink.a=max(ink.a,layer.a);
 }
`
const uniforms=`
uniform bool frost = false;
uniform sampler2D item_layer : source_color, filter_linear, repeat_disable;

float cutout_alpha(vec2 coord) {
 float base = texture(sheet,coord).a;
 return frost ? max(base,texture(item_layer,coord).a) : base;
}
`
const result=code.replace(/texture\(sheet, (UV [+-] pixel .*?)\)\.a/g,'cutout_alpha($1)')
 .replace('void fragment()',uniforms+'\nvoid fragment()')
 .replace('if (ink.a <',effect+' if (ink.a <')
if(!result.includes('cutout_alpha(UV +') || !result.includes('cutout_alpha(UV -'))throw Error('Shader rim hooks changed')
fs.writeFileSync(process.argv[2],result)
