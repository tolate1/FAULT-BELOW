extends RefCounted

const FIXTURE := preload("res://assets/r24_wall_practical.glb")
const CENTER := Vector3(-2.140,3.453,-12.56)

static func mount(host: Node3D, original: Array[MeshInstance3D]) -> void:
    if original.size()!=7:
        push_error("R24 wrong wall-practical handle count")
        return
    var shell := FIXTURE.instantiate() as Node3D
    if shell==null:
        push_error("R24 wall-practical import missing")
        return
    var parts := shell.find_children("*","MeshInstance3D",true,false)
    if shell is MeshInstance3D:
        parts.append(shell)
    if parts.is_empty():
        shell.free()
        push_error("R24 wall-practical mesh missing")
        return
    for part in parts:
        var mesh := part as MeshInstance3D
        mesh.layers=original[0].layers
        mesh.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    shell.name="R24WorkshopWallHousing"
    host.add_child(shell)
    shell.position=CENTER
    for old in original:
        old.hide()
