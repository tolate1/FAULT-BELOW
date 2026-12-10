extends Node3D
## TR02: motorized service grille, low machine duct and full structural bulkhead.

signal crossed

const CENTER_X := .45
const FLOOR_Y := 1.195
const FRONT_Z := -9.24
const BACK_Z := -10.04
const WIDTH := 1.08
const CLEARANCE := 1.18
const OPEN_TIME := .92
const LIFT := 1.25

var opened := false
var traversed := false
var opening := false
var opening_time := 0.
var inside_duct := false

var leaf: Node3D
var blocking_shape: CollisionShape3D
var led: StandardMaterial3D
const FIXED_ART := preload("res://lesson_vent_art/TR02_Vent_Fixed.glb")
const LEAF_ART := preload("res://lesson_vent_art/TR02_Vent_Leaf.glb")

func _ready() -> void:
	build()

func barrier(n: Node3D, p: Vector3, size: Vector3) -> CollisionShape3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var solid := BoxShape3D.new()
	solid.size = size
	shape.shape = solid
	body.add_child(shape)
	n.add_child(body)
	body.position = p
	return shape

func trim_shadows(root: Node) -> void:
	if root is MeshInstance3D:
		root.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for child in root.get_children():
		trim_shadows(child)

func build() -> void:
	var plane := FRONT_Z - .09
	var left := CENTER_X - WIDTH*.5
	var right := CENTER_X + WIDTH*.5
	var min_x := -1.61
	var max_x := 1.61
	var panel_y := 2.704
	var top_y := 4.23
	barrier(self, Vector3((left+min_x)*.5,panel_y,plane), Vector3(left-min_x,3.05,.22))
	barrier(self, Vector3((right+max_x)*.5,panel_y,plane), Vector3(max_x-right,3.05,.22))
	var cap_h := top_y - (FLOOR_Y+CLEARANCE)
	barrier(self, Vector3(CENTER_X,top_y-cap_h*.5,plane), Vector3(WIDTH,cap_h,.22))
	var mid := (FRONT_Z+BACK_Z)*.5
	var depth := FRONT_Z-BACK_Z
	barrier(self, Vector3(CENTER_X,FLOOR_Y+CLEARANCE+.045,mid), Vector3(WIDTH,.09,depth))
	for side in [-1.,1.]:
		var x: float = CENTER_X+(WIDTH*.5+.045)*side
		barrier(self,Vector3(x,FLOOR_Y+CLEARANCE*.5,mid),Vector3(.09,CLEARANCE,depth))
	var shell_art := FIXED_ART.instantiate() as Node3D
	shell_art.name = "FlangedDuctAndMaintenanceBulkhead"
	add_child(shell_art)
	shell_art.position = Vector3(CENTER_X,FLOOR_Y,FRONT_Z)
	trim_shadows(shell_art)
	leaf = Node3D.new()
	leaf.name = "VentLiftingGrille"
	add_child(leaf)
	leaf.position = Vector3(CENTER_X,FLOOR_Y,FRONT_Z+.008)
	var moving_art := LEAF_ART.instantiate() as Node3D
	leaf.add_child(moving_art)
	trim_shadows(moving_art)
	blocking_shape = barrier(self,Vector3(CENTER_X,FLOOR_Y+CLEARANCE*.5,FRONT_Z),Vector3(WIDTH,CLEARANCE,.115))
	var lens := MeshInstance3D.new()
	var lens_mesh := BoxMesh.new()
	led = StandardMaterial3D.new()
	led.albedo_color = Color("#7c503a")
	led.roughness = .76
	led.emission_enabled = true
	led.emission = Color("#bf7850")
	led.emission_energy_multiplier = .31
	lens_mesh.size = Vector3(.025,.018,.014)
	lens.mesh = lens_mesh
	lens.material_override = led
	lens.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(lens)
	lens.position = Vector3(CENTER_X+.696,FLOOR_Y+.85,FRONT_Z+.164)

func in_reach(at: Vector3, direction: Vector3) -> bool:
	var target := Vector3(CENTER_X-at.x,0.,FRONT_Z-at.z)
	var aim := Vector3(direction.x,0.,direction.z)
	return (absf(at.y-FLOOR_Y)<.36 and at.z>FRONT_Z+.12 and
		target.length()<=1.21 and absf(at.x-CENTER_X)<.84 and aim.length_squared()>.02 and
		aim.normalized().dot(target.normalized())>=.62)

func use(at: Vector3, direction: Vector3) -> bool:
	if not in_reach(at,direction): return false
	if not opened and not opening:
		opening = true
		opening_time = 0.
		print("VENT_OPEN_STARTED")
	return true

func hint(at: Vector3, direction: Vector3) -> String:
	if traversed or not in_reach(at,direction): return ""
	if opened: return "Ctrl  •  Пролезь в открытый канал"
	if opening: return "Решётка поднимается"
	return "E  •  Открой решётку вентиляции"

func advance(dt: float, at: Vector3) -> void:
	if opening:
		opening_time = minf(opening_time+maxf(dt,0.),OPEN_TIME)
		var ratio := opening_time/OPEN_TIME
		leaf.position.y = FLOOR_Y + LIFT*smoothstep(0.,1.,ratio)
		if opening_time >= OPEN_TIME:
			opening = false
			opened = true
			blocking_shape.set_deferred("disabled",true)
			led.albedo_color = Color("#7f927b")
			led.emission = Color("#9abc92")
			print("VENT_OPEN_READY")
	if opened and not traversed and absf(at.x-CENTER_X)<WIDTH*.50 and absf(at.y-FLOOR_Y)<.26:
		if at.z < FRONT_Z-.14 and at.z > BACK_Z+.08:
			inside_duct = true
		if inside_duct and at.z <= BACK_Z-.10 and at.z > BACK_Z-.63:
			traversed = true
			crossed.emit()
			print("VENT_TRAVERSED at ",at)
