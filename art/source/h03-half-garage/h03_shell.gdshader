shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
uniform vec3 concrete : source_color=vec3(.39,.40,.37);
uniform vec3 lower : source_color=vec3(.20,.25,.20);
uniform bool wainscot=false;
uniform bool slab=false;
varying vec3 wp;
float hash21(vec2 p){return fract(sin(dot(p,vec2(125.1,311.7)))*43758.5453);}
void vertex(){ wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz; }
void fragment(){
 vec2 q=slab ? wp.xz : vec2(wp.x+wp.z,wp.y);
 vec2 f=fract(q*vec2(.46,.51));
 float formwork = max(1.-smoothstep(.0,.009,min(f.x,1.-f.x)),(1.-smoothstep(.0,.008,min(f.y,1.-f.y)))*.32);
 float aggregate = hash21(floor(q*111.));
 float stain = sin(q.x*.62+sin(q.y*.91)*.8)*sin(q.y*.71+.8);
 vec3 c=concrete*(.96+.05*stain + (aggregate-.5)*.045 - formwork*.055);
 if(wainscot){
  float e=1.04 + sin(q.x*20.)*.008 + sin(q.x*57.)*.003;
  c=mix(c,lower*(.96+(aggregate-.5)*.05),1.-smoothstep(e-.008,e+.008,wp.y));
  c*=mix(.85,1.,smoothstep(.0,.24,wp.y));
 }
 ALBEDO=c; ROUGHNESS=.89; SPECULAR=.20;
}
