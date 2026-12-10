shader_type spatial;
render_mode specular_schlick_ggx;
uniform sampler2D base_a : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_b : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D base_c : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_a : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_b : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D norm_c : hint_normal, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_a : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_b : filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D rough_c : filter_linear_mipmap_anisotropic, repeat_enable;
uniform bool local_wear = true;
uniform bool use_slab_edge=false;
uniform bool pit_paint=false;
uniform bool route_paint=false;
uniform bool pit_soft_floor=false;
uniform sampler2D edge_atlas : source_color, filter_linear_mipmap;
uniform sampler2D edge_normal : hint_normal, filter_linear_mipmap;
uniform bool floor_surface = false;
uniform bool workshop_floor = false;
// Linear RGBA data: traffic abrasion, dusty margins, impact and joint, smooth repair.
uniform sampler2D workshop_use : filter_linear_mipmap_anisotropic, repeat_disable;
uniform bool post_detail = false;
uniform bool painted = false;
uniform float base_scale = 0.63;
uniform float tint = 0.63;
// R26: exact front face of the original outside narrow negative filler only.
uniform sampler2D r26_normal : hint_normal, filter_linear_mipmap,repeat_disable;
uniform sampler2D r26_ao : filter_linear_mipmap,repeat_disable;
uniform vec4 r26_extent = vec4(-2.165,2.15,-1.564,4.15);
uniform float r26_face_z = -9.990;
uniform vec2 r26_feather = vec2(.105,.198);
varying vec3 wp;
varying vec3 wn;

