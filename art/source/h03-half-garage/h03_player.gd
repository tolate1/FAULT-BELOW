extends CharacterBody3D
## W/A/S/D movement (physical keys), mouse look; Escape releases the cursor.
@onready var cam:Camera3D=$Camera

func _ready() -> void:
    if DisplayServer.get_name() != "headless":
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _unhandled_input(e:InputEvent) -> void:
    if e is InputEventKey and e.pressed and e.keycode==KEY_ESCAPE:
        Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    elif e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
        Input.mouse_mode=Input.MOUSE_MODE_CAPTURED
    elif e is InputEventMouseMotion and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        rotation.y-=e.relative.x*.0022
        cam.rotation.x=clampf(cam.rotation.x-e.relative.y*.0022,-1.45,1.45)

func _physics_process(dt:float) -> void:
    var d:=Vector3(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),0,
        float(Input.is_physical_key_pressed(KEY_S))-float(Input.is_physical_key_pressed(KEY_W)))
    d=transform.basis*d.normalized()*3.6
    velocity.x=d.x
    velocity.z=d.z
    if not is_on_floor():
        velocity.y-=12.0*dt
    elif Input.is_physical_key_pressed(KEY_SPACE):
        velocity.y=3.8
    move_and_slide()
