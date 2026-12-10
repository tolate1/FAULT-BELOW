extends Node3D

const Player := preload("res://route_player.gd")
const Incident := preload("res://incident.gd")
const IncidentProp := preload("res://incident_prop.gd")
const IncidentParticles := preload("res://incident_particles.gd")
var incident: Incident
var warm_pit_lamp: SpotLight3D
var steady_guide: SpotLight3D
var demo_acc := OS.get_environment("TR02_ACCIDENT")
var lesson_on := OS.get_environment("TR02_LESSON")!="off"
var lesson_vent: Node3D
const RANGE := preload("res://lesson_range.gd")
const H03_HUB := "res://h03_hub.tscn"
var lesson_range: Node3D
var lesson_power: Node3D
var lesson_torch: Node
var lesson_art: Node3D
var crouch_passed := false
var crouch_entry := false
var lesson_done := false
var objective: Label
var last_objective := ""
var finished_layer: ColorRect
var ui_layer: CanvasLayer
var lesson_test_mode := OS.get_environment("TR02_LESSON_TEST")
var relight := OS.get_environment("TR02_LIGHT")!="base"
var blackout := relight and OS.get_environment("TR02_POWER")!="previous"
var light_audit := OS.get_environment("TR02_LIGHT_AUDIT")
var baked_masks := {}
var pit_fixtures: Array[SpotLight3D] = []
var live: Player
var notice: Label
var notice_left := 0.
var ladder_note: Label
var route_mode := OS.get_environment("TR02_PLAYABLE")
var playable := route_mode != "before" and OS.get_environment("TR02_COMMS").is_empty()

var meshes: Dictionary = {}
var walk_camera: Camera3D
var torch: SpotLight3D
var floor_base: ShaderMaterial
var frame_nodes: Array[Node3D] = []
var signs_made := 0
var captures := 0
var post_pass := OS.get_environment("TR02_COMMS")
var post_new := post_pass!="base"
var post_west: Vector3 = Vector3(-2.206,1.49,5.83)
var post_east: Vector3 = Vector3(2.206,1.57,5.12)
var critic_mode := OS.get_environment("TR02_CRITIC")
var critic_fix := critic_mode!="base"
var critic_final := critic_mode in ["", "r3"]
var pit_pass := OS.get_environment("TR02_PIT")
var pit_second := not pit_pass in ["base","r1"]
var pit_bounce := not pit_pass in ["base","r1","r2"]
var pit_rebuild := pit_pass!="base" and ResourceLoader.exists("res://assets/pit-integrated.glb")
var base_art := OS.get_environment("TR02_REBUILD").begins_with("before")
var focus := OS.get_environment("TR02_REBUILD")
var pass_material := OS.get_environment("TR02_WEAR")
var wear_on := pass_material not in ["base"]
const ROOF := 2
const WALL := 4

func concrete(prefix: String, is_floor: bool, green: bool, scale: float, tone: float) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://materials/concrete.gdshader")
	for k in ["a","b","c"]:
		for pair in [["base","d"],["norm","n"],["rough","r"]]:
			var path: String = "res://materials/%s_%s_%s.jpg" % [prefix,k,pair[1]]
			assert(ResourceLoader.exists(path), path)
			m.set_shader_parameter(pair[0]+"_"+k,load(path))
	m.set_shader_parameter("local_wear",wear_on)
	m.set_shader_parameter("pit_paint",pit_rebuild and is_floor)
	m.set_shader_parameter("route_paint",playable and is_floor)
	m.set_shader_parameter("pit_soft_floor",pit_rebuild and pit_second and is_floor)
	m.set_shader_parameter("post_detail",post_new and not is_floor)
	m.set_shader_parameter("floor_surface",is_floor)
	m.set_shader_parameter("painted",green)
	m.set_shader_parameter("base_scale",scale)
	m.set_shader_parameter("tint",tone)
	return m


func tube(at: Vector3, radius: float, length: float, mat: Material, horizontal: bool = false) -> void:
	var p := MeshInstance3D.new()
	var c := CylinderMesh.new()
	c.top_radius=radius; c.bottom_radius=radius; c.height=length; c.radial_segments=12; c.rings=0
	p.mesh=c; p.material_override=mat
	add_child(p); p.position=at
	if horizontal: p.rotation_degrees.x=90.


func material(color: String) -> StandardMaterial3D:
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(color)
	mat.roughness = .93
	return mat

func box(at: Vector3, size: Vector3, mat: Material, physical := false, layer := 1, render := true) -> void:
	var vis := MeshInstance3D.new()
	var cube := BoxMesh.new()
	cube.size = size
	vis.mesh = cube
	vis.visible=render
	vis.layers=layer
	if layer==ROOF: frame_nodes.append(vis)
	vis.material_override = mat
	add_child(vis)
	vis.position = at
	if physical:
		var body := StaticBody3D.new()
		var col := CollisionShape3D.new()
		var shape := BoxShape3D.new()
		shape.size = size
		col.shape = shape
		body.add_child(col)
		add_child(body)
		body.position = at

func install_pit_floor(anchor: Node3D) -> void:
	# Use the same top triangles for visual floor and collision. No invisible rectangular shelf.
	var pts := PackedVector3Array()
	var candidates:=anchor.find_children("*","MeshInstance3D",true,false)
	for inst in candidates:
		var mi:=inst as MeshInstance3D
		var m:=mi.mesh as ArrayMesh
		if not m: continue
		for i in m.get_surface_count():
			var source:=m.surface_get_material(i)
			if source==null or not source.resource_name.to_lower().contains("cast"):continue
			var a:=m.surface_get_arrays(i)
			var v:=a[Mesh.ARRAY_VERTEX] as PackedVector3Array
			var ids:=a[Mesh.ARRAY_INDEX] as PackedInt32Array
			if ids.is_empty():
				for j in range(v.size()):ids.append(j)
			for j in ids:
				pts.append(mi.global_transform*v[j])
	assert(pts.size()>36 and pts.size()%3==0,"No cast floor collision")
	var body:=StaticBody3D.new()
	var cs:=CollisionShape3D.new()
	var shape:=ConcavePolygonShape3D.new()
	shape.backface_collision=true
	shape.set_faces(pts)
	cs.shape=shape
	body.name="VisualCastFloorCollision"
	body.add_child(cs)
	add_child(body)
	print("PIT_REBUILD: physical cap triangles ",pts.size()/3)

func place(key: String, at: Vector3, yaw: float, scale_v := Vector3.ONE) -> void:
	var glb := key.get_slice("@",0)
	if glb=="stair" and critic_fix: glb="stair-r1"
	var path := "res://assets/" + glb + ".glb"
	if not ResourceLoader.exists(path) and not FileAccess.file_exists(path):
		print("AWAITING ", key)
		return
	var tree: Node3D
	if FileAccess.file_exists(path):
		var importer := GLTFDocument.new()
		var state := GLTFState.new()
		assert(importer.append_from_file(path, state) == OK, "Cannot import " + key)
		tree=importer.generate_scene(state) as Node3D
	else:
		var prepared:=load(path) as PackedScene
		assert(prepared != null, "Missing packed scene: " + key)
		tree=prepared.instantiate() as Node3D
	assert(tree != null, "Empty import: " + key)
	var anchor := Node3D.new()
	anchor.name = key
	add_child(anchor)
	anchor.position = at
	anchor.rotation_degrees.y = yaw
	anchor.scale=scale_v
	anchor.add_child(tree)
	var count := 0
	var max_x := -INF
	for m in tree.find_children("*","MeshInstance3D",true,false):
		if m.mesh:
			count += 1
			if key=="pit-integrated":
				for i in m.mesh.get_surface_count():
					var authored := m.mesh.surface_get_material(i) as StandardMaterial3D
					if not authored: continue
					var label:=authored.resource_name.to_lower()
					if label.contains("cast"):
						m.set_surface_override_material(i,floor_base)
						print("PIT_REBUILD: one world-space floor material across the approach, tongue and lane")
					elif label.contains("fracture"):
						var edge:=floor_base.duplicate() as ShaderMaterial
						edge.set_shader_parameter("pit_paint",false)
						edge.set_shader_parameter("pit_soft_floor",pit_second)
						edge.set_shader_parameter("use_slab_edge",authored.albedo_texture!=null)
						if authored.albedo_texture:
							edge.set_shader_parameter("edge_atlas",authored.albedo_texture)
						if authored.normal_texture:
							edge.set_shader_parameter("edge_normal",authored.normal_texture)
						m.set_surface_override_material(i,edge)
						print("PIT_REBUILD: fracture world material, authored edge atlas when present")
			if key=="pit":
				for i in m.mesh.get_surface_count():
					var prior := m.mesh.surface_get_material(i) as StandardMaterial3D
					if prior and prior.resource_name.to_lower().contains("slab"):
						var matched := floor_base.duplicate() as ShaderMaterial
						matched.set_shader_parameter("use_slab_edge", true)
						matched.set_shader_parameter("edge_atlas", prior.albedo_texture)
						matched.set_shader_parameter("edge_normal", prior.normal_texture)
						m.set_surface_override_material(i,matched)
						print("PIT: same floor material on cast top, original fracture atlas on edge")
			var bounds: AABB = m.global_transform * m.mesh.get_aabb()
			max_x = max(max_x, bounds.end.x)
	# A glTF with a single node can be imported as the generated root.
	if tree is MeshInstance3D and tree.mesh:
		count += 1
		if key=="pit-integrated":
			for i in tree.mesh.get_surface_count():
				var authored := tree.mesh.surface_get_material(i) as StandardMaterial3D
				if not authored: continue
				var label:=authored.resource_name.to_lower()
				if label.contains("cast"):
					tree.set_surface_override_material(i,floor_base)
					print("PIT_REBUILD: one world-space floor material across the approach, tongue and lane")
				elif label.contains("fracture"):
					var edge:=floor_base.duplicate() as ShaderMaterial
					edge.set_shader_parameter("pit_paint",false)
					edge.set_shader_parameter("use_slab_edge",authored.albedo_texture!=null)
					if authored.albedo_texture:
						edge.set_shader_parameter("edge_atlas",authored.albedo_texture)
					if authored.normal_texture:
						edge.set_shader_parameter("edge_normal",authored.normal_texture)
					tree.set_surface_override_material(i,edge)
		var root_bounds: AABB = tree.global_transform * tree.mesh.get_aabb()
		max_x = max(max_x, root_bounds.end.x)
	assert(count > 0)
	if key in ["junction","lamp","catwalk","debris"]:
		assert(max_x < .83,"Prop encroaches on the right-hand path: " + key)
	assert(tree.find_children("*","CollisionObject3D",true,false).is_empty(),"Unexpected collision in " + key)
	meshes[key] = anchor
	print("IMPORTED ",key,": ",count," mesh nodes")


func spot(at: Vector3, target: Vector3, warm: Color, energy: float, cone: float) -> SpotLight3D:
	var l := SpotLight3D.new()
	add_child(l);l.position=at;l.look_at(target)
	l.light_color=warm;l.light_energy=energy;l.spot_range=10;l.spot_angle=cone
	l.shadow_enabled=true;l.shadow_bias=.16;l.shadow_normal_bias=1.45
	if relight and absf(at.z)<9. and at.z>-8.35:
		l.spot_range=5.0
		# The fixed architecture is shaded by local contact/bounce masks; no shadow passes from these pools.
		if at.z>=-5.60 and at.z<=3.63: l.shadow_enabled=false
		if at.z>3.63:
			l.spot_range=3.65
			if blackout: l.light_energy*=.68
		if blackout and at.z < -5.6 and at.z > -9.0:
			l.light_energy*=.64
	return l

func capture(cam: Camera3D, lamp: SpotLight3D, at: Vector3, target: Vector3, fname: String) -> void:
	cam.position=at;cam.look_at(target)
	lamp.position=at+Vector3(-.24,.03,-.04);lamp.look_at(target)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	captures+=1
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://screens/"+fname+".png"))

func enamel(color: String) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader=preload("res://materials/enamel.gdshader")
	m.set_shader_parameter("tint",Color(color))
	m.set_shader_parameter("procedure_wear",.15 if not base_art else .40)
	return m

func plate(id: String, at: Vector3, yaw: float, size: Vector2, painted := false) -> void:
	var base := MeshInstance3D.new()
	var m := QuadMesh.new()
	m.size=size
	base.mesh=m
	base.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var tex := load("res://materials/"+id+".png") as Texture2D
	assert(tex!=null)
	var rot := Basis(Vector3.UP,deg_to_rad(yaw))
	if painted:
		var paint := ShaderMaterial.new()
		paint.shader=preload("res://materials/paint.gdshader")
		paint.set_shader_parameter("ink",tex)
		paint.set_shader_parameter("substrate",load("res://materials/wall_a_d.jpg"))
		base.material_override=paint
	else:
		var metal := StandardMaterial3D.new()
		metal.albedo_texture=tex
		metal.roughness=.86
		metal.metallic_specular=.19
		metal.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		base.material_override=metal
		var back := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size=Vector3(size.x,size.y,.014)
		back.mesh=b
		back.material_override=enamel("#41443b")
		add_child(back)
		back.position=at-rot.z*.009
		back.rotation_degrees.y=yaw
		for u in [-.473,.473]:
			for v in [-.42,.42]:
				var bolt := MeshInstance3D.new()
				var mesh := CylinderMesh.new()
				mesh.top_radius=.008;mesh.bottom_radius=.009;mesh.height=.007;mesh.radial_segments=6;mesh.rings=0
				bolt.mesh=mesh
				bolt.material_override=material("#666354")
				add_child(bolt)
				bolt.transform=Transform3D(rot*Basis(Vector3.RIGHT,PI*.5),at+rot*Vector3(size.x*u,size.y*v,.005))
	add_child(base)
	base.position=at;base.rotation_degrees.y=yaw
	signs_made+=1

func portal(z: float, x: float, low: float, high: float, half_w: float, wall: Material, trim: Material, passage := 1.5) -> void:
	var mid := (low+high)*.5
	var open_h: float=min(2.12,high-low-.15)
	for dir in [-1,1]:
		var a: float=half_w-(passage/2.+dir*x)
		if a>.01:
			box(Vector3(x+dir*(passage/2.+a/2.),mid,z),Vector3(a,high-low,.21),wall,true,WALL)
		box(Vector3(x+dir*(passage*.5-.014),low+open_h*.5,z),Vector3(.096,open_h,.263),trim,true)
	box(Vector3(x,(low+open_h+high)*.5,z),Vector3(passage,high-low-open_h,.23),wall,true,WALL)
	box(Vector3(x,low+open_h,z),Vector3(passage,.092,.27),trim,true)

func shell(x: float, z0: float, z1: float, w: float, y: float, h: float, wall: Material, floor_m: Material, roof: Material, floor_on := true) -> void:
	var mid := (z0+z1)*.5
	var l: float=abs(z1-z0)
	for dx in [-1,1]:
		box(Vector3(x+w*dx/2.,y+h/2.,mid),Vector3(.18,h,l),wall,true,WALL)
	box(Vector3(x,y+h,mid),Vector3(w,.135,l),roof,false,ROOF)
	if floor_on: box(Vector3(x,y-.105,mid),Vector3(w,.2,l),floor_m,true)

func tube_z(p: Vector3, r: float, len_z: float, m: Material) -> void:
	tube(p,r,len_z,m,true)

