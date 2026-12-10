shader_type spatial;
render_mode specular_disabled;
uniform sampler2D concrete_texture : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float n(vec2 p){return texture(concrete_texture,p*.71+vec2(.23,.64)).r;}
void fragment(){
	float x=n(wp.zy);
	float y=n(wp.zy*vec2(2.13,.82));
	ALBEDO=vec3(.50,.478,.422)*(.72+x*.19+y*.13);
	ROUGHNESS=.96;
}
