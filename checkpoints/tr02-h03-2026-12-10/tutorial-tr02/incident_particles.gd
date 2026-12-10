extends Node3D

const CEILING := Vector3(-1.08, 2.55, .49)
const POOL_MAX_X := .68
const POOL_MIN_X := -1.4
const BASIN_Y := -.894
# Match the five low continuous earth mounds in the locked TR02 art pass.
const EMBANKMENTS := [
	Vector4(-.411,-.144,.36,.226),Vector4(-.168,-.399,.184,.171),
	Vector4(-.810,-.446,.265,.199),Vector4(-.863,-.743,.162,.140),
	Vector4(.303,-.480,.141,.111)
]
const EMBANKMENT_LIFT := [.078,.061,.069,.032,.035]
const STEAM_COUNT := 22
const DUST_COUNT := 7
const ROCK_COUNT := 16
const WISP_SHADER := """
shader_type spatial;
render_mode unshaded, blend_mix, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled;
uniform float opacity : hint_range(0.0, 1.0) = 0.0;
uniform float evolution = 0.0;
uniform float pattern = 0.0;
uniform vec4 tint : source_color = vec4(0.73,0.77,0.71,1.0);
void vertex() {
	vec3 sizing = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(
		vec4(INV_VIEW_MATRIX[0].xyz*sizing.x,0.0),
		vec4(INV_VIEW_MATRIX[1].xyz*sizing.y,0.0),
		vec4(INV_VIEW_MATRIX[2].xyz*sizing.z,0.0),MODEL_MATRIX[3]);
}
float hash2(vec2 n) { return fract(sin(dot(n,vec2(127.1,311.7))) * 17767.3143); }
float vm(vec2 p){
	vec2 i=floor(p); vec2 f=fract(p); vec2 u=f*f*(3.0-2.0*f);
	return mix(mix(hash2(i),hash2(i+vec2(1,0)),u.x),mix(hash2(i+vec2(0,1)),hash2(i+vec2(1,1)),u.x),u.y);
}
void fragment() {
	vec2 p = UV * 2.0 - 1.0;
	vec2 q = p*2.9+vec2(pattern*.73,-evolution*.51);
	float swirl = vm(q*1.29 + 12.7);
	float fractal = vm(q + vec2(swirl*.82-evolution*.18,evolution*.12))*.70 + vm(q*2.15+3.3)*.22 + vm(q*3.85)*.08;
	vec2 curled = p + vec2(sin(p.y*3.0+pattern+evolution*1.55)*.12,cos(p.x*2.1+pattern)*.065)*(1.0-abs(p.y));
	float body = 1.0-smoothstep(.24,.94,length(curled*vec2(1.08,.99))+(.55-fractal)*.33);
	float feather=(1.0-smoothstep(.71,.98,abs(p.x)))*(1.0-smoothstep(.72,.98,abs(p.y)));
	float cut=smoothstep(.19,.79,fractal);
	ALBEDO=tint.rgb * mix(.79,1.12,fractal);
	ALPHA=body*cut*feather*opacity;
}"""

var plume: Array[MeshInstance3D] = []
var grit: Array[MeshInstance3D] = []
var dust: Array[MeshInstance3D] = []
var drops: Array[MeshInstance3D] = []
var ripples: Array[MeshInstance3D] = []
var trajectories: Array[Dictionary] = []
var built := false

func _ready() -> void:
	prepare()

