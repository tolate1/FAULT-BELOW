extends Node3D
## TR02 lesson: a dedicated supply, a manual airlock, and an actual exit trigger.
signal finished
signal power_ready

const START_TIME := 1.24
const OPEN_TIME := 1.37
const TRAVEL := .785
const CONTROL_POINT := Vector3(1.976,2.49,-17.37)
const AIRLOCK_POINT := Vector3(1.002,2.26,-22.027)
const DOOR_CENTER := Vector3(0.,2.29,-22.34)
const EXIT_Z := -22.65

var powered := false
var opened := false
var completed := false
var starting := false
var opening := false
var start_clock := 0.
var door_clock := 0.
var open_fraction := 0.
var activation_count := 0
var finish_count := 0
var generator_indicator: StandardMaterial3D
var airlock_indicator: StandardMaterial3D
var original_control: Node3D
var generator_status: MeshInstance3D
var indicator_texture: StandardMaterial3D
var lever: MeshInstance3D
var left_leaf: Node3D
var right_leaf: Node3D
var left_home := Vector3.ZERO
var right_home := Vector3.ZERO
var barrier: CollisionShape3D
var audio: AudioStreamPlayer3D
var motor_sfx: AudioStreamWAV
var door_sfx: AudioStreamWAV
var plates := {}

func prepare(airlock: Node3D, generator: Node3D) -> void:
	assert(airlock != null and generator != null)
	left_leaf=airlock.find_child("Airlock_Left_door",true,false) as Node3D
	right_leaf=airlock.find_child("Airlock_Right_door",true,false) as Node3D
	assert(left_leaf!=null and right_leaf!=null,"Airlock must carry independent GLB leaves")
	original_control=airlock.find_child("Airlock_Control",true,false) as Node3D
	if is_instance_valid(original_control): original_control.hide()
	left_home=left_leaf.position
	right_home=right_leaf.position
	make_generator_control()
	make_airlock()
	motor_sfx=sound(START_TIME,74.,false)
	door_sfx=sound(OPEN_TIME,95.,true)
	audio=AudioStreamPlayer3D.new()
	add_child(audio)
	audio.unit_size=1.1
	audio.max_distance=6.6
	audio.volume_db=-15.
	set_status("off")

func use(at: Vector3, direction: Vector3) -> bool:
	if in_reach(at,direction,CONTROL_POINT,1.32):
		if not powered and not starting:
			starting=true
			start_clock=0.
			activation_count+=1
			set_status("start")
			play(motor_sfx,CONTROL_POINT)
		return true
	if in_reach(at,direction,AIRLOCK_POINT,1.46):
		if powered and not opened and not opening:
			opening=true
			door_clock=0.
			play(door_sfx,AIRLOCK_POINT)
		return true
	return false

func hint(at: Vector3, direction: Vector3) -> String:
	if in_reach(at,direction,CONTROL_POINT,1.45):
		if powered: return "Питание подано. Шлюз в конце прохода."
		if starting: return "Генератор набирает обороты…"
		return "E   Включить питание шлюза"
	if in_reach(at,direction,AIRLOCK_POINT,1.51):
		if opened: return "Пройди через шлюз"
		if opening: return "Шлюз открывается…"
		return "E   Открыть шлюз" if powered else "Нет питания. Включи щит в генераторной."
	return ""

func in_reach(at: Vector3, direction: Vector3, target: Vector3, radius: float) -> bool:
	var horiz:=Vector3(target.x-at.x,0.,target.z-at.z)
	var facing:=Vector3(direction.x,0.,direction.z)
	return absf(target.y-(at.y+.93))<.76 and horiz.length()<radius and (horiz.length()<.30 or (facing.length_squared()>.02 and facing.normalized().dot(horiz.normalized())>.41))

