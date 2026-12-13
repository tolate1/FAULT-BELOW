extends SceneTree
# Diagnostic only. Loads the tested game normally, holds the title camera,
# then takes a slight alternate viewpoint. No game state is stepped or saved.
func _initialize() -> void:
    _capture.call_deferred()

func _store(label:String, stage:Control, folder:String) -> bool:
    stage._view.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    for i in 7:await process_frame
    await RenderingServer.frame_post_draw
    var i:=root.get_texture().get_image()
    if i==null:return false
    var ok:=i.save_png(folder+"/"+label+".png")==OK
    print("C2 inspection ",label," valid=",ok)
    return ok

func _capture() -> void:
    var args:=OS.get_cmdline_user_args()
    if args.size()!=1 or not OS.get_environment("XDG_DATA_HOME").contains("isolated-probe"):
        quit(2)
        return
    var relay=root.get_node_or_null("StationRelay")
    if relay==null:
        quit(3)
        return
    var stage:Control
    for i in 120:
        await process_frame
        if relay.current_page=="main" and is_instance_valid(relay.title_stage):
            stage=relay.title_stage
            if is_instance_valid(stage._camera):break
    if not is_instance_valid(stage) or not is_instance_valid(stage._camera):
        quit(4)
        return
    var camera:Camera3D=stage._camera
    stage.set_transition(false)
    stage.set_motion(false)
    stage.set_screen_zoom(false)
    var base:Transform3D=camera.global_transform
    var selected_lobes:Array[Light3D]=[]
    for name in ["WorkshopConcreteReturn","WorkshopBenchLobe"]:
        var node:=stage._world.get_node_or_null(name) as Light3D
        if is_instance_valid(node):selected_lobes.append(node)
    if selected_lobes.is_empty():
        for name in ["WorkshopKey","WorkshopCeilingBounce"]:
            var node:=stage._world.get_node_or_null(name) as Light3D
            if is_instance_valid(node):selected_lobes.append(node)
    var folder:String=args[0]
    var ok:=await _store("hero",stage,folder)
    if not selected_lobes.is_empty():
        for node in selected_lobes:node.visible=false
        ok=(await _store("hero-key-off",stage,folder)) and ok
        for node in selected_lobes:node.visible=true
    # Slight physical shift plus yaw, to distinguish a real jamb from the
    # painted rectangle at the old presentation camera.
    camera.look_at_from_position(base.origin+Vector3(.56,.005,-.14),Vector3(-.2,.0,-7.12),Vector3.UP)
    ok=(await _store("alternate-near-door",stage,folder)) and ok
    camera.global_transform=base
    quit(0 if ok else 5)
