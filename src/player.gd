extends CharacterBody3D
var camera: Camera3D
var pitch: float = 0.0
var active: bool = true
var speed_multiplier: float = 1.0
var walk_speed: float=5.2
var sprint_multiplier: float=1.0
var jump_multiplier: float=1.0
func _ready() -> void:
 var collider := CollisionShape3D.new()
 var capsule := CapsuleShape3D.new()
 capsule.radius = 0.35
 capsule.height = 1.8
 collider.shape = capsule
 collider.position.y = 0.9
 add_child(collider)
 camera = Camera3D.new()
 camera.position.y = 1.6
 add_child(camera)
 camera.current = true
func _unhandled_input(event: InputEvent) -> void:
 if active and event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
  rotate_y(-event.relative.x * 0.002)
  pitch = clampf(pitch - event.relative.y * 0.002, -1.5, 1.5)
  camera.rotation.x = pitch
func _physics_process(delta: float) -> void:
 if not active:
  return
 var axis := Input.get_vector("left", "right", "forward", "back")
 var direction := transform.basis * Vector3(axis.x, 0, axis.y)
 var speed := walk_speed*(7.5/5.2)*sprint_multiplier if Input.is_action_pressed("sprint") else walk_speed
 velocity.x = direction.x * speed * speed_multiplier
 velocity.z = direction.z * speed * speed_multiplier
 if not is_on_floor():
  velocity.y -= 9.8 * delta
 elif Input.is_action_just_pressed("jump"):
  velocity.y = 4.1*jump_multiplier
 move_and_slide()
