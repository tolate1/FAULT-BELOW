extends Node3D
## Matte service pipe: retained live side and a downstream section pivoting on its remote bracket.
const PORT := Vector3(-1.37, 2.175, .53)
const PIVOT := Vector3(-1.37, 2.175, 1.49)
const R := .083
const IR := .058
const SIDES := 20
const TOOTH := [.005,.013,-.011,.004,-.020,.002,.006,-.024,.006,-.002,.009,-.013,-.005,.016,.006,-.014,-.001,.005,-.020,-.003]
var loose: Node3D
var failed_strap: Node3D
var wet: MeshInstance3D
var puddle: MeshInstance3D
var puddle_anchored := false
var incident_t := -1.
var steel: StandardMaterial3D
var steel_shade: StandardMaterial3D
var rim: StandardMaterial3D
var inner: StandardMaterial3D
var ferric: StandardMaterial3D
var paint: StandardMaterial3D
var old_paint: StandardMaterial3D
var bolt: StandardMaterial3D

func outlet() -> Vector3:
	return to_global(PORT)

func matte(hex: String, rough: float, metallic: float = .0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color=Color(hex)
	m.roughness=rough
	m.metallic=metallic
	m.cull_mode=BaseMaterial3D.CULL_DISABLED
	return m

func _ready() -> void:
	steel=matte("#555b53",.86,.18)
	steel_shade=matte("#4b514a",.88,.14)
	rim=matte("#8a7e67",.70,.24)
	inner=matte("#252725",.94,.08)
	ferric=matte("#57463a",.88,.12)
	paint=matte("#6c6143",.85,.10)
	old_paint=matte("#4b482f",.89,.08)
	bolt=matte("#797a6f",.78,.24)
	pipe(self,PORT+Vector3(0,0,-1.64),1.64,false,true)
	pipe(self,PORT+Vector3(0,0,-1.69),.11,false,false,.103,.078)
	screw(self,PORT+Vector3(0,0,-1.683),Vector3.FORWARD,.098,steel_shade)
	screw(self,PORT+Vector3(0,0,-1.695),Vector3.FORWARD,.033,bolt)
	pipe(self,PORT+Vector3(0,0,-.30),.09,false,false,.099,.081)
	pipe(self,PORT+Vector3(0,0,-.31),.016,false,false,.102,.080)
	strain_wrap(self,PORT+Vector3(0,0,-.77),.086)
	mount(self,PORT+Vector3(0,0,-1.46),false)
	mount(self,PORT+Vector3(0,0,-.53),false)
	mount(self,PIVOT,false)
	loose=Node3D.new()
	loose.name="Loose pipe from retained downstream clamp"
	add_child(loose)
	loose.position=PIVOT
	pipe(loose,Vector3(0,0,PORT.z-PIVOT.z+.006),1.065,true,false)
	pipe(loose,Vector3(0,0,.089),.038,false,false,.095,.080)
	screw(loose,Vector3(0,0,.124),Vector3.BACK,.093,steel_shade)
	screw(loose,Vector3(0,0,.134),Vector3.BACK,.037,bolt)
	pipe(loose,Vector3(0,0,-.385),.060,false,false,.098,.081)
	pipe(loose,Vector3(0,0,-.405),.018,false,false,.103,.081)
	strain_wrap(loose,Vector3(0,0,-.61),.084)
	failed_strap=Node3D.new()
	failed_strap.name="Failed wall clamp"
	add_child(failed_strap)
	failed_strap.position=PORT+Vector3(-.133,.08,.057)
	clamp_plate(failed_strap,Vector3.ZERO,true)
	piece(failed_strap,Vector3(.026,-.060,0),Vector3(.075,.025,.040),steel,Vector3(0,0,.61))
	# Thin wall/floor motifs, separate from the base concrete material.
	wet=wet_mark(PORT+Vector3(-.151,-.72,-.095),Vector2(.45,1.37),false)
	puddle=wet_mark(Vector3(-1.07,0,1.04),Vector2(.53,.36),true)
	puddle.hide()
	call_deferred("place_pit_dressing")
	tick(-1.)

func piece(n: Node3D, at: Vector3, size: Vector3, material: Material, tilt:=Vector3.ZERO) -> MeshInstance3D:
	var m:=BoxMesh.new()
	m.size=size
	var mi:=MeshInstance3D.new()
	mi.mesh=m
	mi.material_override=material
	n.add_child(mi)
	mi.position=at
	mi.rotation=tilt
	return mi

func screw(n: Node3D, p: Vector3, d: Vector3, rad: float, material: Material) -> void:
	var mesh:=CylinderMesh.new()
	mesh.radial_segments=6
	mesh.rings=0
	mesh.top_radius=rad
	mesh.bottom_radius=rad*.89
	mesh.height=.018
	var mi:=MeshInstance3D.new()
	mi.mesh=mesh
	mi.material_override=material
	n.add_child(mi)
	mi.position=p
	mi.quaternion=Quaternion(Vector3.UP,d)

func arc_q(st: SurfaceTool, rA: float, rB: float, atA: float, atB: float, a: float, b: float, jagA: bool, jagB: bool, i: int) -> void:
	var ia:float=TOOTH[i] if jagA else 0.
	var ja:float=TOOTH[(i+1)%SIDES] if jagA else 0.
	var ib:float=TOOTH[i] if jagB else 0.
	var jb:float=TOOTH[(i+1)%SIDES] if jagB else 0.
	var p:=Vector3(rA*cos(a),rA*sin(a),atA+ia)
	var q:=Vector3(rA*cos(b),rA*sin(b),atA+ja)
	var r:=Vector3(rB*cos(a),rB*sin(a),atB+ib)
	var s:=Vector3(rB*cos(b),rB*sin(b),atB+jb)
	var inward := rA==rB and absf(rA-IR)<.005
	var n:=Vector3(cos((a+b)*.5),sin((a+b)*.5),0.)
	if rA!=rB: n=Vector3.FORWARD if is_zero_approx(atA) else Vector3.BACK
	elif inward: n=-n
	var tube:float=0. if rA!=rB else (-1. if inward else 1.)
	tri(st,p,q,s,n,tube)
	tri(st,p,s,r,n,tube)

func tri(st:SurfaceTool,p:Vector3,q:Vector3,r:Vector3,n:Vector3,tube := 0.) -> void:
	# Godot uses clockwise front-facing triangles; keep the authored normals on that front.
	if (q-p).cross(r-p).dot(n)>0.:
		var swap:=q
		q=r
		r=swap
	for v in [p,q,r]:
		st.set_normal(n if tube==0. else Vector3(v.x,v.y,0.).normalized()*tube)
		st.add_vertex(v)

func pipe(n: Node3D, at: Vector3, length: float, break_a: bool, break_b: bool, rad:=R, rr:=IR) -> void:
	var mesh:=ArrayMesh.new()
	var materials: Array[Material]=[steel,steel_shade,inner,rim,ferric]
	for m in range(5):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var count:=0
		for i in range(SIDES):
			var a:=float(i)*TAU/SIDES
			var b:=float(i+1)*TAU/SIDES
			if m<=1 and (i%7 in [1,2]) == (m==1):
				arc_q(st,rad,rad,0.,length,a,b,break_a,break_b,i)
				count+=1
			elif m==2 and (break_a or break_b):
				var tip:=0. if break_a else length
				var throat:=.16 if break_a else length-.16
				arc_q(st,rr,rr,tip,throat,a,b,true,false,i)
				# Dark inset stops light shining clean through the long section.
				var na:=Vector3(cos(a)*rr,sin(a)*rr,throat)
				var nb:=Vector3(cos(b)*rr,sin(b)*rr,throat)
				tri(st,Vector3(0,0,throat),na,nb,Vector3.BACK if break_b else Vector3.FORWARD)
				count+=1
			elif m>=3 and (break_a or break_b) and (i%5==2)==(m==4):
				var tip:=0. if break_a else length
				arc_q(st,rad,rr,tip,tip,a,b,true,true,i)
				count+=1
		if count>0:
			st.set_material(materials[m])
			st.commit(mesh)
	var mi:=MeshInstance3D.new()
	mi.mesh=mesh
	n.add_child(mi)
	mi.position=at

func clamp_plate(n: Node3D, p: Vector3, failed: bool) -> void:
	piece(n,p,Vector3(.026,.211,.106),ferric if failed else steel_shade)
	for h in [-.076,.076]:
		screw(n,p+Vector3(.020,h,0),Vector3.RIGHT,.014,bolt)
		piece(n,p+Vector3(.018,h*.79,0),Vector3(.027,.020,.076),steel)

func mount(n: Node3D, center: Vector3, failed: bool) -> void:
	clamp_plate(n,Vector3(-1.512,center.y,center.z),failed)
	for y in [-.052,.050]:
		piece(n,Vector3(-1.46,center.y+y,center.z),Vector3(.094,.027,.059),steel_shade,Vector3(0,0,y*3.4))
	pipe(n,center+Vector3(0,0,-.024),.049,false,false,.098,.080)
	piece(n,center+Vector3(.093,.052,0),Vector3(.038,.026,.060),steel_shade)
	for side in [-1.,1.]:
		screw(n,center+Vector3(.105,.052,side*.017),Vector3.RIGHT,.0088,bolt)

func strain_wrap(n: Node3D, center: Vector3, r: float) -> void:
	var mesh:=ArrayMesh.new()
	for batch in range(2):
		var st:=SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in range(SIDES):
			if (i%8==3 or i%9==5)!=(batch==1): continue
			var a:=i*TAU/SIDES
			var b:=(i+1)*TAU/SIDES
			arc_q(st,r,r,0.,.081 if i%4 else .075,a,b,false,false,i)
		st.set_material(paint if batch==0 else old_paint)
		st.commit(mesh)
	var mi:=MeshInstance3D.new()
	mi.mesh=mesh
	n.add_child(mi)
	mi.position=center

func wet_mark(p: Vector3, size: Vector2, horizontal: bool) -> MeshInstance3D:
	var shader:=Shader.new()
	shader.code="""shader_type spatial;
render_mode blend_mix, cull_disabled, depth_draw_never, specular_schlick_ggx;
uniform bool wet_floor=false;
float hash(vec2 p){ return fract(sin(dot(p,vec2(128.7,159.5)))*17385.237); }
float soft_field(vec2 u){vec2 f=fract(u);vec2 p=floor(u);vec2 a=f*f*(3.0-2.0*f);return mix(mix(hash(p),hash(p+vec2(1,0)),a.x),mix(hash(p+vec2(0,1)),hash(p+vec2(1,1)),a.x),a.y);}
void fragment(){
	vec2 uv=UV;
	vec2 at=(uv-vec2(.5,.49));
	float ink=soft_field(uv*vec2(14.0,8.0));
	float edge=0.0;
	if(wet_floor){edge=1.0-smoothstep(.24,.48,length(at*vec2(1.04,1.21))+(ink-.5)*.12);}
	else {float y=uv.y; float w=mix(.15,.027,smoothstep(.02,.96,y)); float a=abs(at.x+sin(7.7*y)*.045+(ink-.5)*.061); edge=(1.0-smoothstep(w*.24,w,a))*(sin(y*3.1415))*(.64+.36*ink);}
	ALBEDO=mix(vec3(.105,.111,.099),vec3(.159,.156,.126),ink);
	ROUGHNESS=wet_floor?.49:.69; SPECULAR=.32;
	ALPHA=edge*(.48+.25*ink);
}"""
	var sm:=ShaderMaterial.new()
	sm.shader=shader
	sm.set_shader_parameter("wet_floor",horizontal)
	var quad:=QuadMesh.new()
	quad.size=size
	var mi:=MeshInstance3D.new()
	mi.mesh=quad
	mi.material_override=sm
	mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	mi.position=p
	mi.rotation_degrees=Vector3(-90.,0,0) if horizontal else Vector3(0,90.,0)
	return mi

func place_pit_dressing() -> void:
	await get_tree().physics_frame
	var support:Dictionary={}
	var at:=Vector3(-1.07,0,1.04)
	for z in [1.04,1.11,1.20,1.29]:
		var probe:=PhysicsRayQueryParameters3D.create(Vector3(-1.07,.34,z),Vector3(-1.07,-.17,z))
		support=get_world_3d().direct_space_state.intersect_ray(probe)
		if not support.is_empty(): break
	if not support.is_empty():
		at=support.position
	puddle.position=at+Vector3(0,.005,0)
	puddle_anchored=not support.is_empty()
	puddle.visible=puddle_anchored and incident_t>=.65
	var mesh:=Node3D.new()
	mesh.name="Bent shallow drain fragment"
	add_child(mesh)
	mesh.position=at+Vector3(-.146,.016,-.085)
	mesh.rotation_degrees=Vector3(-2.,-16.,-1.5)
	for x in [-.17,.17]:
		piece(mesh,Vector3(x,0,0),Vector3(.027,.034,.260),ferric)
	for z in [-.11,.11]:
		piece(mesh,Vector3(0,0,z),Vector3(.34,.031,.026),steel_shade)
	for i in range(5):
		var z:float=-.074+float(i)*.039
		if i==2 or i==3:
			piece(mesh,Vector3(-.092,.006,z),Vector3(.166,.013,.014),steel,Vector3(0,.12,.19))
			piece(mesh,Vector3(.079,.013,z+.024),Vector3(.157,.013,.014),ferric,Vector3(0,-.25,-.29))
		else:
			piece(mesh,Vector3(0,0,z),Vector3(.32,.013,.014),steel_shade)
	for x in [-.157,.158]:
		screw(mesh,Vector3(x,.018,.096),Vector3.UP,.010,bolt)

func tick(t: float) -> void:
	incident_t=t
	if loose==null: return
	var settle:=smoothstep(0.,.28,maxf(0.,t))
	var spring:=sin(maxf(0.,t)*26.)*exp(-maxf(0.,t)*4.9)
	loose.rotation.x=-.20*settle+spring*.115
	loose.rotation.y=-.092*settle+spring*.036
	failed_strap.rotation.z=1.21*settle+spring*.32
	wet.visible=t>=.52
	if puddle!=null:
		puddle.visible=puddle_anchored and t>=.65
		puddle.scale=Vector3.ONE*(.72+smoothstep(.74,4.,t)*.28)
