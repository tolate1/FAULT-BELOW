shader_type spatial;

uniform vec4 tint : source_color = vec4(0.40, 0.41, 0.38, 1.0);
// Finish IDs are shared with BunkerStyle. Buffers contain linear data, not color.
uniform int finish = 0;
uniform sampler2D detail_map : repeat_enable, filter_linear_mipmap_anisotropic;
uniform int texture_stage = 0;
uniform bool room_wide_detail = false;
uniform float wall_damp_scale : hint_range(0.0, 1.0) = 1.0;
// Only bevelled parts receive a positive profile. Measured in local meters.
uniform vec3 edge_profile = vec3(0.0);
// Per-instance damping for smooth painted surfaces. All existing surfaces default to 1.
uniform float detail_strength : hint_range(0.0, 1.0) = 1.0;
varying vec3 world_position;
varying vec3 local_position;

float grain(vec2 cell) {
 vec3 p = fract(vec3(cell.xyx) * vec3(0.1031, 0.1073, 0.0973));
 p += dot(p, p.yzx + 33.33);
 return fract((p.x + p.y) * p.z);
}

float weather_at(vec2 p) {
 vec2 cell = floor(p);
 vec2 f = smoothstep(vec2(0.0), vec2(1.0), fract(p));
 return mix(mix(grain(cell), grain(cell + vec2(1, 0)), f.x),
            mix(grain(cell + vec2(0, 1)), grain(cell + vec2(1, 1)), f.x), f.y);
}

void vertex() {
 world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
 local_position = VERTEX;
}

