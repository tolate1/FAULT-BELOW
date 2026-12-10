shader_type spatial;
render_mode specular_disabled;
uniform sampler2D primary_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D alternate_tex : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform int kind = 0; // 0 = wall; 1 = concrete floor; 2 = ceiling.
// Only the primary archive ceiling uses the W18 shader instance.
uniform vec2 w18_min;
uniform vec2 w18_max;
uniform float w18_feather = 0.32448378; // 11 measured blueprint pixels
uniform sampler2D cast_a : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cast_b : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cast_c : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D cast_d : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D baked_normal : hint_normal, filter_linear_mipmap;
uniform sampler2D baked_occlusion : filter_linear_mipmap;
uniform vec4 bake_window = vec4(.0948378,.1976401,.9051622,.8023599);
// W19 is east of W18 on the same legacy plane. The two X fades sum to one over 11 px.
uniform vec2 w19_min;
uniform vec2 w19_max;
uniform float w19_feather = .32448378;
uniform sampler2D baked_normal_east : hint_normal, filter_linear_mipmap;
uniform sampler2D baked_occlusion_east : filter_linear_mipmap;
uniform vec4 bake_window_east = vec4(.11902655,.19764012,.88097345,.80235988);
// W21 is a third disjoint mask on the original continuous ceiling plane.
uniform vec2 w21_min;
uniform vec2 w21_max;
uniform float w21_feather = .32448378;
uniform sampler2D baked_normal_prep : hint_normal, filter_linear_mipmap;
uniform sampler2D baked_occlusion_prep : filter_linear_mipmap;
uniform vec4 bake_window_prep = vec4(.14321534,.29439528,.85678466,.70560472);
// W22 localized service-ceiling bay, disjoint from all previously accepted masks.
uniform vec2 w22_min;
uniform vec2 w22_max;
uniform float w22_feather = .32448378;
uniform sampler2D baked_normal_service : hint_normal, filter_linear_mipmap;
uniform sampler2D baked_occlusion_service : filter_linear_mipmap;
uniform vec4 bake_window_service = vec4(0.11504425,0.09115044,0.88495575,0.90884956);
// W24 range ceiling, exclusively in the bay of the original warm fixture.
uniform vec2 w24_min;
uniform vec2 w24_max;
uniform float w24_feather = .32448378;
uniform sampler2D baked_normal_range : hint_normal, filter_linear_mipmap;
uniform sampler2D baked_occlusion_range : filter_linear_mipmap;
uniform vec4 bake_window_range = vec4(0.08185841,0.24778761,0.91814159,0.75221239);
varying vec3 world_point;
varying vec3 wall_tangent;
void vertex() {
 world_point = (MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
 wall_tangent = normalize(MODEL_MATRIX[0].xyz);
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
 // Keep exact old tex and normals outside the interior archive window.
 vec2 q=world_point.xz;
 vec2 edge=min(q-w18_min,w18_max-q);
 float mask=smoothstep(0.0,w18_feather,edge.x)*smoothstep(0.0,w18_feather,edge.y);
 vec3 legacy_before_patches=tex;
 vec3 legacy_normal_before_patches=NORMAL;
 vec3 weighted_w18_micro=vec3(0.0);
 if (kind==2 && mask>0.0) {
  vec2 pane=(q-w18_min)/(w18_max-w18_min);
  vec2 m=q*.43+vec2(.21,.17);
  // Four physical rough-cast samples at different direction/phase. No periodic dirt stamp.
  vec3 a=texture(cast_a,m).rgb;
  vec3 b=texture(cast_b,vec2(-m.y,m.x)+vec2(.39,.55)).rgb;
  vec3 c=texture(cast_c,vec2(m.x,-m.y)+vec2(.49,.11)).rgb;
  vec3 d=texture(cast_d,m+vec2(.63,.81)).rgb;
  vec3 grain=mix(mix(a,b,smoothstep(.15,.80,pane.x)),mix(c,d,smoothstep(.20,.88,pane.x)),smoothstep(.15,.88,pane.y));
  // Match old clean slab luminance without its dark clouds. No additive light.
  vec3 clean=grain*vec3(.785,.809,.766);
  // Registered cast/formwork courses from measured rows in the original ceiling tile.
  // Keep the existing X-running seams aligned, independent of the old mottled albedo.
  float tile_y=fract(coord.y)*768.0;
  vec4 dist=abs(vec4(tile_y)-vec4(20.5,258.5,485.5,702.5));
  float joint_range=min(min(dist.x,dist.y),min(dist.z,dist.w));
  float trough=1.0-smoothstep(1.0,12.5,joint_range);
  vec4 shoulder=abs(vec4(tile_y)-vec4(33.0,272.0,498.0,715.0));
  float lip=1.0-smoothstep(0.0,5.0,min(min(shoulder.x,shoulder.y),min(shoulder.z,shoulder.w)));
  clean*=1.0-.141*trough+.023*lip;

  vec2 buv=mix(bake_window.xy,bake_window.zw,pane);
  vec3 baked=texture(baked_normal,buv).rgb*2.0-1.0;
  clean*=mix(1.0,texture(baked_occlusion,buv).r,.145);
  // This existing procedural ceiling mesh has no UV tangents. Use its world-aligned plan axes.
  vec3 micro=vec3(baked.x,0.0,-baked.y);
  weighted_w18_micro=(mat3(VIEW_MATRIX)*micro)*(.26*mask);
  NORMAL=normalize(NORMAL + (mat3(VIEW_MATRIX)*micro)*(.26*mask));
  tex=mix(tex,clean,mask);
 }
 // Apply the east delta to the same inherited surface as W18, not a second mix.
 vec2 east_edge=min(q-w19_min,w19_max-q);
 float east_mask=smoothstep(0.0,w19_feather,east_edge.x)*smoothstep(0.0,w19_feather,east_edge.y);
 if (kind==2 && east_mask>0.0) {
  vec2 pane=(q-w19_min)/(w19_max-w19_min);
  vec2 m=q*.43+vec2(.21,.17);
  // Start with exact W18 eastern cast samples and global phase, then vary continuously east.
  vec3 b=texture(cast_b,vec2(-m.y,m.x)+vec2(.39,.55)).rgb;
  vec3 d=texture(cast_d,m+vec2(.63,.81)).rgb;
  float row=smoothstep(.15,.88,pane.y);
  vec3 join_grain=mix(b,d,row);
  vec3 ea=texture(cast_a,vec2(m.y,-m.x)+vec2(.71,.34)).rgb;
  vec3 ec=texture(cast_c,vec2(-m.x,m.y)+vec2(.22,.62)).rgb;
  vec3 east_grain=mix(ea,ec,smoothstep(.10,.93,pane.y));
  vec3 grain=mix(join_grain,east_grain,smoothstep(.16,.88,pane.x));
  vec3 clean=grain*vec3(.785,.809,.766);
  // Continue the same global registered X-running seam courses, no restart at east UV.
  float tile_y=fract(coord.y)*768.0;
  vec4 dist=abs(vec4(tile_y)-vec4(20.5,258.5,485.5,702.5));
  float joint_range=min(min(dist.x,dist.y),min(dist.z,dist.w));
  float trough=1.0-smoothstep(1.0,12.5,joint_range);
  vec4 shoulder=abs(vec4(tile_y)-vec4(33.0,272.0,498.0,715.0));
  float lip=1.0-smoothstep(0.0,5.0,min(min(shoulder.x,shoulder.y),min(shoulder.z,shoulder.w)));
  clean*=1.0-.141*trough+.023*lip;
  vec2 buv=mix(bake_window_east.xy,bake_window_east.zw,pane);
  vec3 baked=texture(baked_normal_east,buv).rgb*2.0-1.0;
  clean*=mix(1.0,texture(baked_occlusion_east,buv).r,.145);
  vec3 micro=vec3(baked.x,0.0,-baked.y);
  NORMAL=normalize(legacy_normal_before_patches+weighted_w18_micro+(mat3(VIEW_MATRIX)*micro)*(.26*east_mask));
  tex+=east_mask*(clean-legacy_before_patches);
 }
 // Prep box is disjoint from both accepted archive masks; all use one legacy term.
 vec2 prep_edge=min(q-w21_min,w21_max-q);
 float prep_mask=smoothstep(0.0,w21_feather,prep_edge.x)*smoothstep(0.0,w21_feather,prep_edge.y);
 if (kind==2 && prep_mask>0.0) {
  vec2 pane=(q-w21_min)/(w21_max-w21_min);
  vec2 m=q*.43+vec2(.34,.18);
  vec3 p_a=texture(cast_a,m).rgb;
  vec3 p_b=texture(cast_b,vec2(-m.y,m.x)+vec2(.50,.18)).rgb;
  vec3 p_c=texture(cast_c,vec2(m.x,-m.y)+vec2(.13,.41)).rgb;
  vec3 p_d=texture(cast_d,m+vec2(.44,.67)).rgb;
  vec3 grain=mix(mix(p_a,p_b,smoothstep(.15,.80,pane.x)),mix(p_c,p_d,smoothstep(.20,.88,pane.x)),smoothstep(.15,.88,pane.y));
  // Neutral, muted prep concrete; no glow contribution or duplicate stain pattern.
  vec3 clean=grain*vec3(.762,.786,.756);
  float tile_y=fract(coord.y)*768.0;
  vec4 dist=abs(vec4(tile_y)-vec4(20.5,258.5,485.5,702.5));
  float joint_range=min(min(dist.x,dist.y),min(dist.z,dist.w));
  float trough=1.0-smoothstep(1.0,12.5,joint_range);
  vec4 shoulder=abs(vec4(tile_y)-vec4(33.0,272.0,498.0,715.0));
  float lip=1.0-smoothstep(0.0,5.0,min(min(shoulder.x,shoulder.y),min(shoulder.z,shoulder.w)));
  clean*=1.0-.141*trough+.023*lip;
  // A single indistinct compression rub at the short periphery, away from fixture.
  vec2 local_rub=(pane-vec2(.257,.762))/vec2(.037,.024);
  clean*=1.0-.035*exp(-dot(local_rub,local_rub));
  vec2 buv=mix(bake_window_prep.xy,bake_window_prep.zw,pane);
  vec3 baked=texture(baked_normal_prep,buv).rgb*2.0-1.0;
  clean*=mix(1.0,texture(baked_occlusion_prep,buv).r,.145);
  vec3 micro=vec3(baked.x,0.0,-baked.y);
  NORMAL=normalize(legacy_normal_before_patches+(mat3(VIEW_MATRIX)*micro)*(.26*prep_mask));
  tex+=prep_mask*(clean-legacy_before_patches);
 }
 // The service patch is an independent delta from the same inherited ceiling sample.
 vec2 service_edge=min(q-w22_min,w22_max-q);
 float service_mask=smoothstep(0.0,w22_feather,service_edge.x)*smoothstep(0.0,w22_feather,service_edge.y);
 if (kind==2 && service_mask>0.0) {
  vec2 pane=(q-w22_min)/(w22_max-w22_min);
  vec2 m=q*.43+vec2(.24,.24);
  vec3 s_a=texture(cast_a,m).rgb;
  vec3 s_b=texture(cast_b,vec2(-m.y,m.x)+vec2(.39,.55)).rgb;
  vec3 s_c=texture(cast_c,vec2(m.x,-m.y)+vec2(.31,.67)).rgb;
  vec3 s_d=texture(cast_d,m+vec2(.52,.61)).rgb;
  vec3 grain=mix(mix(s_a,s_b,smoothstep(.15,.80,pane.x)),mix(s_c,s_d,smoothstep(.20,.88,pane.x)),smoothstep(.15,.88,pane.y));
  // Match approved prep scale and tonal family without altering the installed light.
  vec3 clean=grain*vec3(.764,.787,.752);
  // All original registered X-running seam courses continue globally.
  float tile_y=fract(coord.y)*768.0;
  vec4 dist=abs(vec4(tile_y)-vec4(20.5,258.5,485.5,702.5));
  float joint_range=min(min(dist.x,dist.y),min(dist.z,dist.w));
  float trough=1.0-smoothstep(1.0,12.5,joint_range);
  vec4 shoulder=abs(vec4(tile_y)-vec4(33.0,272.0,498.0,715.0));
  float lip=1.0-smoothstep(0.0,5.0,min(min(shoulder.x,shoulder.y),min(shoulder.z,shoulder.w)));
  clean*=1.0-.141*trough+.023*lip;
  // A single short, quiet deposit along the service fixture edge; no ring or patterned grime.
  vec2 fixture_contact=(pane-vec2(.463,.361))/vec2(.032,.016);
  clean*=1.0-.022*exp(-dot(fixture_contact,fixture_contact));
  vec2 buv=mix(bake_window_service.xy,bake_window_service.zw,pane);
  vec3 baked=texture(baked_normal_service,buv).rgb*2.0-1.0;
  clean*=mix(1.0,texture(baked_occlusion_service,buv).r,.145);
  vec3 micro=vec3(baked.x,0.0,-baked.y);
  NORMAL=normalize(legacy_normal_before_patches+(mat3(VIEW_MATRIX)*micro)*(.26*service_mask));
  tex+=service_mask*(clean-legacy_before_patches);
 }
 // The range receives an independent additive delta from the original mesh sample.
 vec2 range_edge=min(q-w24_min,w24_max-q);
 float range_mask=smoothstep(0.0,w24_feather,range_edge.x)*smoothstep(0.0,w24_feather,range_edge.y);
 if (kind==2 && range_mask>0.0) {
  vec2 pane=(q-w24_min)/(w24_max-w24_min);
  vec2 m=q*.43+vec2(.24,.22);
  vec3 r_a=texture(cast_a,m).rgb;
  vec3 r_b=texture(cast_b,vec2(-m.y,m.x)+vec2(.39,.55)).rgb;
  vec3 r_c=texture(cast_c,vec2(m.x,-m.y)+vec2(.31,.67)).rgb;
  vec3 r_d=texture(cast_d,m+vec2(.52,.61)).rgb;
  vec3 grain=mix(mix(r_a,r_b,smoothstep(.15,.80,pane.x)),mix(r_c,r_d,smoothstep(.20,.88,pane.x)),smoothstep(.15,.88,pane.y));
  // Existing warm light supplies the falloff. Concrete stays unlit, neutral and matte.
  vec3 clean=grain*vec3(.764,.784,.754);
  float tile_y=fract(coord.y)*768.0;
  vec4 dist=abs(vec4(tile_y)-vec4(20.5,258.5,485.5,702.5));
  float joint_range=min(min(dist.x,dist.y),min(dist.z,dist.w));
  float trough=1.0-smoothstep(1.0,12.5,joint_range);
  vec4 shoulder=abs(vec4(tile_y)-vec4(33.0,272.0,498.0,715.0));
  float lip=1.0-smoothstep(0.0,5.0,min(min(shoulder.x,shoulder.y),min(shoulder.z,shoulder.w)));
  clean*=1.0-.141*trough+.023*lip;
  vec2 buv=mix(bake_window_range.xy,bake_window_range.zw,pane);
  vec3 baked=texture(baked_normal_range,buv).rgb*2.0-1.0;
  clean*=mix(1.0,texture(baked_occlusion_range,buv).r,.145);
  vec3 micro=vec3(baked.x,0.0,-baked.y);
  NORMAL=normalize(legacy_normal_before_patches+(mat3(VIEW_MATRIX)*micro)*(.26*range_mask));
  tex+=range_mask*(clean-legacy_before_patches);
 }
 ALBEDO = tex;
 ROUGHNESS = 0.95;
 METALLIC = 0.0;
}