func ceiling_light(x: float,y: float,z: float,color: String, strength: float, tx := 0.0) -> SpotLight3D:
	var housing := enamel("#434840")
	box(Vector3(x,y,z),Vector3(.33,.10,.86),housing,false,ROOF)
	var glow := StandardMaterial3D.new()
	glow.albedo_color=Color(color);glow.emission_enabled=true;glow.emission=Color(color);glow.emission_energy_multiplier=.58
	if relight and z<-.9 and z> -5.58:
		# Recessed satin lens, with a gasket and split reflector rather than an exposed luminous rectangle.
		box(Vector3(x,y-.055,z),Vector3(.254,.024,.756),enamel("#343a36"),false,ROOF)
		for dx in [-.059,.059]:
			glow.albedo_color=Color("#afb7b0")
			glow.emission_energy_multiplier=(.012 if y<3.2 else .12) if blackout else .32
			box(Vector3(x+dx,y-.069,z),Vector3(.102,.015,.696),glow,false,ROOF)
		for dz in [-.334,.334]:
			box(Vector3(x,y-.077,z+dz),Vector3(.235,.013,.029),enamel("#5a635d"),false,ROOF)
	else:
		box(Vector3(x,y-.059,z),Vector3(.224,.022,.73),glow,false,ROOF)
	var at:=Vector3(x,y-.094,z)
	var toward:=Vector3(tx,y-2.7,z-.37)
	if relight and z<-.9 and z> -5.58:
		toward=Vector3(.73,.48,z+.84) if y>3.2 else Vector3(tx,.57,z+.27)
		var l:=spot(at,toward,Color(color),strength*(1.60 if y>3.2 else 1.10),43. if y>3.2 else 47.)
		l.spot_range=5.50 if y>3.2 else 4.92
		l.spot_angle_attenuation=1.29
		l.light_specular=.55
		if blackout:
			if y<3.2:
				# Ceiling normal circuit off in the failed corridor; fixture stays physically in place.
				l.visible=false
				l.light_energy=0.
			else:
				l.light_energy*=.50
				l.light_color=Color("#c9c4ab")
		pit_fixtures.append(l)
		return l
	return spot(at,toward,Color(color),strength,62.)

func shelving(x: float,y: float,z: float,metal: Material) -> void:
	for dx in [-.75,.75]:
		for dz in [-.27,.27]:
			box(Vector3(x+dx,y+.97,z+dz),Vector3(.052,1.93,.052),metal)
	for a in [.22,.65,1.09,1.53]:
		box(Vector3(x,y+a,z),Vector3(1.53,.046,.55),metal)
	for item in [[-.48,.80,.39,.22],[.38,.40,.36,.28],[.08,1.25,.35,.21]]:
		box(Vector3(x+item[0],y+item[1],z-.025),Vector3(item[2],item[3],.34),enamel("#696046"))

func cabinet(x: float,y: float,z: float,m: Material) -> void:
	box(Vector3(x,y+.96,z),Vector3(.70,1.92,.48),m)
	var slit := material("#282f2b")
	for hh in [.32,.39,.46,1.01,1.51,1.58]:
		box(Vector3(x,y+hh,z+.251),Vector3(.53,.045,.028),slit)
	box(Vector3(x+.213,y+1.23,z+.253),Vector3(.035,.26,.028),enamel("#575b52"))

func station(x: float,y: float,z: float,area: String) -> void:
	place("bench@"+area,Vector3(x,y,z),0.,Vector3(.84,.80,1.0))
	place("monitor@"+area,Vector3(x+.12,y+.843,z-.025),0.)
	var exterior:=enamel("#595d50")
	box(Vector3(x-.43,y+.919,z-.04),Vector3(.35,.151,.31),exterior)
	box(Vector3(x-.43,y+.923,z+.125),Vector3(.285,.084,.025),material("#313e38"))
	for a in [-.51,-.44,-.36]:
		box(Vector3(x+a,y+.917,z+.141),Vector3(.026,.029,.011),material("#746c56"))

func generator(x: float,y: float,z: float) -> void:
	var a := enamel("#596457")
	var b := enamel("#373d36")
	var c := enamel("#847050")
	box(Vector3(x,y+.10,z),Vector3(1.52,.20,1.31),b)
	box(Vector3(x,y+.81,z),Vector3(1.33,1.18,1.07),a)
	for i in range(8):
		var yy:=y+.53+float(i)*.061
		box(Vector3(x-.08,yy,z+.547),Vector3(.97,.037,.031),b)
	box(Vector3(x-.24,y+1.46,z-.08),Vector3(.66,.16,.63),b)
	box(Vector3(x+.40,y+1.52,z-.17),Vector3(.30,.33,.41),c)
	tube(Vector3(x+.39,y+2.0,z-.16),.100,.79,b)
	for offset in [-.72,.72]:
		box(Vector3(x+offset,y+.135,z+.30),Vector3(.042,.24,.38),c)

func airlock_door(z: float,y: float,metal: Material) -> void:
	var edge := enamel("#81775e")
	var black := enamel("#343a32")
	box(Vector3(0,y+1.10,z),Vector3(2.05,2.21,.22),black,true)
	for x in [-.91,.91]:
		box(Vector3(x,y+1.105,z+.144),Vector3(.19,2.125,.154),edge)
	box(Vector3(0,y+1.08,z+.149),Vector3(1.59,2.04,.138),metal)
	box(Vector3(-.003,y+1.08,z+.225),Vector3(.039,1.99,.022),black)
	for x in [-.53,.53]:
		box(Vector3(x,y+1.31,z+.228),Vector3(.32,.24,.031),black)
		box(Vector3(x,y+1.31,z+.249),Vector3(.259,.178,.017),material("#516259"))
	box(Vector3(1.03,y+1.02,z+.27),Vector3(.177,.37,.13),enamel("#71664e"))
	box(Vector3(1.03,y+1.12,z+.348),Vector3(.08,.05,.023),material("#886849"))

func pipe_span(a: Vector3, b: Vector3, radius: float, mat: Material) -> void:
	var node := MeshInstance3D.new()
	var shape := CylinderMesh.new()
	shape.top_radius=radius
	shape.bottom_radius=radius
	shape.height=a.distance_to(b)
	shape.radial_segments=12
	shape.rings=0
	node.mesh=shape
	node.material_override=mat
	var up := a.direction_to(b)
	var side := (Vector3.RIGHT if absf(up.dot(Vector3.FORWARD))>.95 else Vector3.FORWARD).cross(up).normalized()
	add_child(node)
	node.transform=Transform3D(Basis(side,up,side.cross(up).normalized()),(a+b)*.5)

func metal_bracket(x: float,y: float,z: float,dir: float,m: Material) -> void:
	box(Vector3(x,y,z),Vector3(.058,.54,.27),m)
	pipe_span(Vector3(x,y-.17,z),Vector3(x+dir*.33,y+.19,z),.032,m)
	box(Vector3(x+dir*.15,y+.22,z),Vector3(.38,.052,.22),m)
	for offset in [-.18,.18]:
		pipe_span(Vector3(x-.035*dir,y+offset,z),Vector3(x+.041*dir,y+offset,z),.017,m)

func service_repair(y: float) -> void:
	var metal:=enamel("#535447")
	var dark:=enamel("#323931")
	var drawer:=enamel("#5e6153")
	var zinc:=enamel("#6b685b")
	var brown:=enamel("#615447")
	var z := -12.53
	# Bench and paint-scarred rack are functional-looking dressing, not duplicated comms.
	box(Vector3(-1.88,y+.83,z),Vector3(.62,.063,1.73),zinc)
	for zz in [-.74,.74]:
		for xx in [-.245,.245]:
			box(Vector3(-1.88+xx,y+.40,z+zz),Vector3(.062,.80,.064),metal)
			box(Vector3(-1.88+xx,y+.027,z+zz),Vector3(.105,.041,.117),dark)
	box(Vector3(-1.89,y+.48,z+.34),Vector3(.55,.61,.76),metal)
	for v in [.28,.462,.645]:
		box(Vector3(-1.599,y+v,z+.34),Vector3(.027,.164,.70),drawer)
		pipe_span(Vector3(-1.572,y+v+.025,z+.245),Vector3(-1.572,y+v+.025,z+.422),.015,dark)
	box(Vector3(-1.91,y+.942,z-.25),Vector3(.39,.165,.44),brown)
	box(Vector3(-1.91,y+1.034,z-.25),Vector3(.416,.019,.46),metal)
	for zz in [-.34,-.16]:
		box(Vector3(-1.704,y+.971,z+zz),Vector3(.027,.085,.046),zinc)
	box(Vector3(-1.87,y+.883,z+.22),Vector3(.33,.024,.36),metal)
	box(Vector3(-1.87,y+.898,z+.242),Vector3(.22,.013,.30),material("#8f8369"))
	box(Vector3(-2.123,y+1.36,z+.10),Vector3(.08,.59,1.53),metal)
	for zz in [-.48,-.24,.02,.28,.52]:
		box(Vector3(-2.071,y+1.43,z+zz),Vector3(.028,.024,.027),zinc)
	# Replace decorative marks by a hooked ring spanner, screwdriver and two loose tools.
	pipe_span(Vector3(-2.058,y+1.46,z-.35),Vector3(-2.058,y+1.25,z-.32),.014,zinc)
	pipe_span(Vector3(-2.07,y+1.45,z-.365),Vector3(-2.025,y+1.45,z-.365),.028,zinc)
	pipe_span(Vector3(-2.062,y+1.45,z+.23),Vector3(-2.062,y+1.26,z+.23),.006,zinc)
	pipe_span(Vector3(-2.062,y+1.32,z+.23),Vector3(-2.062,y+1.22,z+.23),.016,brown)
	pipe_span(Vector3(-2.029,y+.886,z-.12),Vector3(-1.744,y+.886,z+.035),.013,zinc)
	pipe_span(Vector3(-1.784,y+.887,z-.12),Vector3(-1.765,y+.887,z+.06),.010,brown)
	for zz in [-.682,-.53,-.422,.358,.472,.59]:
		box(Vector3(-2.081,y+1.497,z+zz),Vector3(.005,.018,.017),dark)
	pipe_span(Vector3(-2.128,y+2.41,z-.73),Vector3(-2.128,y+2.41,z+.74),.019,dark)
	box(Vector3(-2.077,y+1.797,z+.84),Vector3(.133,.106,.119),dark)
	print("SERVICE: disconnected visual workbench, tool board and stock shelf; no repeated CRT")

func generator_dressing(y: float,z: float) -> void:
	var steel := enamel("#434340")
	var rack := enamel("#51483b")
	var pale := material("#7e6f4b")
	var tech := concrete("wall",false,false,.7,.59)
	# Side contacts remain outside the clearance checks along the middle walkway.
	box(Vector3(-1.19,y+.013,z+.04),Vector3(1.84,.032,1.78),steel)
	for x in [-2.06,-.34]:
		for zt in [-.77,.77]:
			box(Vector3(x,y+.040,z+zt),Vector3(.075,.026,.095),pale)
	for a in [.33,1.04,1.76]:
		box(Vector3(-2.147,y+a,z-1.13),Vector3(.092,.039,.184),rack)
	var a:=Vector3(-2.142,y+.20,z-1.21)
	var b:=Vector3(-2.142,y+2.61,z-1.21)
	pipe_span(a,b,.045,steel)
	pipe_span(b,Vector3(-2.142,y+2.61,z+.43),.045,steel)
	pipe_span(Vector3(-2.10,y+2.61,z+.43),Vector3(-1.51,y+2.61,z+.43),.043,steel)
	box(Vector3(-2.119,y+2.61,z+.44),Vector3(.15,.158,.156),steel)
	if ResourceLoader.exists("res://assets/generator.glb"):
		# Visible attachment on the generator model and a wall-mounted termination.
		var points := [Vector3(-1.756,y+1.036,z+.486),Vector3(-1.756,y+1.035,z+.568),Vector3(-1.805,y+1.00,z+.612),Vector3(-1.89,y+.98,z+.624),Vector3(-1.965,y+.99,z+.63),Vector3(-2.092,y+1.02,z+.63)]
		var rubber:=material("#38352d")
		for k in range(points.size()-1):
			pipe_span(points[k],points[k+1],.017,rubber)
		box(Vector3(-2.12,y+1.02,z+.63),Vector3(.145,.157,.137),rack)
		pipe_span(Vector3(-2.12,y+1.08,z+.63),Vector3(-2.12,y+2.59,z+.63),.026,steel)
		if lesson_on and ResourceLoader.exists("res://assets/upper-duct.glb"):
			place("upper-duct",Vector3(-.833,y+2.168,z-.211),0.)
		else:
			var duct := enamel("#666458")
			var route := [Vector3(-.833,y+2.168,z-.211),Vector3(-.833,y+2.48,z-.211),Vector3(-.879,y+2.565,z-.211),Vector3(-.97,y+2.62,z-.211),Vector3(-2.109,y+2.62,z-.211)]
			for k in range(route.size()-1):
				pipe_span(route[k],route[k+1],.058,duct)
			pipe_span(Vector3(-1.81,y+2.62,z-.211),Vector3(-1.758,y+2.62,z-.211),.075,steel)
			box(Vector3(-2.143,y+2.62,z-.211),Vector3(.118,.265,.271),steel)
			box(Vector3(-1.75,y+2.884,z-.211),Vector3(.10,.50,.091),steel)
	if not lesson_on:
		box(Vector3(2.144,y+1.33,z-.76),Vector3(.171,.64,.77),tech)
		box(Vector3(2.03,y+1.33,z-.76),Vector3(.097,.542,.64),rack)
		box(Vector3(1.978,y+1.34,z-.76),Vector3(.019,.39,.53),steel)
		for a2 in [-.15,.01,.17]:
			box(Vector3(1.965,y+1.37,z-.76+a2),Vector3(.019,.10,.066),pale)
		pipe_span(Vector3(2.11,y+.15,z-.78),Vector3(2.11,y+1.0,z-.78),.036,steel)
		box(Vector3(2.098,y+.125,z-.76),Vector3(.18,.26,.24),rack)

func vent_shell(tech: Material, grille: Material) -> void:
	# Frame on a real recess. Leave all four mechanical edges visible under angled light.
	var x:=-.99; var center_y:=1.88; var z:=-9.28
	var deep := material("#252b28")
	box(Vector3(x,center_y,z-.15),Vector3(1.15,2.05,.12),deep,true,WALL)
	box(Vector3(x,2.698,z),Vector3(1.14,1.22,.20),tech,false,WALL)
	box(Vector3(x,1.437,z),Vector3(1.14,.474,.20),tech,false,WALL)
	for dx in [-.438,.438]:
		box(Vector3(x+dx,center_y,z),Vector3(.267,.409,.20),tech,false,WALL)

func duct_elbow(a: Vector3,b: Vector3,low: Vector2,high: Vector2,mat: Material) -> void:
	var surface := SurfaceTool.new()
	surface.begin(Mesh.PRIMITIVE_TRIANGLES)
	var edges: Array[Vector2] = [Vector2(-1,-1),Vector2(-1,1),Vector2(1,1),Vector2(1,-1)]
	for i in range(4):
		var e:=edges[i]
		var f:=edges[(i+1)%4]
		var aa:=a+Vector3(e.x*low.x,0,e.y*low.y)
		var ab:=a+Vector3(f.x*low.x,0,f.y*low.y)
		var ba:=b+Vector3(e.x*high.x,0,e.y*high.y)
		var bb:=b+Vector3(f.x*high.x,0,f.y*high.y)
		for v in [aa,bb,ab,aa,ba,bb]:
			surface.add_vertex(v)
	surface.generate_normals()
	var body := MeshInstance3D.new()
	body.mesh=surface.commit()
	body.material_override=mat
	add_child(body)

func duct_skin() -> void:
	var skin := material("#5c6159")
	skin.cull_mode=BaseMaterial3D.CULL_DISABLED
	var joint := enamel("#444b45")
	var hardware := material("#64665e")
	var inner := material("#303a36")
	# Air volume behind the fitted grille; four inner sleeve surfaces with a visible section above.
	var x:=-.98
	var y:=1.88
	box(Vector3(x-.294,y,-9.308),Vector3(.032,.381,.232),inner)
	box(Vector3(x+.294,y,-9.308),Vector3(.032,.381,.232),inner)
	box(Vector3(x,y-.188,-9.308),Vector3(.584,.037,.234),inner)
	box(Vector3(x,y+.188,-9.308),Vector3(.584,.037,.234),inner)
	# Closed exterior elbow conceals the turn into the riser; two distinct flanges break the shape.
	box(Vector3(-.98,2.125,-9.175),Vector3(.672,.042,.147),joint)
	duct_elbow(Vector3(-.98,2.141,-9.165),Vector3(-1.18,2.570,-9.085),Vector2(.325,.074),Vector2(.18,.1335),skin)
	duct_elbow(Vector3(-1.18,2.570,-9.085),Vector3(-1.18,2.635,-9.085),Vector2(.18,.1335),Vector2(.18,.1335),skin)
	box(Vector3(-1.18,3.34,-9.085),Vector3(.36,1.54,.267),skin)
	for yy in [2.633,3.291,4.07]:
		box(Vector3(-1.18,yy,-9.084),Vector3(.423,.053,.317),joint)
		for xx in [-1.351,-1.011]:
			box(Vector3(xx,yy+.029,-8.935),Vector3(.023,.019,.020),hardware)
	box(Vector3(-1.18,4.05,-9.32),Vector3(.365,.160,.50),skin,false,ROOF)
	box(Vector3(-1.18,4.126,-9.573),Vector3(.461,.083,.127),joint,false,ROOF)

