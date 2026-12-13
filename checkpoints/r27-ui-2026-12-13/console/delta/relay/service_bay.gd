extends Node3D
## Service circuit for the voluntary D-14 branch. Built *after* its actual latch
## and second interaction. The stock starter, airlock and save signal stay native.
const Cabinet=preload("res://lesson_cabinet_assets/TR02Cabinet.glb")
const WEST:=Vector3(-2.275,2.805,-16.775)
const GROUND:=Vector3(0,1.095,-16.775)
const SHIFT:=Vector3(-1.38,0.,0.)
const ROOM:=Vector3(-4.55,0.,0.)
const PANEL_X:=-6.724
const PANEL_Z:=[-15.442,-18.026]
const READOUT_Z:=-16.734
const STARTER:=Vector3(1.976,2.49,-17.37)
const YELLOW:=Color("#e8b96c")
const GREEN:=Color("#95d898")
const PALE:=Color("#ded5b3")
const DARK:=Color("#252c29")
const FROST:=Color("#abb8ac")
const INK_BONE:=Color("#e6e1d5")
const INK_AMBER:=Color("#bc9b63")
const INK_SAGE:=Color("#8caa97")
var power:Node3D
var actor:CharacterBody3D
var font:Font
var on:=2 # I=1, II=2. One lit to start. Shared lever flips both, trim only II.
var turns:=0
var latched:=0
var levers:Array[MeshInstance3D]=[]
var lamps:Array[StandardMaterial3D]=[]
var signals:Array[Label3D]=[]
var lenses:Array[StandardMaterial3D]=[]
var latch:Label3D
var arrow:Label3D
var control_audio:AudioStreamPlayer3D
var previous:=false
var saved:=""
var countdown:=0.
var animations:Array[Tween]=[]
var trims:=[false,false]

func _mesh(p:Node,at:Vector3)->MeshInstance3D:
    var candidate:MeshInstance3D
    for n in p.get_children():
        if n is MeshInstance3D and n.global_position.distance_to(at)<.002:
            if candidate:return null
            candidate=n
    return candidate
func _fixed(p:Node,at:Vector3,size:Vector3)->CollisionShape3D:
    for n in p.get_children():
        if not n is StaticBody3D or n.global_position.distance_to(at)>.002 or n.get_child_count()!=1:continue
        var c:=n.get_child(0) as CollisionShape3D
        if c and not c.disabled and c.shape is BoxShape3D and c.shape.size.distance_to(size)<.002 and c.position.length()<.002:
            return c
    return null

