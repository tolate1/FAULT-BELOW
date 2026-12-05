shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;

// Linear data: red pigment value, green roughness, blue painted relief.
uniform sampler2D wardrobe_atlas : filter_linear_mipmap_anisotropic, repeat_disable;
// R/G: signed tangent slopes. B: material-specific abrasion or residue.
uniform sampler2D wardrobe_relief : filter_linear_mipmap_anisotropic, repeat_disable;
// De-lit pigment samples from the approved P-07 material sheet.
uniform sampler2D p07_detail : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool is_p07 = false;
uniform vec4 signal_tint : source_color = vec4(1.0);
uniform float signal_amount = 0.0;
uniform float apron_bend = 0.0;

// False in game; the capture fixture can show an object-space 25 mm grid.
uniform bool wardrobe_uv_debug = false;
// 1: actual atlas texels; 0: object-space yarn/detail diagnostic.
uniform int wardrobe_grid_source = 0;
uniform bool p07_metric_detail = true;
varying vec3 wardrobe_point;
varying vec3 wardrobe_normal;

void vertex() {
 // Pre-deformation coordinates keep fibres pinned to the flexing apron.
 wardrobe_point = VERTEX * length(MODEL_MATRIX[0].xyz);
 wardrobe_normal = NORMAL;
 VERTEX.z -= apron_bend * (1.0 - smoothstep(-0.370,0.105,VERTEX.y));
}

float weave_sheet(vec2 metric, float threads, float style, float footprint_in_metres) {
 vec2 weave = metric * threads;
 float px = footprint_in_metres * threads;
 float stable = 1.0 - smoothstep(0.17, 0.56, px);
 float warp = sin(6.2831853 * weave.x);
 float weft = sin(6.2831853 * weave.y);
 float twill = sin(6.2831853 * (weave.x * 0.51 + weave.y * 0.73));
 return stable * mix(warp * weft * 0.74 + twill * 0.26,
                     warp * 0.64 + weft * twill * 0.36, style);
}

float unfiltered_stretch(vec3 mx, vec3 my, vec2 tx, vec2 ty) {
 // Principal stretches of the local surface-to-atlas mapping. The common
 // determinant cancels in the aspect ratio, including at the wrap seam.
 vec3 a = mx * ty.y - my * tx.y;
 vec3 b = my * tx.x - mx * ty.x;
 float tr = dot(a,a) + dot(b,b);
 float area = length(cross(a,b));
 if (tr <= 0.0) { return 1.0; }
 return (tr + sqrt(max(0.0, tr * tr - 4.0 * area * area))) /
        max(2.0 * area, tr * 0.024);
}

float speckle_hash(vec3 p) {
 vec3 q = fract(p * 0.1031);
 q += dot(q, q.yzx + 33.33);
 return fract((q.x + q.y) * q.z);
}

float metric_speckle(vec3 p) {
 vec3 cell = floor(p);
 vec3 f = fract(p);
 vec3 u = f * f * (3.0 - 2.0 * f);
 float a = mix(speckle_hash(cell), speckle_hash(cell + vec3(1,0,0)), u.x);
 float b = mix(speckle_hash(cell + vec3(0,1,0)), speckle_hash(cell + vec3(1,1,0)), u.x);
 float c = mix(speckle_hash(cell + vec3(0,0,1)), speckle_hash(cell + vec3(1,0,1)), u.x);
 float d = mix(speckle_hash(cell + vec3(0,1,1)), speckle_hash(cell + vec3(1,1,1)), u.x);
 return mix(mix(a,b,u.y), mix(c,d,u.y), u.z) - 0.5;
}

float metric_grid(vec2 p) {
 vec2 q = p / 0.025;
 vec2 border = min(fract(q), 1.0 - fract(q));
 vec2 aa = max(fwidth(q), vec2(0.001));
 vec2 g = 1.0 - smoothstep(vec2(0.043), vec2(0.043) + aa, border);
 return max(g.x, g.y);
}

vec3 ref_sample(vec2 p, vec2 ddx, vec2 ddy, vec2 corner) {
 const float span = 240.0 / 512.0;
 vec2 uv = corner * 0.5 + vec2(8.0 / 512.0) + fract(p) * span;
 return textureGrad(p07_detail, uv, ddx * span, ddy * span).rgb;
}