func advance(dt: float, at: Vector3) -> void:
	if starting:
		start_clock+=dt
		if start_clock>=START_TIME:
			starting=false
			powered=true
			set_status("ready")
			power_ready.emit()
		else:
			# Mechanical start has an amber state, then remains a single steady green.
			generator_indicator.emission_energy_multiplier=.24+.18*smoothstep(0.,START_TIME,start_clock)
			lever.rotation.z=lerpf(-.24,.38,smoothstep(0.,.29,start_clock))
	if opening:
		door_clock+=dt
		open_fraction=smoothstep(0.,OPEN_TIME,door_clock)
		left_leaf.position=left_home+Vector3.LEFT*TRAVEL*open_fraction
		right_leaf.position=right_home+Vector3.RIGHT*TRAVEL*open_fraction
		# Full barrier is removed only once displacement has finished. No premature ghosting.
		if door_clock>=OPEN_TIME:
			opening=false
			opened=true
			barrier.set_deferred("disabled",true)
	if opened and not completed and at.z<EXIT_Z and absf(at.x)<.71 and absf(at.y-1.20)<.46:
		completed=true
		finish_count+=1
		finished.emit()

func make_generator_control() -> void:
	var body:=mat("#55584c",.88)
	var bezel:=mat("#303831",.92)
	var steel:=mat("#8e886b",.69,.17)
	var cable:=mat("#3b4039",.93)
	var p:=Vector3(2.205,2.45,-17.37)
	var cabinet:=mount_asset(preload("res://lesson_cabinet_assets/TR02Cabinet.glb"),p,-90.)
	lever=cabinet.find_child("CabinetLever",true,false) as MeshInstance3D
	assert(lever!=null)
	lever.rotation.z=-.24
	generator_indicator=mat("#946341",.68)
	var lens:=cabinet.find_child("CabinetLens",true,false) as MeshInstance3D
	assert(lens!=null)
	lens.material_override=generator_indicator
	indicator_texture=mat("#c2bc9f",.94)
	generator_status=label("off",p+Vector3(-.235,.029,0),Vector2(.307,.041),-90.,indicator_texture)
	var prev:=p+Vector3(-.075,.291,-.103)
	for next in [Vector3(2.11,3.69,-17.473),Vector3(2.11,3.83,-17.353),Vector3(2.11,3.83,-15.98),Vector3(1.97,3.83,-15.91),Vector3(-1.91,3.83,-15.91),Vector3(-2.07,3.69,-15.91),Vector3(-2.07,2.17,-15.91)]:
		pipe(prev,next,.026,cable)
		prev=next
	# Source branch is at the generator's existing west termination, not a floating wire.
	box(Vector3(-2.07,2.17,-15.91),Vector3(.16,.14,.15),body)
	for mount in [Vector3(2.12,3.30,-17.473),Vector3(2.12,3.83,-16.53),Vector3(-2.10,3.33,-15.91)]:
		box(mount,Vector3(.163,.074,.082),steel)
	var service_beacon:=mat("#946341",.71)
	var gen_at:=Vector3(-1.37,3.13,-16.40)
	cylinder(gen_at,Vector3.UP,.058,.035,bezel)
	cylinder(gen_at+Vector3(0,.044,0),Vector3.UP,.040,.060,service_beacon)
	plates["gen_beacon"]=service_beacon

	install_service_light(p)

func install_service_light(cabinet_at: Vector3) -> void:
	# Utility feed stays up while the large generator is off. The hood lights only the controls.
	var enamel:=mat("#5d6155",.87,.11)
	var lip:=mat("#282d27",.86,.09)
	var fastener:=mat("#757368",.76,.18)
	var glass:=mat("#bbb39a",.64)
	glass.emission_enabled=true
	glass.emission=Color("#b2a884")
	glass.emission_energy_multiplier=.18
	var z:=cabinet_at.z+.147
	var y:=cabinet_at.y+.66
	var x:=cabinet_at.x-.42
	box(Vector3(cabinet_at.x+.057,y,z),Vector3(.076,.147,.117),lip)
	box(Vector3(cabinet_at.x+.011,y,z),Vector3(.024,.146,.122),enamel)
	for h in [-.053,.053]:
		cylinder(Vector3(cabinet_at.x-.004,y+h,z),Vector3.LEFT,.009,.012,fastener)
	cylinder(Vector3(cabinet_at.x-.035,y,z),Vector3.LEFT,.040,.072,fastener)
	pipe(Vector3(cabinet_at.x+.029,y,z),Vector3(x+.06,y,z),.023,enamel)
	service_hood(Vector3(x,y-.025,z),enamel)
	box(Vector3(x-.021,y-.058,z),Vector3(.102,.018,.165),lip)
	box(Vector3(x-.022,y-.069,z),Vector3(.071,.006,.136),glass)
	for edge in [-.082,.082]:
		cylinder(Vector3(x-.027,y-.060,z+edge),Vector3.UP,.006,.010,fastener)
	var task:=SpotLight3D.new()
	task.name="CabinetTaskPractical"
	add_child(task)
	task.position=Vector3(x-.024,y-.082,z)
	task.look_at(cabinet_at+Vector3(-.25,-.073,-.026))
	task.light_color=Color("#decfb3")
	task.light_energy=.93
	task.light_specular=.04
	task.spot_range=1.19
	task.spot_angle=40.
	task.spot_angle_attenuation=1.45
	task.spot_attenuation=1.37
	task.shadow_enabled=false

