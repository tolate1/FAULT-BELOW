shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D tex_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D tex_n : hint_normal, filter_linear_mipmap, repeat_enable;
uniform sampler2D edge_atlas : source_color, filter_linear_mipmap;
uniform sampler2D edge_normal : hint_normal, filter_linear_mipmap;
uniform sampler2D mask_w : filter_linear, repeat_disable;
uniform sampler2D mask_e : filter_linear, repeat_disable;
uniform sampler2D mask_floor : filter_linear, repeat_disable;
uniform sampler2D mask_ceil : filter_linear, repeat_disable;
uniform bool use_slab_edge=false;
uniform bool floor_surface=false;
uniform bool painted=false;
uniform bool route_paint=true;
uniform float tint=.82;
// Compatibility renders only a limited set of lights on a given receiver.
uniform bool lesson_torch_enabled = false;
uniform vec3 lesson_torch_position;
uniform vec3 lesson_torch_forward = vec3(0.,0.,-1.);
varying vec3 wp;
varying vec3 wn;
void vertex(){
 wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;
 wn=normalize(MODEL_NORMAL_MATRIX*NORMAL);
}
float hash(vec2 p){return fract(dot(fract(.1031*vec3(p.xyx)),vec3(13.11,19.17,23.23))*437.55);}
// Opaque visual piers authored by review.gd at z .76 and -1.77.
// They do not have physics bodies. Clip only the local fallback flashlight beam.
bool lesson_pier_blocks(vec3 start, vec3 ray, float center_z){
 vec3 lower=vec3(-1.58,-.01,center_z-.11);
 vec3 upper=vec3(-1.37,2.99,center_z+.11);
 float enter=0., leave=1.;
 for(int ax=0; ax<3; ax++){
  if(abs(ray[ax])<.0001){
   if(start[ax]<lower[ax] || start[ax]>upper[ax]) return false;
  } else {
   float t0=(lower[ax]-start[ax])/ray[ax];
   float t1=(upper[ax]-start[ax])/ray[ax];
   enter=max(enter,min(t0,t1));
   leave=min(leave,max(t0,t1));
   if(enter>leave) return false;
  }
 }
 // Don't shadow a receiver on the visible front face or a point beyond it.
 float trim=.0015/max(length(ray),.003);
 return min(leave,1.-trim)>max(enter,trim)+.0001;
}
void fragment(){
 vec3 n=normalize(wn);
 bool horizontal=abs(n.y)>.63;
 bool side=abs(n.x)>.60;
 float xz=clamp((wp.z+5.625)/9.35,0.,1.);
 float xs=clamp((wp.x+1.61)/3.22,0.,1.);
 float y=clamp(wp.y/4.1,0.,1.);
 vec3 lighting;
 vec2 p; vec3 u; vec3 v;
 if(horizontal){
  p=vec2(wp.x,-wp.z);u=vec3(1,0,0);v=vec3(0,0,-1);
  lighting=n.y>0.?texture(mask_floor,vec2(xz,xs)).rgb:texture(mask_ceil,vec2(xz,xs)).rgb;
 }else if(side){
  p=vec2(wp.z*sign(n.x),wp.y);u=vec3(0,0,sign(n.x));v=vec3(0,1,0);
  lighting=n.x>0.?texture(mask_w,vec2(xz,y)).rgb:texture(mask_e,vec2(xz,y)).rgb;
 }else{
  p=wp.xy;u=vec3(sign(n.z),0,0);v=vec3(0,1,0);
  lighting=vec3(.07,.18,.56+.19*smoothstep(.0,.62,wp.y));
 }
 vec2 q=p*(floor_surface?.59:.65)+vec2(dot(n,vec3(.19,.41,.6)));
 float macro=smoothstep(.20,.80,.5+.24*sin(p.x*1.09+p.y*.52)+.19*cos(p.y*1.64-p.x*.36));
 vec3 ta=texture(tex_a,q).rgb;
 vec3 tb=texture(tex_b,q*.84+vec2(.279,.418)).rgb;
 vec3 raw=mix(ta,tb,.20+.53*macro);
 float lum=dot(raw,vec3(.21,.72,.07));
 vec3 al;
 if(floor_surface){
  al=mix(vec3(.208,.193,.179),raw,.47);
  al=mix(al,vec3(dot(al,vec3(.23,.64,.13))),.55);
  al*=mix(.95,1.035,macro);
  al*=1.-smoothstep(.489,.499,abs(fract((wp.z+.82)/2.36)-.5))*.12;
 }else{
  al=mix(vec3(.312,.288,.258),raw,.61);
  al=mix(al,vec3(lum),.23);
  al*=.93+.12*macro;
  if(painted && !horizontal){
   float h=wp.y-(wp.z< -5.53?1.20:0.);
   float edge=.81+.005*sin(p.x*23.)+.006*sin(p.x*43.);
   float band=1.-smoothstep(edge-.011,edge+.012,h);
   al=mix(al,vec3(.087,.122,.109)*clamp(.72+lum*1.30,.73,1.31),band*.88);
  }
 }
 if(route_paint && floor_surface && n.y>.84 && abs(wp.y)<.018){
  float stripe=1.-smoothstep(.030,.044,abs(wp.x-.964));
  float zones=smoothstep(-1.53,-1.34,wp.z)*(1.-smoothstep(1.72,1.95,wp.z));
  float fract_z=fract((wp.z+.05)*3.0);
  float dash=smoothstep(.22,.29,fract_z)*(1.-smoothstep(.80,.84,fract_z));
  float lead=0.;
  float idx=clamp(floor((2.69-wp.z)/.18),0.,3.);
  vec2 dv=wp.xz-vec2(.67+.105*idx,2.60-.18*idx);
  lead=(1.-smoothstep(.010,.021,abs(dv.y-.49*abs(dv.x)+.039)))*(1.-smoothstep(.110,.125,abs(dv.x)));
  float tail=(1.-smoothstep(.036,.052,abs(wp.x-.782)))*smoothstep(-3.18,-3.02,wp.z)*(1.-smoothstep(-2.49,-2.38,wp.z));
  float wear=.75+.25*hash(floor(wp.xz*91.));
  al=mix(al,vec3(.405,.293,.108),max(lead*.70,max(stripe*zones*dash,tail*.72))*wear);
 }
 vec3 nn=texture(tex_n,q).rgb*2.-1.;
 if(use_slab_edge && n.y<.82){
  float k=1.-smoothstep(.51,.82,n.y);
  al=mix(al,texture(edge_atlas,UV).rgb*.65,k);
  vec3 en=texture(edge_normal,UV).rgb*2.-1.;
  nn=mix(nn,en,k);
 }
 float ao=clamp(lighting.b*1.16,.31,1.);
 ALBEDO=al*tint*mix(.72,1.13,ao);
 EMISSION=al*(vec3(.206,.147,.101)*lighting.r+vec3(.120,.147,.164)*lighting.g)*ao;
 AO=mix(.64,1.,ao);
 ROUGHNESS=floor_surface?.93:.88;
 SPECULAR=floor_surface?.095:.16;
 vec3 world_normal=normalize(n*max(.48,nn.z)+(u*nn.x+v*nn.y)*(floor_surface?.10:.19));
 if (lesson_torch_enabled) {
  // One soft, short-range beam. Gates keep this local approximation inside the
  // damaged passage; the native spotlight still serves models and other rooms.
  vec3 ray=wp-lesson_torch_position;
  float d2=max(dot(ray,ray),.008);
  vec3 heading=ray*inversesqrt(d2);
  float beam=smoothstep(.805,.948,dot(heading,lesson_torch_forward));
  float falloff=(1.0-smoothstep(10.0,34.0,d2))/(1.0+.18*d2);
  float incidence=max(0.0,-dot(world_normal,heading));
  float inside=smoothstep(-2.77,-2.48,wp.z)*(1.0-smoothstep(3.23,3.55,wp.z));
  float light_amount=.84 * beam*falloff*incidence*inside;
  if(light_amount>0. && !lesson_pier_blocks(lesson_torch_position,ray,.76) && !lesson_pier_blocks(lesson_torch_position,ray,-1.77)){
   EMISSION+=al*vec3(1.0,.95,.83)*light_amount;
  }
 }
 NORMAL=normalize((VIEW_MATRIX*vec4(world_normal,0.)).xyz);
}
