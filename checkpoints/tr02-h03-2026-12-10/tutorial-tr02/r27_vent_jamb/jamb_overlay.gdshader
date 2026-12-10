shader_type spatial;
render_mode specular_schlick_ggx;

uniform sampler2D baked_base : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D baked_normal : hint_normal, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D baked_ao : filter_linear_mipmap, repeat_disable;
uniform sampler2D baked_roughness : filter_linear_mipmap, repeat_disable;
uniform float procedure_wear=.40;
uniform vec4 tint : source_color = vec4(.3,.34,.30,1);

varying vec3 pos;
varying vec3 n;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;n=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
void fragment() {
 vec3 lp=pos-vec3(-.311,2.26,-9.88);
 vec3 unit=normalize(n);
 vec3 t=vec3(1.,0.,0.);
 vec3 b=vec3(0.,1.,0.);
 float s=lp.x+.048;
 float h=lp.y+1.06;
 float x0=unit.z<0. ? .060 : .145;
 if (abs(unit.x)>.5) {
  t=vec3(0.,0.,1.);
  s=lp.z+.1315;
  x0=unit.x>0. ? .230 : .375;
 } else if (abs(unit.y)>.5) {
  b=vec3(0.,0.,1.);
  h=lp.z+.1315;
  x0=unit.y>0. ? .550 : .635;
 }
 // Authored in Blender v-up. Imported image and Godot use v-down.
 vec2 uv=vec2(x0+.40*s,.930-.40*h);
 vec3 m=texture(baked_normal,uv).rgb*2.-1.;
 vec3 world=normalize(unit*max(.35,m.z)+(t*m.x+b*m.y)*.45);
 NORMAL=normalize(mat3(VIEW_MATRIX)*world);
 ALBEDO=texture(baked_base,uv).rgb;
 ROUGHNESS=texture(baked_roughness,uv).r;
 AO=mix(.995,texture(baked_ao,uv).r,.30);
 SPECULAR=.13;
 METALLIC=0.;
}
