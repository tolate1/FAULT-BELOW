extends Node3D
## Thin integration layer: the V14 shell, game input and recovered Reel module stay separately inspectable.
const Garage := preload("res://h03_garage/garage.gd")
@onready var cam: Camera3D = $Player/Camera
@onready var shell: Node3D = $Shell
var garage: Node
var status: Label
var timer := 0.0

func _ready() -> void:
    garage = Garage.mount(self, shell)
    garage.notice.connect(_notice)
    preload("res://h03_range_lighting/range_lighting.gd").mount(self, shell, cam)
    var ui := CanvasLayer.new()
    add_child(ui)
    status = Label.new()
    status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
    status.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
    status.offset_left = -388
    status.offset_right = 388
    status.offset_top = -76
    status.offset_bottom = -39
    status.add_theme_color_override("font_color", Color("#d9ccb0"))
    status.add_theme_color_override("font_outline_color", Color("#181c1b"))
    status.add_theme_constant_override("outline_size",5)
    ui.add_child(status)
    _notice("ХАБ H03   •   WASD — движение   •   E — витрина")
    print("H03_HUB_READY garage_sections=", garage.stations.size(), " recovered_scene_props=", shell.shell_assets.size())

func _notice(t: String) -> void:
    if is_instance_valid(status):
        status.text=t
        timer=3.0
        status.show()

func _process(dt: float) -> void:
    if not is_instance_valid(garage): return
    garage.aim_at(cam.global_position,-cam.global_basis.z)
    timer=maxf(0.0,timer-dt)
    if is_instance_valid(status):status.visible=timer>0.

func _unhandled_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E:
        if is_instance_valid(garage):
            garage.try_interact(cam.global_position,-cam.global_basis.z)
