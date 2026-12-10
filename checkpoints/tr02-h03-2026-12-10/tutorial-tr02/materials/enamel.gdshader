shader_type spatial;
render_mode specular_schlick_ggx;
uniform float procedure_wear=.40;
uniform vec4 tint : source_color = vec4(.3,.34,.30,1);

varying vec3 pos;
varying vec3 n;
void vertex(){pos=(MODEL_MATRIX*vec4(VERTEX,1)).xyz;n=normalize(MODEL_NORMAL_MATRIX*NORMAL);}
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float noise2(vec2 p){vec2 i=floor(p);vec2 f=fract(p);f=f*f*(3.-2.*f);return mix(mix(h(i),h(i+vec2(1,0)),f.x),mix(h(i+vec2(0,1)),h(i+vec2(1)),f.x),f.y);}
void fragment(){
	vec2 v=abs(n.y)>.5?pos.xz:(abs(n.z)>.5?pos.xy:pos.zy);
	float g=noise2(v*140.+n.xy);
	{
		vec2 footprint=fwidth(v)*140.;
		float filtered=1.0-smoothstep(.32,.89,max(footprint.x,footprint.y));
		g=mix(.51,g,filtered*.44);
	}
	float g2=noise2(v*vec2(11.,2.5)+vec2(n.y*21.,n.x*9.));
	ALBEDO=tint.rgb*mix(.83,1.05,smoothstep(.16,.88,g));
	ALBEDO=mix(ALBEDO,ALBEDO*vec3(.79,.70,.56),smoothstep(.55,.78,g2)*procedure_wear);
	ROUGHNESS=.84;SPECULAR=.13;
}