void fragment() {
 float id = clamp(floor(UV2.x + 0.5), 0.0, 15.0);
 vec2 tile = vec2(mod(id, 4.0), floor(id * 0.25));
 // Use gradients before wrapping, so the longitudinal UV seam does not choose
 // a coarse mip. The 8 px baked gutters keep neighbouring materials separate.
 float u = UV2.y > 0.5 ? clamp(UV.x, 0.0, 1.0) : fract(UV.x);
 vec2 local = vec2(u, clamp(UV.y, 0.0, 1.0));
 vec2 gradx = dFdx(UV);
 vec2 grady = dFdy(UV);
 const float tile_scale = 240.0 / 1024.0;
 vec2 coords = (tile * 256.0 + vec2(8.0)) / 1024.0 + local * tile_scale;
 vec3 wx = dFdx(wardrobe_point);
 vec3 wy = dFdy(wardrobe_point);
 vec2 atlas_dx=gradx*tile_scale;
 vec2 atlas_dy=grady*tile_scale;
 float stretch=1.0;
 float warped=0.0;
 if (is_p07 && p07_metric_detail) {
  stretch = unfiltered_stretch(wx, wy, gradx, grady);
  warped = smoothstep(1.65, 4.2, stretch);
 }
 // Keep the broad painted wear while filtering oversize high-frequency
 // features on skinny strips. The detail is restored at a physical scale.
 float atlas_pixels = 1024.0 * max(length(atlas_dx),length(atlas_dy));
 float soften = warped * (1.0 - smoothstep(3.5, 6.3, atlas_pixels));
 vec3 painted = textureGrad(wardrobe_atlas, coords, atlas_dx, atlas_dy).rgb;
 if (soften > 0.01) {
  painted = mix(painted, textureLod(wardrobe_atlas, coords, 2.65).rgb, soften * 0.88);
 }
 // Dim small contrast at distance; preserve large shape/material groups.
 float footprint = max(length(gradx), length(grady));
 float strength = mix(1.0, 0.44, smoothstep(0.036, 0.145, footprint));
 float pigment = (painted.r - 0.50) * 1.40 + (painted.b - 0.50) * 0.19;
 vec3 base = COLOR.rgb * clamp(1.0 + pigment * strength, 0.48, 1.52);
 vec3 relief = textureGrad(wardrobe_relief, coords, atlas_dx, atlas_dy).rgb;
 if (soften > 0.01) {
  relief = mix(relief, textureLod(wardrobe_relief, coords, 2.65).rgb, soften * 0.92);
 }
 // A cotangent basis from the current pixels follows all animated parts,
 // including the flexing apron, without a new tangent/vertex asset.
 vec3 dx = dFdx(VERTEX);
 vec3 dy = dFdy(VERTEX);
 vec3 face_normal = normalize(NORMAL);
 vec3 tangent = cross(dy, face_normal) * gradx.x + cross(face_normal, dx) * grady.x;
 vec3 bitangent = cross(dy, face_normal) * gradx.y + cross(face_normal, dx) * grady.y;
 float basis_size = max(dot(tangent, tangent), dot(bitangent, bitangent));
 float detail_fade = 1.0 - smoothstep(0.030, 0.102, footprint);
 if (basis_size > 1e-11) {
  vec2 slope = clamp((relief.xy - vec2(128.0 / 255.0)) * 2.0, vec2(-0.27), vec2(0.27));
  float relief_gain = (id == 2.0 || id == 9.0) ? 0.77 : 0.83;
  NORMAL = normalize(face_normal + (tangent * slope.x + bitangent * slope.y) *
                     inversesqrt(basis_size) * detail_fade * relief_gain);
 }
 // No UV stretch on the actual fibres, even through uneven tapers.
 bool woven = id == 0.0 || id == 3.0 || id == 4.0 || id == 6.0 ||
              id == 11.0 || id == 13.0 || id == 1.0 || id == 8.0 || id == 12.0;
 vec3 abs_l = abs(normalize(wardrobe_normal));
 // Derivatives before the per-material branch keep mixed material edges
 // well defined, including adjacent triangles at the visor and cuff.
 vec3 metres_per_pixel = vec3(max(length(wx.zy), length(wy.zy)),
                              max(length(wx.xz), length(wy.xz)),
                              max(length(wx.xy), length(wy.xy)));
 if (woven) {
  vec3 weights = pow(abs_l, vec3(7.0));
  weights /= max(weights.x + weights.y + weights.z, 0.0001);
  bool knit = id == 4.0 || id == 13.0;
  bool canvas = id == 8.0 || id == 1.0 || id == 12.0;
  float count = knit ? 178.0 : (canvas ? 142.0 : 210.0);
  float ribs = knit ? 0.68 : 0.07;
  vec3 weave = vec3(weave_sheet(wardrobe_point.zy, count, ribs, metres_per_pixel.x),
                    weave_sheet(wardrobe_point.xz, count, ribs, metres_per_pixel.y),
                    weave_sheet(wardrobe_point.xy, count, ribs, metres_per_pixel.z));
  float texel_tone = dot(weights, weave);
  base *= 1.0 + texel_tone * (knit ? 0.090 : (canvas ? 0.062 : 0.082));
 }
 if (is_p07 && p07_metric_detail && !woven) {
  float footprint_m = max(length(wx), length(wy));
  float grain_fade = 1.0 - smoothstep(0.0025, 0.0080, footprint_m);
  float gain = (id == 7.0) ? 0.035 : mix(0.028, 0.092, warped);
  if (grain_fade > 0.003) {
   base *= 1.0 + metric_speckle(wardrobe_point * 105.0) * gain * grain_fade;
  }
 }
 float sample_rough = 0.0;
 // The approved image contributes surface variation only. Keep the existing
 // hand-placed dirt/repair regions and never project its silhouette or light.
 bool use_ref = is_p07 && id != 2.0 && id != 7.0 && id != 9.0;
 if (use_ref) {
  vec2 cell = vec2(0.0);
  float tile_rate = 3.05;
  float opacity = (id == 0.0) ? 0.22 : 0.38;
  if (id == 5.0 || id == 14.0) { cell = vec2(0.0,1.0); tile_rate=4.0; opacity=0.17; }
  if (id == 15.0) { cell = vec2(1.0,1.0); tile_rate=3.7; opacity=0.23; }
  float max_pixel = max(length(wx), length(wy));
  float stable = 1.0 - smoothstep(0.0030, 0.0113, max_pixel);
  if (stable > 0.003) {
   vec3 weights = pow(abs_l, vec3(7.0));
   weights /= max(weights.x + weights.y + weights.z, 0.0001);
   vec3 sample_xyz =
       weights.x * ref_sample(wardrobe_point.zy * tile_rate, wx.zy * tile_rate, wy.zy * tile_rate, cell) +
       weights.y * ref_sample(wardrobe_point.xz * tile_rate, wx.xz * tile_rate, wy.xz * tile_rate, cell) +
       weights.z * ref_sample(wardrobe_point.xy * tile_rate, wx.xy * tile_rate, wy.xy * tile_rate, cell);
   float fine_gain = (id == 5.0 || id == 14.0 || id == 15.0) ? 0.054 : 0.083;
   float lift = (sample_xyz.r - 0.50) * opacity + (sample_xyz.g - 0.50) * fine_gain;
   base *= 1.0 + lift * stable;
   sample_rough = (sample_xyz.b - 0.24) * 0.11 * stable;
  }
 }
 float wear = relief.b;
 float rough = clamp(painted.g * 0.83 + 0.12, 0.34, 0.98);
 float spec = 0.16;
 if (id == 2.0 || id == 9.0) {
  float grey = dot(base, vec3(0.31, 0.55, 0.14));
  vec3 primer = vec3(grey) * (id == 2.0 ? vec3(0.80, 0.92, 0.97) : vec3(0.72, 0.85, 0.80));
  base = mix(base, primer, wear * (id == 2.0 ? 0.86 : 0.65));
  rough = mix(rough, 0.51, wear * 0.55);
  spec = mix(0.20, 0.34, wear * 0.72);
 } else if (id == 7.0) {
  base = mix(base, base * vec3(1.09, 1.16, 1.18), wear * 0.38);
  spec = mix(0.36, 0.19, wear);
 } else if (id == 1.0 || id == 8.0 || id == 12.0) {
  base *= mix(vec3(1.0), vec3(0.81, 0.79, 0.68), wear * 0.86);
  rough = mix(rough, 0.91, wear);
  if (id == 8.0) {
   // Local settled wet silt contrasts with dry canvas around it.
   float settled = smoothstep(0.38, 0.78, wear);
   float dark_wet = smoothstep(0.48, 0.80, wear) * (1.0 - smoothstep(0.56, 0.87, local.y));
   base *= mix(vec3(1.0), vec3(0.72, 0.77, 0.67), settled * 0.70);
   rough = mix(rough, 0.58, dark_wet * 0.58);
   spec = mix(spec, 0.24, dark_wet);
  }
 } else if (id == 15.0) {
  vec3 floor_dust = mix(base * vec3(1.48, 1.34, 1.18), vec3(0.135, 0.109, 0.077), 0.41);
  base = mix(base, floor_dust, wear);
  rough = mix(rough, 0.92, wear * 0.72);
  spec = mix(0.19, 0.11, wear);
 } else if (id == 5.0 || id == 14.0) {
  base *= vec3(1.0) + wear * vec3(0.27, 0.22, 0.15);
  spec = mix(0.21, 0.10, wear);
 } else {
  base *= mix(vec3(1.0), vec3(0.95, 0.91, 0.85), wear * 0.66);
  rough = mix(rough, 0.93, wear);
 }
 ALBEDO = mix(base, signal_tint.rgb, signal_amount);
 ROUGHNESS = clamp(rough + sample_rough, 0.26, 0.98);
 SPECULAR = spec;
 EMISSION = signal_tint.rgb * signal_amount * 0.12;
 if (wardrobe_uv_debug) {
  vec2 flat_p = abs_l.z >= max(abs_l.x, abs_l.y) ? wardrobe_point.xy :
                (abs_l.x > abs_l.y ? wardrobe_point.zy : wardrobe_point.xz);
  float g = wardrobe_grid_source == 1 ? metric_grid(UV * 0.30) : metric_grid(flat_p);
  ALBEDO = mix(vec3(0.105, 0.205, 0.22), vec3(0.72, 0.90, 0.94), g);
  EMISSION = ALBEDO * 0.48;
  ROUGHNESS = 0.87;
 }
}
