extends Node3D
## TR01 07–09. The "pulse" is strictly simulated: it can flag only authored lesson plates.
const PICKUP := Vector3(-1.25, 1.195, -10.86)
const OFFER := Vector3(-1.25, 2.245, -10.86)
# Service floor top is 1.195; baked target min Y is -.69050002.
const SERVICE_FLOOR := 1.195
const TARGET_ART_FOOT := -.69050
const PLATES := [Vector3(1.94,SERVICE_FLOOR-TARGET_ART_FOOT,-11.46), Vector3(1.94,SERVICE_FLOOR-TARGET_ART_FOOT,-12.68)]
# North face of the threshold wall, beyond the right jamb. The old east
# position overlapped the locker; this keeps the original locker untouched.
const PANEL := Vector3(1.485,2.28,-14.264)
const DOOR := Vector3(.40,2.324,-14.38)
const PLATE_LAYER := 256
const ASSET_DIR := "res://lesson_range_assets/"
var taken:=false
var plates_ready:=false
var passed:=false
var opening:=false
var clock:=0.
var plate_hits:=0
var panel_uses:=0
var shot_cd:=0.
var targets: Array[Area3D]=[]
var hit_markers: Array[MeshInstance3D]=[]
var pickup_marker: MeshInstance3D
var offer_visual: Node3D
var offered_tool: Node3D
var panel_indicator: StandardMaterial3D
var gate: Node3D
var gate_shape: CollisionShape3D
var held: Node3D
var reticle: ColorRect

func build() -> void:
	var steel:=surface("#515853",.85)
	var dark:=surface("#28302d",.95)
	var live_amber:=surface("#75613f",.83,.24)
	var faded:=surface("#5f5544",.88)
	offer_visual=node_at(self,PICKUP)
	if not fitted(offer_visual,"pickup_stand.glb"):
		block(offer_visual,Vector3(0.,.465,0.),Vector3(.51,.93,.37),steel)
		block(offer_visual,Vector3(0.,.935,0.),Vector3(.66,.09,.46),dark)
		block(offer_visual,Vector3(0.,.03,0.),Vector3(.66,.06,.46),dark)
		pickup_marker=block(offer_visual,Vector3(0.,.81,.1855),Vector3(.12,.026,.008),live_amber)
	offered_tool=node_at(self,OFFER)
	tool_shell(offered_tool)
	for i in PLATES.size():
		var a:=Area3D.new()
		a.collision_layer=PLATE_LAYER
		a.collision_mask=0
		a.monitoring=false
		a.monitorable=false
		add_child(a)
		a.position=PLATES[i]
		a.rotation.y=-PI/2.
		var sc:=CollisionShape3D.new()
		var shape:=CylinderShape3D.new()
		shape.radius=.205
		shape.height=.105
		sc.rotation.x=PI/2.
		sc.position.z=.036
		sc.shape=shape
		a.add_child(sc)
		targets.append(a)
		var authored_target:=fitted(a,"target.glb")
		if not authored_target:
			block(a,Vector3(0.,-.415,-.075),Vector3(.056,.55,.055),dark)
			for side:float in [-.225,.225]:
				block(a,Vector3(side,-.67,-.045),Vector3(.12,.041,.24),dark)
			block(a,Vector3(0.,-.57,-.075),Vector3(.45,.044,.055),dark)
			block(a,Vector3(0.,0.,-.072),Vector3(.55,.53,.105),steel)
			disc(a,Vector3(0,0,.002),.205,.038,dark)
			disc(a,Vector3(0,0,.028),.161,.014,faded)
			disc(a,Vector3(0,0,.038),.106,.013,dark)
			disc(a,Vector3(0,0,.048),.064,.014,live_amber)
		var stand_body:=StaticBody3D.new()
		a.add_child(stand_body)
		static_box(stand_body,Vector3(0.,-.60,-.04),Vector3(.56,.18,.31))
		hit_markers.append(block(a,Vector3(0.,-.224,.055),Vector3(.071,.018,.006),live_amber))
	var console:=node_at(self,PANEL)
	block(console,Vector3(0.,0.,-.016),Vector3(.36,.51,.035),dark)
	var authored_panel:=fitted(console,"panel.glb")
	if not authored_panel:
		block(console,Vector3.ZERO,Vector3(.39,.46,.17),steel)
		block(console,Vector3(0.,.086,.092),Vector3(.27,.17,.025),dark)
		block(console,Vector3(0.,-.095,.103),Vector3(.13,.060,.032),faded)
	if authored_panel:
		panel_indicator=own_indicator(console)
	if panel_indicator==null:
		panel_indicator=live_amber.duplicate() as StandardMaterial3D
		block(console,Vector3(0.,.09,.135),Vector3(.11,.026,.01),panel_indicator)
	gate=node_at(self,DOOR)
	if not fitted(gate,"gate.glb"):
		block(gate,Vector3.ZERO,Vector3(1.66,2.25,.12),dark)
		for y in [-.91,-.52,-.13,.26,.65,1.04]:
			block(gate,Vector3(0.,y,.080),Vector3(1.60,.045,.02),steel)
		block(gate,Vector3(0.,.285,.094),Vector3(.18,.18,.012),faded)
	var body:=StaticBody3D.new()
	gate.add_child(body)
	gate_shape=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(1.67,2.25,.12)
	gate_shape.shape=shape
	body.add_child(gate_shape)