func start(stage:Node3D,body:CharacterBody3D,source:Node3D)->bool:
    process_mode=PROCESS_MODE_PAUSABLE
    if not stage or stage.scene_file_path!="res://Review.tscn" or not body or not source:return false
    if not global_transform.is_equal_approx(Transform3D.IDENTITY):return false
    if source.get("powered") or source.get("starting") or source.get("activation_count")!=0:return false
    power=source
    actor=body
    font=get_node("/root/StationRelay").get("bold")
    var machine:=stage.get_node_or_null("generator") as Node3D
    var duct:=stage.get_node_or_null("upper-duct") as Node3D
    if not font or not machine or not duct:return false
    var core:=machine.get_node_or_null("generator") as Node3D
    var elbow:=duct.get_node_or_null("upper-duct") as Node3D
    if not core or not elbow or core.scene_file_path!="res://assets/generator.glb" or elbow.scene_file_path!="res://assets/upper-duct.glb":return false
    if machine.global_position.distance_to(Vector3(-1.18,1.2,-16.61))>.003 or duct.global_position.distance_to(Vector3(-.833,3.368,-16.821))>.003:return false
    var wall:=_mesh(stage,WEST)
    var slab:=_mesh(stage,GROUND)
    var roof:=_mesh(stage,Vector3(0,4.41,-16.775))
    var north:=_mesh(stage,Vector3(-1.58,2.805,-19.08))
    var south:=_mesh(stage,Vector3(-1.3375,2.69,-14.38))
    var line:=_mesh(stage,Vector3(-.53,1.201,-16.8))
    var conduit:=_mesh(power,Vector3(.03,3.83,-15.91))
    var ceiling_box:=_mesh(stage,Vector3(-.36,4.17,-16.45))
    var ceiling_face:=_mesh(stage,Vector3(-.36,4.111,-16.45))
    for piece in [wall,slab,roof,north,south,line,ceiling_box,ceiling_face]:
        if not piece or not piece.mesh is BoxMesh or not piece.get_active_material(0):return false
    if not conduit or not conduit.mesh is CylinderMesh or absf(conduit.mesh.height-3.88)>.002 or conduit.global_basis.y.x>-.999:return false
    var side:=_fixed(stage,WEST,Vector3(.18,3.21,4.77))
    var base:=_fixed(stage,GROUND,Vector3(4.55,.2,4.77))
    if not side or not base or side.shape.size.distance_to(wall.mesh.size)>.002 or base.shape.size.distance_to(slab.mesh.size)>.002:return false
    # Move the one machine as-is with its plinth, clamps, native run light and
    # socket. No mesh import, source texture, controller or signal is replaced.
    var group:Array[Node3D]=[machine,duct]
    for n in stage.get_children():
        if n is MeshInstance3D and AABB(Vector3(-2.175,1.204,-17.845),Vector3(1.866,2.646,2.02)).has_point(n.global_position):
            group.append(n)
    if group.size()!=21:return false
    for n in power.get_children():
        if n is MeshInstance3D and AABB(Vector3(-2.127,2.15,-16.46),Vector3(.84,1.65,.62)).has_point(n.global_position):
            group.append(n)
    if group.size()!=27:return false
    var sample:=Cabinet.instantiate()
    var valid:=sample.find_child("CabinetLens",true,false) is MeshInstance3D and sample.find_child("CabinetLever",true,false) is MeshInstance3D
    sample.free()
    if not valid:return false
    # Only after the whole R24 shell matches. The room is discarded with the
    # tutorial; never modify a cached shape / primitive mesh shared by scenes.
    wall.global_position+=ROOM
    side.get_parent().global_position+=ROOM
    slab.mesh=slab.mesh.duplicate()
    slab.mesh.size.x+=4.55
    slab.global_position+=ROOM*.5
    base.shape=base.shape.duplicate()
    base.shape.size.x+=4.55
    base.get_parent().global_position+=ROOM*.5
    for n in group:n.global_position+=SHIFT
    conduit.mesh=conduit.mesh.duplicate()
    conduit.mesh.height+=absf(SHIFT.x)
    conduit.global_position+=SHIFT*.5
    _box(roof.global_position+ROOM,roof.mesh.size,roof.get_active_material(0))
    _box(Vector3(-4.545,2.805,-19.08),Vector3(4.55,3.21,.21),north.get_active_material(0),true)
    _box(Vector3(-4.535,2.805,-14.38),Vector3(4.57,3.21,.21),south.get_active_material(0),true)
    _box(Vector3(0.,4.263,-14.38),Vector3(4.5,.186,.206),south.get_active_material(0))
    _box(Vector3(-3.655,2.805,-16.855),Vector3(.18,3.21,2.17),wall.get_active_material(0),true)
    _block(Vector3(-2.705,2.268,-16.61),Vector3(1.728,2.146,1.314))
    _mark(line.get_active_material(0))
    _fixture(ceiling_box,ceiling_face)
    _station()
    print("BAY installed D-14 width=8.92 source parts=",group.size()," lanes 1.035/1.285")
    return true

func _block(at:Vector3,span:Vector3)->StaticBody3D:
    var b:=StaticBody3D.new()
    var collision:=CollisionShape3D.new()
    collision.shape=BoxShape3D.new()
    collision.shape.size=span
    b.position=at
    b.add_child(collision)
    add_child(b)
    return b
func _box(at:Vector3,span:Vector3,coat:Material,solid:=false,yaw:=0.)->MeshInstance3D:
    var m:=MeshInstance3D.new()
    var b:=BoxMesh.new()
    b.size=span
    m.mesh=b
    m.material_override=coat
    m.position=at
    m.rotation.y=yaw
    add_child(m)
    if solid:_block(at,span).rotation.y=yaw
    return m
func _paint(tone:Color,glow:=0.)->StandardMaterial3D:
    var m:=StandardMaterial3D.new()
    m.roughness=.84
    m.metallic=.155
    m.albedo_color=tone
    if glow>0.:
        m.emission_enabled=true
        m.emission=tone
        m.emission_energy_multiplier=glow
    return m
func _mark(paint:Material)->void:
    # The original floor paint leads around both sides of the generator island.
    for z in [-15.2,-18.36]:
        _box(Vector3(-2.739,1.201,z),Vector3(4.418,.005,.046),paint)
        for j in 3:
            var x:float=-1.18-.245*j
            for sign0 in [-1.,1.]:
                _box(Vector3(x,1.202,z+sign0*.147),Vector3(.061,.005,.257),paint,false,sign0*.51)
        for j in 4:_box(Vector3(-5.13,1.201,z-.235+.158*j),Vector3(.24,.005,.066),paint)
