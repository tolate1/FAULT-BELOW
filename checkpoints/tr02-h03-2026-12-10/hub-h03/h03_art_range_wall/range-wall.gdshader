shader_type spatial;
render_mode specular_disabled;
uniform sampler2D cast_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cast_b : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cast_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cast_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D baked_normal : hint_normal, filter_linear_mipmap;
uniform sampler2D baked_occlusion : filter_linear_mipmap;
uniform float span = 1.9829;
uniform float depth = .22;
uniform float band_height = .93;
varying vec3 local_p;
varying vec3 world_p;
varying vec3 local_n;
void vertex() {
 local_p=vec3(-VERTEX.x,VERTEX.y,-VERTEX.z);
 local_n=vec3(-NORMAL.x,NORMAL.y,-NORMAL.z);
 world_p=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
}
float hash21(vec2 id) {
 return fract(sin(dot(mod(id,vec2(71.)),vec2(23.41,120.23)))*43758.5453);
}
float cast_noise(vec2 p) {
 vec2 b=floor(p), f=fract(p);
 f=f*f*(3.-2.*f);
 return mix(mix(hash21(b),hash21(b+vec2(1.,0.)),f.x),
            mix(hash21(b+vec2(0.,1.)),hash21(b+vec2(1.,1.)),f.x),f.y);
}
float scrape(vec2 p, vec2 origin, vec2 size, float angle) {
 vec2 v=p-origin;
 vec2 r=vec2(dot(v,vec2(cos(angle),sin(angle))),dot(v,vec2(-sin(angle),cos(angle))))/size;
 return 1.-smoothstep(.46,1.15,dot(r,r)+.38*cast_noise(p*137.));
}
vec3 concrete(vec2 id,vec2 uv,vec2 gx,vec2 gy) {
 float pick=floor(4.0*hash21(id));
 if (pick < 1.) return textureGrad(cast_a,uv,gx*2.15,gy*2.15).rgb;
 if (pick < 2.) return textureGrad(cast_b,uv,gx*2.15,gy*2.15).rgb;
 if (pick < 3.) return textureGrad(cast_c,uv,gx*2.15,gy*2.15).rgb;
 return textureGrad(cast_d,uv,gx*2.15,gy*2.15).rgb;
}
void fragment() {
 float h=world_p.y;
 // Perimeter distance in metres: no squashed grain on the thin return.
 float run=local_p.x+span*.5;
 if (abs(local_n.x)>.5 && local_n.x>0.) run=span + depth*.5-local_p.z;
 else if (abs(local_n.x)>.5) run=span*2.+depth+local_p.z+depth*.5;
 else if (local_n.z<-.5) run=span*2.+depth-(local_p.x+span*.5);
 vec2 uv=vec2(run,h)/1.8;
 vec2 dx=dFdx(uv),dy=dFdy(uv);
 vec2 id=floor(uv);
 vec2 part=fract(uv);
 vec3 mineral=concrete(id,part,dx,dy);
 // Soften the swatch change without inventing a tile border.
 float bx=1.-smoothstep(.0,.13,part.x);
 float by=1.-smoothstep(.0,.13,part.y);
 if (bx>.001) mineral=mix(mineral,concrete(id-vec2(1.,0.),part,dx,dy),bx*.5);
 if (by>.001) mineral=mix(mineral,concrete(id-vec2(0.,1.),part,dx,dy),by*.5);
 // The original paint datum is constant around the turn. Only tiny
 // irregular chips expose the concrete under the paint.
 float line_h=band_height+.005*(cast_noise(vec2(run*23.,6.))-0.5);
 float rubbed_edge=smoothstep(.70,.88,cast_noise(vec2(run*4.8,7.3)));
 float chip_shape=smoothstep(.61,.8,cast_noise(vec2(run*73.,h*85.)));
 float paint_edge=line_h-.016*rubbed_edge-.006*chip_shape*rubbed_edge;
 // The range has a distinct cart/boot contact at the west opening.
 // World-space placements are deliberately different from E08.
 vec2 ws=vec2(world_p.x,h);
 float flakes=max(scrape(ws,vec2(9.42,.911),vec2(.036,.008),.25),scrape(ws,vec2(9.39,.902),vec2(.014,.007),-.34));
 flakes=max(flakes,.76*scrape(ws,vec2(9.32,.19),vec2(.105,.014),.16));
 flakes=max(flakes,.58*scrape(ws,vec2(9.36,.157),vec2(.050,.012),.21));
 float mask=(1.-smoothstep(paint_edge-.0025,paint_edge+.0035,h))*(1.-flakes*.72);
 float lower=1.-smoothstep(.0,.13,h);
 float dust=lower*(.34+.42*cast_noise(vec2(run*4.1,h*24.)));
 // Single abrasion group nearest the cabinet/pedestal, not tiled.
 vec2 approach=vec2((world_p.x-9.36)*5.5,(h-.19)*7.0);
 float abrasion=exp(-dot(approach,approach))*smoothstep(.36,.85,cast_noise(vec2(run*25.,h*34.)));
 float paint_rough=cast_noise(vec2(run*11.,h*31.));
 vec3 painted=vec3(.278,.349,.32)*(0.88+mineral.g*.23+.042*(paint_rough-.5));
 painted=mix(painted,vec3(.357,.348,.299),dust*.46);
 painted=mix(painted,vec3(.325,.348,.299),abrasion*.36);
 float undulation=cast_noise(vec2(run*2.4,h*2.35));
 vec3 result=mix(mix(vec3(.503,.483,.445),mineral,.78)*.85*(.97+.052*undulation),painted,mask);
 // At real elevations the board joints turn on all faces, including chamfer.
 float cf=abs(fract((h-.755)/.779+.5)-.5);
 float aa=max(fwidth(h)/.779,.0005);
 float seam=(1.-smoothstep(.0037,.008+aa,cf))*(1.-mask*.79);
 result*=1.-seam*.16;
 // Two restrained form-tie shadows: their centers lie on actual far face.
 vec2 tie_a=vec2((run-.47)*49.,(h-1.96)*60.);
 vec2 tie_b=vec2((run-1.76)*49.,(h-2.98)*60.);
 result*=1.-.14*max(exp(-dot(tie_a,tie_a)),exp(-dot(tie_b,tie_b)));

 NORMAL_MAP=texture(baked_normal,UV).rgb;
 NORMAL_MAP_DEPTH=.55;
 AO=mix(.99,texture(baked_occlusion,UV).r,.30);
 ALBEDO=result;
 ROUGHNESS=mix(.92,.89,mask);
}
