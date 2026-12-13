extends SceneTree
var stage:Control
var out:=""
func _initialize()->void:main.call_deferred()
func plate(name0:String)->void:
    for i in 7:await process_frame
    await RenderingServer.frame_post_draw
    var img:=root.get_texture().get_image()
    assert(is_instance_valid(img) and img.get_size()==Vector2i(1600,900))
    assert(img.save_png(out+"/"+name0+".png")==OK)
    print("CAPTURE ",name0," ",img.get_size())
func main()->void:
    assert(OS.get_cmdline_user_args().size()==2)
    root.size=Vector2i(1600,900)
    out=OS.get_cmdline_user_args()[1]
    var src=load(OS.get_cmdline_user_args()[0]) as GDScript
    assert(src!=null and src.can_instantiate())
    stage=src.new() as Control
    root.add_child(stage)
    stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    stage.call("set_motion",false)
    stage.call("set_quality",2)
    stage.call("set_live",true)
    await plate("C2-gray-base")
    var sensor:=stage.get("_camera") as Camera3D
    var view:=stage.get("_view") as SubViewport
    var screen:=stage.get("_screen") as MeshInstance3D
    var size0:Vector2=screen.mesh.size
    var corners:Array[Vector2]=[]
    var err:=0.0
    var n:=0
    var tex:=Vector2(view.size)
    for uv in [Vector2(.1,.1),Vector2(.9,.1),Vector2(.9,.9),Vector2(.1,.9),Vector2(.5,.5)]:
        var position0:=Vector3((uv.x-.5)*size0.x,(.5-uv.y)*size0.y,0.)
        var plane:=screen.to_global(position0)
        var p:=sensor.unproject_position(plane) / tex
        corners.append(p)
        var reading:Vector2=stage.call("screen_uv_at",p*stage.size)
        err=maxf(err,reading.distance_to(uv))
        n+=1
    assert(err<.002)
    print("UV_ROUNDTRIP ",n," errors ",err," norm ",corners)
    var witness:Array[Vector2]=[]
    for uv in [Vector2(0,0),Vector2(1,0),Vector2(1,1),Vector2(0,1)]:
        witness.append(sensor.unproject_position(screen.to_global(Vector3((uv.x-.5)*size0.x,(.5-uv.y)*size0.y,0.)))/tex)
    print("OPENING corners normalized TL/TR/BR/BL ",witness)
    stage.call("set_live",true)
    sensor.position+=Vector3(.105,0.,0.)
    sensor.rotation.y+=.047
    view.render_target_update_mode=SubViewport.UPDATE_ONCE
    await plate("C2-gray-witness-3deg")
    print("C2 GREY PASS: actual viewpoint, UV geometry, independent witness")
    quit(0)

