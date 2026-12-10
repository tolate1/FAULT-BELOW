shader_type spatial;
render_mode blend_mix, depth_draw_never, specular_disabled;
uniform sampler2D ink : source_color, filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D substrate : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;}
void fragment(){
	vec4 c=texture(ink,UV);
	float stone=dot(texture(substrate,wp.zy*.67).rgb,vec3(.3333));
	ALBEDO=c.rgb*mix(.77,1.0,smoothstep(.05,.49,stone));
	ALPHA=c.a * mix(.64,.96,smoothstep(.1,.49,stone));
	ROUGHNESS=.98;
}
