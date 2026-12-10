shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D baked_base : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D baked_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D baked_ao : filter_linear_mipmap, repeat_disable;
uniform sampler2D baked_roughness : filter_linear_mipmap, repeat_disable;
// Preserve original enamel controls while giving the old BoxMesh its analytic atlas.
uniform float procedure_wear=.40;
uniform vec4 tint : source_color = vec4(.30980392,.36470588,.32156863,1.);
varying vec3 pos;
varying vec3 n;
varying vec3 lp;
varying vec3 ln;
varying vec3 mx;
varying vec3 my;
varying vec3 mz;

void vertex() {
 pos=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;
 n=normalize(MODEL_NORMAL_MATRIX*NORMAL);
 lp=VERTEX;
 ln=NORMAL;
 mx=MODEL_NORMAL_MATRIX[0];
 my=MODEL_NORMAL_MATRIX[1];
 mz=MODEL_NORMAL_MATRIX[2];
}
void fragment() {
 vec3 local_n=normalize(ln);
 vec3 t=vec3(1.,0.,0.);
 vec3 b=vec3(0.,1.,0.);
 float s=lp.x+.048;
 float h=lp.y+1.06;
 float x0=local_n.z<0. ? .060 : .145;
 if (abs(local_n.x)>.5) {
  t=vec3(0.,0.,1.);
  s=lp.z+.1315;
  x0=local_n.x>0. ? .230 : .375;
 } else if (abs(local_n.y)>.5) {
  b=vec3(0.,0.,1.);
  h=lp.z+.1315;
  x0=local_n.y>0. ? .550 : .635;
 }
 // Authored in Blender v-up. Imported image and Godot use v-down.
 vec2 uv=vec2(x0+.40*s,.930-.40*h);
 vec3 m=texture(baked_normal,uv).rgb*2.-1.;
 mat3 orientation=mat3(mx,my,mz);
 vec3 world=normalize(orientation*(local_n*max(.35,m.z)+(t*m.x+b*m.y)*.45));
 NORMAL=normalize(mat3(VIEW_MATRIX)*world);
 vec3 finish=texture(baked_base,uv).rgb;
 // Calibrate against the native tint in the same sampling space rather than adding light.
 vec3 reference=texture(baked_base,vec2(.875,.960)).rgb;
 vec3 tint_weight=clamp(tint.rgb/max(reference,vec3(.02)),vec3(.86),vec3(1.14));
 vec2 v=abs(n.y)>.5?pos.xz:(abs(n.z)>.5?pos.xy:pos.zy);
 float micro=sin(dot(v,vec2(71.3,136.7)))*sin(dot(v,vec2(82.4,-61.1)));
 finish*=mix(vec3(1.),tint_weight,.24);
 ALBEDO=finish*(1.+micro*.011*procedure_wear);
 ROUGHNESS=texture(baked_roughness,uv).r;
 AO=mix(.995,texture(baked_ao,uv).r,.30);
 SPECULAR=.13;
 METALLIC=0.;
}