func targeted_lights() -> void:
	# Keep the main pools and shadows; light contacts, not every whole surface.
	if not critic_fix:
		var v:=spot(Vector3(-.55,3.00,-6.29),Vector3(-1.42,3.37,-6.95),Color("#dfd9bd"),.54,49.)
		v.spot_range=3.1
		v.spot_angle_attenuation=2.1
	else:
		# Physical slim wall fixture; broad, gentle indirect fill rather than a second flashlight.
		var box_m:=enamel("#414842")
		var lens:=material("#879388" if critic_mode=="r1" else "#766f61")
		lens.emission_enabled=true
		lens.emission=Color("#c2c9b9" if critic_mode=="r1" else "#c7c4b5")
		lens.emission_energy_multiplier=.34 if critic_mode=="r1" else .14
		var at:=Vector3(-1.432,2.84,-6.48)
		if critic_final:
			# Low-profile mounting: lens recessed under edges, not a luminous white sign.
			at.x=-1.475
			lens.albedo_color=Color("#66665d")
			lens.emission_energy_multiplier=.065
			box(at,Vector3(.062,.120,.423),box_m)
			(get_child(get_child_count()-1) as MeshInstance3D).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			box(at+Vector3(.033,0.,0.),Vector3(.008,.064,.314),lens)
			(get_child(get_child_count()-1) as MeshInstance3D).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			for oz in [-.177,.177]:
				box(at+Vector3(.038,0.,oz),Vector3(.012,.087,.034),box_m)
				(get_child(get_child_count()-1) as MeshInstance3D).cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		else:
			box(at,Vector3(.100,.132,.46),box_m)
			box(at+Vector3(.053,0,.0),Vector3(.018,.078,.36),lens)
			for oz in [-.175,.175]:
				box(at+Vector3(.058,.0,oz),Vector3(.025,.097,.027),box_m)
		for oz in [-.14,.14]:
			var u:=OmniLight3D.new()
			add_child(u)
			u.position=at+(Vector3(.172,.127,oz*.94) if critic_final else Vector3(.202,.094,oz))
			u.light_color=Color("#d2d8c4")
			u.light_energy=.23 if critic_mode=="r1" else (.173 if critic_final else .17)
			u.omni_range=1.65
			u.omni_attenuation=1.75
			u.light_specular=0.
			u.shadow_enabled=not critic_final and critic_mode!="r1"
			u.shadow_bias=.10
			u.shadow_normal_bias=.58
	var d:=spot(Vector3(.75,3.38,-8.55),Vector3(-1.16,2.69,-9.17),Color("#bdcdc2"),.69,32.)
	d.spot_range=3.3
	var k:=spot(Vector3(.77,3.61,-20.95),Vector3(.25,2.18,-22.30),Color("#e3dcc6"),.92,37.)
	k.spot_range=3.0
	var g:=spot(Vector3(.52,3.61,-15.18),Vector3(-1.34,2.07,-16.40),Color("#c9dfd4"),.48,28.)
	g.spot_range=3.4
	var mark:=spot(Vector3(-.38,3.79,-17.77),Vector3(-1.25,3.45,-18.96),Color("#d6d3b7"),.35,39.)
	mark.spot_range=2.6

func fitted_earth_basin(mat: Material) -> void:
	# Same ground material. Continuous sculpted earth under the actual fragments, no decal rings.
	var centers: Array[Vector4]=[
		Vector4(-.411,-.144,.36,.226),
		Vector4(-.168,-.399,.184,.171),
		Vector4(-.810,-.446,.265,.199),
		Vector4(-.863,-.743,.162,.140),
		Vector4(.303,-.480,.141,.111)]
	var sf:=SurfaceTool.new()
	var vertices:=PackedVector3Array()
	var cols:=59
	var rows:=101
	for zz in range(rows):
		var z:=lerpf(-2.785,3.683,float(zz)/float(rows-1))
		for xx in range(cols):
			var x:=lerpf(-1.613,1.613,float(xx)/float(cols-1))
			var lift:=0.
			for i in range(centers.size()):
				var a:=centers[i]
				var d:=Vector2((x-a.x)/a.z,(z-a.y)/a.w)
				var a0:=exp(-d.length_squared()*1.28)
				var roughness:=.82+.18*sin((x+z)*39.)*sin((z-x)*29.)
				var height:=.103
				if critic_final: height=[.078,.061,.069,.032,.035][i]
				lift=maxf(lift,a0*height*roughness)
			if critic_final:
				var shoulder:=exp(-pow((x+.638)/.42,2.)-pow((z+.282)/.151,2.))*.031
				var drift:=exp(-pow((x+.251)/.195,2.)-pow((z+.401)/.092,2.))*.024
				lift=minf(maxf(lift,shoulder+drift)+shoulder*.42,.083)
			vertices.append(Vector3(x,-.894+lift,z))
	sf.begin(Mesh.PRIMITIVE_TRIANGLES)
	for v in vertices: sf.add_vertex(v)
	for zz in range(rows-1):
		for xx in range(cols-1):
			var k:=zz*cols+xx
			for i in [k,k+cols+1,k+cols,k,k+1,k+cols+1]:
				sf.add_index(i)
	sf.generate_normals()
	var rendered:=MeshInstance3D.new()
	rendered.name="Ground contact saddles"
	rendered.mesh=sf.commit()
	rendered.material_override=mat
	add_child(rendered)
	print("ART_R2: five contiguous basin contact saddles, no cap/collision changes")

func art() -> void:
	var wall := concrete("wall",false,true,.67,.80)
	var clean := concrete("wall",false,true,.57,.84)
	var tech := concrete("wall",false,false,.70,.65)
	var roof := concrete("wall",false,false,.58,.48)
	var trim := enamel("#4f5d52")
	var cage := enamel("#434c41")
	var gold := enamel("#957648")
	floor_base=concrete("floor",true,false,.69,.76)
	# 01 / Comms: room, genuine open portal to the pit corridor.
	shell(0,3.54,7.90,4.60,0.,3.05,clean,floor_base,roof)
	box(Vector3(0,1.52,7.84),Vector3(4.55,3.09,.18),clean,true,WALL)
	portal(3.58,0.,0.,3.07,2.27,wall,trim,2.23)
	station(-1.22,0,5.70,"comms")
	place("locker@comms",Vector3(-1.63,0,7.37),180.,Vector3(.92,1.,.92))
	shelving(1.38,0,7.43,trim)
	if post_new:
		comms_room_detail(trim,cage)
	else:
		ceiling_light(.16,2.87,6.12,"#d6e2d4",2.6,-.8)
		tube_z(Vector3(-2.12,2.65,5.61),.038,4.22,cage)
	plate("sign_comms",Vector3(-2.198,2.245 if post_new else 2.23,6.29 if post_new else 5.76),90.,Vector2(1.03,.355) if post_new else Vector2(1.13,.39))
	# 02 / damaged corridor: change material and light only, not corridor mesh or collision.
	var room_wall:=wall
	var room_tech:=tech
	var room_roof:=roof
	var room_floor:=floor_base
	if relight:
		wall=pit_material("wall",false,true,.88)
		tech=pit_material("wall",false,false,.77)
		roof=pit_material("wall",false,false,.49)
		floor_base=pit_material("floor",true,false,.89)
	shell(0,-2.78,3.69,3.23,0.,3.05,wall,floor_base,roof,false)
	for side in [-1,1]:
		box(Vector3(side*1.56,-.48,.43),Vector3(.13,.84,6.47),tech,false,WALL)
	if pit_rebuild and pit_second:
		var earth_basin := ShaderMaterial.new()
		earth_basin.shader=preload("res://materials/pit_basin.gdshader")
		earth_basin.set_shader_parameter("grain",load("res://materials/floor_b_d.jpg"))
		earth_basin.set_shader_parameter("contact_pass",0. if not critic_fix else (1. if critic_mode=="r1" else (3. if critic_final else 2.)))
		var settle:=critic_fix and critic_mode!="r1"
		box(Vector3(0,-.996,.45),Vector3(3.23,.20,6.47),earth_basin,true,1,not settle)
		if settle: fitted_earth_basin(earth_basin)
		if pit_bounce:
			# Bounded warm-gray bounce beneath the solid edge, not general fill light.
			var fill:=OmniLight3D.new()
			fill.name="Pit indirect light"
			fill.light_color=Color("#daceb6")
			fill.light_energy=.24 if blackout else .41
			fill.light_specular=0.
			fill.omni_range=1.83
			fill.omni_attenuation=1.35
			fill.shadow_enabled=not relight
			fill.shadow_bias=.14
			fill.shadow_normal_bias=.64
			add_child(fill)
			fill.position=Vector3(-.48,-.22,.34)
	else:
		box(Vector3(0,-.996,.45),Vector3(3.23,.20,6.47),tech,true)
	box(Vector3(1.17,-.104,.41),Vector3(.74,.20,6.55),floor_base,not (pit_rebuild and pit_second),1,not pit_rebuild)
	box(Vector3(-.42,-.103,2.27),Vector3(2.47,.20,2.81),floor_base,not (pit_rebuild and pit_second),1,not pit_rebuild)
	box(Vector3(-.43,-.103,-2.04),Vector3(2.46,.20,1.53),floor_base,not (pit_rebuild and pit_second),1,not pit_rebuild)
	if not pit_rebuild:
		box(Vector3(.754,-.038,.299),Vector3(.087,.075,1.88),cage)
		for a in [-.53,-.20,.31,.73, .99]:
			box(Vector3(.78,.002,a),Vector3(.054,.004,.155),gold)
	for z in [.76,-1.77]:
		box(Vector3(-1.475,1.49,z),Vector3(.21,3.0,.22),wall,false,WALL)
	box(Vector3(0.,2.88,-.76),Vector3(3.05,.29,.35),wall,false,ROOF)
	tube_z(Vector3(-1.38,2.69,.45),.043,6.22,cage)
	tube_z(Vector3(-1.39,2.54,.48),.020,6.20,gold)
	tube(Vector3(-1.39,1.96,1.68),.018,1.10,cage)
	for z in [-2.33,-.61,1.01,2.77]:
		box(Vector3(-1.46,2.69,z),Vector3(.14,.085,.075),cage)
		tube_z(Vector3(-1.38,2.69,z),.061,.048,gold)
	plate("sign_hazard",Vector3(1.514,1.44,1.49),-90.,Vector2(.93,.323))
	plate("paint_access",Vector3(1.523,1.82,-1.05),-90.,Vector2(1.16,.416),true)
	if relight:
		warm_pit_lamp=spot(Vector3(-1.33,2.16,2.45),Vector3(-.93,.94,1.05),Color("#f3c28d"),1.85,45.)
		warm_pit_lamp.spot_range=4.65
		warm_pit_lamp.spot_angle_attenuation=1.58
		warm_pit_lamp.light_specular=.43
		if blackout:
			warm_pit_lamp.light_color=Color("#e8a262")
			warm_pit_lamp.light_energy=1.74
			warm_pit_lamp.spot_range=4.10
			warm_pit_lamp.spot_angle=40.
			warm_pit_lamp.look_at(Vector3(-1.51,1.05,1.61))
		pit_fixtures.append(warm_pit_lamp)
	else:
		warm_pit_lamp=spot(Vector3(-1.29,2.16,2.44),Vector3(-.62,.27,.85),Color("#eac087"),1.63,66.)
	ceiling_light(.66,2.88,-1.73,"#cddad0",1.9,.91)
	if pit_rebuild:
		place("pit-integrated",Vector3.ZERO,0.)
		if pit_second: install_pit_floor(meshes["pit-integrated"])
	else:
		place("pit",Vector3.ZERO,0.)
	place("junction",Vector3(-1.51,.98,1.68),90.)
	place("lamp",Vector3(-1.50,2.15,2.46),90.)
	if not pit_rebuild:
		place("catwalk",Vector3(-.83,-.09,-.93),0.)
		place("debris",Vector3(-.75,-.83,.62),0.)
	else:
		print("PIT_REBUILD: removed standalone slab insert and grate from hole; inspected right lane")
	# 03 / Ladder bay, 04 / upper low beam: physical look, not tutorial interactions.
	portal(-2.74,.43,0.,3.05,1.58,wall,trim,1.46)
	box(Vector3(0,3.63,-2.738),Vector3(3.16,1.21,.23),wall,true,WALL)
	shell(0,-5.56,-2.74,3.19,0.,4.22,tech,floor_base,roof)
	var stair_live := not base_art and ResourceLoader.exists("res://assets/stair.glb")
	if stair_live:
		place("stair",Vector3.ZERO,0.)
	else:
		box(Vector3(-.81,.61,-4.20),Vector3(.11,2.09,.088),gold)
		box(Vector3(-.27,.61,-4.20),Vector3(.11,2.09,.088),gold)
		for n in range(8):
			box(Vector3(-.54,.11+float(n)*.208,-4.173),Vector3(.55,.044,.065),gold)
	box(Vector3(-.82,1.15,-5.03),Vector3(1.38,.20,1.21),cage,true,1,not stair_live)
	# Stepped viewing route on the right rises to the upper service level.
	for n in range(8):
		var rise := float(n+1)*.15
		box(Vector3(.74,rise/2.-.002,-3.37-float(n)*.275),Vector3(1.12,rise,.282),floor_base,true,1,not stair_live)
		get_child(get_child_count()-1).set_meta("walk_step",true)
		if not stair_live: box(Vector3(.74,rise-.008,-3.245-float(n)*.275),Vector3(1.13,.015,.026),gold)
	box(Vector3(.58,1.096,-5.466),Vector3(1.44,.20,.28),floor_base,true)
	if stair_live:
		# Real rear retaining wall. The open treads reveal it beyond the flight, not the world background.
		box(Vector3(0,.594,-5.606),Vector3(3.16,1.19,.19),tech,true,WALL)
		box(Vector3(0,1.143,-5.493),Vector3(3.03,.080,.028),cage)
	ceiling_light(.42,3.85,-4.52,"#d5ddd2",1.62,.34)
	portal(-5.53,.15,1.20,4.21,1.58,wall,trim,1.90)
	wall=room_wall
	tech=room_tech
	roof=room_roof
	floor_base=room_floor
	shell(0,-9.98,-5.54,3.17,1.20,2.99,wall,floor_base,roof)
	if not lesson_on:
		box(Vector3(.0,3.67,-6.95),Vector3(3.13,.67,.67),tech,false,ROOF)
		box(Vector3(.0,3.372,-6.61),Vector3(3.13,.123,.11),gold if base_art else enamel("#786c4d"),false,ROOF)
	ceiling_light(-.52,4.02,-8.10,"#c5dcda",2.2,-.55)
	# 05 / the approved grate is displayed beside the service passage in the route.
	if base_art:
		box(Vector3(-.99,2.28,-9.25),Vector3(1.13,2.16,.20),tech,true,WALL)
	elif not lesson_on:
		vent_shell(tech,cage)
		if not lesson_on:
			for lr in [-1,1]:
				metal_bracket(lr*1.51,3.40,-6.95,-lr,cage)
			box(Vector3(0,3.391,-6.949),Vector3(3.0,.06,.57),cage,false,ROOF)
		pipe_span(Vector3(-1.46,3.63,-5.89),Vector3(-1.46,3.63,-7.59),.031,cage)
	if wear_on and not lesson_on: duct_skin()
	if not lesson_on:
		place("vent",Vector3(-.98,1.88,-9.127 if base_art else -9.156),0.)
		if wear_on:
			plate("sign_vent",Vector3(-1.484,2.94,-8.56),90.,Vector2(.69,.24))
		else:
			plate("sign_vent",Vector3(-.988,2.67,-9.14),0.,Vector2(.83,.285))
	portal(-9.88,.45,1.20,4.15,1.57,wall,trim,1.55)
	for side in [-1,1]:
		box(Vector3(side*1.924,2.675,-9.88),Vector3(.72,2.95,.22),wall,true,WALL)
	# 06 / service office.
	var service_floor:=floor_base
	if lesson_on and wear_on:
		service_floor=floor_base.duplicate() as ShaderMaterial
		service_floor.set_shader_parameter("workshop_floor",true)
		service_floor.set_shader_parameter("workshop_use",preload("res://materials/workshop_floor_use.png"))
	shell(0,-14.45,-9.88,4.51,1.20,2.99,clean,service_floor,roof)
	if lesson_on:
		plate("sign_tr02_service",Vector3(.43,3.535,-9.751),0.,Vector2(.86,.262))
	elif wear_on:
		plate("sign_service",Vector3(.43,3.535,-9.751),0.,Vector2(.86,.299))
	else:
		plate("sign_service",Vector3(-.97,3.42,-9.741),0.,Vector2(.98,.341))
	# The source-authored workshop replaces only the old office props, not their room or route.
	if base_art or OS.get_environment("TR02_WORKSHOP")=="old":
		shelving(-1.41,1.20,-13.72,trim)
		if base_art:
			station(-1.18,1.20,-12.62,"office")
		else:
			service_repair(1.20)
	else:
		var workshop := preload("res://assets/service_workshop_r1.glb").instantiate() as Node3D
		add_child(workshop)
		workshop.position=Vector3(0,1.20,-12.53)
	place("locker@office",Vector3(1.60,1.20,-13.67),0.,Vector3(.94,1.,.94))
	ceiling_light(-.80,4.01,-12.62,"#d9e1c7",2.82,-.73)
	if not base_art:
		spot(Vector3(-1.25,3.67,-11.81),Vector3(-1.99,2.14,-12.38),Color("#e3c49a"),.80,53.)
	portal(-14.38,.40,1.20,4.18,2.25,clean,trim,1.65)
	# 07 / generator room. Cooler steel and stronger light near equipment.
	shell(0,-19.16,-14.39,4.55,1.20,3.21,tech,floor_base,roof)
	if not base_art and ResourceLoader.exists("res://assets/generator.glb"):
		place("generator",Vector3(-1.18,1.20,-16.61),0.)
	else:
		generator(-1.18,1.20,-16.61)
	if base_art:
		cabinet(1.71,1.20,-17.40,cage)
	else:
		generator_dressing(1.20,-16.61)
	box(Vector3(-.53,1.201,-16.80),Vector3(.046,.005,2.88),gold)
	plate("sign_tr02_generator" if lesson_on else "sign_generator",Vector3(-1.10,3.60 if not base_art else 3.08,-14.250),0.,Vector2(1.12,.391))
	if wear_on:
		plate("paint_power_east",Vector3(-1.27,3.49,-18.955),0.,Vector2(.752,.269),true)
	else:
		plate("paint_power",Vector3(-2.180,3.27,-18.40) if not base_art else Vector3(-2.180,2.43,-17.75),90.,Vector2(1.40,.502),true)
	ceiling_light(-.36,4.17,-16.45,"#c7dcd7",2.95,-1.0)
	spot(Vector3(1.36,3.79,-18.28),Vector3(-.46,1.5,-17.27),Color("#eccb8c"),1.49,65.)
	portal(-19.08,.0,1.20,4.41,2.27,tech,trim,1.78)
	# 08 / airlock destination. The trigger is still at the original door,
	# but the player sees a genuine continuation beyond the threshold.
	shell(0,-27.60 if lesson_on else -22.65,-19.10,3.34,1.20,3.13,wall,floor_base,roof)
	if not lesson_on:
		box(Vector3(0,2.75,-22.55),Vector3(3.31,3.1,.19),wall,true,WALL)
	if lesson_on:
		for d in [-1.,1.]:
			box(Vector3(float(d)*1.433,2.765,-22.42),Vector3(.45,3.13,.25),wall,false,WALL)
			box(Vector3(float(d)*1.249,2.765,-22.34),Vector3(.85,3.13,.25),wall,true,WALL,false)
		box(Vector3(0,3.917,-22.42),Vector3(2.42,.83,.25),wall,true,WALL)
		box(Vector3(0,1.203,-22.78),Vector3(1.68,.016,.085),enamel("#665f47"))
		airlock_landing(wall,trim)
	if not base_art and ResourceLoader.exists("res://assets/airlock.glb"):
		if not lesson_on: box(Vector3(0,2.3,-22.34),Vector3(2.05,2.21,.22),trim,true,1,false)
		place("airlock",Vector3(0,1.2,-22.34),0.)
	else:
		airlock_door(-22.34,1.2,trim)
	plate("sign_tr02_airlock" if lesson_on else "sign_airlock",Vector3(0,3.76,-22.279 if lesson_on else -22.448) if not base_art else Vector3(0,3.63,-22.448),0.,Vector2(.93,.326))
	ceiling_light(.08,4.14,-21.12,"#d8ddd0",2.40,.01)
	for a in range(-4,5):
		box(Vector3(float(a)*.175,1.204,-21.66),Vector3(.105,.005,.23),gold)
	if wear_on: targeted_lights()
	assert(signs_made==(7 if lesson_on else 8))
	print("ROUTE: 8 art zones, ",signs_made," non-text elements, ",get_child_count()," scene nodes")

