shader_type spatial;
render_mode cull_disabled, specular_disabled;
uniform float lamp_gain: hint_range(0.0,1.0)=1.0;
void fragment() {
 float saw=UV.x*68.0+UV.y*.54;
 float aa=max(fwidth(saw),.015);
 float groove=1.0-smoothstep(.03,.13+aa,abs(fract(saw)-.5));
 float side=smoothstep(.0,.13,UV.y)*(1.-smoothstep(.87,1.,UV.y));
 // Keep dim louver grooves inside the lit band; no open gaps in its perimeter.
 float lit=(.90-.30*groove)*(.76+.24*side);
 ALBEDO=vec3(.075,.35,.17)*lit;
 EMISSION=vec3(.125,.80,.36)*lit*lamp_gain;
 ROUGHNESS=.89;
}
