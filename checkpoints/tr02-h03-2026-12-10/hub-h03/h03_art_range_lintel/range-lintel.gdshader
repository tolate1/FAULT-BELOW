shader_type spatial;
render_mode specular_disabled;
uniform sampler2D cast_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cast_b : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cast_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cast_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D baked_normal : hint_normal, filter_linear_mipmap;
uniform sampler2D baked_occlusion : filter_linear_mipmap;
uniform float span = 3.0153569321533924;
uniform float depth = .22;
varying vec3 local_p;
varying vec3 world_p;
varying vec3 local_n;
void vertex() {
 local_p=VERTEX;
 local_n=NORMAL;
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
 // Above the separate fascia, one actual W02/W03 course remains exposed at 3.871 m.
 // Side endpoints are concealed overlaps from the structural panel; taper before the joins.
 float face=smoothstep(.35,.8,abs(local_n.z));
 float rim_distance=span*.5-abs(local_p.x);
 float end_taper=smoothstep(.13,.395,rim_distance);
 float divider=face;
 float seam_h=3.871;
 float seam=(1.-smoothstep(.004,.012+fwidth(h),abs(h-seam_h)))*end_taper*face;
 vec3 result=mix(vec3(.503,.483,.445),mineral,.78)*.85;
 result*=1.-seam*.125;
 // Bare concrete; restrained settled dust just behind existing fascia, no exposed stain.
 float trim_contact=(1.-smoothstep(3.094,3.138,h))*face;
 result*=1.-.020*trim_contact*mix(.72,1.,cast_noise(vec2(run*4.6,h*29.)));
 NORMAL_MAP=texture(baked_normal,UV).rgb;
 NORMAL_MAP_DEPTH=.55*mix(.20,1.,end_taper*divider);
 AO=mix(.99,texture(baked_occlusion,UV).r,.30);
 ALBEDO=result;
 ROUGHNESS=.94;
}
