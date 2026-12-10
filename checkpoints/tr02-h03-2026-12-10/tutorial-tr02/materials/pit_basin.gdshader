shader_type spatial;
render_mode specular_disabled, cull_disabled;
uniform sampler2D grain : source_color, repeat_enable, filter_linear_mipmap_anisotropic;
uniform float contact_pass=0.;
varying vec3 wp;
void vertex(){wp=(MODEL_MATRIX*vec4(VERTEX,1.)).xyz;}
float h(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float f(vec2 p){vec2 i=floor(p),q=fract(p);q=q*q*(3.-2.*q);return mix(mix(h(i),h(i+vec2(1,0)),q.x),mix(h(i+vec2(0,1)),h(i+vec2(1)),q.x),q.y);}
float ao(vec2 p,vec2 c,vec2 r){vec2 v=(p-c)/r;return exp(-dot(v,v));}
void fragment(){
	vec2 p=wp.xz;
	float raw=dot(texture(grain,p*.88+vec2(.62,.41)).rgb,vec3(.24,.64,.12));
	float depression=f(p*2.7+vec2(7.2,11.9));
	float mottled=f(p*7.4+vec2(.8,3.58));
	vec3 matte_earth=vec3(.201,.168,.130);
	float ledge=(1.-smoothstep(.17,.55,abs(wp.z+.97)))*.17 +(1.-smoothstep(.16,.44,abs(wp.z-.61)))*.11;
	float touch=0.;
	if(contact_pass>.5){
		touch=max(touch,ao(p,vec2(-.406,-.123),vec2(.299,.183))*.43);
		touch=max(touch,ao(p,vec2(-.173,-.390),vec2(.143,.141))*.39);
		touch=max(touch,ao(p,vec2(-.816,-.453),vec2(.225,.179))*.48);
		touch=max(touch,ao(p,vec2(-.854,-.743),vec2(.133,.128))*.39);
		touch=max(touch,ao(p,vec2(.303,-.490),vec2(.099,.076))*.38);
		matte_earth=mix(matte_earth,vec3(.182,.163,.141),contact_pass>1.5?.70:.44);
	}
	if(contact_pass>2.5) touch*=.23;
	else if(contact_pass>1.5) touch*=.40;
	ALBEDO=matte_earth*mix(.54,1.11,depression*.65+mottled*.35)*(.83+raw*.31)*(1.-ledge)*(1.-touch);
	ROUGHNESS=.98;METALLIC=0.;
}
