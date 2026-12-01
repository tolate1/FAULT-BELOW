extends AnimatableBody3D
# A bounded ping-pong motion. CharacterBody3D inherits platform velocity on contact.
var travel: Vector3=Vector3(0,0,-6)
var period: float=6.0
var size: Vector3=Vector3(2.5,0.3,2.4)
var origin: Vector3
var elapsed: float=0.0
func _ready() -> void:
 origin=position
 sync_to_physics=true
 collision_layer=1
 collision_mask=1
 var shape:=BoxShape3D.new()
 shape.size=size
 var collider:=CollisionShape3D.new()
 collider.shape=shape
 add_child(collider)
 var cube:=BoxMesh.new()
 cube.size=size
 var mesh:=MeshInstance3D.new()
 mesh.mesh=cube
 var mat:=StandardMaterial3D.new()
 mat.albedo_color=Color(0.52,0.46,0.25)
 mesh.material_override=mat
 add_child(mesh)
func _physics_process(delta: float) -> void:
 var cycle:=maxf(0.5,period)
 elapsed=fposmod(elapsed+maxf(0.0,delta),cycle)
 var fraction:=0.5-0.5*cos(TAU*elapsed/cycle)
 position=origin+travel*fraction