func airlock_landing(wall: Material, trim: Material) -> void:
	# Two bays, real opening, real floor. No extra dynamic shadow pass.
	portal(-24.77,.55,1.20,4.31,1.66,wall,trim,1.52)
	box(Vector3(0,2.765,-27.47),Vector3(3.31,3.13,.24),wall,true,WALL)
	var amber:=enamel("#675e46")
	var steel:=enamel("#48514e")
	var dark:=enamel("#353b37")
	box(Vector3(.55,1.205,-24.76),Vector3(1.49,.018,.25),steel)
	for x in [.0,.44,.88]:
		box(Vector3(x,1.216,-24.82),Vector3(.17,.007,.08),amber)
	# Drip pipe is carried by three wall brackets, discharges into a flush drain channel
	# set off the central walking line. No fake raised obstacle.
	pipe_span(Vector3(-1.48,3.19,-22.72),Vector3(-1.48,3.19,-24.20),.041,steel)
	pipe_span(Vector3(-1.48,3.19,-24.20),Vector3(-1.48,1.43,-24.20),.042,steel)
	for z in [-22.89,-23.66,-24.17]:
		box(Vector3(-1.551,3.19,z),Vector3(.045,.15,.104),dark)
		box(Vector3(-1.485,3.19,z),Vector3(.103,.109,.047),steel)
	for y in [2.83,1.83]:
		box(Vector3(-1.547,y,-24.20),Vector3(.044,.094,.146),dark)
		box(Vector3(-1.48,y,-24.20),Vector3(.114,.042,.110),steel)
	box(Vector3(-1.36,1.197,-24.14),Vector3(.30,.012,.63),dark)
	for i in range(7):
		box(Vector3(-1.36,1.205,-24.385+.082*float(i)),Vector3(.26,.009,.025),steel)
	var key:=ceiling_light(.23,4.02,-23.62,"#b6c5aa",.90,.73)
	key.look_at(Vector3(.83,1.40,-24.98))
	key.spot_range=4.05
	key.shadow_enabled=false
	var onward:=ceiling_light(.79,4.06,-26.18,"#d4c5a5",1.24,.57)
	onward.look_at(Vector3(.66,1.87,-27.18))
	onward.spot_range=3.45
	onward.shadow_enabled=false

func route_height(x: float,z: float) -> float:
	if z <= -5.42: return 1.195
	if z <= -3.23 and x > .18:
		return .15 * clampf(floor((-z-3.23)/.275)+1.,1.,8.)-.002
	return -.003

func verify_route() -> void:
	var world := get_world_3d().direct_space_state
	var points := [[0.,7.37],[0.,4.65],[0.,3.58],[.48,2.4],[1.15,.8],[1.15,0.],[1.15,-.98],[.52,-2.72],[.74,-3.54],[.74,-4.93],[.70,-5.48],[.68,-6.95],[.57,-8.50],[.45,-9.88],[.57,-12.02],[.40,-14.38],[.55,-17.75],[.0,-19.08],[.0,-21.95]]
	for p in points:
		var x: float=p[0]
		var z: float=p[1]
		var expected := route_height(x,z)
		for dx in [-.11,0.,.11]:
			var hit := world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x+dx,expected+.305,z),Vector3(x+dx,expected-.21,z)))
			assert(not hit.is_empty() and absf(hit.position.y-expected)<.18,"Discontinuity at "+str(p))
			var route_clearance:=1.54
			if lesson_on and ((z< -6.65 and z> -7.24) or (z< -9.20 and z> -10.06)):
				route_clearance=.985
			var obstruction:= world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x+dx,expected+.23,z),Vector3(x+dx,expected+route_clearance,z)))
			assert(obstruction.is_empty(),"Route obstruction at "+str(p))
	if lesson_on:
		for z in [-22.89,-23.48,-24.39,-24.77,-25.23,-26.48]:
			for x in [.24,.55,.80]:
				var landing:=world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,1.37,z),Vector3(x,1.08,z)))
				assert(not landing.is_empty() and absf(landing.position.y-1.195)<.018,"Landing support")
				var space:=world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,1.35,z),Vector3(x,2.77,z)))
				assert(space.is_empty(),"Landing path blocked")
		print("LANDING: 18 floor and 18 clearance probes")
	if pit_rebuild and pit_second:
		for ix in range(5):
			var px:=.94+ix*.10
			for iz in range(47):
				var pz:=-2.35+iz*.12
				var pit_hit:=world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(px,.26,pz),Vector3(px,-.22,pz)))
				assert(not pit_hit.is_empty() and absf(pit_hit.position.y+.004)<.008,"Lane hole or height seam at "+str(Vector2(px,pz)))
		for gp in [Vector2(-.62,-.38),Vector2(.05,-.31),Vector2(.45,-.34)]:
			var inside_hole:=world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(gp.x,.2,gp.y),Vector3(gp.x,-.27,gp.y)))
			assert(inside_hole.is_empty(),"Unexpected collision shelf over the hole")
		print("PIT_KEEP: 235 continuous lane floor probes and 3 empty-hole physics probes")
	if post_new:
		# Mounted assets remain outside two possible movement lanes inside the room.
		for x in [-.36,.26,.82]:
			for z in [3.62,3.91,4.17,4.46,4.74,5.18,5.59,6.05,6.52,6.91]:
				var support:=world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,.27,z),Vector3(x,-.16,z)))
				assert(not support.is_empty() and absf(support.position.y)<.021,"Unexpected room support")
				var clear:=world.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(x,.28,z),Vector3(x,1.75,z)))
				assert(clear.is_empty(),"Wall prop obstructs room passage")
		print("POST_KEEP: 30 floor and 30 head-clearance checks across room")
	assert(find_children("*","Label3D",true,false).is_empty(),"Floating Label3D is not allowed")
	var required := 12 if base_art else 10
	for item in ["stair","airlock","generator"]:
		if not base_art and ResourceLoader.exists("res://assets/"+item+".glb"): required+=1
	if pit_rebuild: required-=2
	if post_new:
		var fitted := 0
		for k in ["wallcomms","eastkit"]:
			if ResourceLoader.exists("res://assets/"+k+".glb"):fitted+=1
		required+=fitted
		if post_pass=="final": assert(fitted==2,"Missing post hardware")
	if lesson_on: required-=1
	var has_upper_duct := not base_art and lesson_on and ResourceLoader.exists("res://assets/generator.glb") and ResourceLoader.exists("res://assets/upper-duct.glb")
	assert(meshes.size()==required+int(has_upper_duct),"Expected imported scene assets")
	if has_upper_duct:
		assert(meshes.has("upper-duct"),"Expected the fitted generator exhaust duct")
	if not base_art and focus=="after":
		assert(required==13,"Three required assets missing")
	print("PASS: ",points.size()*3," floor probes, ",points.size()*3," clearance probes, ",signs_made," signage assets, 0 Label3D")

func cutaway(mode: String) -> void:
	for n in get_children():
		if n is MeshInstance3D:
			if n.layers==ROOF:
				n.visible=mode in ["none","bottom"]
			elif n.layers==WALL:
				var hv: Vector3=n.position
				n.visible=not ((mode=="top" and hv.x>1.3) or (mode=="east" and hv.x>1.3) or (mode=="west" and hv.x< -1.3) or (mode=="axon" and hv.x>1.3))

func ortho(cam: Camera3D, lamp: SpotLight3D, eye: Vector3, target: Vector3, sz: float, name: String, cut: String, vertical := false) -> void:
	cutaway(cut)
	lamp.visible=false
	cam.projection=Camera3D.PROJECTION_ORTHOGONAL
	cam.size=sz
	cam.position=eye
	cam.look_at(target,Vector3(1,0,0) if vertical else Vector3.UP)
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	captures+=1
	get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://screens/"+name+".png"))

func _ready() -> void:
	var settings := Environment.new()
	settings.background_mode=Environment.BG_COLOR
	settings.background_color=Color("#1f2828")
	settings.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
	settings.ambient_light_color=Color("#b6beb7") if blackout else Color("#a9bdb2")
	settings.ambient_light_energy=.285 if blackout else .40
	var world_env := WorldEnvironment.new()
	world_env.environment=settings
	add_child(world_env)
	art()
	if playable: playable_detail()
	if playable and lesson_on: setup_lessons()
	if playable and demo_acc!="off": load_incident()
	await get_tree().physics_frame
	await get_tree().physics_frame
	verify_route()
	if lesson_test_mode=="artsheet":
		await art_state_sheet()
		return
	if lesson_test_mode!="":
		await validate_lesson()
		return
	if light_audit!="":
		if light_audit=="motion":
			await blackout_motion()
		else:
			await lighting_audit()
		return
	if demo_acc in ["shots","clip","clip-final","detail","shots-v2","detail-v2","clip-v2"]:
		await incident_proof()
		return
	if route_mode in ["proof","proof-fast","final","test","before"]:
		await route_proof()
		return
	if DisplayServer.get_name()=="headless":
		get_tree().quit()
		return
	var cam := Camera3D.new()
	cam.fov=60
	add_child(cam)
	var flash := spot(Vector3(0,1.60,6.9),Vector3(0,1.4,4.),Color("#f4ead1"),1.32,37.)
	if post_pass in ["base","fit","final","polish"]:
		await comms_frames(cam,flash)
		get_tree().quit()
		return
	if critic_mode in ["base","r1","r2","r3"]:
		await critic_frames(cam,flash)
		get_tree().quit()
		return
	if pit_pass in ["base","r1","r2","final"]:
		await pit_frames(cam,flash)
		get_tree().quit()
		return
	if pass_material in ["base","final","quick","signfix"]:
		await wear_frames(cam,flash)
		get_tree().quit()
		return
	if focus in ["after","before","before-detail","test","fit","integration"]:
		await rebuild_proof(cam,flash)
		get_tree().quit()
		return
	cam.queue_free()
	flash.queue_free()
	setup_route(false)

func _physics_process(dt: float) -> void:
	if incident!=null and live!=null:
		incident.advance(dt,live.global_position)
	if lesson_on and live!=null and lesson_vent!=null:
		var at:Vector3=live.global_position
		lesson_vent.call("advance",dt,at)
		lesson_power.call("advance",dt,at)
		lesson_range.call("advance",dt)
		if at.z> -6.54: crouch_entry=true
		if crouch_entry and live.crouched and at.z< -7.27 and at.z> -8.28 and at.y>1.08:
			crouch_passed=true

func _process(dt: float) -> void:
	if live==null or not is_instance_valid(live) or notice==null: return
	notice_left=maxf(notice_left-dt,0.)
	notice.visible=notice_left>0.
	ladder_note.visible=not notice.visible and (live.on_ladder or live.can_mount())
	ladder_note.text="W / S   Подъём / спуск    ·    E   Отпустить" if live.on_ladder else "E   Взяться за лестницу"
	if lesson_on and objective!=null:
		lesson_ui()