func _fixture(box:MeshInstance3D,skin:MeshInstance3D)->void:
    var x:=-5.081
    _box(Vector3(x,4.17,READOUT_Z),box.mesh.size,box.get_active_material(0))
    _box(Vector3(x,4.111,READOUT_Z),skin.mesh.size,skin.get_active_material(0))
    var cone:=SpotLight3D.new()
    add_child(cone)
    cone.position=Vector3(x,4.076,READOUT_Z)
    cone.light_color=Color("#ffe7bf")
    cone.light_energy=2.78
    cone.spot_range=3.79
    cone.spot_angle=57.
    cone.spot_angle_attenuation=.77
    cone.shadow_enabled=true
    cone.shadow_bias=.029
    cone.shadow_normal_bias=.34
    cone.look_at(Vector3(-6.11,2.05,READOUT_Z),Vector3.UP)
func _type(at:Vector3,words:String,mm:float,ink:Color,yaw:=PI*.5)->Label3D:
    var a:=Label3D.new()
    a.font=font
    a.font_size=64
    a.pixel_size=mm*.001
    a.outline_size=0
    a.text=words
    a.modulate=ink
    a.position=at
    a.rotation.y=yaw
    a.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
    a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(a)
    return a
func _station()->void:
    var shell:=_paint(Color("#4f5650"))
    var surround:=_paint(Color("#646d61"))
    var panel:=_paint(DARK)
    var screw:=_paint(Color("#92927b"))
    # This board and the two physical levers use the original service cabinet.
    # The neutral axis at z=-16.734 makes both positions visible at once.
    _box(Vector3(-6.68,2.725,READOUT_Z),Vector3(.115,.766,1.444),shell,true)
    _box(Vector3(-6.613,2.725,READOUT_Z),Vector3(.031,.708,1.39),panel)
    latch=_type(Vector3(-6.594,2.91,READOUT_Z),"ВКЛЮЧИ ОБЕ ЦЕПИ",2.16,INK_BONE)
    for z in [READOUT_Z-.662,READOUT_Z+.662]:
        for y in [2.412,3.04]:
            _box(Vector3(-6.592,y,z),Vector3(.017,.021,.021),screw)
    for i in 2:
        var zi:float=READOUT_Z+(.314 if i==0 else -.314)
        var glow:=_paint(YELLOW,.29)
        _box(Vector3(-6.587,2.715,zi),Vector3(.041,.114,.53),surround)
        _box(Vector3(-6.562,2.715,zi),Vector3(.021,.081,.489),glow)
        lamps.append(glow)
        signals.append(_type(Vector3(-6.593,2.541,zi),"",2.15,INK_BONE))
        var z:float=PANEL_Z[i]
        var cab:=Cabinet.instantiate() as Node3D
        add_child(cab)
        cab.position=Vector3(PANEL_X,2.508,z)
        cab.rotation.y=PI*.5
        _block(cab.position+Vector3(.124,0.,0.),Vector3(.263,.589,.653))
        _box(Vector3(-6.685,3.015,z),Vector3(.113,.286,.889),shell)
        _box(Vector3(-6.619,3.015,z),Vector3(.023,.251,.856),panel)
        _type(Vector3(-6.603,3.015,z),"I + II" if i==0 else "II",3.1,INK_AMBER)
        _type(cab.position+Vector3(.238,.034,0.),"ОБЕ ЦЕПИ" if i==0 else "ЦЕПЬ II",.801,INK_BONE)
        var bulb:=cab.find_child("CabinetLens",true,false) as MeshInstance3D
        var lens:=_paint(YELLOW,.32)
        bulb.material_override=lens
        lenses.append(lens)
        var handle:=cab.find_child("CabinetLever",true,false) as MeshInstance3D
        handle.rotation.z=-.24
        levers.append(handle)
        animations.append(null)
        _box(Vector3(-6.685,3.722,z),Vector3(.086,1.238,.065),panel)
        _box(Vector3(-6.692,2.516,(zi+z)*.5),Vector3(.087,.052,absf(zi-z)),panel)
        for y in [3.46,4.064]:
            _box(Vector3(-6.686,y,z),Vector3(.139,.048,.145),surround)
    # A return marker on the rear of the island is visible only from the bay.
    _box(Vector3(-3.77,2.768,READOUT_Z),Vector3(.061,.395,1.692),shell)
    _box(Vector3(-3.811,2.768,READOUT_Z),Vector3(.027,.344,1.636),panel)
    arrow=_type(Vector3(-3.828,2.768,READOUT_Z),"04  ГЕНЕРАТОР",2.35,INK_BONE,-PI*.5)
    control_audio=AudioStreamPlayer3D.new()
    control_audio.unit_size=1.4
    control_audio.max_distance=5.5
    control_audio.volume_db=-16.
    add_child(control_audio)
    _sync()

