extends SceneTree
# Diagnostic only: reads the exact authored GLB in the title pack. Unlike
# native-entry witness images, these isolate the enclosure from its room.
const ROOT := "res://relay/c2-art/cabinet.glb"
const ORIGIN := Vector3(-1.1182352,-.1049485,-3.3)
const RIGHT := Vector3(.57857224,-.03398485,-.81492282)
const FACE := Vector3(.79002077,.27175664,.54955938)

func _initialize() -> void:
    _capture.call_deferred()

func _capture() -> void:
    var args:=OS.get_cmdline_user_args()
    if args.size()!=1:
        quit(2)
        return
    var folder:String=args[0]
    var document:=GLTFDocument.new()
    var state:=GLTFState.new()
    if not FileAccess.file_exists(ROOT) or document.append_from_buffer(FileAccess.get_file_as_bytes(ROOT),"res://relay/c2-art",state)!=OK:
        quit(3)
        return
    var imported:=document.generate_scene(state,30.)
    var rig:=Node3D.new()
    root.add_child(rig)
    rig.add_child(imported)
    var world:=WorldEnvironment.new()
    var environment:=Environment.new()
    environment.background_mode=Environment.BG_COLOR
    environment.background_color=Color("4c4a43")
    environment.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    environment.ambient_light_color=Color("d4d1c6")
    environment.ambient_light_energy=.42
    world.environment=environment
    rig.add_child(world)
    var pad:=MeshInstance3D.new()
    var plane:=PlaneMesh.new()
    plane.size=Vector2(40,40)
    pad.mesh=plane
    pad.position=Vector3(0.,-1.071,0.)
    var plane_mat:=StandardMaterial3D.new()
    plane_mat.albedo_color=Color("626052")
    plane_mat.roughness=.95
    pad.material_override=plane_mat
    rig.add_child(pad)
    var key:=DirectionalLight3D.new()
    key.rotation_degrees=Vector3(-39,-17,-10)
    key.light_color=Color("f4eee0")
    key.light_energy=1.1
    key.light_specular=.22
    key.shadow_enabled=true
    rig.add_child(key)
    var fill:=DirectionalLight3D.new()
    fill.rotation_degrees=Vector3(-31,164,1)
    fill.light_color=Color("e4e6dc")
    fill.light_energy=.45
    rig.add_child(fill)
    var cam:=Camera3D.new()
    cam.projection=Camera3D.PROJECTION_ORTHOGONAL
    cam.size=3.0
    rig.add_child(cam)
    cam.make_current()
    var center:=ORIGIN+Vector3(0.,-.19,0.)+FACE*.08
    var poses:Dictionary = {
        "side": center-RIGHT*5.+Vector3.UP*.10,
        "three-quarter": center-RIGHT*4.1+FACE*3.1+Vector3.UP*1.35,
        "back-quarter": center-RIGHT*3.8-FACE*3.5+Vector3.UP*.58,
    }
    for id in poses:
        cam.look_at_from_position(poses[id],center,Vector3.UP)
        for i in 4:await process_frame
        await RenderingServer.frame_post_draw
        var rendered:=root.get_texture().get_image()
        if rendered==null or rendered.save_png(folder+"/c2-"+id+".png")!=OK:
            quit(4)
            return
        print("C2 exact GLB projection ",id," ",rendered.get_size())
    quit()
