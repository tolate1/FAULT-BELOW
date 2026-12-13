extends Node3D
## Additional route at the exit of the long duct. Uses the real D-14 hinge,
## then delegates to the stock power and airlock. No stage credit is simulated.
const ServicePanel=preload("res://lesson_cabinet_assets/TR02Cabinet.glb")
const ServiceBay=preload("res://relay/service_bay.gd")
var bay:ServiceBay
const D14:=Vector3(.4,2.324,-14.38)
const WEST:=Vector3(-2.164,2.578,-11.277)
const REACH:=Vector3(-1.927,2.578,-11.277)
const METER_SEC:=1.86
const BAND_IN:=.40
const BAND_OUT:=.79
const SWING_SEC:=.96
enum { WAITING, CHARGING, LATCHED, ROTATING, CLEAR }
var actor:CharacterBody3D
var room:Node3D
var power:Node3D
var door:StaticBody3D
var solid:CollisionShape3D
var hinge:Node3D
var closed:Transform3D
var barrier_home:Transform3D
var lever:MeshInstance3D
var light:StandardMaterial3D
var meter:ColorRect
var needle:ColorRect
var dial:Label3D
var audio:AudioStreamPlayer3D
var phase:=WAITING
var installed:=false
var cancelled:=""
var countdown:=0.
var travel:=0.
var charge:=0.
var latches:=0
var openings:=0
var escaped:=false

func prepare(stage:Node3D,body:CharacterBody3D)->void:
    process_mode=PROCESS_MODE_PAUSABLE
    if stage==null or stage.scene_file_path!="res://Review.tscn" or body==null:return
    room=stage
    actor=body
    power=stage.get("lesson_power") as Node3D
    if not power or not power.has_method("use") or not power.has_method("hint"):return
    # Identify exactly the live service door by physical fingerprint and its GLB leaf.
    for c:CollisionShape3D in stage.find_children("*","CollisionShape3D",true,false):
        if c.disabled or not c.shape is BoxShape3D or not c.get_parent() is StaticBody3D:continue
        if c.global_position.distance_to(D14)>.002 or c.shape.size.distance_to(Vector3(1.67,2.25,.12))>.002:continue
        var b:=c.get_parent() as StaticBody3D
        var frame:=b.get_parent().find_child("FrameMesh",true,false) as MeshInstance3D
        var leaf:=b.get_parent().find_child("LeafPivotMesh",true,false) as MeshInstance3D
        if not frame or not leaf or frame.get_parent()==leaf.get_parent():continue
        if door or (b.collision_layer&body.collision_mask)==0:return
        var bounds:=leaf.global_transform*leaf.get_aabb()
        if bounds.size.distance_to(Vector3(1.4171,2.1066,.120))>.006:continue
        door=b
        solid=c
        hinge=leaf.get_parent() as Node3D
    if not door or not hinge:return
    closed=hinge.global_transform
    barrier_home=door.global_transform
    if closed.origin.x< -.42 or closed.origin.x> -.22 or absf(closed.origin.z-D14.z)>.125:return
    var obj:=stage.get("objective") as Label
    if not obj:return
    _fit_panel(obj)
    power.connect("finished",_crossed)
    power.connect("power_ready",_service_notice)
    installed=true
    print("SERVICE D14 installed ",closed.origin," barrier=",barrier_home.origin)

func _fit_panel(obj:Label)->void:
    var cabinet:=ServicePanel.instantiate() as Node3D
    add_child(cabinet)
    cabinet.position=WEST
    cabinet.rotation.y=PI*.5
    lever=cabinet.find_child("CabinetLever",true,false) as MeshInstance3D
    lever.rotation.z=-.24
    light=StandardMaterial3D.new()
    light.roughness=.79
    light.emission_enabled=true
    var lens:=cabinet.find_child("CabinetLens",true,false) as MeshInstance3D
    lens.material_override=light
    var backing:=StaticBody3D.new()
    cabinet.add_child(backing)
    var contact:=CollisionShape3D.new()
    backing.add_child(contact)
    contact.shape=BoxShape3D.new()
    contact.shape.size=Vector3(.625,.575,.262)
    contact.position=Vector3(0,0,.130)
    # Fix the type to the metal face, do not billboard or draw through surfaces.
    dial=Label3D.new()
    dial.text="РЕЗЕРВ D-14"
    dial.font=get_node("/root/StationRelay").get("bold")
    dial.font_size=56
    dial.pixel_size=.00087
    dial.outline_size=0
    dial.modulate=Color("#bc9b63")
    dial.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    cabinet.add_child(dial)
    dial.position=Vector3(0,.034,.237)
    audio=AudioStreamPlayer3D.new()
    audio.unit_size=1.1
    audio.max_distance=6.
    audio.volume_db=-16.
    add_child(audio)
    meter=ColorRect.new()
    meter.mouse_filter=Control.MOUSE_FILTER_IGNORE
    meter.size=Vector2(282,14)
    meter.position=Vector2((obj.size.x-282.)*.5,-18.)
    meter.color=Color("#101714")
    obj.add_child(meter)
    var band:=_strip(2.+278.*BAND_IN,278.*(BAND_OUT-BAND_IN),Color("#58835f"))
    _strip(band.position.x,2.,Color("#b2dd98"))
    _strip(band.position.x+band.size.x-2.,2.,Color("#b2dd98"))
    needle=_strip(2.,4.,Color("#f6e8bb"))
    meter.hide()
    _update_panel()