void vertex(){
	wp = (MODEL_MATRIX * vec4(VERTEX,1.)).xyz;
	wn = normalize(MODEL_NORMAL_MATRIX * NORMAL);
}
float hash2(vec2 p){return fract(sin(dot(p,vec2(127.1,311.7)))*43758.5453);}
float field(vec2 p){
	vec2 i=floor(p); vec2 f=fract(p); vec2 s=f*f*(3.-2.*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),s.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),s.x),s.y);
}
// Anchor grime by where the zone's real props meet the walls or floor.
float plume(float pos, float h, float at, float start_y, float width, float len){
	float d=start_y-h;
	float w=width*(1.+max(0.,d)*.39);
	return exp(-pow((pos-at)/w,2.))*smoothstep(-.05,.095,d)*(1.-smoothstep(len*.25,len,d));
}
float patch2(vec2 p,vec2 center,vec2 width){return exp(-dot((p-center)/width,(p-center)/width));}
// R26 regional anchors use the same material swatches, coordinates and native legacy transfer.
vec3 r26_broad_input(vec2 rp,vec2 rs,float mip) {
	vec2 patch=rp*vec2(.59,.84)+rs;
	float rb=smoothstep(.34,.69,field(patch));
	float rc=smoothstep(.38,.72,field(patch*1.45+vec2(12.4,8.3)))*.79;
	vec3 rw=vec3((1.-rb)*(1.-rc),rb*(1.-rc),rc);
	vec2 ra=rp*base_scale+rs*.17;
	vec2 rz=rp*(base_scale*.873)+rs*.33+vec2(.37,.614);
	vec2 rk=rp*(base_scale*1.12)+rs*.61+vec2(.67,.28);
	return textureLod(base_a,ra,mip).rgb*rw.x+textureLod(base_b,rz,mip).rgb*rw.y+textureLod(base_c,rk,mip).rgb*rw.z;
}
vec3 r26_legacy_broad(vec3 native_value,vec2 rp,vec2 rs) {
	float ll=dot(native_value,vec3(.299,.587,.114));
	float mult=clamp(1.+(.495-ll)*.93,.66,1.26);
	return mix(vec3(ll),native_value,.40)*mult*tint*mix(.96,1.04,field(rp*.40+rs));
}
void fragment(){
	vec3 n=normalize(wn);
	vec2 p; vec3 u; vec3 v;
	if(abs(n.y)>.5){
		p=vec2(wp.x,-wp.z); u=vec3(1,0,0); v=vec3(0,0,-1);
	}else if(abs(n.x)>.5){
		p=vec2(wp.z*(n.x>0.?-1.:1.),wp.y); u=vec3(0,0,n.x>0.?-1.:1.); v=vec3(0,1,0);
	}else{
		p=vec2(wp.x*(n.z>0.?1.:-1.),wp.y); u=vec3(n.z>0.?1.:-1.,0,0); v=vec3(0,1,0);
	}
	vec2 seed=vec2(dot(n,vec3(1.13,3.31,4.72)),dot(n,vec3(7.21,1.92,2.4)));
	vec2 patch=p*vec2(.59,.84)+seed;
	float f=field(patch);
	float g=field(patch*1.45+vec2(12.4,8.3));
	float b=smoothstep(.34,.69,f);
	float c=smoothstep(.38,.72,g)*.79;
	vec3 weights=vec3((1.-b)*(1.-c),b*(1.-c),c);
	bool gentle=pit_soft_floor && wp.z>-2.84 && wp.z<3.69;
	if(gentle) weights=mix(weights,vec3(.14,.73,.13),.69);
	vec2 pa=p*base_scale+seed*.17;
	vec2 pb=p*(base_scale*.873)+seed*.33+vec2(.37,.614);
	vec2 pc=p*(base_scale*1.12)+seed*.61+vec2(.67,.28);
	vec3 a=texture(base_a,pa).rgb*weights.x+texture(base_b,pb).rgb*weights.y+texture(base_c,pc).rgb*weights.z;
	float rough=dot(weights,vec3(texture(rough_a,pa).r,texture(rough_b,pb).r,texture(rough_c,pc).r));
	vec3 nn=(texture(norm_a,pa).rgb*weights.x+texture(norm_b,pb).rgb*weights.y+texture(norm_c,pc).rgb*weights.z)*2.-1.;
	float upper=wp.z < -5.53 ? 1.20 : 0.;
	float weather_y=wp.y-upper;
	float room_width=(wp.z>3.61 || (wp.z< -9.94 && wp.z> -19.05)) ? 2.22 : 1.55;
	float damp_patch=0.;
	if(local_wear){
		// Pull broad discoloration out of source tile so a stain does not repeat every tile.
		vec3 low=textureLod(base_a,pa,6.6).rgb*weights.x + textureLod(base_b,pb,6.6).rgb*weights.y + textureLod(base_c,pc,6.6).rgb*weights.z;
		float lum=dot(a,vec3(.299,.587,.114));
		float broad=dot(low,vec3(.299,.587,.114));
		float target=floor_surface ? .393 : .495;
		float mult=clamp(1.+ (target-broad)*.93,.66,1.26);
		float contrast=floor_surface ? (gentle?.65:.73) : .80;
		float fine=max(0., (broad+(lum-broad)*contrast)*mult);
		a=mix(vec3(fine),a*mult,floor_surface?.29:.40);
		if(wp.z < -14.39 && wp.z > -19.1) a*=vec3(.97,1.00,1.01);
		if(wp.z > 3.58) a*=vec3(1.02,.993,.943);
		a*=tint*mix(.96,1.04,field(p*.40+seed));
	}else{
		a*=tint * mix(.88,1.08,field(p*.4+seed*2.));
	}
	if(floor_surface && n.y>.5){
		float wall=abs(wp.x) > .1 ? smoothstep(1.,1.52,abs(wp.x))*.28 : 0.;
		float dust=smoothstep(.27,.7,field(p*1.34+vec2(9.3,3.7)))*wall;
		float j=abs(fract((wp.z+.82)/2.36)-.5);
		float joint = smoothstep(.491,.499,j)*(gentle?.11:.24);
		a*=1.-joint*(workshop_floor ? (1.-smoothstep(.0,.32,min(wp.z+14.45,-9.88-wp.z))) : 1.);
		a=mix(a,vec3(dot(a,vec3(.24,.68,.08))),.72);
		a = mix(a,vec3(.13,.122,.104),.10);
		a = a/(.71 + .77*a)*.78;
		if(local_wear){
			// Feet avoid the sides: keep walking lane mostly clean; grit collects at obstacles.
			float edge=smoothstep(room_width-.27,room_width+.01,abs(wp.x));
			float dust_edge=edge*(.08+.07*field(p*2.14+vec2(5.,7.)));
			float pit_dust=patch2(wp.xz,vec2(.65,.83),vec2(.49,.29))*.31
				+patch2(wp.xz,vec2(-.39,-1.25),vec2(.43,.34))*.26;
			float foot=patch2(wp.xz,vec2(1.15,-21.64),vec2(.30,.42))*.21;
			float threshold=patch2(wp.xz,vec2(.0,-22.49),vec2(.69,.64))*.18;
			float drain=patch2(wp.xz,vec2(-1.38,-24.19),vec2(.23,.48));
			foot+=threshold;
			a=mix(a,a*vec3(.69,.74,.72),drain*.53);
			rough=mix(rough,.68,drain*.65);
			float dragged=patch2(wp.xz,vec2(-1.36,-12.23),vec2(.25,.83))*.13;
			float oil=patch2(wp.xz,vec2(-.57,-16.17),vec2(.35,.38))*(.25+.26*field(p*4.02+seed));
			a=mix(a,vec3(.145,.124,.097),clamp(pit_dust+dust_edge+foot+dragged,0.,.46));
			a*=1.-oil;
			rough=mix(rough,.71,oil);
			if(workshop_floor){
				vec2 q=(wp.xz-vec2(-2.26,-14.45))/vec2(4.52,4.57);
				vec4 marks=texture(workshop_use,q);
				// Worn aggregate is slightly cooler and brighter; packed dirt is darkest at the obstruction.
				a*=1.+marks.r*.47;
				a=mix(a,a*vec3(.85,.89,.92),marks.a*.35);
				a=mix(a,a*vec3(.99,1.025,1.065),marks.r);
				a=mix(a,a*vec3(.62,.54,.43)+vec3(.012,.008,.003),marks.g*.78);
				a*=1.-marks.b*.48;
				rough=mix(rough,.80,marks.a*.83);
			}
		}else{
			a=mix(a,vec3(.10,.089,.072),dust);
		}
	}else if(!floor_surface && abs(n.y)<.5){
		float laid=1.-smoothstep(.016,.039,abs(wp.y-1.32));
		float line=(field(vec2(p.x*10.+seed.x,9.))*.23+.07)*laid;
		float drip=pow(field(vec2(p.x*11.9+seed.x,p.y*.96+seed.y*3.)),5.)* smoothstep(.83,1.35,wp.y) * .44;
		float damp=(1.-smoothstep(.02,.39,wp.y))*(.12+.16*field(p*2.55+seed));
		float leak_a=exp(-pow((wp.z+.58)/.51,2.))*smoothstep(.51,2.57,wp.y)*(n.x>.5?1.:0.);
		float leak_b=exp(-pow((wp.x+.53)/.46,2.))*smoothstep(.63,2.93,wp.y)*(n.z>.5?1.:0.);
		float leak=(leak_a+leak_b)*(.35+.65*field(p*vec2(18.,.84)+seed));
		if(local_wear){
			float l=0.;
			if(n.x>.5 && wp.x < -1.28){
				l+=plume(wp.z,wp.y,.99,2.65,.18,.93)*.67; // at pipe clamp
				l+=plume(wp.z,wp.y,-2.32,2.68,.095,.68)*.44;
				l+=plume(wp.z,wp.y,-24.20,3.19,.102,1.87)*.70; // landing pipe clamp and drain
				l+=plume(wp.z,wp.y,-16.82,3.83,.24,1.32)*.72; // exhaust penetration
				l+=plume(wp.z,wp.y,-15.99,2.27,.15,.61)*.40; // wall termination
			}
			if(n.x<-.5 && wp.x>1.22){
				l+=plume(wp.z,wp.y,-6.95,3.44,.12,.52)*.42; // beam end
			}
			if(n.z>.5 && abs(wp.z+9.18)<.24){
				l+=plume(wp.x,wp.y,-1.17,4.03,.20,1.40)*.65;
			}
			if(n.z>.5 && wp.z < -22.29){
				l+=plume(wp.x,wp.y,-1.17,3.52,.13,.91)*.38;
				l+=plume(wp.x,wp.y,1.14,3.52,.17,1.11)*.72;
			}
			l*=.48+.52*field(p*vec2(34.,4.1)+seed);
			damp_patch=(1.-smoothstep(.018,.187,weather_y))*(.07+.10*field(p*2.55+seed));
			a*=1.-l*.46-damp_patch;
			a=mix(a,a*vec3(1.06,.85,.66),l*.69);
		}else{
			a *= 1.-line-drip*.23-damp-leak*.29;
			a = mix(a, a*vec3(.84,.89,.81),leak*.34);
		}
		if(painted){
			float hy=local_wear ? weather_y : wp.y;
			float edge=.81+(field(vec2(p.x*18.,seed.y))-.5)*.016;
			float chip=smoothstep(.755,.91,field(p*24.+seed))*(.13+.63*smoothstep(.65,.81,hy))*smoothstep(.27,.63,field(p*3.43+seed));
			chip += smoothstep(.66,.88,field(p*36.+seed*2.))* (1.-smoothstep(.04,.22,hy))*.16;
			if(local_wear){
				float touched=patch2(vec2(wp.z,hy),vec2(-.27,.72),vec2(.69,.17))
					+patch2(vec2(wp.z,hy),vec2(-12.59,.80),vec2(.48,.13));
				chip*=.34+.55*clamp(touched,0.,1.);
			}
			float band=(1.-smoothstep(edge,edge+.014,hy))*(1.-chip);
			vec3 green=vec3(.052,.076,.064)*(clamp(dot(a,vec3(.333))*6.,.49,1.52));
			a=mix(a,green,band*.72);
		}
	}
	if(route_paint && n.y>.84 && abs(wp.y)<.018){
		// A staggered edge marking painted on the same slab, with turnout marks on solid landings.
		float d=field(wp.xz*vec2(137.,166.));
		float chip=smoothstep(.61,.89,d);
		float stripe=1.-smoothstep(.030,.043,abs(wp.x-.964));
		float zones=smoothstep(-1.53,-1.34,wp.z)*(1.-smoothstep(1.72,1.95,wp.z));
		float dash=smoothstep(.22,.29,fract((wp.z+.05)*3.0))*(1.-smoothstep(.80,.84,fract((wp.z+.05)*3.0)));
		float lead=0.;
		for(int i=0;i<4;i++){
			float z=2.60-.18*float(i);
			float x=.67+.105*float(i);
			vec2 v=vec2(wp.x-x,wp.z-z);
			float arm=abs(v.y-.49*abs(v.x)+.039);
			lead=max(lead,(1.-smoothstep(.010,.017,arm))*(1.-smoothstep(.112,.126,abs(v.x))));
		}
		float trailing=(1.-smoothstep(.036,.051,abs(wp.x-.782)))*smoothstep(-3.18,-3.02,wp.z)*(1.-smoothstep(-2.49,-2.38,wp.z));
		float paint=max(lead*.77,max(stripe*zones*dash,trailing*.81));
		a=mix(a,vec3(.44,.333,.133),paint*(.71-.53*chip));
	}
	if(pit_paint && !route_paint && n.y>.75 && abs(wp.y)<.04){
		// Printed edge markings on the solid floor, not separate cubes at the seam.
		float lane = 1.-smoothstep(.022,.037,abs(wp.x-.919));
		float dash = 1.-smoothstep(.196,.222,abs(fract((wp.z+.08)*2.65)-.5));
		float interval=smoothstep(-1.34,-1.26,wp.z)*(1.-smoothstep(.90,.99,wp.z));
		float chip=smoothstep(.70,.91,field(vec2(wp.x*126.,wp.z*183.)));
		a=mix(a,vec3(.34,.244,.095),lane*dash*interval*(.86-.74*chip)*.83);
	}
	if(post_detail && !floor_surface && abs(n.y)<.4 && wp.z>3.56 && wp.z<7.93){
		float anchor=0.;
		float rub=0.;
		if(n.x>.6 && wp.x<-2.1){
			anchor=plume(wp.z,wp.y,5.63,2.61,.115,.68)*.63
			     + plume(wp.z,wp.y,7.52,2.61,.09,.49)*.36;
			rub=patch2(wp.zy,vec2(5.70,.83),vec2(.54,.20))*.21;
		}
		if(n.x<-.6 && wp.x>2.1){
			anchor=plume(wp.z,wp.y,4.94,2.60,.095,.57)*.54;
			rub=patch2(wp.zy,vec2(6.49,1.64),vec2(.34,.14))*.13;
		}
		if(n.z<-.75 && wp.z>7.60){
			anchor=plume(wp.x,wp.y,-1.86,2.63,.075,.58)*.32;
			rub=patch2(wp.xy,vec2(.29,.66),vec2(.36,.21))*.11;
		}
		float spent=anchor*(.39+.61*field(p*vec2(32.,4.1)+seed));
		a=mix(a,a*vec3(.88,.79,.64),spent);
		a*=1.-rub;
	}
	if(use_slab_edge && n.y<.82){
		float k=1.-smoothstep(.51,.82,n.y);
		a=mix(a,texture(edge_atlas,UV).rgb*.64,k);
		vec3 mt=texture(edge_normal,UV).rgb*2.-1.;
		nn=mix(nn,vec3(mt.xy*.6,mt.z),k);
	}
	// Same legacy lighting and concrete response: all correction is a ratio measured from native taps.
	// Use a single broad compression in upper concrete; never normalize to a literal RGB value.
	vec2 r26_p=wp.xy;
	vec2 r26_margin=min(r26_p-r26_extent.xy,r26_extent.zw-r26_p);
	vec2 r26_edge=smoothstep(vec2(0.),r26_feather,r26_margin);
	float mask_r26=r26_edge.x*r26_edge.y;
	if (local_wear && !floor_surface && n.z < -.98 && abs(wp.z-r26_face_z)<.0017 && mask_r26>0.) {
		vec2 qa=vec2(1.663,3.46);
		vec2 qb=vec2(1.885,2.81);
		vec2 qc=vec2(2.136,3.37);
		vec3 ca=r26_legacy_broad(r26_broad_input(qa,seed,6.6),qa,seed);
		vec3 cb=r26_legacy_broad(r26_broad_input(qb,seed,6.6),qb,seed);
		vec3 cc=r26_legacy_broad(r26_broad_input(qc,seed,6.6),qc,seed);
		vec3 regional=(ca+cb+cc)/3.;
		vec3 broad=textureLod(base_a,pa,6.0).rgb*weights.x+textureLod(base_b,pb,6.0).rgb*weights.y+textureLod(base_c,pc,6.0).rgb*weights.z;
		vec3 native_mid=r26_legacy_broad(broad,p,seed);
		// Transfer only regional color bias plus a small slice of intermediate contrast.
		// Most original high frequency concrete and formwork stays with the exact legacy a.
		vec3 candidate=a+(regional-native_mid)*.71-(a-native_mid)*.14;
		vec3 correction=clamp(candidate/max(a,vec3(.012)),vec3(1.0),vec3(1.24));
		vec2 buv=vec2(.5+(-wp.x-1.8645)*.400,.5-(wp.y-3.15)*.400);
		float baked_contact=mix(.97,1.,texture(r26_ao,buv).r);
		vec3 micro=texture(r26_normal,buv).rgb*2.-1.;
		nn=mix(nn,vec3(nn.xy*.91+micro.xy*.12,nn.z),mask_r26);
		a*=mix(vec3(1.),correction,mask_r26*.84*baked_contact);
	}
	ALBEDO=a; ROUGHNESS=max(local_wear?.78:.84,rough); METALLIC=0.; SPECULAR=.12;
	vec3 perturbed=normalize(n*max(.22,nn.z)+(u*nn.x+v*nn.y)*(local_wear?(floor_surface?.27:.31):(floor_surface?.31:.44)));
	NORMAL=normalize((VIEW_MATRIX*vec4(perturbed,0.)).xyz);
}
