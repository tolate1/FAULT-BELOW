shader_type spatial;
// Opaque wired safety glass: no real view through the sealed arrival door.
render_mode cull_back;
uniform vec4 tint : source_color = vec4(0.13,0.19,0.19,1.0);
void fragment() {
 float edge = smoothstep(0.22,0.50,max(abs(UV.x-0.5),abs(UV.y-0.5)));
 float sweep = exp(-12.0 * abs(UV.y + UV.x*0.16 - 0.31));
 float incidence = 1.0 - clamp(abs(dot(normalize(NORMAL),normalize(VIEW))),0.0,1.0);
 float ridge_a = abs(fract((UV.x + UV.y * 0.57)*15.0) - 0.5);
 float ridge_b = abs(fract((UV.x - UV.y * 0.57)*15.0) - 0.5);
 float hatch_a = 1.0 - smoothstep(0.018,0.044 + fwidth(ridge_a),ridge_a);
 float hatch_b = 1.0 - smoothstep(0.018,0.044 + fwidth(ridge_b),ridge_b);
 float wire = max(hatch_a,hatch_b);
 ALBEDO = tint.rgb * (0.73 + sweep * 0.21 + incidence * 0.24 - edge * 0.32 - wire * 0.09);
 ROUGHNESS = 0.32 + edge * 0.32 + wire * 0.08;
 SPECULAR = 0.64 - edge*0.25;
}
