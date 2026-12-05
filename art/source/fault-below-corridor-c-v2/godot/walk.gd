extends CharacterBody3D

@export var speed := 3.4
@export var mouse_radians_per_pixel := 0.0025
@onready var head: Camera3D = $Eyes
var look_enabled := true

func _ready() -> void:
	if DisplayServer.get_name() != "headless":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED

func _unhandled_input(event: InputEvent) -> void:
	if not look_enabled:
		return
	if event.is_action_pressed("ui_cancel"):
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		apply_mouse_motion(event.relative)

func apply_mouse_motion(motion: Vector2) -> void:
	rotate_y(-motion.x * mouse_radians_per_pixel)
	head.rotation.x = clampf(head.rotation.x - motion.y * mouse_radians_per_pixel, -1.42, 1.42)

func _physics_process(delta: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var walk := basis * Vector3(input.x, 0.0, input.y)
	velocity.x = walk.x * speed
	velocity.z = walk.z * speed
	velocity.y = maxf(velocity.y - 20.0 * delta, -18.0)
	move_and_slide()
