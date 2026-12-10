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
  NORMAL=normalize(NORMAL + (mat3(VIEW_MATRIX)*micro)*(.26*mask));
  tex=mix(tex,clean,mask);
 }
 ALBEDO = tex;
 ROUGHNESS = 0.95;
 METALLIC = 0.0;
}
