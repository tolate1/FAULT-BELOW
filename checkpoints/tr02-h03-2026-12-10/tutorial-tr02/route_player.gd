extends CharacterBody3D

signal fell
signal used
signal mount_changed(mounted: bool)

const HEAD := 1.57
const LOW_HEAD := .89
const STAND_HEIGHT := 1.68
const CROUCH_HEIGHT := 1.04
const BODY_RADIUS := .224
const WALK_SPEED := 2.35
const CROUCH_SPEED := 1.43
const SPAWN := Vector3(.15,.015,6.87)
const ENTRY := Vector3(.63,.015,1.83)
const LADDER_X := -.54
const LADDER_Z := -3.924
const LOWER := .035
const UPPER := 1.274
const TOP_Z := -4.735

var crouch_intent := false
var crouched := false
var body_shape: CollisionShape3D
var standing_shape: CapsuleShape3D
var crouching_shape: CapsuleShape3D
var eyes: Camera3D
var lamp: SpotLight3D
var on_ladder := false
var dismount_target := Vector3.ZERO
var automatic := false
var input_world := Vector3.ZERO
var climb_axis := 0.
var queued_use := false
var queued_jump := false
var queued_torch := false
var flash_on := false
var checkpoint := SPAWN
var falls := 0
var clicks := 0
var ladder_up := 0
var ladder_down := 0
var steps := 0
var started := false

func _ready() -> void:
	floor_snap_length=.23
	floor_max_angle=deg_to_rad(47.)
	safe_margin=.002
	standing_shape = capsule(STAND_HEIGHT)
	crouching_shape = capsule(CROUCH_HEIGHT)
	body_shape = CollisionShape3D.new()
	body_shape.shape = standing_shape
	body_shape.position.y = STAND_HEIGHT*.5
	add_child(body_shape)
	eyes=Camera3D.new()
	eyes.position.y=HEAD
	eyes.fov=63.
	eyes.near=.047
	add_child(eyes)
	eyes.make_current()
	lamp=SpotLight3D.new()
	# Keep the emitter behind the eye, not inside nearby geometry.
	lamp.position=Vector3(0.,0.,.058)
	lamp.light_color=Color("#eee7d2")
	lamp.light_energy=1.03
	lamp.spot_angle=37.
	lamp.spot_range=8.5
	lamp.spot_angle_attenuation=1.95
	# The existing player beam must stop at opaque room geometry.
	lamp.shadow_enabled=true
	lamp.shadow_bias=.055
	lamp.shadow_normal_bias=.72
	lamp.visible=false
	eyes.add_child(lamp)
	global_position=SPAWN
	started=true

func capsule(height: float) -> CapsuleShape3D:
	var shape := CapsuleShape3D.new()
	shape.radius = BODY_RADIUS
	shape.height = height
	return shape

func has_standing_clearance() -> bool:
	var probe := PhysicsShapeQueryParameters3D.new()
	probe.shape = standing_shape
	probe.collision_mask = collision_mask
	probe.exclude = [get_rid()]
	# Preserve the anchored feet. Advance the query a few mm off the floor so
	# ordinary resting contact doesn't count as an overhead obstruction.
	probe.transform = Transform3D(global_transform.basis, global_position + Vector3.UP*(STAND_HEIGHT*.5 + .013))
	return get_world_3d().direct_space_state.intersect_shape(probe, 1).is_empty()

func set_posture(low: bool) -> void:
	crouched = low
	var height := CROUCH_HEIGHT if low else STAND_HEIGHT
	body_shape.shape = crouching_shape if low else standing_shape
	body_shape.position.y = height*.5
	if low:
		eyes.position.y = LOW_HEAD

func can_mount() -> bool:
	if absf(position.x-LADDER_X)>.34: return false
	return (position.y<.18 and position.z>-4.29 and position.z< -3.66) or (position.y>1.18 and position.z>-4.91 and position.z< -4.52)

func face(yaw: float, pitch: float) -> void:
	rotation.y=yaw
	eyes.rotation=Vector3(pitch,0.,0.)

func _unhandled_input(e: InputEvent) -> void:
	if automatic or not started: return
	if e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
		rotate_y(-e.relative.x*.0024)
		eyes.rotation.x=clampf(eyes.rotation.x-e.relative.y*.0024,-1.46,1.46)
	if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
		Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
	if e is InputEventKey and e.pressed and not e.echo:
		match e.physical_keycode:
			KEY_E: queued_use=true
			KEY_SPACE: queued_jump=true
			KEY_F: queued_torch=true
			KEY_ESCAPE: Input.mouse_mode=Input.MOUSE_MODE_VISIBLE

