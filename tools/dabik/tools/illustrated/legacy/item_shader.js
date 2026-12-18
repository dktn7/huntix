// Patch only the temporary equipment demo. Evaluate the same composite
// silhouette for the rim, directional shadows and the Blink afterimage.
const fs=require('node:fs')
for(const file of ['hunter.gdshader','dabik_echo.gdshader']){
 const path=process.argv[2]+'/'+file
 const source=fs.readFileSync(path,'utf8')
 const hooks=source.replace(/texture\(sheet,\s*(UV[^)]*)\)/g,'equipped($1)')
 if(hooks.split('equipped(').length!==4)throw Error('Review shader hooks for '+file)
 fs.writeFileSync(path,hooks.replace('void fragment()',`
uniform bool armed = false;
uniform sampler2D item : source_color, filter_linear, repeat_disable;

vec4 equipped(vec2 uv) {
 vec4 body = texture(sheet,uv);
 if (!armed) return body;
 vec4 layer = texture(item,uv);
 float a = layer.a + body.a*(1.0-layer.a);
 vec3 rgb = layer.rgb*layer.a + body.rgb*body.a*(1.0-layer.a);
 return vec4(rgb/max(a,0.0001),a);
}

void fragment()`))
}