func _strip(x:float,w:float,color:Color)->ColorRect:
    var m:=ColorRect.new()
    m.position=Vector2(x,2)
    m.size=Vector2(w,10)
    m.mouse_filter=Control.MOUSE_FILTER_IGNORE
    m.color=color
    meter.add_child(m)
    return m

func _update_panel()->void:
    var active:=phase>=LATCHED
    var green:=active or (phase==CHARGING and charge>=BAND_IN and charge<=BAND_OUT)
    var shade:=Color("#63d58b") if green else Color("#f6ad57")
    light.albedo_color=shade.darkened(.43)
    light.emission=shade
    light.emission_energy_multiplier=.44 if green else .39
    lever.rotation.z=lerpf(-.24,.64,1. if active else charge)
    meter.visible=phase==CHARGING
    needle.position.x=2.+274.*charge
    needle.color=Color("#ecffe5") if green else Color("#f6e8bb")
    if active:
        dial.text="D-14 ГОТОВ"
        dial.modulate=Color("#8caa97")

func _active()->bool:
    if not installed or not is_instance_valid(actor) or not is_instance_valid(door) or not is_instance_valid(hinge):return false
    if not get_parent().get("traversed") or not actor.is_inside_tree() or room.get("lesson_done"):return false
    if phase<ROTATING and (solid.disabled or (door.collision_layer&actor.collision_mask)==0 or not hinge.global_transform.is_equal_approx(closed)):return false
    return true

func _near(pos:Vector3,facing:Vector3,where:Vector3,max_dist:float)->bool:
    if pos.y<1.16 or pos.y>1.31 or not actor.is_on_floor():return false
    var offset:=Vector3(where.x-pos.x,0,where.z-pos.z)
    if offset.length()>max_dist:return false
    return facing.dot(offset.normalized())>.60

func _reach(pos:Vector3,facing:Vector3)->bool:
    return pos.x>WEST.x+.19 and absf(pos.z-WEST.z)<.86 and facing.x< -.49 and _near(pos,facing,REACH,1.38)
func _doorway(pos:Vector3,facing:Vector3)->bool:
    return pos.z>D14.z+.075 and absf(pos.x-D14.x)<.77 and facing.z< -.47 and _near(pos,facing,D14,1.49)

func _cancel(label:String)->void:
    if phase!=CHARGING:return
    phase=WAITING
    charge=0.
    countdown=1.17
    cancelled=label
    _update_panel()

func _notification(what:int)->void:
    if what in [NOTIFICATION_PAUSED,NOTIFICATION_APPLICATION_FOCUS_OUT]:_cancel("Резерв отключён. Удерживай E заново")

func _input(e:InputEvent)->void:
    if phase!=CHARGING or not e is InputEventKey or e.echo or e.pressed or e.physical_keycode!=KEY_E:return
    if not _active() or not _reach(actor.global_position,-actor.global_basis.z) or get_tree().paused:
        _cancel("Вернись к щиту D-14")
        return
    if charge<BAND_IN or charge>BAND_OUT:
        _cancel("Рано. Отпусти E между рисками" if charge<BAND_IN else "Поздно. Повтори на зелёной метке")
        return
    phase=LATCHED
    latches+=1
    _update_panel()
    audio.position=WEST
    audio.stream=power.call("sound",.34,143.,true)
    audio.play()
    print("SERVICE D14 reserve set ",charge," at ",actor.global_position)

func respond(pos:Vector3,facing:Vector3)->bool:
    if not _active():return false
    if phase==CLEAR:
        # Do not mutate stock progression. Only use the native controls in reach.
        if pos.z< -14.55:
            if bay and bay.consume(pos,facing):return true
            return power.call("use",pos,facing)
        return false
    if _reach(pos,facing):
        if phase==WAITING and Input.is_physical_key_pressed(KEY_E):
            phase=CHARGING
            charge=0.
            countdown=0.
            _update_panel()
        return true
    if _doorway(pos,facing):
        if phase==LATCHED:
            # Only the physically selected service branch acquires the loop.
            var wing:=ServiceBay.new()
            wing.name="GeneratorCircuit"
            add_child(wing)
            if wing.start(room,actor,power):
                bay=wing
            else:
                wing.queue_free()
                push_warning("BAY: unsupported room; retaining original service circuit.")
            phase=ROTATING
            travel=0.
            openings+=1
            audio.position=D14
            audio.stream=power.get("door_sfx")
            audio.play()
            print("SERVICE D14 swinging ",actor.global_position)
        return true
    return false