func rebuild_proof(cam: Camera3D,flash: SpotLight3D) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://screens"))
	cam.fov=60
	for shot in [
		["01-stair-route",Vector3(.88,1.64,-3.00),Vector3(.13,1.0,-4.71)],
		["02-stair-side",Vector3(-1.38,.90,-4.17),Vector3(.59,.55,-4.52)],
		["03-stair-upper",Vector3(.64,2.78,-7.08),Vector3(.17,2.14,-5.53)],
		["04-vertical-ladder",Vector3(.04,2.1,-3.09),Vector3(-.64,.85,-4.87)],
		["05-generator-entry",Vector3(.98,2.79,-15.38),Vector3(-.68,2.22,-16.70)],
		["06-generator-return",Vector3(.56,2.78,-18.09),Vector3(-1.18,2.08,-16.55)],
		["07-generator-connection",Vector3(-.51,3.10,-15.34),Vector3(-1.42,2.18,-16.91)],
		["08-airlock-route",Vector3(.44,2.79,-19.62),Vector3(0,2.65,-22.32)],
		["09-airlock-side",Vector3(-1.25,2.65,-21.15),Vector3(.14,2.4,-22.24)],
		["10-airlock-frame",Vector3(.99,2.48,-21.52),Vector3(.67,2.47,-22.13)],
		["11-beam",Vector3(.44,2.65,-5.77),Vector3(-.83,3.56,-6.94)],
		["12-vent",Vector3(.32,2.16,-8.18),Vector3(-.99,1.93,-9.21)],
		["13-service",Vector3(.82,2.72,-10.51),Vector3(-1.42,2.20,-12.37)],
		["14-service-reverse",Vector3(.99,2.75,-13.44),Vector3(-1.45,2.10,-12.31)],
		["15-stair-other-side",Vector3(-1.26,.62,-3.53),Vector3(.74,.67,-4.60)],
		["16-beam-attachment",Vector3(.52,2.65,-6.16),Vector3(-1.40,3.54,-6.96)],
		["17-vent-side",Vector3(-.23,2.04,-8.81),Vector3(-.93,1.80,-9.14)]
	]:
		if focus=="test" and shot[0] not in ["11-beam","12-vent","13-service"]:continue
		if focus=="integration" and shot[0] not in ["05-generator-entry","07-generator-connection","08-airlock-route","09-airlock-side","12-vent","15-stair-other-side","16-beam-attachment"]:continue
		if focus=="before-detail" and not shot[0].begins_with("15") and not shot[0].begins_with("16") and not shot[0].begins_with("17"):continue
		if focus=="fit" and shot[0] not in ["01-stair-route","02-stair-side","04-vertical-ladder","11-beam","12-vent","13-service"]:continue
		await capture(cam,flash,shot[1],shot[2],focus+"-"+shot[0])
	print("REBUILD_PASS ",focus," captures=",captures)

func wear_frames(cam: Camera3D,flash: SpotLight3D) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://screens"))
	cam.fov=61
	for q in [
		["01-post",Vector3(.68,1.57,7.14),Vector3(-1.41,1.45,5.82)],
		["02-pit",Vector3(.91,1.61,3.06),Vector3(.05,.86,-.86)],
		["03-stair",Vector3(.88,1.64,-3.),Vector3(.13,1.,-4.71)],
		["04-beam",Vector3(.51,2.70,-5.84),Vector3(-.82,3.44,-6.94)],
		["05-vent",Vector3(.61,2.70,-7.45),Vector3(-.42,2.80,-9.12)],
		["06-office",Vector3(.83,2.72,-10.51),Vector3(-1.35,2.20,-12.37)],
		["07-power",Vector3(.75,2.74,-15.73),Vector3(-.54,2.43,-17.43)],
		["08-airlock",Vector3(.44,2.79,-19.62),Vector3(.0,2.65,-22.32)],
		["09-vent-side",Vector3(.36,2.60,-8.15),Vector3(-1.01,2.48,-9.02)],
		["10-beam-end",Vector3(.52,2.65,-6.16),Vector3(-1.40,3.54,-6.96)],
		["11-power-fittings",Vector3(-.49,3.11,-15.36),Vector3(-1.42,2.55,-16.89)],
		["12-strip",Vector3(.99,.42,1.80),Vector3(.91,.0,-1.25)],
		["13-airlock-threshold",Vector3(.80,2.26,-21.16),Vector3(.40,1.51,-22.15)],
		["14-pit-clamp",Vector3(.07,2.12,1.81),Vector3(-1.49,2.45,1.015)],
		["15-power-mark",Vector3(.71,2.78,-16.75),Vector3(-1.08,3.30,-18.94)]
	]:
		if pass_material=="quick" and q[0] not in ["02-pit","04-beam","05-vent","07-power","08-airlock","09-vent-side","10-beam-end","15-power-mark"]:continue
		if pass_material=="signfix" and q[0] not in ["02-pit","03-stair","04-beam","05-vent","06-office","09-vent-side","10-beam-end","12-strip"]:continue
		flash.light_energy=.86 if q[0] in ["04-beam","10-beam-end"] else 1.32
		await capture(cam,flash,q[1],q[2],("final" if pass_material=="signfix" else pass_material)+"-"+q[0])
	print("WEAR_PASS ",pass_material," captures=",captures)

func pit_frames(cam: Camera3D, flash: SpotLight3D) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://screens"))
	cam.fov=61
	for q in [
		["01-approach",Vector3(.91,1.61,3.06),Vector3(.05,.86,-.86)],
		["02-player-lane",Vector3(1.15,1.48,1.34),Vector3(1.00,.47,-1.68)],
		["03-reverse",Vector3(1.09,1.59,-2.17),Vector3(-.31,.46,1.64)],
		["04-fracture",Vector3(1.03,.72,.31),Vector3(-.52,-.12,.83)],
		["05-overlooking",Vector3(.91,2.42,1.13),Vector3(-.35,-.10,-.62)],
		["06-skim",Vector3(1.00,.34,1.82),Vector3(.80,-.17,-1.31)]
	]:
		await capture(cam,flash,q[1],q[2],pit_pass+"-"+q[0])
	await ortho(cam,flash,Vector3(0,8.0,.45),Vector3(0,0,.45),4.50,pit_pass+"-07-plan","top",true)
	print("PIT_PASS ",pit_pass," captured=",captures)

func critic_frames(cam: Camera3D,flash: SpotLight3D) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://screens"))
	cam.fov=61
	for q in [
		["01-post",Vector3(.68,1.57,7.14),Vector3(-1.41,1.45,5.82),1.32],
		["02-pit",Vector3(.91,1.61,3.06),Vector3(.05,.86,-.86),1.32],
		["03-stair",Vector3(.88,1.64,-3.),Vector3(.13,1.,-4.71),1.32],
		["04-beam",Vector3(.51,2.70,-5.84),Vector3(-.82,3.44,-6.94),.52],
		["05-vent",Vector3(.61,2.70,-7.45),Vector3(-.42,2.80,-9.12),1.32],
		["06-office",Vector3(.83,2.72,-10.51),Vector3(-1.35,2.20,-12.37),1.32],
		["07-power",Vector3(.75,2.74,-15.73),Vector3(-.54,2.43,-17.43),1.32],
		["08-airlock",Vector3(.44,2.79,-19.62),Vector3(0,2.65,-22.32),1.32],
		["09-stair-near",Vector3(.06,1.62,-3.81),Vector3(-.69,1.05,-4.41),1.13],
		["10-beam-clean",Vector3(.52,2.65,-6.16),Vector3(-1.40,3.54,-6.96),.0],
		["11-pit-basin",Vector3(.91,2.42,1.13),Vector3(-.35,-.10,-.62),1.32],
		["12-vent",Vector3(.36,2.60,-8.15),Vector3(-1.01,2.48,-9.02),1.32],
		["13-door",Vector3(.80,2.26,-21.16),Vector3(.40,1.51,-22.15),1.32],
		["14-power",Vector3(.71,2.78,-16.75),Vector3(-1.08,3.30,-18.94),1.32]
	]:
		flash.light_energy=q[3]
		print("LOCKED_CAMERA ",q[0]," from=",q[1]," target=",q[2]," torch=",q[3]," fov=",cam.fov)
		await capture(cam,flash,q[1],q[2],critic_mode+"-"+q[0])
	print("CRITIC_PASS ",critic_mode," captures=",captures)

func flat_at(tex_name: String,at: Vector3, yaw: float,size: Vector2, shade: Color) -> void:
	var node:=MeshInstance3D.new()
	var q:=QuadMesh.new()
	q.size=size
	node.mesh=q
	node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var color:=StandardMaterial3D.new()
	color.albedo_texture=load("res://materials/"+tex_name+".png") as Texture2D
	assert(color.albedo_texture!=null)
	color.albedo_color=shade
	color.roughness=.90
	color.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	node.material_override=color
	add_child(node)
	node.position=at
	node.rotation_degrees.y=yaw

func mounted_line_plan(iron: Material) -> void:
	var rot:=Basis(Vector3.UP,-PI*.5)
	var p:=Vector3(2.194,1.87,6.48)
	box(p,Vector3(.026,.45,.83),iron)
	flat_at("comms_line_plan",p+rot.z*.015,-90.,Vector2(.79,.391),Color("#dfd5bd"))
	for a in [-.378,.378]:
		for b in [-.18,.18]:
			var v:=p+rot*Vector3(a,b,.018)
			pipe_span(v,v+rot.z*.024,.012,iron)
	box(Vector3(2.177,1.61,6.48),Vector3(.066,.064,.837),iron)
	box(Vector3(2.19,1.606,6.72),Vector3(.023,.036,.158),enamel("#7c6e55"))

func comms_return(iron: Material) -> void:
	var x:=-.22
	var z:=7.734
	var y:=.68
	var soot:=material("#30352e")
	box(Vector3(x,y,z),Vector3(.64,.37,.044),iron)
	box(Vector3(x,y,z-.025),Vector3(.53,.275,.013),soot)
	for j in range(6):
		var slat:=MeshInstance3D.new()
		var mesh:=BoxMesh.new()
		mesh.size=Vector3(.527,.032,.032)
		slat.mesh=mesh
		slat.material_override=iron
		add_child(slat)
		slat.position=Vector3(x,y-.101+j*.041,z-.044)
		slat.rotation_degrees.x=24.
	for dx in [-.296,.296]:
		for dy in [-.149,.149]:
			pipe_span(Vector3(x+dx,y+dy,z-.020),Vector3(x+dx,y+dy,z-.039),.012,soot)

func comms_clock(iron: Material) -> void:
	var p:=Vector3(-.25,2.11,7.749)
	pipe_span(p,p+Vector3(0,0,-.073),.172,iron)
	flat_at("comms_clock",p+Vector3(0,0,-.078),180.,Vector2(.322,.322),Color("#d9dbc8"))
	var hands:=material("#35352c")
	pipe_span(p+Vector3(0.,0.,-.082),p+Vector3(.00,.071,-.082),.005,hands)
	pipe_span(p+Vector3(0.,0.,-.087),p+Vector3(-.090,-.013,-.087),.003,hands)
	pipe_span(p+Vector3(0,0,-.089),p+Vector3(0,0,-.105),.013,hands)

func fastener_plate(at: Vector3, dir: float, trim: Material, head: Material) -> void:
	box(at,Vector3(.039,.139,.093),trim)
	for dy in [-.046,.046]:
		var a:=at+Vector3(dir*.022,dy,0.)
		pipe_span(a,a+Vector3(dir*.019,0.,0.),.009,head)

func room_conduit(z: float,dir: float, socket_y: float,socket_x: float,y_top: float, trim: Material) -> void:
	# Connect visible cabinet socket to the ceiling trunk; straps have a mounting plate at the wall.
	var rim:=material("#585b51")
	var clamp_at_x:=float(dir)*-2.188
	var path: Array[Vector3]=[
		Vector3(socket_x,socket_y,z),Vector3(socket_x,y_top-.18,z),Vector3(socket_x,y_top-.123,z-.007),
		Vector3(socket_x,y_top-.066,z-.042),Vector3(socket_x,y_top-.026,z-.102),Vector3(socket_x,y_top,z-.159)]
	for j in range(path.size()-1):
		pipe_span(path[j],path[j+1],.021,trim)
	for yy in [socket_y+.09,y_top-.35]:
		fastener_plate(Vector3(clamp_at_x,yy,z),dir,trim,rim)
		box(Vector3(lerpf(clamp_at_x,socket_x,.49),yy,z),Vector3(absf(clamp_at_x-socket_x)+.04,.047,.042),rim)
		pipe_span(Vector3(socket_x,yy-.022,z),Vector3(socket_x,yy+.022,z),.032,rim)

func comms_room_detail(iron: Material, cage: Material) -> void:
	var clamp_mat:=enamel("#605f50")
	var grip:=enamel("#55594d")
	var darker:=material("#363b34")
	var zinc:=material("#6b695a")
	var patch:=ShaderMaterial.new()
	patch.shader=preload("res://materials/comms_patch.gdshader")
	patch.set_shader_parameter("concrete_texture",load("res://materials/wall_c_d.jpg"))
	# Independent service spine from west to east, with proper wall brackets and bend boxes.
	for lr in [-1,1]:
		var x:float=lr*2.095
		var wallx:float=lr*2.188
		var toward:float=-lr
		var center_y:=2.63
		box(Vector3(x,center_y,5.71),Vector3(.163,.087,3.88),cage)
		box(Vector3(x,center_y+.048,5.71),Vector3(.15,.019,3.87),grip)
		for z in [4.03,4.79,5.66,6.45,7.48]:
			fastener_plate(Vector3(wallx,2.615,z),toward,cage,zinc)
			box(Vector3(x,2.566,z),Vector3(.179,.044,.084),clamp_mat)
			pipe_span(Vector3(wallx,2.524,z),Vector3(x,2.571,z),.015,cage)
		for z in [4.34,6.24,7.30]:
			box(Vector3(x,2.63,z),Vector3(.181,.108,.047),clamp_mat)
		box(Vector3(x,2.632,7.56),Vector3(.197,.118,.243),iron)
		box(Vector3(x,2.644,3.82),Vector3(.182,.105,.169),iron)
	# Link both runs across the rear wall; keep them off the doorway.
	box(Vector3(0,2.63,7.596),Vector3(4.205,.087,.127),cage)
	box(Vector3(0,2.677,7.596),Vector3(4.204,.016,.132),grip)
	for x in [-1.86,-.76,.74,1.82]:
		box(Vector3(x,2.618,7.713),Vector3(.097,.164,.041),iron)
		box(Vector3(x,2.570,7.654),Vector3(.066,.043,.169),clamp_mat)
	# Protection at actual touch points: case feet, wall base and weighted steel jamb.
	for z in [4.62,6.58]:
		box(Vector3(-2.192,.168,z),Vector3(.052,.103,.30),grip)
	box(Vector3(2.186,.328,4.54),Vector3(.058,.064,.90),grip)
	box(Vector3(2.186,.328,6.48),Vector3(.058,.064,1.25),grip)
	for z in [4.21,4.86,5.91,6.33,6.98]:
		box(Vector3(2.146,.327,z),Vector3(.022,.029,.035),darker)
	# Selected bolt impressions only, not an all-wall repeating grid.
	for at in [Vector3(2.207,1.96,4.11),Vector3(2.207,1.96,5.64),Vector3(2.207,1.97,7.20),Vector3(-2.207,1.94,4.44),Vector3(-2.207,1.944,6.56)]:
		var dir:=1. if at.x<0. else -1.
		pipe_span(at,at+Vector3(dir*.007,0,0),.012,darker)
		pipe_span(at+Vector3(dir*.008,0,0),at+Vector3(dir*.012,0,0),.007,zinc)
	# A light repair skim close to the conduit. Keep wall colour and cover unused penetrations.
	box(Vector3(2.207,1.48,4.36),Vector3(.009,.57,.336),patch)
	box(Vector3(2.207,1.40,4.55),Vector3(.009,.36,.071),patch)
	for mm in [-1.,1.]:
		var x:=float(mm)*1.128
		box(Vector3(x,1.04,3.713),Vector3(.044,2.01,.131),cage)
		box(Vector3(x,1.065,3.863),Vector3(.102,2.13,.057),grip)
		box(Vector3(x,1.045,3.835),Vector3(.114,2.12,.024),darker)
		for y in [.24,.82,1.62,2.02]:
			pipe_span(Vector3(x,y,3.883),Vector3(x,y,3.900),.013,zinc)
	box(Vector3(0,2.188,3.794),Vector3(2.157,.065,.144),cage)
	box(Vector3(0,2.171,3.863),Vector3(2.188,.024,.040),grip)
	# Clock and return vent sit on real rear wall, with a small line map next to the service cabinet.
	comms_clock(cage)
	comms_return(grip)
	mounted_line_plan(iron)
	ceiling_light(-.44,2.87,6.25,"#d3e2d9",2.18,-1.10)
	ceiling_light(.86,2.87,4.87,"#c2d4cc",1.13,1.74)
	var task:=spot(Vector3(-.65,2.77,6.37),Vector3(-1.83,1.348,5.81),Color("#e6d8bc"),.68,48.)
	task.spot_range=2.69
	var fixture:=Vector3(1.46,2.16,3.775)
	var amber:=material("#9c8966")
	amber.emission_enabled=true
	amber.emission=Color("#e5b578")
	amber.emission_energy_multiplier=.20
	box(fixture,Vector3(.228,.288,.077),cage)
	box(fixture+Vector3(0,0,.05),Vector3(.141,.220,.044),amber)
	for dy in [-.088,0.,.088]:
		box(fixture+Vector3(0,dy,.081),Vector3(.175,.023,.023),grip)
	for dx in [-.090,.090]:
		box(fixture+Vector3(dx,0,.071),Vector3(.022,.254,.027),cage)
	pipe_span(fixture+Vector3(0,.15,0),Vector3(1.46,2.64,3.775),.016,grip)
	box(Vector3(1.46,2.48,3.760),Vector3(.057,.042,.052),clamp_mat)
	box(Vector3(1.46,2.65,3.774),Vector3(.108,.091,.094),cage)
	var warmth:=spot(fixture+Vector3(.05,.105,.148),Vector3(.99,1.87,3.95),Color("#e1ab6d"),.83,63.)
	warmth.spot_range=2.02
	warmth.shadow_enabled=false
	# Existing corridor junction/lamp remain in corridor; independently installed objects here.
	if ResourceLoader.exists("res://assets/wallcomms.glb"):
		place("wallcomms",post_west,90.)
		room_conduit(5.625,1.,1.825,-2.129,2.60,cage)
		box(Vector3(-2.11,1.29,5.83),Vector3(.205,1.08,.66),cage,true,1,false)
	if ResourceLoader.exists("res://assets/eastkit.glb"):
		place("eastkit",post_east,-90.)
		# East kit has a bottom gland, unlike the rack above the workbench.
		var east_out:=Vector3(2.177,1.185,5.550)
		pipe_span(east_out,Vector3(2.177,.161,5.550),.019,grip)
		for y in [.344,.915]:
			fastener_plate(Vector3(2.198,y,5.550),-1.,cage,zinc)
			pipe_span(Vector3(2.177,y-.018,5.550),Vector3(2.177,y+.018,5.550),.026,clamp_mat)
		box(Vector3(2.173,.108,5.55),Vector3(.121,.196,.113),cage)
		box(Vector3(2.10,1.31,5.12),Vector3(.208,1.10,.84),cage,true,1,false)
	print("COMMS: mounted spine, supported doorway, line plan, clock, return grille, two lighting zones")

