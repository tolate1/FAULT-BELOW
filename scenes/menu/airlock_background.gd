extends Node3D

var reduced_motion := false
var camera: Camera3D
var rest_position: Vector3
var terminal: StandardMaterial3D
var elapsed := 0.0

func _ready() -> void:
 camera = find_child("MenuCamera", true, false) as Camera3D
 camera.fov = rad_to_deg(2.0 * atan(tan(deg_to_rad(camera.fov) * 0.5) * 16.0 / 9.0))
 camera.keep_aspect = Camera3D.KEEP_WIDTH
 camera.make_current()
 rest_position = camera.position
 $ColdFixture.look_at_from_position(Vector3(0, 4.40, 2.92), Vector3(0, 1.88, 0.0))
 $DoorFill.look_at_from_position(Vector3(5.0, 4.3, 5.2), Vector3(3.92, 1.55, 0.0))
 $LeftFill.look_at_from_position(Vector3(-5.3, 4.3, 4.8), Vector3(-3.45, 1.42, 0))
 var crt := find_child("TerminalGlow", true, false) as MeshInstance3D
 terminal = crt.mesh.surface_get_material(0).duplicate() as StandardMaterial3D
 crt.set_surface_override_material(0, terminal)
 apply_animation()
 set_process(not reduced_motion)

func _process(delta: float) -> void:
 elapsed += delta
 apply_animation()

func apply_animation() -> void:
 var pulse := sin(elapsed * TAU / 4.8)
 $TerminalSpill.light_energy = 0.34 + 0.11 * pulse
 terminal.emission_energy_multiplier = 0.58 + 0.22 * pulse
 camera.position = rest_position + Vector3(0.036 * sin(elapsed * TAU / 11.0), 0.018 * sin(elapsed * TAU / 15.0), 0)
