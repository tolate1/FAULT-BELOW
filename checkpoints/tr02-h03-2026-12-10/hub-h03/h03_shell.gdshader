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
 ALBEDO = tex;
 ROUGHNESS = 0.95;
 METALLIC = 0.0;
}