func comms_frames(cam: Camera3D,flash: SpotLight3D) -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://screens"))
	cam.fov=62.
	for q in [
		["01-hero",Vector3(.23,1.62,7.08),Vector3(-1.13,1.57,5.31),.50],
		["02-west",Vector3(1.84,1.62,5.84),Vector3(-2.10,1.45,5.80),.50],
		["03-east",Vector3(-.72,1.64,5.91),Vector3(2.18,1.54,5.53),.59],
		["04-north",Vector3(.08,1.67,6.72),Vector3(.18,1.42,3.62),.63],
		["05-south",Vector3(-.48,1.64,4.19),Vector3(.42,1.45,7.69),.60],
		["06-floor",Vector3(.85,2.40,6.73),Vector3(-.94,.02,5.17),.43],
		["07-ceiling",Vector3(.40,1.11,5.87),Vector3(-1.23,2.89,6.17),.25],
		["08-patch-close",Vector3(-1.07,1.85,6.77),Vector3(-2.176,1.55,5.75),.68],
		["09-patch-route",Vector3(-1.07,2.10,6.12),Vector3(-2.124,2.09,5.62),.61],
		["10-service-close",Vector3(.81,1.36,6.29),Vector3(2.16,1.22,5.25),.22],
		["11-door-and-lamp",Vector3(1.80,1.74,5.52),Vector3(1.18,1.76,3.82),.37],
		["12-return-clock",Vector3(.02,1.64,5.73),Vector3(-.23,1.43,7.68),.43],
		["13-work-plan",Vector3(1.14,1.83,5.90),Vector3(2.18,1.76,6.45),.44],
		["15-service-sleeve",Vector3(1.25,.76,6.32),Vector3(2.15,.62,5.55),.31]
	]:
		if post_pass=="fit" and q[0] not in ["01-hero","04-north","08-patch-close","09-patch-route","10-service-close","11-door-and-lamp","12-return-clock"]:continue
		if post_pass=="polish" and q[0] not in ["08-patch-close","09-patch-route","10-service-close","11-door-and-lamp","12-return-clock"]:continue
		flash.light_energy=q[3]
		print("COMMS_CAMERA ",q[0]," ",q[1]," -> ",q[2]," lens=",cam.fov," torch=",q[3])
		await capture(cam,flash,q[1],q[2],post_pass+"-"+q[0])
	if post_pass in ["base","final"]:
		await ortho(cam,flash,Vector3(0,8.0,5.74),Vector3(0,0,5.74),4.83,post_pass+"-14-plan","top",true)
	print("COMMS_PASS ",post_pass," captures=",captures)

func playable_detail() -> void:
	# Add collision where players touch the built props; floor matches the imported slab mesh.
	var mat:=material("#414746")
	box(Vector3(-1.22,.425,5.71),Vector3(1.23,.85,.65),mat,true,1,false)
	box(Vector3(-1.63,.915,7.43),Vector3(.73,1.83,.55),mat,true,1,false)
	box(Vector3(1.38,.968,7.43),Vector3(1.52,1.936,.52),mat,true,1,false)
	# Outer stair railing, not a wall across the playable treads.
	for i in range(8):
		var h:=float(i+1)*.15
		box(Vector3(1.353,h+.34,-3.37-float(i)*.275),Vector3(.058,.75,.279),mat,true,1,false)
	box(Vector3(-1.425,1.64,-5.03),Vector3(.060,.78,1.11),mat,true,1,false)
	# Dismount shelf covers the same steel bridge that spans between the platform and tread landing.
	box(Vector3(-.128,1.112,-5.454),Vector3(.038,.174,.277),mat,true,1,false)
	# Cross the existing pressure threshold without relying on a crouch fake further downstream.
	var approach:=spot(Vector3(.57,2.68,2.70),Vector3(1.09,.103,.76),Color("#e5d1a7"),.72,39.)
	steady_guide=approach
	if relight:
		guide_fixture(approach)
		return
	approach.spot_range=3.22
	approach.spot_angle_attenuation=2.05
	approach.light_specular=0.
	approach.shadow_enabled=true
	approach.shadow_bias=.12
	approach.shadow_normal_bias=.70

func setup_route(auto: bool) -> void:
	live=Player.new()
	live.name="TR02Player"
	live.automatic=auto
	add_child(live)
	if not auto: Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	var ui:=CanvasLayer.new()
	add_child(ui)
	ui_layer=ui
	notice=route_label(ui)
	ladder_note=route_label(ui)
	if auto: ui.visible=false
	if lesson_on:
		objective=route_label(ui)
		objective.modulate=Color("#dfd4b7")
		objective.offset_top=-100.
		objective.offset_bottom=-60.
		objective.add_theme_font_size_override("font_size",18)
		live.used.connect(lesson_use)
		live.pulsed.connect(lesson_pulse)
		lesson_range.call("attach_player",live.eyes,ui)
		var torch_script:=load("res://lesson_flashlight.gd") as Script
		assert(torch_script!=null and torch_script.can_instantiate())
		lesson_torch=torch_script.new()
		add_child(lesson_torch)
		lesson_torch.call("prepare",self,live)
	live.fell.connect(func():
		notice.text="Возврат перед провалом. Держись дорожки справа."
		notice_left=3.4)
	if not auto:
		notice.text="WASD  Движение   ·   Пробел  Прыжок   ·   F  Фонарь"
		notice_left=4.

func route_label(ui: CanvasLayer) -> Label:
	var l:=Label.new()
	ui.add_child(l)
	l.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	l.offset_left=-360.
	l.offset_right=360.
	l.offset_top=-76.
	l.offset_bottom=-36.
	l.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_size_override("font_size",19)
	l.add_theme_color_override("font_color",Color("#dedbc8"))
	l.add_theme_color_override("font_outline_color",Color("#121916"))
	l.add_theme_constant_override("outline_size",6)
	return l

func walk_to(target: Vector2, frames: int = 180, metric: String = "") -> bool:
	for i in range(frames):
		var d := target-Vector2(live.position.x,live.position.z)
		if d.length()<.042:
			live.input_world=Vector3.ZERO
			print("WALK_PASS ",metric," at ",live.position," frames=",i)
			return true
		live.input_world=Vector3(d.x,0.,d.y).normalized()*minf(1.,d.length()*23.)
		await get_tree().physics_frame
	live.input_world=Vector3.ZERO
	push_error("WALK_FAIL "+metric+" at "+str(live.position)+" -> "+str(target))
	return false

func settle_frames(n: int) -> void:
	for i in range(n): await get_tree().physics_frame

func climb_proof(axis: float, n: int = 170) -> bool:
	live.queued_use=true
	await settle_frames(3)
	if not live.on_ladder:
		push_error("LADDER_MOUNT_FAIL "+str(live.position))
		return false
	live.climb_axis=axis
	for i in range(n):
		await get_tree().physics_frame
		if not live.on_ladder:
			live.climb_axis=0.
			await settle_frames(8)
			print("LADDER_PASS ",axis," at ",live.position," frames=",i)
			return true
	live.climb_axis=0.
	push_error("LADDER_MOVE_FAIL "+str(live.position)+" dismount "+str(live.dismount_target))
	return false

func route_shot(id: String, aim: Vector3) -> void:
	if DisplayServer.get_name()=="headless": return
	var direction:=aim-live.eyes.global_position
	var yaw:=atan2(-direction.x,-direction.z)
	var pitch:=atan2(direction.y,Vector2(direction.x,direction.z).length())
	live.face(yaw,pitch)
	RenderingServer.render_loop_enabled=true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var err := get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://screens/"+route_mode+"-"+id+".png"))
	assert(err==OK)
	RenderingServer.render_loop_enabled=false

func route_proof() -> void:
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://screens"))
	setup_route(true)
	if DisplayServer.get_name()!="headless": RenderingServer.render_loop_enabled=false
	await settle_frames(6)
	await route_shot("01-comms-exit",Vector3(.10,1.42,3.41))
	var ok:=true
	if incident!=null: ok=incident.trigger_count==0
	ok=(await walk_to(Vector2(.15,3.12),145,"comms door")) and ok
	ok=(await walk_to(Vector2(.63,1.95),120,"pit approach")) and ok
	await route_shot("02-approach",Vector3(.96,.62,-1.17))
	ok=(await walk_to(Vector2(1.18,1.28),100,"turn into lane")) and ok
	await route_shot("03-edge",Vector3(.912,.46,-1.36))
	ok=(await walk_to(Vector2(1.18,-1.86),135,"physical pit lane")) and ok
	await route_shot("04-return",Vector3(.98,.52,2.55))
	ok=(await walk_to(Vector2(.72,-2.45),95,"turn after pit")) and ok
	ok=(await walk_to(Vector2(.72,-3.03),80,"stair bay threshold")) and ok
	await route_shot("05-stair-entry",Vector3(.36,.92,-4.82))
	ok=(await walk_to(Vector2(.72,-5.45),155,"walk up stair treads with no jump")) and ok
	await settle_frames(10)
	if live.position.y<1.11 or live.steps<6: ok=false
	await route_shot("06-top-stair",Vector3(.63,1.1,-2.79))
	ok=(await walk_to(Vector2(.72,-3.08),150,"walk down same treads")) and ok
	await settle_frames(10)
	ok=(await walk_to(Vector2(-.52,-3.19),100,"cross foot of stair")) and ok
	ok=(await walk_to(Vector2(-.54,-3.89),70,"approach wall ladder")) and ok
	await route_shot("07-ladder-bottom",Vector3(-.54,1.22,-4.33))
	ok=(await climb_proof(1.)) and ok
	await route_shot("08-ladder-top",Vector3(-.51,.36,-3.38))
	ok=(await climb_proof(-1.)) and ok
	ok=(await walk_to(Vector2(-.52,-3.17),80,"leave ladder")) and ok
	ok=(await walk_to(Vector2(.72,-2.98),85,"return to main path")) and ok
	ok=(await walk_to(Vector2(.72,-2.32),85,"exit stair bay")) and ok
	ok=(await walk_to(Vector2(1.18,-1.71),90,"align reverse path")) and ok
	ok=(await walk_to(Vector2(1.18,1.45),145,"reverse whole pit lane")) and ok
	ok=(await walk_to(Vector2(.63,1.98),90,"restore checkpoint")) and ok
	ok=(await walk_to(Vector2(-.02,1.49),85,"wrong turn setup")) and ok
	live.input_world=Vector3(0.,0.,-1.)
	for i in range(92):
		await get_tree().physics_frame
		if live.falls>0: break
	live.input_world=Vector3.ZERO
	await settle_frames(3)
	var rescued:=live.falls==1 and live.position.distance_to(Player.ENTRY)<.42
	ok=rescued and ok
	print("RECOVERY ",rescued," falls=",live.falls," at ",live.position)
	live.queued_torch=true
	await settle_frames(4)
	ok=(live.flash_on and live.clicks==1) and ok
	await route_shot("09-torch-check",Vector3(.96,.62,-1.17))
	live.queued_torch=true
	await settle_frames(4)
	ok=(not live.flash_on and live.clicks==2) and ok
	if incident!=null:
		var sound_ok:=incident.audio.all(func(a: AudioStreamPlayer3D): return a.stream!=null)
		var lamp_ok:=not incident.lenses.is_empty() and absf(incident.guide_lamp.light_energy-incident.original_guide)<.001
		if blackout:
			var peaks:=0.
			for i in range(1801):
				var t:=float(i)/60.
				peaks=maxf(peaks,absf(incident.read_fault(t)-incident.read_fault(t+1./60.)))
			var repeats:=incident.read_fault(4.4)<.15 and incident.read_fault(5.45)>.50 and incident.read_fault(11.52)<.24 and incident.read_fault(19.13)<.18 and incident.read_fault(27.90)<.15
			lamp_ok=lamp_ok and repeats and peaks<.07 and incident.read_fault(.39)<.15 and incident.read_fault(1.51)<.16
			print("POWER_QA repeat_sags=",repeats," peak_fraction_per_60hz_frame=",peaks," guide_constant=",incident.guide_lamp.light_energy)
		else:
			lamp_ok=lamp_ok and incident.read_fault(.32)<=.34 and incident.read_fault(.67)>.62 and incident.read_fault(1.02)<.47 and incident.read_fault(4.)>.48
		var timeline_ok:=incident.trigger_count==1 and incident.elapsed>8. and incident.heard.all(func(v: bool): return v)
		ok=timeline_ok and sound_ok and lamp_ok and ok
		print("INCIDENT_QA start_count=",incident.trigger_count," sound_streams=",incident.audio.size()," audio_ready=",sound_ok," cues=",incident.heard," lens_count=",incident.lenses.size()," localized_light=",lamp_ok," steady_guide=",incident.guide_lamp.light_energy," elapsed=",incident.elapsed)
	print("TR02_PLAY ", "PASS" if ok else "FAIL"," steps=",live.steps," ladder_up=",live.ladder_up," ladder_down=",live.ladder_down," falls=",live.falls," torch_changes=",live.clicks)
	get_tree().quit(0 if ok else 1)