void fragment() {
 vec3 axis = abs(normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz));
 bool horizontal = axis.y > 0.5;
 vec2 plane = horizontal ? world_position.xz :
    (axis.z > 0.5 ? world_position.xy : world_position.zy);
 float macro = weather_at(plane * 1.42);
 float grit = weather_at(plane * 16.0);
 float footprint = max(length(dFdx(plane)), length(dFdy(plane)));
 float aggregate = mix(grain(floor(plane * 123.0)), 0.5, smoothstep(0.003, 0.020, footprint));
 float pinholes = smoothstep(0.70, 0.93, aggregate);
 // Material-scale sampling: mips supply the stable distant result, whereas
 // the fine relief is visible when viewed with a light from the side.
 float material_scale = (finish == 4 || finish == 5) ? 0.84 :
                         (finish == 3 ? 1.08 : (finish == 8 ? 1.95 : 1.62));
 vec3 texel = texture(detail_map, plane * material_scale + vec2(0.17,0.31)).rgb;
 float new_finish = float(texture_stage) * (room_wide_detail ? 1.0 : smoothstep(-2.87,-2.62,world_position.x));
 if (finish == 4 || finish == 5) {
  // Confine the new work to the route and right wing, not the original garage.
  new_finish *= smoothstep(-2.72,-1.96,world_position.x);
 }
 float bump = texel.r - 0.5;
 float value = texel.g - 0.5;
 float worn = texel.b;
 // Local edge abrasion does not crawl when the player moves. Use fractional
 // wear rather than a painted outline along the whole silhouette.
 vec3 distance_to_rim = max(edge_profile - abs(local_position),vec3(0.0));
 float rim_distance = min(distance_to_rim.x,min(distance_to_rim.y,distance_to_rim.z));
 float rim_width = clamp(min(edge_profile.x,min(edge_profile.y,edge_profile.z)) * 0.39,0.008,0.036);
 float rim = (1.0 - smoothstep(0.0,rim_width,rim_distance)) * step(0.001,edge_profile.x);
 // A flat face itself is not a rim: it takes two axes near the boundaries.
 float middle_distance = max(min(distance_to_rim.x,distance_to_rim.y),
                        min(max(distance_to_rim.x,distance_to_rim.y),distance_to_rim.z));
 rim *= 1.0 - smoothstep(rim_width*0.28,rim_width,middle_distance);
 float exposed_rim = rim * smoothstep(0.30,0.56,worn + 0.30 * macro) * new_finish;
 vec3 base = tint.rgb * (0.88 + 0.14 * macro + 0.105 * grit + 0.08 * aggregate);
 float heightfield = ((grit - 0.5) * 0.00082 + aggregate * 0.00019) * (1.0 - 0.68 * new_finish);
 base *= 1.0 + new_finish * (value * 0.48 - (macro - 0.5) * 0.035);
 heightfield += bump * (finish == 3 ? 0.009 : 0.0058) * new_finish;
 float rough = 0.82;
 vec3 reflected_fill = vec3(0.0);
 if (finish == 0 || (finish >= 3 && finish <= 5)) {
  vec2 panel = plane * (horizontal ? vec2(0.43, 0.46) : vec2(0.43, 0.39));
  vec2 edges = min(fract(panel), 1.0 - fract(panel));
  float joint = min(edges.x, edges.y);
  float aa = max(fwidth(joint), 0.0004);
  float seam = 1.0 - smoothstep(0.002, 0.004 + aa, joint);
  float aisle_mask = 1.0 - smoothstep(1.82, 2.26, abs(world_position.x));
  float seam_depth = finish == 4 ? mix(0.14, 0.074, aisle_mask) : (horizontal ? 0.14 : 0.13);
  // The original garage slab keeps its square-panel pattern. The central
  // pour has transverse control joints and takes wear from boot traffic.
  if (finish == 4) {
   float control = abs(fract((plane.y + 0.4) * 0.292) - 0.5);
   float sawcut = 1.0 - smoothstep(0.0016, 0.0037 + fwidth(control), control);
   seam = mix(seam, sawcut, aisle_mask);
  }
  base *= 1.0 - seam * seam_depth;
  base *= 1.0 - pinholes * (0.11 - 0.09 * new_finish);
  heightfield -= seam * 0.00065;
  if (!horizontal) {
   float paint_height = 0.93 + 0.018 * (grit - 0.5);
   float paint_edge = max(fwidth(plane.y), 0.0003);
   float mask = 1.0 - smoothstep(paint_height - paint_edge, paint_height + paint_edge, world_position.y);
   float damp = weather_at(plane * vec2(8.7, 1.6));
   float drip = smoothstep(0.54, 0.89, damp) * (1.0 - smoothstep(0.7, 3.66, world_position.y));
   float chips = smoothstep(0.61, 0.80, grit * 0.70 + aggregate * 0.30);
   // Substrate peeks through inside chips rather than being an overlay.
   chips = mix(chips,smoothstep(0.27,0.50,worn + 0.13 * damp),new_finish * 0.49);
   float contact = exp(-8.0 * abs(world_position.y-0.18)) *
                   smoothstep(0.57,0.73,weather_at(plane * vec2(5.3,12.7)) + worn*0.16);
   chips = max(chips,contact * new_finish * 0.66);
   float scrape = chips * (0.22 + 0.78 * (1.0 - smoothstep(0.03, 0.71, world_position.y)));
   base *= mix(vec3(1.0), vec3(0.53, 0.62, 0.59), mask * (1.0 - scrape * 0.74));
   base *= 1.0 - 0.23 * drip * wall_damp_scale;
   base *= mix(0.62 + 0.20 * macro, 1.0, smoothstep(0.0, 0.40, world_position.y));
   if (finish == 3) {
    // Tall shutter-board grain, form ties and dampness localized to the rebuilt concrete.
    float board = weather_at(plane * vec2(20.0, 0.98));
    vec2 tie_grid = fract(plane * vec2(1.13, 0.85) + vec2(0.10, 0.28)) - 0.5;
    float tie_distance = length(tie_grid);
    float tie = 1.0 - smoothstep(0.008, 0.012 + fwidth(tie_distance), tie_distance);
    base *= mix(0.956 + 0.081 * board,0.974 + 0.047 * board,new_finish) * (1.0 - 0.23 * tie);
    // Faint moisture lines gather at the shutter ties instead of streaking the whole wall.
    float bleed_y = max((tie_grid.y + 0.02) * 1.5, 0.0);
    float tie_bleed = exp(-24.0 * abs(tie_grid.x))*exp(-11.0 * abs(bleed_y)) *
                      smoothstep(0.0,0.10,-tie_grid.y) * (1.0 - smoothstep(0.25,0.5,-tie_grid.y));
    base *= 1.0 - 0.07 * tie_bleed * new_finish;
    base *= 1.0 - 0.13 * wall_damp_scale * smoothstep(0.48, 0.83, drip + damp * 0.55);
    float chipped_base = smoothstep(0.43, 0.78, weather_at(plane * vec2(24.0, 10.2)));
    base = mix(base, mix(base, tint.rgb * 0.90, 0.41), mask * chipped_base *
        (1.0 - smoothstep(0.04, 0.26, world_position.y)) * 0.36);
    heightfield -= 0.00052 * tie;
   }
   rough = 0.87 - 0.14 * worn * new_finish;
  } else {
   // Local polished patches catch the strip lights; the slab itself stays matte.
   rough = 0.67 + 0.18 * macro + 0.065 * grit;
   base *= 1.0 - 0.12 * exp(-16.0 * abs(abs(world_position.x) - 2.75));
   if (finish == 4) {
    // Embedded grit, patch repairs and shallow pitting follow the poured central slab.
    float stone = weather_at(plane * 34.0);
    float stone_detail = 1.0 - smoothstep(0.009, 0.032, footprint);
    float mottling = weather_at(plane * vec2(2.5, 3.2));
    float repair = smoothstep(0.58, 0.77, mottling * 0.78 + grit * 0.22);
    float pitting = smoothstep(0.73, 0.90, stone) * stone_detail;
    base *= 1.0 + aisle_mask * (0.12 * (mottling - 0.5) + 0.14 * (stone - 0.5) * stone_detail - 0.12 * pitting);
    base = mix(base, base * vec3(0.88, 0.87, 0.83), repair * 0.52 * aisle_mask);
    heightfield -= pitting * 0.00055 * aisle_mask;
    float track = exp(-1.6 * plane.x * plane.x) * (0.56 + 0.44 * macro);
    float edge_dirt = smoothstep(1.45, 1.96, abs(plane.x)) * aisle_mask;
    // Soft static contact shading directly under the actual steel frames
    // remains visible even when the Safe preset turns off light shadows.
    float spread = abs(plane.x);
    float jamb = exp(-12.0 * abs(spread - 2.23)) * exp(-2.0 * abs(plane.y + 4.60));
    float arrival_contact = exp(-11.0 * abs(spread - 1.66)) * exp(-2.6 * abs(plane.y - 5.82));
    base *= 1.0 + 0.072 * track - 0.093 * edge_dirt * (0.52 + grit) -
        (0.20 * jamb + 0.18 * arrival_contact) * (1.0 - smoothstep(2.22, 2.28, spread));
    rough = mix(rough, 0.84 + 0.08 * repair - 0.14 * track, aisle_mask * 0.63);
    rough -= 0.16 * worn * track * new_finish;
    base *= 1.0 + new_finish * (worn - 0.32) * 0.046;
   }
   if (finish >= 4) {
    // Broad, weathered bounce from the central strips, not an image overlay.
    // These masks follow the concrete in world space and stop outside the aisle.
    float x = world_position.x;
    float z = world_position.z;
    float corridor = 1.0 - smoothstep(1.40, 2.19, abs(x));
    float bounce;
    if (finish == 5) {
     vec2 spill = vec2((x - 0.10) * 1.32, (z + 2.32) * 0.39);
     vec2 near_strip = vec2((x - 0.06) * 1.22, (z + 3.80) * 1.22);
     bounce = 0.58 * exp(-dot(spill, spill)) + 0.23 * exp(-dot(near_strip, near_strip));
    } else {
     vec2 path = vec2((x - 0.12) * 0.92, (z + 1.40) * 0.26);
     vec2 threshold = vec2(x * 0.82, (z + 4.65) * 0.81);
     vec2 arrival = vec2(x * 1.03, (z - 4.64) * 0.66);
     bounce = 0.34 * exp(-dot(path, path)) + 0.39 * exp(-dot(threshold, threshold)) +
         0.28 * exp(-dot(arrival, arrival));
    }
    float polish = bounce * corridor * (0.54 + 0.18 * macro + 0.28 * grit);
    rough = mix(rough, 0.48, polish * 0.8);
    base = mix(base, base * vec3(1.04, 1.08, 1.12), polish);
    SPECULAR = mix(0.5, 0.60, polish);
    reflected_fill = (finish == 5 ? vec3(0.49, 0.58, 0.64) : vec3(0.22, 0.24, 0.26)) * polish;
   }
  }
 } else if (finish == 6) {
  // Broad oxide, vertical runoff, and scuffs at knee height on this one assembly.
  float lower = 1.0 - smoothstep(0.05, 0.46, world_position.y);
  float runoff = weather_at(plane * vec2(15.8, 1.3));
  float scuff = smoothstep(0.58, 0.85, weather_at(plane * vec2(5.5, 23.0)));
  float edges = smoothstep(0.24, 1.82, abs(world_position.x));
  base *= 0.86 + 0.07 * runoff + 0.06 * macro - 0.12 * lower - 0.16 * edges;
  base += vec3(0.065, 0.064, 0.051) * scuff * (lower * 0.56 + 0.10);
  // Local hand polish lives at each mirrored handle, not over the entire door.
  float handle_x = abs(abs(world_position.x) - 0.22);
  float touched = exp(-13.0 * handle_x - 8.0 * abs(world_position.y - 1.19));
  float exposed = smoothstep(0.45,0.70,worn);
  base = mix(base,base * vec3(1.19,1.16,1.09),
             clamp(exposed * 0.30 * new_finish + 0.14 * touched,0.0,1.0));
  heightfield *= 0.37;
  rough = 0.74 + 0.12 * grit - (0.22 * touched + 0.15 * exposed) * new_finish;
  METALLIC = 0.06 + 0.19 * exposed * new_finish;
 } else if (finish == 7) {
  // Rubbed work surface on the counter: side faces stay dull.
  float worked = smoothstep(0.18,0.58,worn);
  base *= 0.98 + 0.14 * value - 0.08 * worked;
  rough = horizontal ? 0.59 - 0.14 * worked : 0.83;
  heightfield *= 0.60;
  METALLIC = horizontal ? 0.18 : 0.08;
 } else if (finish == 9) {
  // A powder-painted caution stripe chips back to the darker backing steel.
  float chipped = smoothstep(0.45,0.66,worn + 0.10 * grit);
  base = mix(base,vec3(0.264,0.246,0.181),chipped * 0.78);
  rough = 0.83 - 0.17 * chipped;
  heightfield *= 0.39;
 } else if (finish == 8) {
  // Dyed powder coat on transport cases, with shallow brushed relief.
  float worn_spot = smoothstep(0.42,0.66,worn);
  base *= 0.95 + 0.33 * value;
  base = mix(base,base * vec3(1.19,1.15,1.08),worn_spot * 0.32);
  rough = 0.80 - 0.28 * worn_spot;
  METALLIC = 0.06 + 0.21 * worn_spot;
  heightfield *= 0.59;
 } else if (finish == 1) {
  float runoff = weather_at(plane * vec2(13.0, 2.8));
  float wear = smoothstep(0.59, 0.87, grit * 0.70 + aggregate * 0.30);
  base *= 0.89 + 0.13 * runoff;
  base = mix(base, mix(base, vec3(0.63, 0.60, 0.55), 0.35), wear * 0.45);
  heightfield *= 0.43;
  rough = 0.71 + 0.18 * grit - 0.11 * worn * new_finish;
  METALLIC = 0.11;
 } else {
  vec3 slab = vec3(0.29, 0.285, 0.265) * (0.62 + 0.67 * macro);
  float fade = smoothstep(0.36, 0.76, grit * 0.7 + aggregate * 0.3);
  base = mix(base * 0.96, slab, fade * 0.32);
  // Expose the *actual* slab under a few boot-scuffed patches, not a second
  // color baked into the paint. Fade fine cutouts at a distance for stability.
  float gaps = smoothstep(0.52,0.72, weather_at(plane * 43.1) * 0.71 + worn * 0.6);
  float near_view = 1.0 - smoothstep(0.013,0.04,footprint);
  if (gaps * near_view * new_finish > 0.73) {
   discard;
  }
  base *= 1.0 - 0.22 * gaps * new_finish;
  rough = 0.84;
 }
 base = mix(base,base * vec3(1.34,1.27,1.18),exposed_rim * 0.79);
 rough -= 0.26 * exposed_rim;
 // Convert the filtered material height into view-space relief.
 vec3 dx = dFdx(VERTEX);
 vec3 dy = dFdy(VERTEX);
 vec3 rx = cross(dy, NORMAL);
 vec3 ry = cross(NORMAL, dx);
 float det = dot(dx, rx);
 vec3 grad = (rx * dFdx(heightfield) + ry * dFdy(heightfield)) * sign(det) / max(abs(det), 0.0000001);
 NORMAL = normalize(NORMAL - clamp(grad, vec3(-0.2), vec3(0.2)) * detail_strength);
 ALBEDO = mix(tint.rgb * (0.87 + 0.19 * macro), base, detail_strength);
 ROUGHNESS = rough;
 EMISSION = reflected_fill;
}