func _physics_process(dt: float) -> void:
	if not started: return
	if queued_torch:
		flash_on=not flash_on
		lamp.visible=flash_on
		queued_torch=false
		clicks+=1
	var wants_crouch := crouch_intent if automatic else Input.is_physical_key_pressed(KEY_CTRL)
	if not on_ladder and wants_crouch and not crouched:
		set_posture(true)
	elif crouched and (not wants_crouch or on_ladder) and has_standing_clearance():
		set_posture(false)
	if not crouched:
		eyes.position.y = move_toward(eyes.position.y, HEAD, 4.9*dt)
	var wish:=input_world
	var climb:=climb_axis
	if not automatic:
		var lateral:=float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A))
		climb=float(Input.is_physical_key_pressed(KEY_W))-float(Input.is_physical_key_pressed(KEY_S))
		wish=Basis(Vector3.UP,rotation.y)*Vector3(lateral,0.,-climb)
	wish=wish.limit_length(1.)*(CROUCH_SPEED if crouched else WALK_SPEED)
	var use:=queued_use
	var jump:=queued_jump
	queued_use=false
	queued_jump=false
	if on_ladder:
		if not dismount_target.is_zero_approx():
			var at:=position.move_toward(dismount_target,1.58*dt)
			var hit:=move_and_collide(at-position)
			if hit!=null and position.distance_to(dismount_target)>.04:
				# Don't tunnel through new blockers or forcibly teleport to the deck.
				dismount_target=Vector3.ZERO
				return
			if position.distance_to(dismount_target)<.032:
				if dismount_target.y>1.: ladder_up+=1
				else: ladder_down+=1
				leave_ladder()
			return
		if use or jump:
			leave_ladder()
			return
		var y:=clampf(position.y+climb*1.10*dt,LOWER,UPPER)
		var hit:=move_and_collide(Vector3(0.,y-position.y,0.))
		if hit==null:
			if climb>.05 and y>=UPPER-.002:
				dismount_target=Vector3(LADDER_X,UPPER,TOP_Z)
			elif climb<-.05 and y<=LOWER+.002:
				dismount_target=Vector3(LADDER_X,LOWER,-3.75)
		return
	if use and can_mount():
		var at:=Vector3(LADDER_X,UPPER if position.y>1. else LOWER,LADDER_Z)
		var approach:=at-position
		if not test_move(global_transform,approach):
			move_and_collide(approach)
			on_ladder=true
			velocity=Vector3.ZERO
			if not automatic: face(0.,-.06 if position.y>1. else .03)
			mount_changed.emit(true)
			return
		# A top mount first steps away from the platform lip at deck height.
		if position.y>1.:
			var lift:=Vector3.UP*(UPPER-position.y)
			if not test_move(global_transform,lift):
				move_and_collide(lift)
				if not test_move(global_transform,at-position):
					move_and_collide(at-position)
					on_ladder=true
					velocity=Vector3.ZERO
					if not automatic: face(0.,-.16)
					mount_changed.emit(true)
					return
	if use: used.emit()
	var grounded:=is_on_floor()
	velocity.x=wish.x
	velocity.z=wish.z
	if jump and grounded and not crouched:
		velocity.y=3.42
	elif grounded:
		velocity.y=-.35
		if not wish.is_zero_approx(): step_up(wish*dt)
	else:
		velocity.y=maxf(velocity.y-10.8*dt,-19.)
	move_and_slide()
	if global_position.y<-.27:
		if global_position.z<1.42 and global_position.z>-1.57:
			respawn()
		elif global_position.y< -2.7:
			respawn()
	if is_on_floor() and position.z<2.14 and position.z>1.78 and position.x>.44:
		checkpoint=ENTRY

func step_up(travel: Vector3) -> void:
	# Match the game's stair contract: a tagged riser, a valid top, and two capsule sweeps.
	var impact:=KinematicCollision3D.new()
	if not test_move(global_transform,travel,impact,.001) or impact.get_normal().y>=.707: return
	var front:=global_position+travel+travel.normalized()*.259
	var probe:=PhysicsRayQueryParameters3D.create(front+Vector3.UP*.25,front-Vector3.UP*.05)
	probe.exclude=[get_rid()]
	var hit:=get_world_3d().direct_space_state.intersect_ray(probe)
	if hit.is_empty() or not hit.collider.has_meta("walk_step") or hit.normal.y<.90: return
	var rise:float=hit.position.y-global_position.y
	if rise<=.015 or rise>.20: return
	var lift:=Vector3.UP*(rise+.016)
	if test_move(global_transform,lift,null,.001): return
	var elevated:=global_transform
	elevated.origin+=lift
	if test_move(elevated,travel,null,.001): return
	move_and_collide(lift)
	steps+=1

func leave_ladder() -> void:
	on_ladder=false
	dismount_target=Vector3.ZERO
	velocity=Vector3.ZERO
	mount_changed.emit(false)

func respawn() -> void:
	if on_ladder: leave_ladder()
	velocity=Vector3.ZERO
	global_position=checkpoint
	if crouched and not crouch_intent and (automatic or not Input.is_physical_key_pressed(KEY_CTRL)) and has_standing_clearance():
		set_posture(false)
		eyes.position.y=HEAD
	face(0.,0.)
	falls+=1
	fell.emit()