func load_incident() -> void:
	incident=Incident.new()
	incident.name="OneShotPitAccident"
	incident.degraded_grid=blackout
	add_child(incident)
	incident.prepare(IncidentParticles.new(),IncidentProp.new(),warm_pit_lamp,meshes["lamp"],steady_guide)
	if relight:
		incident.pipe_rake.light_color=Color("#e5c5a2")
		incident.pipe_rake.spot_range=2.38
		for wisp in incident.particles.get("plume"):
			wisp.material_override.set_shader_parameter("tint",Color("#8c9790") if blackout else Color("#99a499"))

func incident_proof() -> void:
	assert(incident!=null)
	incident.visual_clock_only=true
	var cam:=Camera3D.new()
	cam.near=.049
	cam.fov=64.
	add_child(cam)
	cam.make_current()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://incident-proof-v2"))
	if demo_acc.begins_with("detail"):
		cam.fov=52.
		for shot in [
			["close-01-pipe",Vector3(-.49,1.83,1.66),Vector3(-1.25,2.10,.49),4.20],
			["close-02-rubble",Vector3(-.27,1.03,1.57),Vector3(-1.08,.045,.91),2.60],
			["close-03-approach",Vector3(.35,1.68,2.81),Vector3(-.53,1.40,.84),.58],
			["close-04-lamp-before",Vector3(-.02,1.83,3.22),Vector3(-1.31,2.15,2.24),-.60],
			["close-05-lamp-sag",Vector3(-.02,1.83,3.22),Vector3(-1.31,2.15,2.24),.32],
			["close-06-lamp-after",Vector3(-.02,1.83,3.22),Vector3(-1.31,2.15,2.24),2.95]
		]:
			cam.position=shot[1]
			cam.look_at(shot[2])
			incident.sample(shot[3])
			await incident_frame(shot[0])
	elif demo_acc.begins_with("shots"):
		var eye:=Vector3(.39,1.58,2.65)
		cam.position=eye
		cam.look_at(Vector3(-.43,1.68,.61))
		for item in [["01-before",-.39],["02-impact",.31],["03-chips",.64],["04-steam",1.19],["05-settled",4.34]]:
			incident.sample(item[1])
			await incident_frame(item[0])
	else:
		get_window().size=Vector2i(960,600)
		var count:=85
		for i in range(count):
			var t:=float(i)/15.-.80
			var ease:=smoothstep(-.80,-.11,t)
			var clear:=smoothstep(2.55,4.71,t)
			cam.position=Vector3(.21+.40*ease+.28*clear,1.58,3.28-.65*ease-.59*clear)
			cam.look_at(Vector3(lerpf(-.48,.51,clear),lerpf(1.77,1.37,clear),lerpf(.63,-1.56,clear)))
			incident.sample(t)
			await incident_frame(("motion-final-%03d" if demo_acc=="clip-final" else "motion-%03d")%i)
			if i%20==0: print("CLIP_FRAME ",i)
	print("INCIDENT_RENDER ",demo_acc," complete")
	get_tree().quit()

func incident_frame(id: String) -> void:
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img:=get_viewport().get_texture().get_image()
	assert(img.save_png(ProjectSettings.globalize_path("res://incident-proof-v2/"+id+".png"))==OK)


func pit_material(prefix: String,is_floor: bool,green: bool,tone: float) -> ShaderMaterial:
	var m:=ShaderMaterial.new()
	m.shader=preload("res://materials/pit_lite.gdshader")
	m.set_shader_parameter("floor_surface",is_floor)
	m.set_shader_parameter("painted",green)
	m.set_shader_parameter("route_paint",playable)
	m.set_shader_parameter("tint",tone)
	for k in ["west","east","floor","ceil"]:
		if not baked_masks.has(k):
			var path: String="res://relight/"+k+".png"
			if ResourceLoader.exists(path):
				baked_masks[k]=load(path) as Texture2D
			else:
				# Also support running a test fixture with the art import cache excluded.
				var img:=Image.load_from_file(path)
				assert(img!=null and not img.is_empty())
				baked_masks[k]=ImageTexture.create_from_image(img)
		var label: String={"west":"w","east":"e","floor":"floor","ceil":"ceil"}[k]
		m.set_shader_parameter("mask_"+label,baked_masks[k])
	for tex in [["tex_a","a_d"],["tex_b","b_d"],["tex_n","b_n"]]:
		m.set_shader_parameter(tex[0],load("res://materials/"+prefix+"_"+tex[1]+".jpg"))
	return m

func guide_fixture(l: SpotLight3D) -> void:
	if blackout:
		egress_fixture(l)
		return
	var base:=Vector3(.79,2.976,2.34)
	box(base,Vector3(.244,.128,.536),enamel("#49514d"),false,ROOF)
	box(base+Vector3(0,-.070,0),Vector3(.217,.018,.482),enamel("#303c38"),false,ROOF)
	var lens:=material("#b8bfad")
	lens.emission_enabled=true
	lens.emission=Color("#d8e2cb")
	lens.emission_energy_multiplier=.29
	box(base+Vector3(0,-.083,0),Vector3(.173,.015,.426),lens,false,ROOF)
	for z in [-.182,.182]:
		box(base+Vector3(0,-.092,z),Vector3(.19,.013,.021),enamel("#646b5b"),false,ROOF)
	l.position=base+Vector3(0,-.11,0)
	l.look_at(Vector3(1.17,-.08,.66))
	l.light_color=Color("#d3e3cc")
	l.light_energy=2.28
	l.spot_angle=38.
	l.spot_range=5.05
	l.spot_angle_attenuation=1.26
	l.light_specular=.36
	l.shadow_enabled=false
	pit_fixtures.append(l)

func lighting_audit() -> void:
	assert(DisplayServer.get_name()!="headless")
	get_window().size=Vector2i(640,400) if light_audit=="bench" else Vector2i(1120,700)
	incident.visual_clock_only=true
	var c:=Camera3D.new()
	c.fov=63.
	c.near=.055
	add_child(c)
	c.make_current()
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://light-proof"))
	var band:="blackout" if blackout else "previous" if relight else "before"
	var cameras:=[
		["01-approach",Vector3(.40,1.58,2.61),Vector3(-.02,1.02,.42),-.65],
		["02-parallel",Vector3(1.17,1.58,1.15),Vector3(.46,.92,-2.1),-.65],
		["03-stair",Vector3(.70,1.67,-3.01),Vector3(.15,1.16,-4.92),-.65],
		["04-accident",Vector3(.40,1.58,2.61),Vector3(-.02,1.02,.42),.64],
		["05-settled",Vector3(.48,1.58,2.37),Vector3(-.48,1.45,.22),4.20],
		["06-pipe",Vector3(-.28,1.96,1.85),Vector3(-1.24,2.08,.62),3.20],
		["07-reverse",Vector3(.98,1.59,-2.36),Vector3(.58,.96,1.98),4.5],
		["08-station",Vector3(.22,1.59,6.9),Vector3(-.68,1.44,4.08),-.6],
		["09-lamp-hold",Vector3(.31,1.61,3.31),Vector3(-.84,1.76,2.03),3.94],
		["10-lamp-dip",Vector3(.31,1.61,3.31),Vector3(-.84,1.76,2.03),4.40]]
	for shot in cameras:
		c.position=shot[1]
		c.look_at(shot[2])
		incident.sample(shot[3])
		if light_audit=="bench":
			if shot[0] not in ["01-approach","03-stair","04-accident"]: continue
			for i in range(4):
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
			var times:Array[float]=[]
			# Drive the visual event in the stress case, with identical step sizes in both versions.
			for i in range(12):
				if shot[0]=="04-accident":incident.sample(.49+float(i)*.052)
				var start:=Time.get_ticks_usec()
				await get_tree().process_frame
				await RenderingServer.frame_post_draw
				times.append(float(Time.get_ticks_usec()-start)*.001)
			print("LIGHT_BENCH ",band," ",shot[0]," ",JSON.stringify(times))
		else:
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(ProjectSettings.globalize_path("res://light-proof/"+band+"-"+shot[0]+".png"))
			print("LIGHT_SHOT ",band," ",shot[0])
	print("LIGHT_AUDIT ",band," ",light_audit," ",get_window().size)
	get_tree().quit()


func egress_fixture(l: SpotLight3D) -> void:
	# Independent low-output emergency supply: mount close to the right skirting, not above the room.
	var a:=Vector3(1.499,.665,2.19)
	var frame:=enamel("#414139")
	var seal:=enamel("#231f1a")
	box(a,Vector3(.070,.137,.261),frame)
	box(a+Vector3(-.039,0.,0.),Vector3(.018,.093,.217),seal)
	var amber:=material("#a6977c")
	amber.emission_enabled=true
	amber.emission=Color("#b99967")
	amber.emission_energy_multiplier=.21
	box(a+Vector3(-.051,-.012,0.),Vector3(.017,.061,.186),amber)
	for z in [-.101,.101]:
		pipe_span(a+Vector3(-.042,.035,z),a+Vector3(-.055,.035,z),.009,frame)
	# Low-power marker at the stair threshold, no additional light or collision.
	box(Vector3(1.497,.573,-2.42),Vector3(.054,.106,.171),frame)
	box(Vector3(1.462,.573,-2.42),Vector3(.018,.058,.121),amber)
	l.position=a+Vector3(-.083,-.031,0.)
	l.look_at(Vector3(1.11,.012,.54))
	l.light_color=Color("#d7c59b")
	l.light_energy=1.05
	l.spot_angle=37.
	l.spot_range=3.64
	l.spot_angle_attenuation=1.71
	l.light_specular=.28
	l.shadow_enabled=false
	pit_fixtures.append(l)

func blackout_motion() -> void:
	assert(DisplayServer.get_name()!="headless")
	get_window().size=Vector2i(512,320)
	incident.visual_clock_only=true
	var c:=Camera3D.new()
	c.fov=66.
	c.near=.055
	add_child(c)
	c.make_current()
	c.position=Vector3(.31,1.61,3.31)
	c.look_at(Vector3(-.84,1.76,2.03))
	var destination:=ProjectSettings.globalize_path("res://blackout-motion")
	DirAccess.make_dir_recursive_absolute(destination)
	for i in range(32):
		var t:=3.55+float(i)/10.
		incident.sample(t)
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img:=get_viewport().get_texture().get_image()
		assert(img.save_jpg(destination+("/lamp-%03d.jpg"%i),.94)==OK)
	print("BLACKOUT_MOTION rendered 32 real frames at 10 fps, time 3.55..6.65")
	get_tree().quit()

func setup_lessons() -> void:
	var mount:=load("res://lesson_crouch.gd") as Script
	var vent_code:=load("res://lesson_vent.gd") as Script
	var power_code:=load("res://lesson_power.gd") as Script
	var room_art:=load("res://lesson_upper_art.gd") as Script
	for a in [mount,vent_code,power_code,room_art]:
		assert(a!=null and a.can_instantiate(),"Missing lesson module")
	add_child(mount.new())
	lesson_vent=vent_code.new()
	lesson_power=power_code.new()
	lesson_art=room_art.new()
	add_child(lesson_vent)
	add_child(lesson_power)
	add_child(lesson_art)
	var moving_seal:=load("res://lesson_airlock_visual.gd") as Script
	moving_seal.call("attach_seal",meshes["airlock"])
	lesson_power.call("prepare",meshes["airlock"],meshes["generator"])
	lesson_power.connect("finished",lesson_finished)
	lesson_power.connect("power_ready",func():
		if notice!=null:
			notice.text="Питание подано. Иди к шлюзу."
			notice_left=2.4)
	lesson_art.call("prepare",self)
	lesson_range=RANGE.new()
	add_child(lesson_range)
	lesson_range.call("build")

func lesson_facing() -> Vector3:
	var f:Vector3=-live.eyes.global_basis.z
	f.y=0.
	return f.normalized()

func lesson_use() -> void:
	if not lesson_on or lesson_done: return
	var f:=lesson_facing()
	if lesson_vent.call("use",live.global_position,f): return
	if not lesson_vent.get("traversed"):return
	if lesson_range.call("use",live.global_position,f): return
	if not lesson_range.get("passed"):return
	lesson_power.call("use",live.global_position,f)

func lesson_pulse() -> void:
	if lesson_on and not lesson_done and lesson_vent.get("traversed"):
		lesson_range.call("shoot",live.eyes,live)

func lesson_ui() -> void:
	if lesson_done:
		objective.hide()
		ladder_note.hide()
		return
	var at:Vector3=live.global_position
	var f:=lesson_facing()
	var h:String=lesson_vent.call("hint",at,f)
	if h.is_empty() and lesson_vent.get("traversed"): h=lesson_range.call("hint",at,f)
	if h.is_empty() and lesson_range.get("passed"): h=lesson_power.call("hint",at,f)
	var way:=""
	if at.z>3.6: way="Выйди с поста связи"
	elif at.z> -2.56: way="Обойди провал справа"
	elif at.z> -5.48: way="Поднимись на верхнюю площадку"
	elif not crouch_passed and at.z> -7.45: way="Удерживай Ctrl, чтобы пройти под балкой"
	elif not lesson_vent.get("traversed"): way="Подойди к люку воздуховода"
	elif not lesson_power.get("powered"): way="Подай питание в генераторной"
	elif not lesson_power.get("opened"): way="Разблокируй шлюз"
	else: way="Пройди через шлюз"
	objective.text=h if not h.is_empty() else way
	objective.visible=not ladder_note.visible
	if not h.is_empty() and not notice.visible:
		objective.modulate=Color("#f2dab0")
	else:
		objective.modulate=Color("#d1ccba")

func lesson_finished() -> void:
	if lesson_done or not lesson_range.get("passed"): return
	lesson_done=true
	print("LESSON_COMPLETED at ",live.global_position)
	if live.automatic and lesson_test_mode!="proof": return
	if not live.automatic and enter_h03()==OK:return
	if not live.automatic: live.set_physics_process(false)
	Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
	ui_layer.show()
	notice.hide()
	ladder_note.hide()
	objective.hide()
	finished_layer=ColorRect.new()
	finished_layer.color=Color("#121617e8")
	ui_layer.add_child(finished_layer)
	finished_layer.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var layout:=CenterContainer.new()
	finished_layer.add_child(layout)
	layout.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var stack:=VBoxContainer.new()
	stack.custom_minimum_size.x=320.
	stack.add_theme_constant_override("separation",18)
	layout.add_child(stack)
	var title:=Label.new()
	title.text="Выход учебного сектора"
	title.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	title.add_theme_font_size_override("font_size",32)
	stack.add_child(title)
	var line:=Label.new()
	line.text="Маршрут пройден. Хаб не подключён к этой сборке."
	line.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
	line.add_theme_font_size_override("font_size",16)
	stack.add_child(line)
	var restart:=Button.new()
	restart.text="Пройти заново"
	restart.custom_minimum_size.y=46.
	restart.pressed.connect(func(): get_tree().reload_current_scene())
	stack.add_child(restart)
	var finish:=Button.new()
	finish.text="Выйти из демо"
	finish.custom_minimum_size.y=40.
	finish.pressed.connect(func(): get_tree().quit())
	stack.add_child(finish)
	restart.grab_focus()

func face_at(delta: Vector3) -> void:
	live.face(atan2(-delta.x,-delta.z),atan2(delta.y,Vector2(delta.x,delta.z).length()))

func do_use(delta: Vector3) -> void:
	face_at(delta)
	live.queued_use=true
	await settle_frames(3)

func lesson_photo(id: String, target: Vector3) -> void:
	if DisplayServer.get_name()=="headless" or lesson_test_mode!="proof": return
	face_at(target-live.eyes.global_position)
	RenderingServer.render_loop_enabled=true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path:=ProjectSettings.globalize_path("res://lesson-proof/"+id+".png")
	var err:=get_viewport().get_texture().get_image().save_png(path)
	assert(err==OK)
	RenderingServer.render_loop_enabled=false
	print("LESSON_SHOT ",id," at ",live.position," crouch=",live.crouched)

