shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
void fragment() {
 float r = length((UV - vec2(0.5)) * 2.0);
 ALBEDO=vec3(0.045, 0.043, 0.038);
 ALPHA=(1.0-smoothstep(0.04, 0.99, r))*0.48;
}