func _color(m:StandardMaterial3D,tint:Color,energy:float)->void:
    m.albedo_color=tint.darkened(.37)
    m.emission=tint
    m.emission_energy_multiplier=energy
func _sync()->void:
    for i in 2:
        var active:=bool(on & (1<<i))
        var tone:=GREEN if active else YELLOW
        _color(lamps[i],tone,.62 if active else .105)
        _color(lenses[i],GREEN if is_ready() else YELLOW,.56 if is_ready() else .28)
        signals[i].text=("I  " if i==0 else "II  ")+("ВКЛ" if active else "ВЫКЛ")
        signals[i].modulate=INK_SAGE if active else INK_AMBER
    if is_ready():
        latch.text="КОНТУР ГОТОВ"
        latch.modulate=INK_SAGE
        arrow.text="ЩИТ  >"
        arrow.modulate=INK_SAGE
func is_ready()->bool:
    return on==3 and turns>=2 and latched==1 and trims[0] and trims[1]
func _target(p:Vector3,aim:Vector3)->int:
    if not actor.is_on_floor() or p.y<1.16 or p.y>1.31 or p.x<PANEL_X+.243 or p.x> -5.31 or aim.x>-.42:return -1
    for i in 2:
        var v:=Vector3(PANEL_X+.198-p.x,0.,PANEL_Z[i]-p.z)
        if absf(v.z)<.691 and v.length()<1.18 and aim.dot(v.normalized())>.606:return i
    return -1
func _toggle(i:int)->void:
    turns+=1
    trims[i]=not trims[i]
    on=on^(3 if i==0 else 2)
    if on==3:latched+=1
    if animations[i] and animations[i].is_valid():animations[i].kill()
    animations[i]=create_tween()
    animations[i].tween_property(levers[i],"rotation:z",.51 if trims[i] else -.24,.16)
    _sync()
    control_audio.position=Vector3(-6.44,2.453,PANEL_Z[i])
    control_audio.stream=power.call("sound",.31 if is_ready() else .14,248. if is_ready() else 135.,true)
    control_audio.play()
    print("BAY selector ",i," mask=",on," changes=",turns," ready=",is_ready()," position=",actor.global_position)

func _physics_process(dt:float)->void:
    if countdown>0.:countdown=maxf(0.,countdown-dt)
    if previous and not Input.is_physical_key_pressed(KEY_E):previous=false
func _input(event:InputEvent)->void:
    if event is InputEventKey and event.physical_keycode==KEY_E and not event.pressed:previous=false
func consume(pos:Vector3,aim:Vector3)->bool:
    if is_ready():return false
    if get_tree().paused or previous or not Input.is_physical_key_pressed(KEY_E):return true
    previous=true
    var i:=_target(pos,aim)
    if i>=0:
        countdown=0.
        _toggle(i)
    elif power.call("in_reach",pos,aim,STARTER,1.32):
        saved="Щит отключён   •   Нужны обе лампы за генератором"
        countdown=1.65
    return true
func prompt(p:Vector3,aim:Vector3)->String:
    if power.get("powered") or power.get("starting"):return ""
    if p.z> -14.58:return "D-14 открыта   •   Войди в генераторную"
    if p.z< -19.15:return "Нет питания   •   Вернись в генераторную"
    if is_ready():
        if p.x< -.3:return "Обе горят   •   Вернись к щиту у входа"
        return ""
    var i:=_target(p,aim)
    var state:="I: "+("ВКЛ" if on & 1 else "ВЫКЛ")+"   II: "+("ВКЛ" if on & 2 else "ВЫКЛ")
    if i>=0:
        return ("E   •   Переключить обе" if i==0 else "E   •   Переключить II")+"     /     "+state
    if p.x< -3.66:
        if aim.x>.3:return "Два рычага на стене за спиной"
        return "Зажги обе лампы   •   Слева обе, справа только II"
    if countdown>0. and p.x>.24:return saved
    if p.x< -1.1:return "Пройди за генератор   •   Зажги обе лампы"
    return "Обойди генератор слева   •   Зажги обе лампы"

