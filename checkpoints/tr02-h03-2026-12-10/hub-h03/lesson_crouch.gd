extends Node3D

## Riveted hanging beam. Matching collision and visible lower flange.
const Z := -6.95
const LOW := 2.435
const DEPTH := .57
const HALF_WIDTH := 1.56

const ART := preload("res://lesson_vent_art/TR02_Low_Beam.glb")

func _ready() -> void:
	var body := StaticBody3D.new()
	body.name="LowBeamCollision"
	add_child(body)
	body.position=Vector3(0.,LOW+.356,Z)
	var shape := BoxShape3D.new()
	shape.size=Vector3(HALF_WIDTH*2.,.712,DEPTH)
	var hit := CollisionShape3D.new()
	hit.shape=shape
	body.add_child(hit)
	var beam_art := ART.instantiate() as Node3D
	beam_art.name = "RolledSteelClearanceBeam"
	add_child(beam_art)
	beam_art.position = Vector3(0., LOW, Z)