func _physics_process(dt:float)->void:
    if countdown>0.:countdown=maxf(0.,countdown-dt)
    if phase==CHARGING:
        if not _active() or not _reach(actor.global_position,-actor.global_basis.z) or not Input.is_physical_key_pressed(KEY_E):
            _cancel("Вернись к щиту D-14")
            return
        charge=minf(charge+dt/METER_SEC,1.)
        if charge>=1.:
            _cancel("Поздно. Удерживай E ещё раз")
            return
        _update_panel()
    if phase!=ROTATING or not _active():return
    travel=minf(1.,travel+dt/SWING_SEC)
    var axle:=Basis(Vector3.UP,smoothstep(0.,1.,travel)*PI*.5)
    hinge.global_transform=Transform3D(axle*closed.basis,closed.origin)
    # Keep the full portal blocked until the swing is complete. The same
    # collision body then rests against the left jamb, following the open leaf.
    if travel>=1.:
        door.global_transform=Transform3D(axle*barrier_home.basis,closed.origin+axle*(barrier_home.origin-closed.origin))
        phase=CLEAR
        print("SERVICE D14 clear ",hinge.global_position," solid=",solid.global_position)

func _service_notice()->void:
    # The stock banner duplicates this path's objective line. Leave unrelated
    # notices and every other path alone.
    if phase!=CLEAR or not _active():return
    var n:=room.get("notice") as Label
    if is_instance_valid(n) and n.text=="Питание подано. Иди к шлюзу.":
        room.set("notice_left",0.)
        n.hide()

func prompt(pos:Vector3,facing:Vector3)->String:
    if not _active():return ""
    if phase==CLEAR:
        if bay:
            var task:=bay.prompt(pos,facing)
            if not task.is_empty():return task
        var action:String=power.call("hint",pos,facing)
        # Preview radii extend past the usable panel range in the stock room.
        # Keep the preview, but show E only where the corresponding action works.
        if action.begins_with("E"):
            var gate:bool=power.get("powered")
            var at:=Vector3(1.002,2.26,-22.027) if gate else Vector3(1.976,2.49,-17.37)
            if not power.call("in_reach",pos,facing,at,1.46 if gate else 1.32):
                return "Подойди ближе к пульту шлюза" if gate else "Подойди ближе к щиту"
        if not action.is_empty():return action
        if power.get("opening"):return "Шлюз открывается…"
        if power.get("opened"):return "Пройди через шлюз"
        if power.get("powered"):return "Питание есть   •   Пульт справа от шлюза"
        if power.get("starting"):return "Генератор набирает обороты…"
        if pos.z> -14.6:return "D-14 открыта   •   Войди в генераторную"
        if pos.z< -18.52:return "Вернись к щиту в генераторной"
        return "Подай питание на шлюз   •   Щит на правой стене"
    if phase==ROTATING:return "D-14 открывается…"
    if phase==LATCHED:return "E   •   Открыть D-14" if _doorway(pos,facing) else "Резерв включён   •   Подойди к двери D-14"
    if phase==CHARGING:
        if charge<BAND_IN:return "Удерживай E   •   Отпусти между рисками"
        if charge<=BAND_OUT:return "Отпусти E сейчас"
        return "Поздно   •   Отпусти E и попробуй снова"
    if _reach(pos,facing):
        if countdown>0.:return cancelled
        return "Удерживай E   •   Запусти резерв D-14"
    if _doorway(pos,facing):return "D-14 заперта   •   Нужен резерв у верстака"
    if pos.x<1.78 and facing.x< -.45:return "Резерв D-14   •   Подойди к щиту слева от верстака"
    return ""

func _crossed()->void:
    if escaped or phase!=CLEAR or not installed or not is_instance_valid(actor):return
    if room!=get_tree().current_scene or actor.get("automatic")==true or actor!=room.get("live"):return
    if bay and not bay.is_ready():return
    var route:=get_parent()
    if not route.get("traversed") or route.get("releases")!=1 or latches!=1 or openings!=1:return
    if not power.get("powered") or not power.get("opened") or not power.get("completed"):return
    if power.get("activation_count")!=1 or power.get("finish_count")!=1:return
    if not (power.get("barrier") as CollisionShape3D).disabled:return
    var p:=actor.global_position
    if p.z>= -22.65 or absf(p.x)>=.71 or absf(p.y-1.2)>=.46:return
    escaped=true
    print("SERVICE D14 journey ended on foot ",p)