func static_box(body: StaticBody3D,p: Vector3,size: Vector3) -> void:
	var shape:=BoxShape3D.new()
	shape.size=size
	var hit:=CollisionShape3D.new()
	hit.shape=shape
	body.add_child(hit)
	hit.position=p

func own_indicator(parent: Node3D) -> StandardMaterial3D:
	for child:Node in parent.find_children("*","MeshInstance3D",true,false):
		var mi:=child as MeshInstance3D
		for i in mi.mesh.get_surface_count():
			var indicator:=mi.get_active_material(i) as StandardMaterial3D
			if indicator!=null and indicator.resource_name=="Low amber indicator":
				var local:=indicator.duplicate() as StandardMaterial3D
				mi.set_surface_override_material(i,local)
				return local
	return null

func tool_shell(root: Node3D) -> void:
	if fitted(root,"fictional_emitter.glb"): return
	# Abstract elongated sensor puck, no firearm profile; existing scene art can replace it.
	var body:=surface("#596369",.89)
	var band:=surface("#384144",.92)
	var lens:=surface("#234747",.81,.28)
	block(root,Vector3.ZERO,Vector3(.104,.115,.22),body)
	block(root,Vector3(0,0,.032),Vector3(.124,.129,.072),band)
	block(root,Vector3(0,.003,-.115),Vector3(.055,.058,.013),lens)

func attach_player(camera: Camera3D, ui: CanvasLayer) -> void:
	held=node_at(camera,Vector3(.244,-.243,-.50))
	tool_shell(held)
	held.hide()
	reticle=ColorRect.new()
	reticle.color=Color("#d9d4c2")
	reticle.mouse_filter=Control.MOUSE_FILTER_IGNORE
	ui.add_child(reticle)
	reticle.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	reticle.offset_left=-2.
	reticle.offset_top=-2.
	reticle.offset_right=2.
	reticle.offset_bottom=2.
	reticle.hide()

func use(at: Vector3,direction: Vector3) -> bool:
	if not taken and accessible(at,direction,OFFER,1.50):
		taken=true
		offered_tool.hide()
		if is_instance_valid(pickup_marker): pickup_marker.material_override=surface("#454943",.93)
		if is_instance_valid(held): held.show()
		if is_instance_valid(reticle): reticle.show()
		return true
	if accessible(at,direction,PANEL,1.32):
		if plates_ready and not (opening or passed):
			opening=true
			panel_uses+=1
			panel_indicator.albedo_color=Color("#56775d")
			panel_indicator.emission=Color("#91bc79")
			panel_indicator.emission_enabled=true
			panel_indicator.emission_energy_multiplier=.45
		return true
	return false

