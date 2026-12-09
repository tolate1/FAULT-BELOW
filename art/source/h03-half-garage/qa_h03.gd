extends SceneTree

var hub:Node3D
var shell:Node3D
var failures:=0
var checks:=0

func _initialize() -> void:
    call_deferred("run")

func require(s:String,passed:bool) -> void:
    checks+=1
    if not passed:
        failures+=1
        print("FAIL ",s)

func sample(route:String,points:Array) -> void:
    var space:PhysicsDirectSpaceState3D=shell.get_world_3d().direct_space_state
    var shape:=CapsuleShape3D.new()
    shape.height=1.72
    shape.radius=.29
    var query:=PhysicsShapeQueryParameters3D.new()
    query.shape=shape
    query.exclude=[hub.get_node("Player").get_rid()]
    for i in range(points.size()-1):
        for j in range(41):
            var p:Vector2=points[i].lerp(points[i+1],float(j)/40)
            var v:Vector3=shell.at(p)
            query.transform=Transform3D(Basis.IDENTITY,v+Vector3.UP*.90)
            var ray:=PhysicsRayQueryParameters3D.create(v+Vector3.UP*.25,v-Vector3.UP*.30)
            ray.exclude=query.exclude
            var flat:=space.intersect_ray(ray)
            var clear:=space.intersect_shape(query,1).is_empty()
            if flat.is_empty() or not clear:
                require(route+" "+str(p)+" clear="+str(clear)+" floor="+str(not flat.is_empty()),false)
                return
    require(route,true)

func clear_width(label:String,p:Vector2,horizontal:bool) -> void:
    var space:PhysicsDirectSpaceState3D=shell.get_world_3d().direct_space_state
    var beam:=BoxShape3D.new()
    beam.size=Vector3(2.40,1.9,.05) if horizontal else Vector3(.05,1.9,2.40)
    var query:=PhysicsShapeQueryParameters3D.new()
    query.shape=beam
    query.exclude=[hub.get_node("Player").get_rid()]
    query.transform=Transform3D(Basis.IDENTITY,shell.at(p,1.05))
    require(label+" physical width >= 2.40m",space.intersect_shape(query,1).is_empty())

func capture() -> void:
    var player:Node3D=hub.get_node("Player")
    player.process_mode=Node.PROCESS_MODE_DISABLED
    var cam:Camera3D=player.get_node("Camera")
    var shots=[
        ["01-center",Vector2(608,632),Vector2(608,330)],
        ["02-garage",Vector2(505,548),Vector2(213,548)],
        ["03-cards",Vector2(387,615),Vector2(275,722)],
        ["04-blueprints",Vector2(386,449),Vector2(265,338)],
        ["05-archive",Vector2(881,539),Vector2(955,395)],
        ["06-service",Vector2(823,617),Vector2(1030,553)],
        ["07-range",Vector2(869,656),Vector2(869,813)],
        ["08-plan",Vector2(605,572),Vector2(605,572)]
    ]
    var out:=OS.get_environment("H03_CAPTURES")
    DirAccess.make_dir_recursive_absolute(out)
    for row in shots:
        player.global_position=shell.at(row[1],0.)
        player.rotation=Vector3.ZERO
        cam.position=Vector3(0,1.60,0)
        if row[0]=="08-plan":
            shell.ceiling.hide()
            cam.position=Vector3(0,33.,0)
            cam.projection=Camera3D.PROJECTION_ORTHOGONAL
            cam.size=21.5
            var sun:=DirectionalLight3D.new()
            sun.rotation_degrees=Vector3(-73,-25,0)
            sun.light_energy=.78
            hub.add_child(sun)
            cam.rotation=Vector3(-PI*.5,0,0)
        else:
            cam.look_at(shell.at(row[2],1.6))
        for i in range(4):await process_frame
        await RenderingServer.frame_post_draw
        var image:=root.get_texture().get_image()
        require(row[0],image.save_png(out.path_join(row[0]+".png"))==OK)

func run() -> void:
    hub=load("res://h03_hub.tscn").instantiate()
    root.add_child(hub)
    shell=hub.get_node("Shell")
    await physics_frame
    await physics_frame
    var center:=Vector2(608,632)
    sample("expedition", [center,Vector2(608,347)])
    sample("garage/card", [center,Vector2(608,550),Vector2(397,550),Vector2(381,636),Vector2(233,660)])
    sample("garage/blueprint", [center,Vector2(608,550),Vector2(397,550),Vector2(398,478),Vector2(232,434)])
    sample("archive", [center,Vector2(663,558),Vector2(871,556),Vector2(872,445),Vector2(965,450)])
    sample("prep", [center,Vector2(663,558),Vector2(871,589),Vector2(970,589),Vector2(1027,573)])
    sample("range", [center,Vector2(663,558),Vector2(869,583),Vector2(870,776)])
    clear_width("left wing entrance",Vector2(517,531),false)
    clear_width("left wing cross aisle",Vector2(392,535),true)
    clear_width("right wing connector",Vector2(795,555),false)
    clear_width("archive entrance",Vector2(880,510),true)
    clear_width("prep entrance",Vector2(933,591),false)
    clear_width("range entrance",Vector2(873,699),true)
    require("case marker count",shell.markers.size()==30)
    for k in shell.markers:
        if k.begins_with("cards_") or k.begins_with("blueprints_"):
            var marker:Marker3D=shell.markers[k]
            require(k+" socket",is_equal_approx(marker.get_node("button_socket").position.y,2.474))
            require(k+" height",is_equal_approx(marker.get_meta("case_height"),3.108))
    require("spawn",shell.markers["spawn"].position.is_equal_approx(Vector3(0,.1,3)))
    require("expedition",shell.markers["expedition"].position.is_equal_approx(Vector3(0,1.36,-6.14)))
    require("right entry",shell.markers["service_entry"].position.is_equal_approx(Vector3(2.926,0,1.58)))
    for i in range(14): await physics_frame
    require("playing entry player settles on slab",hub.get_node("Player").is_on_floor())
    if not OS.get_environment("H03_CAPTURES").is_empty():
        await capture()
    print("H03_QA checks=",checks," failed=",failures," marker_count=",shell.markers.size())
    quit(1 if failures else 0)