func art_photo(id: String, from: Vector3, target: Vector3) -> void:
	if DisplayServer.get_name()=="headless" or lesson_test_mode not in ["proof","artsheet"] or OS.get_environment("TR02_ART_QA").is_empty(): return
	var witness:=Camera3D.new()
	witness.fov=live.eyes.fov
	witness.near=live.eyes.near
	add_child(witness)
	witness.position=from
	witness.look_at(target)
	witness.make_current()
	RenderingServer.render_loop_enabled=true
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var path:=ProjectSettings.globalize_path(("res://art-sheet/" if lesson_test_mode=="artsheet" else "res://lesson-proof/")+id+".png")
	assert(get_viewport().get_texture().get_image().save_png(path)==OK)
	RenderingServer.render_loop_enabled=false
	witness.queue_free()
	live.eyes.make_current()
	print("LESSON_SHOT ",id," fixed=",from)

func validate_lesson() -> void:
	assert(lesson_on and incident!=null)
	setup_route(true)
	if DisplayServer.get_name()!="headless": RenderingServer.render_loop_enabled=false
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://lesson-proof"))
	await settle_frames(6)
	var ok:=true
	await lesson_photo("01-post",Vector3(.20,1.48,3.24))
	for item in [[.15,3.12,145,"post"],[.63,1.95,110,"approach"],[1.18,1.28,95,"right lane"]]:
		ok=(await walk_to(Vector2(item[0],item[1]),item[2],item[3])) and ok
	await lesson_photo("02-blackout-F-off",Vector3(1.055,.28,-.51))
	live.queued_torch=true
	await settle_frames(5)
	await lesson_photo("03-blackout-F-on",Vector3(1.055,.28,-.51))
	live.queued_torch=true
	await settle_frames(3)
	for item in [[1.18,-1.86,135,"cross pit"],[.72,-2.43,100,"leave pit"],[.72,-3.03,95,"base of stair"],[.72,-5.44,155,"eight steps standing"],[.64,-5.86,95,"show beam"]]:
		ok=(await walk_to(Vector2(item[0],item[1]),item[2],item[3])) and ok
	await lesson_photo("04-beam-standing",Vector3(.54,2.33,-6.98))
	await art_photo("14-beam-oblique",Vector3(-.67,2.89,-5.90),Vector3(.30,2.66,-6.96))
	ok=(await walk_to(Vector2(.64,-6.17),65,"beam approach")) and ok
	live.input_world=Vector3(0.,0.,-1.)
	await settle_frames(36)
	live.input_world=Vector3.ZERO
	var stand_blocked:=live.position.z> -6.67 and not live.crouched
	ok=stand_blocked and ok
	live.crouch_intent=true
	await settle_frames(10)
	ok=(await walk_to(Vector2(.64,-6.98),105,"under beam crouched")) and ok
	await lesson_photo("05-beam-crouched",Vector3(.60,2.2,-8.04))
	live.crouch_intent=false
	await settle_frames(10)
	var safe_head:=live.crouched
	ok=safe_head and ok
	ok=(await walk_to(Vector2(.62,-7.73),110,"beam exit safely stands")) and ok
	await settle_frames(7)
	var stands_again:=not live.crouched and crouch_passed
	ok=stands_again and ok
	print("LESSON_CROUCH blocked=",stand_blocked," tucked_when_released=",safe_head," stands_after=",stands_again)
	await do_use(Vector3(0.,0.,-1.))
	var remote_vent_blocked: bool=not lesson_vent.get("opened") and not lesson_vent.get("opening")
	ok=remote_vent_blocked and ok
	await lesson_photo("06-vent-closed",Vector3(.45,2.19,-9.31))
	await art_photo("15-vent-oblique",Vector3(-.55,2.73,-7.73),Vector3(.42,2.05,-9.21))
	ok=(await walk_to(Vector2(.45,-8.58),110,"vent approach")) and ok
	live.crouch_intent=true
	live.input_world=Vector3(0.,0.,-1.)
	await settle_frames(39)
	live.input_world=Vector3.ZERO
	var shut_vent_blocked: bool=live.position.z> -9.235 and not lesson_vent.get("traversed")
	ok=shut_vent_blocked and ok
	await do_use(Vector3(0.,0.,-1.))
	await settle_frames(61)
	var grate_open:=bool(lesson_vent.get("opened"))
	ok=grate_open and ok
	live.crouch_intent=false
	await settle_frames(10)
	if lesson_test_mode=="proof":
		ok=(await walk_to(Vector2(.62,-7.73),90,"matched vent view")) and ok
		await lesson_photo("07-vent-open",Vector3(.45,2.19,-9.31))
		await art_photo("16-vent-through",Vector3(-.22,2.16,-8.15),Vector3(.45,1.76,-9.92))
	ok=(await walk_to(Vector2(.45,-8.61),90,"straight vent approach")) and ok
	live.input_world=Vector3(0.,0.,-1.)
	await settle_frames(41)
	live.input_world=Vector3.ZERO
	var tall_vent_blocked: bool=live.position.z> -9.53 and not lesson_vent.get("traversed")
	ok=tall_vent_blocked and ok
	live.crouch_intent=true
	await settle_frames(6)
	ok=(await walk_to(Vector2(.45,-10.65),178,"physical vent exit")) and ok
	live.crouch_intent=false
	await settle_frames(9)
	var vent_counted:=bool(lesson_vent.get("traversed"))
	ok=vent_counted and ok
	print("LESSON_VENT remote_rejected=",remote_vent_blocked," closed_blocks=",shut_vent_blocked," opens=",grate_open," standing_blocks=",tall_vent_blocked," exit_counted=",vent_counted)
	await lesson_photo("08-service",Vector3(-.64,2.32,-12.59))
	await art_photo("17-bench-oblique",Vector3(-.29,2.58,-13.76),Vector3(-1.74,2.16,-12.43))
	await art_photo("18-rack-oblique",Vector3(-.31,2.61,-12.54),Vector3(-1.48,2.39,-13.71))
	ok=(await validate_range()) and ok
	for item in [[.52,-13.49,170,"office"],[.50,-14.64,100,"generator entry"],[.49,-17.37,160,"generator room"],[.43,-18.68,105,"to airlock"],[.14,-19.72,110,"airlock entry"],[.73,-21.45,150,"locked airlock panel"]]:
		ok=(await walk_to(Vector2(item[0],item[1]),item[2],item[3])) and ok
	await do_use(Vector3(.32,0.,-.66))
	var lock_works: bool=not lesson_power.get("opened") and not lesson_power.get("opening") and not lesson_power.get("powered")
	ok=lock_works and ok
	await lesson_photo("09-airlock-no-power",Vector3(.61,2.15,-22.17))
	await art_photo("19-lock-front",Vector3(0.,2.70,-20.16),Vector3(0.,2.58,-22.30))
	await art_photo("20-lock-closed-oblique",Vector3(-.70,2.65,-20.77),Vector3(.05,2.43,-22.25))
	for item in [[.15,-19.70,135,"backtrack"],[.42,-18.66,105,"return generator"],[1.18,-17.37,105,"generator control"]]:
		ok=(await walk_to(Vector2(item[0],item[1]),item[2],item[3])) and ok
	await lesson_photo("10-generator-off",Vector3(1.97,2.53,-17.37))
	await do_use(Vector3(1.,0.,0.))
	var starting:=bool(lesson_power.get("starting"))
	await settle_frames(89)
	var power_ready:=starting and bool(lesson_power.get("powered")) and int(lesson_power.get("activation_count"))==1
	ok=power_ready and ok
	await lesson_photo("11-generator-ready",Vector3(1.97,2.53,-17.37))
	await art_photo("21-panel-oblique",Vector3(1.15,2.77,-16.16),Vector3(1.94,2.48,-17.37))
	for item in [[.43,-18.67,110,"powered return"],[.16,-19.70,110,"return airlock"],[.73,-21.45,150,"powered control"]]:
		ok=(await walk_to(Vector2(item[0],item[1]),item[2],item[3])) and ok
	await do_use(Vector3(.32,0.,-.66))
	var opens: bool=bool(lesson_power.get("opening")) and not lesson_power.get("opened")
	await settle_frames(92)
	var open_ok: bool=opens and bool(lesson_power.get("opened"))
	ok=open_ok and ok
	ok=(await walk_to(Vector2(.04,-21.61),90,"align door")) and ok
	await lesson_photo("12-airlock-open",Vector3(.0,2.28,-23.49))
	await art_photo("22-lock-open-oblique",Vector3(-.70,2.65,-20.77),Vector3(.05,2.43,-22.25))
	await art_photo("23-lock-open-rear",Vector3(.59,2.71,-23.84),Vector3(.00,2.36,-22.16))
	ok=(await walk_to(Vector2(.04,-23.25),135,"enter actual destination")) and ok
	await settle_frames(6)
	var completed:=lesson_done and bool(lesson_power.get("completed")) and int(lesson_power.get("finish_count"))==1
	ok=completed and ok
	await lesson_photo("13-completed",Vector3(.0,2.26,-24.19))
	print("LESSON_POWER initially_locked=",lock_works," starts_once=",power_ready," leaves_open=",open_ok," completes_once=",completed)
	var survives_first:=incident.trigger_count==1 and live.clicks==2 and absf(incident.original_guide-incident.guide_lamp.light_energy)<.001
	ok=survives_first and ok
	print("LESSON_ROUTE ", "PASS" if ok else "FAIL"," incident_count=",incident.trigger_count," torch_clicks=",live.clicks," final=",live.position)
	if ok and OS.get_environment("TR02_TEST_HUB")=="1":
		var engine:=get_tree()
		var result:=enter_h03()
		if result!=OK:
			engine.quit(3 if result==ERR_FILE_NOT_FOUND else 4)
			return
		# The receiving scene should log H03_HUB_READY; a separate runner verifies this path.
		return
	get_tree().quit(0 if ok else 2)

func art_state_sheet() -> void:
	setup_route(true)
	DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path("res://art-sheet"))
	await art_photo("14-beam-oblique",Vector3(-.67,2.89,-5.90),Vector3(.30,2.66,-6.96))
	await art_photo("15-vent-oblique",Vector3(-.55,2.73,-7.73),Vector3(.42,2.05,-9.21))
	assert(lesson_vent.call("use",Vector3(.45,1.199,-8.62),Vector3.FORWARD))
	for i in range(90): lesson_vent.call("advance",1./60.,Vector3(.45,1.199,-8.62))
	assert(lesson_vent.get("opened"))
	await art_photo("16-vent-through",Vector3(-.22,2.16,-8.15),Vector3(.45,1.76,-9.92))
	await art_photo("08-service",Vector3(.45,2.85,-10.62),Vector3(-.64,2.32,-12.59))
	await art_photo("17-bench-oblique",Vector3(-.29,2.58,-13.76),Vector3(-1.74,2.16,-12.43))
	await art_photo("18-rack-oblique",Vector3(-.31,2.61,-12.54),Vector3(-1.48,2.39,-13.71))
	await art_photo("19-lock-front",Vector3(0.,2.70,-20.16),Vector3(0.,2.58,-22.30))
	await art_photo("20-lock-closed-oblique",Vector3(-.70,2.65,-20.77),Vector3(.05,2.43,-22.25))
	await art_photo("10-cabinet-off",Vector3(1.15,2.77,-16.16),Vector3(1.94,2.48,-17.37))
	assert(lesson_power.call("use",Vector3(1.18,1.196,-17.37),Vector3.RIGHT))
	for i in range(90): lesson_power.call("advance",1./60.,Vector3(1.18,1.196,-17.37))
	assert(lesson_power.get("powered"))
	await art_photo("21-cabinet-ready",Vector3(1.15,2.77,-16.16),Vector3(1.94,2.48,-17.37))
	await art_photo("25-generator-room",Vector3(.10,2.84,-14.90),Vector3(.05,2.38,-17.18))
	await art_photo("24-airlock-power-panel",Vector3(.29,2.66,-20.89),Vector3(1.05,2.33,-22.12))
	assert(lesson_power.call("use",Vector3(.73,1.196,-21.45),Vector3(.32,0.,-.66)))
	for i in range(96): lesson_power.call("advance",1./60.,Vector3(.73,1.196,-21.45))
	assert(lesson_power.get("opened"))
	await art_photo("22-lock-open-oblique",Vector3(-.70,2.65,-20.77),Vector3(.05,2.43,-22.25))
	await art_photo("23-lock-open-rear",Vector3(.59,2.71,-23.84),Vector3(.00,2.36,-22.16))
	print("ART_STATE_SHEET PASS (camera-only, not route QA)")
	get_tree().quit()

func enter_h03() -> Error:
	if not lesson_done or not lesson_range.get("passed") or not lesson_power.get("completed"):
		return ERR_UNAUTHORIZED
	if not ResourceLoader.exists(H03_HUB):
		push_error("TR01_HUB_MISSING")
		return ERR_FILE_NOT_FOUND
	var result:=get_tree().change_scene_to_file(H03_HUB)
	if result!=OK:
		push_error("TR01 H03 transition failed: %s" % error_string(result))
	return result

func validate_range() -> bool:
	var a:=lesson_range
	var ok:=true
	face_at(RANGE.PLATES[0]-live.eyes.global_position)
	live.queued_pulse=true
	await settle_frames(16)
	var no_prep:=int(a.get("plate_hits"))==0 and enter_h03()==ERR_UNAUTHORIZED
	# Early E may be received by console, but may not open the barrier.
	ok=(await walk_to(Vector2(.71,-13.96),160,"range test near locked console")) and ok
	await do_use(RANGE.PANEL-live.global_position)
	var lock_before:bool=not a.get("opening") and not a.get("passed")
	ok=(await walk_to(Vector2(.43,-14.13),90,"range locked approach")) and ok
	live.input_world=Vector3(0.,0.,-1.)
	await settle_frames(36)
	live.input_world=Vector3.ZERO
	var physical_lock:=live.position.z> -14.37
	ok=(await walk_to(Vector2(-.21,-10.85),190,"range pickup")) and ok
	await do_use(RANGE.OFFER-live.global_position)
	var pickup_once:=bool(a.get("taken"))
	await do_use(RANGE.OFFER-live.global_position)
	ok=(await walk_to(Vector2(.48,-11.45),100,"range line")) and ok
	var occluder:=StaticBody3D.new()
	var shape_node:=CollisionShape3D.new()
	var occ_box:=BoxShape3D.new()
	occ_box.size=Vector3(.1,1.3,1.3)
	shape_node.shape=occ_box
	occluder.add_child(shape_node)
	add_child(occluder)
	occluder.position=(RANGE.PLATES[0]+live.eyes.global_position)*.5
	await settle_frames(3)
	face_at(RANGE.PLATES[0]-live.eyes.global_position)
	live.queued_pulse=true
	await settle_frames(18)
	var blocked:=int(a.get("plate_hits"))==0
	occluder.queue_free()
	await settle_frames(3)
	face_at(RANGE.PLATES[0]-live.eyes.global_position)
	live.queued_pulse=true
	await settle_frames(18)
	var hit_one:=int(a.get("plate_hits"))==1
	live.queued_pulse=true
	await settle_frames(18)
	var duplicate:bool=int(a.get("plate_hits"))==1 and not a.get("plates_ready")
	face_at(RANGE.PLATES[1]-live.eyes.global_position)
	live.queued_pulse=true
	await settle_frames(18)
	var both:=int(a.get("plate_hits"))==2 and bool(a.get("plates_ready"))
	await lesson_photo("18b-range-targets",RANGE.PLATES[1])
	ok=(await walk_to(Vector2(.74,-13.99),170,"range approach unlocked console")) and ok
	await do_use(RANGE.PANEL-live.global_position)
	var turned:=bool(a.get("opening"))
	await settle_frames(61)
	await do_use(RANGE.PANEL-live.global_position)
	var open_once:=turned and bool(a.get("passed")) and int(a.get("panel_uses"))==1
	await lesson_photo("18c-range-console",RANGE.PANEL)
	var result:bool=ok and no_prep and lock_before and physical_lock and pickup_once and blocked and hit_one and duplicate and both and open_once
	print("TR01_07_09 ", "PASS" if result else "FAIL"," no_pickup=",no_prep," lock_before=",lock_before," physical_lock=",physical_lock," pickup=",pickup_once," blocked=",blocked," hit_one=",hit_one," duplicate=",duplicate," both=",both," open_once=",open_once)
	return result
