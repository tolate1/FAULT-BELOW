extends SceneTree
func _initialize()->void:
    print("PARSE UI 27")
    for part in ["station_relay","relay_row","display_locale","dispatch_hud","courier","hub_plan","operator","passage","rewards","signal_run","sortie","traffic","service_bay","service_release","shift","console_face","title_console_stage"]:
        var resource:=load("res://relay/"+part+".gd") as GDScript
        print(part," ready=",resource!=null and resource.can_instantiate())
        if resource==null or not resource.can_instantiate():
            quit(8)
            return
    quit(0)