func shoot(camera: Camera3D, holder: CollisionObject3D) -> bool:
	if not taken or passed or opening or shot_cd>0.:return false
	if camera.global_position.z> -10.08 or camera.global_position.z< -14.23:return false
	shot_cd=.24
	var from:=camera.global_position
	var ray:=PhysicsRayQueryParameters3D.create(from,from-camera.global_basis.z*6.2,1|PLATE_LAYER)
	ray.collide_with_areas=true
	ray.exclude=[holder.get_rid()]
	var hit:=get_world_3d().direct_space_state.intersect_ray(ray)
	if hit.is_empty():return false
	var receiver:=hit.get("collider") as Area3D
	if receiver==null:return false
	var i:=targets.find(receiver)
	if i<0 or targets[i].has_meta("scored"):return false
	targets[i].set_meta("scored",true)
	hit_markers[i].material_override=surface("#88aa74",.78,.76)
	plate_hits+=1
	plates_ready=plate_hits==PLATES.size()
	return true

func advance(dt: float) -> void:
	shot_cd=maxf(0.,shot_cd-dt)
	if not opening:return
	clock+=dt
	var t:=smoothstep(0.,.95,clock)
	gate.position.y=DOOR.y+2.42*t
	if clock>=.95:
		opening=false
		passed=true
		gate_shape.set_deferred("disabled",true)
		if is_instance_valid(held): held.hide()
		if is_instance_valid(reticle): reticle.hide()

func hint(at: Vector3,direction: Vector3) -> String:
	if passed or at.z> -10.10:return ""
	if not taken:
		return "E   Взять учебный импульсник" if accessible(at,direction,OFFER,1.53) else "07   Возьми учебный импульсник у выхода из вентиляции"
	if not plates_ready:
		return "08   ЛКМ · Активируй обе мишени   %s/2" % plate_hits
	if opening:return "Шторка открывается…"
	return "09   E   Включить пульт" if accessible(at,direction,PANEL,1.41) else "09   Подойди к пульту у прохода в генераторную"

func accessible(at: Vector3, direction: Vector3, point: Vector3, reach: float) -> bool:
	var d:=Vector3(point.x-at.x,0.,point.z-at.z)
	return absf(point.y-at.y-.95)<.75 and d.length()<reach and (d.length()<.24 or direction.dot(d.normalized())>.42)

func node_at(parent: Node3D, p: Vector3) -> Node3D:
	var n:=Node3D.new()
	parent.add_child(n)
	n.position=p
	return n

func fitted(parent: Node3D, name: String) -> bool:
	var path:=ASSET_DIR+name
	if not ResourceLoader.exists(path):return false
	var asset:=load(path) as PackedScene
	if asset==null:return false
	parent.add_child(asset.instantiate())
	return true

func surface(hex: String,roughness: float, light:=0.) -> StandardMaterial3D:
	var mat:=StandardMaterial3D.new()
	mat.albedo_color=Color(hex)
	mat.roughness=roughness
	if light>0.:
		mat.emission_enabled=true
		mat.emission=Color(hex)
		mat.emission_energy_multiplier=light
	return mat

func block(parent: Node3D,p: Vector3,size_: Vector3,mat: Material) -> MeshInstance3D:
	var m:=MeshInstance3D.new()
	var b:=BoxMesh.new()
	b.size=size_
	m.mesh=b
	m.material_override=mat
	parent.add_child(m)
	m.position=p
	return m

func disc(parent: Node3D,p: Vector3,r: float,d: float,mat: Material) -> void:
	var m:=MeshInstance3D.new()
	var c:=CylinderMesh.new()
	c.top_radius=r
	c.bottom_radius=r
	c.height=d
	c.radial_segments=40
	m.mesh=c
	m.material_override=mat
	parent.add_child(m)
	m.position=p
	m.rotation.x=PI/2.
