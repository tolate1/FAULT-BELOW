shader_type spatial;
render_mode specular_disabled;
varying vec3 sheet_local;
varying vec3 normal_local;
uniform sampler2D print_map : source_color, filter_linear_mipmap, repeat_disable;
void vertex() {
 sheet_local=VERTEX;
 normal_local=NORMAL;
}
void fragment() {
 vec2 uv=vec2(0.5+sheet_local.x/0.352,0.5-sheet_local.y/0.233);
 vec3 page=texture(print_map,uv).rgb;
 ALBEDO=mix(vec3(0.41,0.18,0.08),page*0.56,smoothstep(0.0,0.75,normal_local.z));
 ROUGHNESS=1.0;
 METALLIC=0.0;
}