func service_hood(at: Vector3, enamel: Material) -> void:
	# Pressed-metal profile: narrow back, angled shoulders, folded lower edge.
	const OUTLINE = [Vector2(-1.,-.66),Vector2(-.64,-1.),Vector2(.58,-1.),Vector2(1.,-.62),Vector2(1.,.62),Vector2(.58,1.),Vector2(-.64,1.),Vector2(-1.,.66)]
	var bands: Array[Vector3]=[Vector3(.074,-.028,.105),Vector3(.090,-.017,.120),Vector3(.086,.004,.117),Vector3(.063,.043,.083)]
	var form:=SurfaceTool.new()
	form.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row in range(bands.size()-1):
		for i in range(8):
			var k:=(i+1)%8
			for corner in [[row,i],[row,k],[row+1,k],[row,i],[row+1,k],[row+1,i]]:
				var band:=bands[int(corner[0])]
				var point: Vector2=OUTLINE[int(corner[1])]
				form.add_vertex(Vector3(point.x*band.x,band.y,point.y*band.z))
	for row in [0,bands.size()-1]:
		var band:=bands[row]
		for i in range(8):
			var j:=(i+1)%8
			var a: Vector2=OUTLINE[j if row==0 else i]
			var b: Vector2=OUTLINE[i if row==0 else j]
			form.add_vertex(Vector3(0.,band.y,0.))
			form.add_vertex(Vector3(a.x*band.x,band.y,a.y*band.z))
			form.add_vertex(Vector3(b.x*band.x,band.y,b.y*band.z))
	form.generate_normals()
	var hood:=MeshInstance3D.new()
	hood.mesh=form.commit()
	hood.material_override=enamel
	add_child(hood)
	hood.position=at

func make_airlock() -> void:
	var guard:=mat("#414c46",.89)
	var groove:=mat("#2e3933",.97)
	var bolt:=mat("#867c61",.73,.17)
	# Fixed side pockets hide the moving leaves; a frame collider cannot follow the glass by accident.
	for side in [-1.,1.]:
		var x:=float(side)
		box(Vector3(x*1.238,2.30,-22.095),Vector3(.786,2.16,.119),guard)
		box(Vector3(x*1.594,2.34,-22.29),Vector3(.131,2.235,.48),groove)
		box(Vector3(x*1.239,3.435,-22.184),Vector3(.813,.13,.32),guard)
		for yy in [1.32,2.79,3.17]:
			cylinder(Vector3(x*1.54,yy,-22.025),Vector3.BACK,.018,.018,bolt)
	var unit:=mount_asset(preload("res://lesson_cabinet_assets/TR02AirlockPanel.glb"),Vector3(1.008,2.27,-22.031),0.)
	airlock_indicator=mat("#946341",.70)
	var lens:=unit.find_child("AirlockLens",true,false) as MeshInstance3D
	assert(lens!=null)
	lens.material_override=airlock_indicator
	var wall:=StaticBody3D.new()
	wall.name="TrainingAirlockBarrier"
	add_child(wall)
	wall.position=DOOR_CENTER
	barrier=CollisionShape3D.new()
	var shape:=BoxShape3D.new()
	shape.size=Vector3(1.646,2.16,.296)
	barrier.shape=shape
	wall.add_child(barrier)