func prepare() -> void:
	if built: return
	built=true
	var shader := Shader.new()
	shader.code=WISP_SHADER
	var q := QuadMesh.new()
	q.size=Vector2.ONE
	for i in range(STEAM_COUNT+DUST_COUNT):
		var m := ShaderMaterial.new()
		m.shader=shader
		m.set_shader_parameter("pattern",float(i)*1.746)
		m.set_shader_parameter("tint",Color("#b8bfb7") if i<STEAM_COUNT else Color("#ab9f8d"))
		var v := visual(q,m)
		if i<STEAM_COUNT: plume.append(v)
		else: dust.append(v)
	var r := RandomNumberGenerator.new()
	r.seed=730642368
	for i in range(ROCK_COUNT):
		var size := r.randf_range(.016,.040)
		if i==0: size=.082
		if i==7: size=.066
		var rockmat:=StandardMaterial3D.new()
		rockmat.albedo_color=Color("#6e6b60") if i==0 or i==7 else ([Color("#4d4a43"),Color("#514f47"),Color("#383933"),Color("#57554e")][i%4])
		rockmat.roughness=.96
		var ob:=visual(rock_mesh(r),rockmat)
		ob.name="ConcreteFragment%02d"%i
		ob.scale=Vector3(size,size*r.randf_range(.57,1.17),size*r.randf_range(.7,1.32))
		if i==4 or i==11: ob.scale*=Vector3(1.72,.50,.72)
		grit.append(ob)
		trajectories.append({
			"origin": CEILING + Vector3(r.randf_range(-.15,.28), r.randf_range(-.12,.11), r.randf_range(-.25,.15)),
			"velocity": Vector3(r.randf_range(.08,.95),r.randf_range(-2.7,-.2),r.randf_range(-1.1,-.19)),
			"spin":Vector3(r.randf_range(-8.,8.),r.randf_range(-11.,11.),r.randf_range(-9.,9.)),
			"delay":r.randf_range(.075,.52),"drag":r.randf_range(.61,1.)
		})
	var g := SphereMesh.new()
	g.radial_segments=5
	g.rings=3
	g.radius=.006
	g.height=.052
	for i in range(3):
		var drip:=StandardMaterial3D.new()
		drip.albedo_color=Color("#889488")
		drip.metallic=.16
		drip.roughness=.26
		drops.append(visual(g,drip))
		var rm := TorusMesh.new()
		rm.inner_radius=.79
		rm.outer_radius=.91
		rm.rings=9
		rm.ring_segments=5
		var film:=StandardMaterial3D.new()
		film.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
		film.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
		film.albedo_color=Color("#899d8a35")
		ripples.append(visual(rm,film))

func visual(mesh: Mesh, mat: Material) -> MeshInstance3D:
	var m := MeshInstance3D.new()
	m.mesh=mesh
	m.material_override=mat
	m.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	m.visible=false
	add_child(m)
	return m

func rock_mesh(r: RandomNumberGenerator) -> ArrayMesh:
	var st:=SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_smooth_group(-1)
	var ring:=PackedVector3Array()
	for i in range(6):
		var a:=TAU*float(i)/6.
		var rd:=r.randf_range(.68,1.)
		ring.append(Vector3(cos(a)*rd,r.randf_range(-.30,.31),sin(a)*rd))
	var apex:=Vector3(r.randf_range(-.22,.22),r.randf_range(.69,.94),r.randf_range(-.24,.24))
	var base:=Vector3(r.randf_range(-.26,.26),-r.randf_range(.64,.89),r.randf_range(-.20,.20))
	for i in range(6):
		for p in [apex,ring[i],ring[(i+1)%6],base,ring[(i+1)%6],ring[i]]:
			st.add_vertex(p)
	st.generate_normals()
	return st.commit()

func soil_height(x: float, z: float) -> float:
	var lift:=0.
	var roughness:=.82+.18*sin((x+z)*39.)*sin((z-x)*29.)
	for i in range(EMBANKMENTS.size()):
		var a:Vector4=EMBANKMENTS[i]
		var d:=Vector2((x-a.x)/a.z,(z-a.y)/a.w)
		lift=maxf(lift,exp(-d.length_squared()*1.28)*float(EMBANKMENT_LIFT[i])*roughness)
	var shoulder:=exp(-pow((x+.638)/.42,2.)-pow((z+.282)/.151,2.))*.031
	var drift:=exp(-pow((x+.251)/.195,2.)-pow((z+.401)/.092,2.))*.024
	return BASIN_Y+minf(maxf(lift,shoulder+drift)+shoulder*.42,.083)

