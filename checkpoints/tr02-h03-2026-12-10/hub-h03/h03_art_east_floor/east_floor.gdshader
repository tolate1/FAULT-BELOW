shader_type spatial;
render_mode specular_disabled;
uniform sampler2D primary_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D alternate_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int kind = 0; // 0 = wall; 1 = concrete floor; 2 = ceiling.
varying vec3 world_point;
varying vec3 wall_tangent;
void vertex() {
 world_point = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 wall_tangent = normalize(MODEL_MATRIX[0].xyz);
}

uniform bool service_floor_r01 = false;
uniform bool west_public_floor_r04 = true;
uniform sampler2D slab_a : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D slab_b : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D slab_c : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D slab_d : source_color, repeat_disable, filter_linear_mipmap_anisotropic;
uniform sampler2D slab_normal : repeat_disable, filter_linear_mipmap_anisotropic;
float cellhash(vec2 p) {
 return fract(sin(dot(mod(p,vec2(71.0)),vec2(127.1,311.7)))*43758.5453);
}

void fragment() {
 vec3 axis = abs(normalize(mat3(INV_VIEW_MATRIX)*NORMAL));
 vec2 coord = world_point.xz/3.2;
 if (kind == 0 && axis.y < 0.5) {
  float run = dot(world_point,wall_tangent);
  // A 4.45 m room needs more unpainted concrete above the original
  // 3 m wall. Fold its upper section, not the painted base, at 3 m.
  coord = vec2((run + 0.17)/3.2, abs(1.0 - world_point.y/3.0));
 }
 vec2 cell = floor(coord + vec2(0.0,0.00001));
 float variant = step(0.50, fract(dot(cell, vec2(0.382,0.618))));
 vec3 tex;
 if (kind == 1) {
  // Keep the original material and scale. Turn selected square tiles so
  // broad marks don't make arrows or stripes across neighboring bays.
  vec2 within = fract(coord);
  float pick = fract(dot(cell,vec2(.719,.273))+.157);
  if (pick < .25) within = vec2(within.y,1.-within.x);
  else if (pick < .5) within = vec2(1.-within.x,1.-within.y);
  else if (pick < .75) within = vec2(1.-within.y,within.x);
  vec2 tiled = cell + within;
  // Stable mip choice at turns; preserve the texture's actual slab seams.
  vec2 dx=dFdx(coord), dy=dFdy(coord);
  tex=mix(textureGrad(primary_tex,tiled,dx,dy).rgb,textureGrad(alternate_tex,tiled,dx,dy).rgb,variant);
 } else {
  tex=mix(texture(primary_tex,coord).rgb,texture(alternate_tex,coord).rgb,variant);
 }

 if (kind == 1 && service_floor_r01) {
  vec2 g = (world_point.xz - vec2(5.61, -0.61))/1.8;
  vec2 gp = vec2(608.0,632.0)+(world_point.xz-vec2(0.,3.))*33.9;
  // The slab family fills the entire east wing. Only the short neck
  // outside the old centre transitions to the retained V36 finish.
  float service_y = smoothstep(501.,513.,gp.y)*(1.-smoothstep(608.,629.,gp.y));
  // End of the original V36 floor edge: (791,506) to (701,605).
  float old_chord_x = mix(791.,701.,clamp((gp.y-506.)/99.,0.,1.));
  float to_east = gp.x-old_chord_x;
  float neck = service_y*smoothstep(-1.3,1.3,to_east);
  float near_finish = neck*(1.-smoothstep(1.0,20.,to_east));
  float east = max(smoothstep(755.,788.,gp.x), neck);
  // Protect physical cabinet footprints, not the whole visible aisle.
  // Bounds measured across nine complete purchase animations in Godot.
  float c_cards = 167.+51.*clamp(round((gp.x-167.)/51.),0.,4.);
  float c_draw = 189.+60.*clamp(round((gp.x-189.)/60.),0.,3.);
  vec2 q_card = abs(gp-vec2(c_cards,724.423))-vec2(23.797,12.831);
  vec2 q_draw = abs(gp-vec2(c_draw,343.797))-vec2(23.797,13.051);
  float d_card=length(max(q_card,vec2(0.)));
  float d_draw=length(max(q_draw,vec2(0.)));
  float guard = smoothstep(2.5,8.5,min(d_card,d_draw));
  float west = float(west_public_floor_r04) * (1.-smoothstep(492.,515.,gp.x)) * guard;
  float coverage = max(east,west);
  // Preserve the established floor at the open zone transitions.
  vec2 cell_id = floor(g);
  vec2 local = fract(g);
  vec2 dx2 = dFdx(g);
  vec2 dy2 = dFdy(g);
  float variant_id = cellhash(cell_id);
  if (coverage > 0.0001) {
  vec3 cement;
  if (variant_id < .25) cement = textureGrad(slab_a,local,dx2,dy2).rgb;
  else if (variant_id < .5) cement = textureGrad(slab_b,local,dx2,dy2).rgb;
  else if (variant_id < .75) cement = textureGrad(slab_c,local,dx2,dy2).rgb;
  else cement = textureGrad(slab_d,local,dx2,dy2).rgb;
  vec2 space_to_joint = min(local,1.0-local);
  float aa = max(abs(dx2.x)+abs(dy2.x),abs(dx2.y)+abs(dy2.y))*.48;
  float seam = 1.0 - smoothstep(.00168,.0028+aa,min(space_to_joint.x,space_to_joint.y));
  seam *= 1.-smoothstep(.004,.016,aa);
  cement = max(vec3(0.),(cement - vec3(.14))*1.12 + vec3(.185));
  cement *= 1.-seam*.17;
  // Dry dust follows actual closed wall sections; route centre stays readable.
  float dust_west=exp(-max(0.,gp.x-799.)/3.5);
  float east_wall_mask=1.-smoothstep(536.,551.,gp.y)+smoothstep(633.,646.,gp.y);
  float dust_east=exp(-abs(gp.x-932.)/3.)*east_wall_mask;
  float edge_dust=clamp(max(dust_west,dust_east),0.,1.) * step(.00001,east);
  vec2 low_wall = (gp-vec2(142.,535.))/vec2(26.,10.);
  vec2 workshop = (gp-vec2(163.,473.))/vec2(10.,19.);
  float closest_foot = min(d_card,d_draw);
  float cabinet_dust = (1.-smoothstep(6.,12.,closest_foot))*(.2+.22*cellhash(floor(gp/11.)));
  edge_dust += step(.00001,west)*(.41*exp(-dot(low_wall,low_wall))+.29*exp(-dot(workshop,workshop))+cabinet_dust);
  cement *= 1.-edge_dust*.16;
  // Singular local marks anchored to actual wall bends, distinct from the slab material.
  vec2 edge0=(gp-vec2(803.,674.))/vec2(13.,20.);
  vec2 edge1=(gp-vec2(924.,655.))/vec2(9.,19.);
  vec2 track=(gp-vec2(873.,664.))/vec2(4.,15.);
  float local_marks = exp(-dot(edge0,edge0))*.12 + exp(-dot(edge1,edge1))*.13;
  local_marks += exp(-dot(track,track))*.04*(.7+.3*sin(gp.y*.19));
  cement *= 1.-local_marks*step(.00001,east);
  // One authored traffic lane, not repeated in each slab.
  float lane_delta=(gp.x-(846.+.37*(gp.y-598.)))/20.;
  float lane=exp(-lane_delta*lane_delta);
  float route_west = (gp.y-(548.+.16*(420.-gp.x)))/22.;
  float wear_west = exp(-route_west*route_west)*.045;
  cement *= 1.+lane*.075*step(.00001,east)+wear_west*step(.00001,west);
  tex=mix(tex,cement,coverage);
  // UV tangent basis is explicitly reconstructed because the old planar mesh has no tangent array.
  vec3 nmap=textureGrad(slab_normal,vec2(.035)+vec2(local.x,1.-local.y)*.697,dx2*vec2(.697,-.697),dy2*vec2(.697,-.697)).rgb*2.-1.;
  vec3 changed=normalize((VIEW_MATRIX*vec4(nmap.x,1.8,nmap.y,0.)).xyz);
  NORMAL=normalize(mix(NORMAL,changed,coverage*.30));
  }
 }
 ALBEDO = tex;
 ROUGHNESS = 0.95;
 METALLIC = 0.0;
}
