shader_type spatial;
render_mode specular_disabled;
uniform sampler2D cast_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cast_b : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cast_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cast_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D baked_normal : hint_normal, filter_linear_mipmap;
uniform sampler2D baked_occlusion : filter_linear_mipmap;
uniform float span = 2.86786430678466;
uniform float depth = .22;
uniform float band_height = .93;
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
 // The header is above the painted datum, do not put a dado on it.
 float close_end=smoothstep(.04,.31,min(run,span-run));
 float end_taper=close_end;
 float divider=1.;
 float seam_h=3.77;
 float seam=(1.-smoothstep(.005,.017+fwidth(h),abs(h-seam_h)))*close_end;
 vec3 result=mix(vec3(.503,.483,.445),mineral,.78)*.85;
 result*=1.-seam*.112;
 // One low trim contact dust gradient, bounded to this element only.
 float trim_contact=(1.-smoothstep(3.045,3.148,h))*smoothstep(.25,.68,cast_noise(vec2(run*6.7,h*31.)));
 result=mix(result,result*vec3(.88,.873,.848),trim_contact*.20);
 vec2 joint=vec2((run-1.84)*53.,(h-3.78)*52.);
 float tie=exp(-dot(joint,joint));
 result*=1.-.10*tie*step(.8,local_n.z);
 float mask=0.;
 NORMAL_MAP=texture(baked_normal,UV).rgb;
 NORMAL_MAP_DEPTH=.55*mix(.20,1.,end_taper*divider);
 AO=mix(.99,texture(baked_occlusion,UV).r,.30);
 ALBEDO=result;
 ROUGHNESS=mix(.92,.89,mask);
}