func tick(t: float, out: Vector3) -> void:
	if not built: prepare()
	visible=t>=0.
	if not visible: return
	for i in range(plume.size()):
		var entry:=float(i%12)*.048+.15
		var life:=1.17+float(i%5)*.116
		var age:=t-entry
		var strong:=i<13
		if not strong:
			# One irregular packet per wisp, phase shifted; each fades fully before cycling.
			var a:=t-.96
			age=fposmod(a+float(i-13)*.239,2.151) if a>=0. else -1.
			life=.92+float(i%4)*.139
		var puff:=plume[i]
		puff.visible=age>=0. and age<life
		if not puff.visible: continue
		var f:=age/life
		var jet_speed:float=(1.61 if strong else 1.01) * (.76+.062*float(i%6))
		var side:float=(float(i%7)-3.)*f*(.090 if strong else .057)
		var w:=sin(float(i)*1.65+age*3.6)*f
		puff.position=out + Vector3(
			minf(POOL_MAX_X-out.x, .43*jet_speed*(1.-exp(-2.45*age))+.13*age + side),
			-.078*jet_speed*age+.32*f*f+.098*w,
			.59*jet_speed*age+.142*w)
		puff.position.z=clampf(puff.position.z,-1.04,1.46)
		var s:float=lerpf(.12,.72 if strong else .48,pow(f,.7))*(.83+.069*float(i%4))
		puff.scale=Vector3(s*1.24,s*.79,s)
		var a:=smoothstep(0.,.13,f)*(1.-smoothstep(.34,1.,f))
		var sm:=puff.material_override as ShaderMaterial
		sm.set_shader_parameter("opacity",a*(.53 if strong else .32))
		sm.set_shader_parameter("evolution",age)
	for i in range(dust.size()):
		var a:=t-.13-float(i)*.075
		var v:=dust[i]
		v.visible=a>=0. and a<1.23
		if not v.visible: continue
		var p:=a/1.23
		v.position=CEILING+Vector3(-.02+float(i%4)*.13+p*.47,-.14-p*(.82+float(i%4)*.06),-.18-.31*p+sin(float(i)*2.2)*.12)
		var s:=lerpf(.18,.73,p)
		v.scale=Vector3(s,s*.88,s)
		var m:=v.material_override as ShaderMaterial
		m.set_shader_parameter("opacity",smoothstep(0.,.19,p)*(1.-smoothstep(.22,1.,p))*.34)
		m.set_shader_parameter("evolution",a*.76)
	for i in range(grit.size()):
		var props:=trajectories[i]
		var age:float=t-float(props["delay"])
		var rock:=grit[i]
		var o:Vector3=props["origin"]
		var v:Vector3=props["velocity"]
		rock.visible=age>=0.
		if not rock.visible: continue
		var impact:float=(v.y+sqrt(v.y*v.y+2.*9.8*(o.y-BASIN_Y)))/9.8
		var rx:=clampf(o.x+v.x*impact,POOL_MIN_X+.08,POOL_MAX_X-.08)
		var rz:=clampf(o.z+v.z*impact,-1.11,.72)
		var ground:=soil_height(rx,rz)+rock.scale.y*.41
		impact=(v.y+sqrt(v.y*v.y+2.*9.8*(o.y-ground)))/9.8
		var first:=minf(age,impact)
		var p:=o + v*first + Vector3.DOWN*4.9*first*first
		var bounce:=maxf(0.,age-impact)
		if bounce>0.:
			p+=Vector3(v.x,0.,v.z)*minf(bounce,.24)*float(props["drag"])*.39
			p.y=soil_height(clampf(p.x,POOL_MIN_X+.08,POOL_MAX_X-.08),clampf(p.z,-1.11,.72))+rock.scale.y*.41+(maxf(0.,bounce*(.92-bounce*4.9)) if bounce<.21 else 0.)
		p.x=clampf(p.x,POOL_MIN_X+.08,POOL_MAX_X-.08)
		p.z=clampf(p.z,-1.11,.72)
		rock.position=p
		var spin:Vector3=props["spin"]
		rock.rotation=spin*(first+minf(.24,bounce)*.39)
	for i in range(drops.size()):
		var d:=drops[i]
		var ring:=ripples[i]
		var interval:=1.84 + float(i)*.38
		var a:=t-.51-float(i)*.381
		var at:=out+Vector3(.023+float(i)*.036,-.062,-.045-float(i)*.035)
		var pool_y:=soil_height(at.x,at.z)+.007 if at.z<.78 and at.z>-1.25 and at.x<.73 else .008
		var travel:=sqrt(maxf(.01,(at.y-pool_y)/4.9))
		var k:=fposmod(a,interval) if a>=0. else -1.
		d.visible=k>=0. and k<travel
		ring.visible=k>=travel and k<travel+.20
		if d.visible:
			d.position=at+Vector3(.075*k,-4.9*k*k,-.04*k)
			d.scale=Vector3(.57,1.+1.4*k,.57)
		if ring.visible:
			ring.position=Vector3(at.x+.075*travel,pool_y,at.z-.04*travel)
			var f:=clampf((k-travel)/.20,0.,1.)
			var radi:=lerpf(.008,.068,f)
			ring.scale=Vector3(radi,.0026,radi)
			(ring.material_override as StandardMaterial3D).albedo_color=Color(.47,.54,.5,(1.-f)*.25)