func mount_asset(scene: PackedScene, at: Vector3, yaw: float) -> Node3D:
	var node:=scene.instantiate() as Node3D
	add_child(node)
	node.position=at
	node.rotation_degrees.y=yaw
	return node

func set_status(status: String) -> void:
	var shade:=Color("#ce7951") if status=="off" else Color("#e5ad62") if status=="start" else Color("#a4ce83")
	var level:=.29 if status=="off" else .40 if status=="start" else .60
	indicator_texture.albedo_texture=texture_for(status)
	for m in [generator_indicator,airlock_indicator,plates["gen_beacon"]]:
		m.albedo_color=shade.darkened(.20)
		m.emission_enabled=true
		m.emission=shade
		m.emission_energy_multiplier=level

func mat(color: String, roughness: float, metal:=0.) -> StandardMaterial3D:
	var m:=StandardMaterial3D.new()
	m.albedo_color=Color(color)
	m.roughness=roughness
	m.metallic=metal
	return m

func box(at: Vector3, sz: Vector3, surface: Material) -> MeshInstance3D:
	var mesh:=BoxMesh.new()
	mesh.size=sz
	var o:=MeshInstance3D.new()
	o.mesh=mesh
	o.material_override=surface
	add_child(o)
	o.position=at
	return o

func cylinder(at: Vector3, axis: Vector3, radius: float, length: float, surface: Material) -> void:
	var m:=CylinderMesh.new()
	m.top_radius=radius
	m.bottom_radius=radius
	m.radial_segments=8
	m.rings=0
	m.height=length
	var o:=MeshInstance3D.new()
	o.mesh=m
	o.material_override=surface
	add_child(o)
	o.position=at
	o.quaternion=Quaternion(Vector3.UP,axis.normalized())

func pipe(a: Vector3,b:Vector3,radius:float,surface:Material)->void:
	cylinder(a.lerp(b,.5),b-a,radius,a.distance_to(b),surface)

func label(id: String, at: Vector3, sz: Vector2, yaw: float, reusable: StandardMaterial3D=null) -> MeshInstance3D:
	var m:=reusable if reusable!=null else mat("#b7b59b",.91)
	m.albedo_texture=texture_for(id)
	var mesh:=QuadMesh.new()
	mesh.size=sz
	var o:=MeshInstance3D.new()
	o.mesh=mesh
	o.material_override=m
	o.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(o)
	o.rotation_degrees.y=yaw
	o.position=at
	return o

func texture_for(id: String) -> Texture2D:
	if plates.has(id): return plates[id]
	var path:="res://lesson_power_assets/"+id+".png"
	if ResourceLoader.exists(path):
		plates[id]=load(path) as Texture2D
	else:
		var image:=Image.load_from_file(path)
		if not image.is_empty(): plates[id]=ImageTexture.create_from_image(image)
	return plates.get(id) as Texture2D

func play(wav: AudioStreamWAV, at: Vector3) -> void:
	audio.position=at
	audio.stream=wav
	audio.play()

func sound(length:float, fundamental:float, door:bool)->AudioStreamWAV:
	var rate:=22050
	var frames:=int(length*float(rate))
	var data:=PackedByteArray()
	data.resize(frames*2)
	for i in range(frames):
		var t:=float(i)/float(rate)
		var sustain:=smoothstep(0.,.09,t)*(1.-smoothstep(length-.19,length,t))
		var ph:=TAU*(fundamental*t+(18. if door else 76.)*t*t)
		var motor:=(sin(ph)+.18*sin(2.*ph)+.11*sin(3.*ph))*sustain*.25
		var knock:=(sin(TAU*255.*t)+.4*sin(TAU*544.*t))*exp(-t*41.)*.16
		data.encode_s16(i*2,int(clampf(motor+knock,-.8,.8)*32767.))
	var s:=AudioStreamWAV.new()
	s.format=AudioStreamWAV.FORMAT_16_BITS
	s.mix_rate=rate
	s.data=data
	return s
