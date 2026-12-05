shader_type spatial;
render_mode unshaded;

// A mostly matte phosphor display. No time-based flicker or animated flashes.
void fragment() {
 vec2 uv = UV;
 vec2 center = (uv - vec2(0.5)) * vec2(1.0, 0.77);
 float falloff = smoothstep(0.08, 0.58, length(center));
 vec3 base = mix(vec3(0.111, 0.179, 0.216), vec3(0.059, 0.101, 0.128), falloff);
 float density = 60.0;
 float sample_width = abs(dFdy(uv.y)) * density + abs(dFdx(uv.y)) * density;
 float rows = (0.5 + 0.5 * cos(uv.y * density * TAU)) *
     (1.0 - smoothstep(0.24, 0.68, sample_width));
 float shine = exp(-7.0 * abs(uv.x * 0.56 + uv.y - 0.57));
 vec2 margin = min(uv, 1.0 - uv);
 float bezel = smoothstep(0.005, 0.032, min(margin.x, margin.y));
 ALBEDO = (base + vec3(0.021, 0.031, 0.037) * shine) * (1.0 - rows * 0.065) *
     mix(0.74, 1.0, bezel);
}
