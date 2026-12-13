extends Node3D
## Autonomous service shift. Coordinates of 07/08 are kept in the generator
## circuit's native datum; this scene never loads, moves or completes the lesson.
const SHELL := preload("res://h03_shell.gdshader")
const BASE := 1.195
const TOP := 4.405
const SIDE := 5.25
const PANEL_X := 5.15
const PANEL_Z := -8.265
const CABINET := preload("res://lesson_cabinet_assets/TR02Cabinet.glb")
const MACHINE := preload("res://assets/generator.glb")
const THROAT := preload("res://assets/airlock.glb")
const UPPER := preload("res://assets/upper-duct.glb")
const STORAGE := preload("res://assets/locker.glb")
const CABLING := preload("res://assets/junction.glb")
const A_COLOR := Color("#efb657")
const B_COLOR := Color("#80d5c1")
var wall:Material
var slab:Material
var crown:Material
var charcoal:StandardMaterial3D
var zinc:StandardMaterial3D
var seal:StandardMaterial3D
var safety:StandardMaterial3D
var ceramic:StandardMaterial3D
var globe:StandardMaterial3D
var branch_coats:Array[StandardMaterial3D]=[]
var lamps:Array[StandardMaterial3D]=[]
var handles:Array[MeshInstance3D]=[]
var font:Font
var power:Node3D
var relays:Array[Vector3]=[]
var added:Array[Node3D]=[]
var downlights:Array[SpotLight3D]=[]
var required:=0
var reserve_wing:=false
var induction_wing:=false
var crossover:=false
var beam:CollisionShape3D

func _surface(kind:int,a:String,b:String)->ShaderMaterial:
    var m:=ShaderMaterial.new()
    m.shader=SHELL
    m.set_shader_parameter("kind",kind)
    m.set_shader_parameter("primary_tex",load("res://h03_assets/surfaces/"+a+".jpg"))
    m.set_shader_parameter("alternate_tex",load("res://h03_assets/surfaces/"+b+".jpg"))
    return m

func _coat(rgb:Color,metal:=.13,em:=0.)->StandardMaterial3D:
    var m:=StandardMaterial3D.new()
    m.albedo_color=rgb
    m.roughness=.845
    m.metallic=metal
    if em>0.:
        m.emission_enabled=true
        m.emission=rgb
        m.emission_energy_multiplier=em
    return m

func body(at:Vector3,size:Vector3)->StaticBody3D:
    var n:=StaticBody3D.new()
    var s:=BoxShape3D.new()
    s.size=size
    var h:=CollisionShape3D.new()
    h.shape=s
    n.add_child(h)
    n.position=at
    add_child(n)
    return n

func piece(p:Vector3,d:Vector3,m:Material,solid:=false,yaw:=0.)->MeshInstance3D:
    var block:=BoxMesh.new()
    block.size=d
    var n:=MeshInstance3D.new()
    n.mesh=block
    n.material_override=m
    n.position=p
    n.rotation.y=yaw
    add_child(n)
    if solid:
        var nbody:=body(p,d)
        nbody.rotation.y=yaw
    return n

func segment(l:float,r:float,b:float,t:float)->void:
    var d:=Vector3(r-l,.16,t-b)
    var center:=Vector3((l+r)*.5,BASE-.08,(t+b)*.5)
    piece(center,d,slab,true)
    piece(center+Vector3.UP*(TOP-BASE+.16),d,crown,true)

func bulkhead(x:float,z:float,width:float,depth:float)->void:
    var pos:=Vector3(x,(BASE+TOP)*.5,z)
    piece(pos,Vector3(width,TOP-BASE,depth),wall,true)
    piece(Vector3(x,BASE+.066,z),Vector3(width+.032,.132,depth+.032),charcoal)
    piece(Vector3(x,BASE+.848,z),Vector3(width+.024,.037,depth+.024),zinc)
    piece(Vector3(x,TOP-.09,z),Vector3(width+.073,.18,depth+.073),seal)

func bridge()->void:
    # The cabinet runs and fixed ceiling stay at their original datum. Only
    # the middle 1.34 m of the distribution core is opened. The suspended
    # cross-member has a real collision face - it is not a trigger.
    var half:=.670
    var rear:=PANEL_Z-half
    var near_z:=PANEL_Z+half
    var clear:=1.15
    var lintel:=2.15
    var ceiling:=TOP-BASE
    var thickness:=.32
    bulkhead(0.,(-11.39+rear)*.5,3.98,rear+11.39)
    bulkhead(0.,(near_z-5.29)*.5,3.98,-5.29-near_z)
    piece(Vector3(0.,BASE+(ceiling+lintel)*.5,PANEL_Z),Vector3(3.98,ceiling-lintel,2.*half),wall,true)
    piece(Vector3(0.,BASE+lintel-.024,PANEL_Z),Vector3(4.006,.048,2.*half),charcoal)
    var centre:=Vector3(0.,BASE+(lintel+clear)*.5,PANEL_Z)
    var dim:=Vector3(thickness,lintel-clear,2.*half)
    piece(centre,dim,seal)
    var obstacle:=body(centre,dim)
    obstacle.name="CrossoverBeam"
    beam=obstacle.get_child(0) as CollisionShape3D
    var paint:=_coat(Color("#eaba64"),.08,.24)
    var strip:=_coat(Color("#a9e0ce"),.1,.19)
    for side in [-1.,1.]:
        # Mount on the flat fascia and on the beam itself, never mid-air.
        var yaw:float=side*PI*.5
        plate(Vector3(side*2.013,BASE+2.433,PANEL_Z),1.337,"ПЕРЕХОД",yaw,B_COLOR,.0041)
        plate(Vector3(side*(.5*thickness+.022),BASE+1.657,PANEL_Z),1.216,"↓  CTRL  ↓",yaw,A_COLOR,.00384)
        piece(Vector3(side*(.5*thickness+.004),BASE+1.228,PANEL_Z),Vector3(.008,.131,1.331),paint)
        for j in 6:
            var band:=piece(Vector3(side*(.5*thickness+.010),BASE+1.228,PANEL_Z-.53+.211*j),Vector3(.004,.113,.062),charcoal)
            band.rotation.x=.45*side
        for wall_edge in [-1.,1.]:
            var p:=Vector3(2.009*side,BASE+1.037,PANEL_Z+.703*wall_edge)
            piece(p,Vector3(.038,2.074,.063),zinc)
            piece(p+Vector3(side*.021,-.029,0.),Vector3(.006,.245,.065),strip)
        piece(Vector3(0.,BASE+.0041,PANEL_Z+side*.545),Vector3(6.20,.007,.049),strip)
        for j in 3:
            var at:=Vector3(side*(.86+.253*j),BASE+.004,PANEL_Z)
            piece(at,Vector3(.076,.007,.65),paint)
    # Match the low plate to the collision underside without a visual gap.
    piece(Vector3(0.,BASE+clear+.006,PANEL_Z),Vector3(thickness+.014,.012,1.338),charcoal)

func opening(z:float,x:float,size:float,half:float)->void:
    var a:=x-.5*size
    var b:=x+.5*size
    bulkhead((a-half)*.5,z,half+a,.21)
    bulkhead((b+half)*.5,z,half-b,.21)
    piece(Vector3(x,3.94,z),Vector3(size,.93,.21),wall,true)
    for edge in [a,b]:
        piece(Vector3(edge,2.34,z),Vector3(.10,2.30,.327),seal,true)
        piece(Vector3(edge,2.12,z+.173),Vector3(.102,.32,.029),safety)
    piece(Vector3(x,3.475,z),Vector3(size+.14,.107,.345),seal,true)

func mount(scene:PackedScene,where:Vector3,yaw:=0.)->Node3D:
    var kit:=scene.instantiate() as Node3D
    add_child(kit)
    kit.position=where
    kit.rotation.y=yaw
    return kit

func bounds(item:Node3D)->AABB:
    var area:=AABB()
    var first:=true
    for m in item.find_children("*","MeshInstance3D",true,false):
        var box:AABB=m.global_transform*m.get_aabb()
        area=box if first else area.merge(box)
        first=false
    return area

func _locker(p:Vector3,yaw:float)->void:
    var cabinet:=mount(STORAGE,p,yaw)
    var a:=bounds(cabinet)
    cabinet.position+=Vector3(p.x-a.get_center().x,BASE-a.position.y,p.z-a.get_center().z)
    a=bounds(cabinet)
    body(a.get_center(),a.size)
    print("SHIFT rack ",a)

func _light(pos:Vector3,to:Vector3,ink:Color,energy:float,reach:float,angle:float,cast:=false)->SpotLight3D:
    var f:=SpotLight3D.new()
    add_child(f)
    f.position=pos
    f.light_color=ink
    f.light_energy=energy
    f.spot_range=reach
    f.spot_angle=angle
    f.spot_angle_attenuation=.81
    f.shadow_enabled=cast
    f.shadow_bias=.029
    f.shadow_normal_bias=.37
    f.look_at(to,Vector3.FORWARD if absf(pos.x-to.x)+absf(pos.z-to.z)<.05 else Vector3.UP)
    return f

func lightbar(x:float,z:float,colour:Color,toward:Vector3,energy:=1.84)->void:
    var p:=Vector3(x,TOP-.155,z)
    piece(p+Vector3.UP*.042,Vector3(.365,.167,1.13),charcoal)
    piece(p+Vector3.DOWN*.045,Vector3(.304,.045,1.055),zinc)
    piece(p+Vector3.DOWN*.081,Vector3(.237,.03,.93),globe)
    for end in [-.492,.492]:
        piece(p+Vector3(0.,-.076,end),Vector3(.336,.097,.058),seal)
    var lamp:=_light(p+Vector3.DOWN*.12,toward,colour,energy,5.6,49.,true)
    downlights.append(lamp)

func plate(p:Vector3,width:float,text:String,yaw:float,code:Color,scale:=.0045)->void:
    var fore:=Basis(Vector3.UP,yaw)*Vector3.BACK
    var crosswise:=Basis(Vector3.UP,yaw)*Vector3.RIGHT
    piece(p,Vector3(width,.362,.042),charcoal,false,yaw)
    piece(p+fore*.024,Vector3(width-.038,.326,.013),seal,false,yaw)
    piece(p+fore*.037-crosswise*(width*.5-.045),Vector3(.034,.291,.016),_coat(code,.04,.28),false,yaw)
    var a:=Label3D.new()
    a.font=font
    a.font_size=52
    a.pixel_size=scale
    a.position=p+fore*.044+crosswise*.016
    a.rotation.y=yaw
    a.outline_size=0
    a.modulate=code
    a.text=text
    a.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    add_child(a)

func circuit(i:int)->void:
    var sig:float=-1. if i==0 else 1.
    var colour:Color=A_COLOR if i==0 else B_COLOR
    var coat:=_coat(colour.darkened(.21),.08,.055)
    branch_coats.append(coat)
    var p:=Vector3(PANEL_X*sig,2.46,PANEL_Z)
    var kit:=mount(CABINET,p,-sig*PI*.5)
    var lamp:=kit.find_child("CabinetLens",true,false) as MeshInstance3D
    var lever:=kit.find_child("CabinetLever",true,false) as MeshInstance3D
    var lamp_mat:=_coat(colour,.05,.62)
    lamp.material_override=lamp_mat
    lamps.append(lamp_mat)
    handles.append(lever)
    lever.rotation.z=-.24
    relays.append(p+Vector3(-sig*.225,0.,0.))
    body(p+Vector3(-sig*.107,0.,0.),Vector3(.245,.71,.5))
    var post:=Vector3(sig*5.117,3.156,PANEL_Z)
    plate(post,1.37,"ЛИНИЯ А" if i==0 else "ЛИНИЯ Б",-sig*PI*.5,colour)
    for y in [1.65,3.71]:
        piece(Vector3(sig*5.108,y,PANEL_Z),Vector3(.064,.82,.052),charcoal)
    var row:float=1.18*sig
    piece(Vector3(row,BASE+.006,-3.62),Vector3(2.34,.009,.067),coat)
    piece(Vector3(2.94*sig,BASE+.007,-3.62),Vector3(1.19,.009,.067),coat)
    piece(Vector3(sig*3.53,BASE+.007,-7.946),Vector3(.071,.009,8.717),coat)
    piece(Vector3(sig*4.28,BASE+.008,PANEL_Z),Vector3(1.48,.009,.062),coat)
    for j in 3:
        var z:=PANEL_Z-.57-j*.18
        piece(Vector3(sig*4.576,BASE+.008,z),Vector3(.66,.011,.05),coat,false,sig*.23)
    var front:=Vector3(sig*.975,2.57,-5.25)
    plate(front,1.753,"‹  ЛИНИЯ А" if i==0 else "ЛИНИЯ Б  ›",0.,colour,.0048)
    for z in [-5.54,-11.16]:
        piece(Vector3(sig*1.968,2.78,z),Vector3(.108,3.12,.132),seal)
        piece(Vector3(sig*1.968,2.14,z),Vector3(.114,.31,.14),coat)
    for j in 3:
        var post_z:float=-5.574-float(j)*2.86
        # Keep the service cutout and its identification plate clear of uprights.
        if j!=1:
            if not (induction_wing and i!=required and j==2):
                piece(Vector3(sig*5.065,2.80,post_z),Vector3(.136,3.2,.113),zinc)
        else:
            for offset in [-1.13,1.13]:
                piece(Vector3(sig*5.065,2.80,PANEL_Z+offset),Vector3(.136,3.2,.113),zinc)
                piece(Vector3(sig*5.065,4.21,PANEL_Z+offset*.5),Vector3(.136,.166,1.13),zinc)
        piece(Vector3(sig*3.526,4.243,post_z),Vector3(3.14,.166,.119),zinc)
    _locker(Vector3(sig*4.62,0.,-1.645),-sig*PI*.5)
    if not reserve_wing or i!=required:_locker(Vector3(sig*4.60,0.,-13.53),-sig*PI*.5)
    var spot:=Vector3(sig*3.71,TOP-.36,PANEL_Z)
    lightbar(spot.x,PANEL_Z,colour.lightened(.55),Vector3(sig*4.82,2.18,PANEL_Z),2.64)
    for j in 2:
        var box:=mount(CABLING,Vector3(sig*2.025,2.13,-6.96-j*2.25),sig*PI*.5)
        var span:=bounds(box)
        if span.size.y>.98 or span.size.x>.457 or span.size.z>1.04:
            box.visible=false
            box.queue_free()
        else:
            var edge:=span.position.x if i==1 else span.end.x
            box.position.x+=sig*1.992-edge

func set_relay(index:int,online:bool)->void:
    var l:=lamps[index]
    l.emission=Color("#a2d99a") if online else Color("#8b5630")
    l.albedo_color=l.emission
    l.emission_energy_multiplier=.87 if online else .12
    var anim:=create_tween()
    anim.tween_property(handles[index],"rotation:z",.38 if online else -.24,.19)

func _goal()->void:
    var machine:=mount(MACHINE,Vector3(-1.18,1.20,-16.61))
    var machine_box:=bounds(machine)
    print("SHIFT machine ",machine_box)
    body(machine_box.get_center(),machine_box.size)
    mount(UPPER,Vector3(-.833,3.368,-16.821))
    var door:=mount(THROAT,Vector3(0.,1.2,-22.34))
    var seal_code:=load("res://lesson_airlock_visual.gd") as Script
    seal_code.call("attach_seal",door)
    var code:=load("res://lesson_power.gd") as Script
    power=code.new()
    add_child(power)
    power.call("prepare",door,machine)
    body(Vector3(2.096,2.45,-17.37),Vector3(.218,.713,.53))
    piece(Vector3(-.53,BASE+.007,-16.8),Vector3(.046,.009,2.885),safety)
    for sign in [-1.,1.]:
        piece(Vector3(sign*1.441,2.765,-22.405),Vector3(.451,3.13,.245),wall)
        body(Vector3(sign*1.249,2.765,-22.34),Vector3(.85,3.13,.25))
        piece(Vector3(sign*.72,BASE+.007,-20.75),Vector3(.045,.009,2.62),safety)
    piece(Vector3(0.,3.954,-22.42),Vector3(2.51,.91,.25),wall,true)
    piece(Vector3(0.,BASE+.009,-22.78),Vector3(1.68,.016,.085),safety)
    lightbar(-.36,-16.46,Color("#c7dcd7"),Vector3(.11,1.62,-17.24),2.44)
    lightbar(.10,-20.78,Color("#e4c88e"),Vector3(.1,1.78,-22.03),2.14)
    lightbar(-.08,-24.62,Color("#a3c2bd"),Vector3(.1,1.4,-24.76),1.93)
    bulkhead(0.,-26.54,3.55,.24)
    plate(Vector3(.0,2.7,-26.382),1.74,"К ХАБУ",0.,B_COLOR)
    plate(Vector3(.0,3.828,-22.256),1.42,"ШЛЮЗ",0.,A_COLOR)
    plate(Vector3(2.137,3.137,-16.241),1.34,"ПИТАНИЕ",-PI*.5,B_COLOR)

func build(requirement:int,head:Font)->void:
    required=requirement
    font=head
    wall=_surface(0,"Wall_A","Wall_B")
    slab=_surface(1,"Floor_A","Floor_B")
    crown=_surface(2,"Ceiling","Ceiling")
    charcoal=_coat(Color("#252928"),.46)
    zinc=_coat(Color("#555c57"),.41)
    seal=_coat(Color("#353d39"),.29)
    safety=_coat(Color("#ae8447"),.09,.08)
    ceramic=_coat(Color("#aaa693"),.15)
    globe=_coat(Color("#e9e0bf"),.045,.92)
    segment(-5.25,5.25,-14.40,.60)
    segment(-2.27,2.27,-19.09,-14.40)
    segment(-1.67,1.67,-26.54,-19.09)
    bulkhead(0.,.60,10.72,.22)
    if crossover:bridge()
    else:bulkhead(0.,-8.34,3.98,6.10)
    for side in [-1.,1.]:
        if not reserve_wing or ((side>0.)!=(required==1) and not induction_wing):bulkhead(5.25*side,-6.90,.22,15.00)
        bulkhead(2.27*side,-16.735,.22,4.79)
        bulkhead(1.67*side,-22.805,.22,7.53)
        piece(Vector3(side*1.58,BASE+.007,-12.28),Vector3(2.86,.009,.058),safety)
        piece(Vector3(side*.61,BASE+.007,-13.33),Vector3(.053,.009,1.79),safety)
    opening(-14.38,.40,1.65,5.25)
    opening(-19.08,.0,1.78,2.27)
    plate(Vector3(.394,3.895,-14.234),2.006,"ГЕНЕРАТОРНАЯ",0.,B_COLOR)
    plate(Vector3(.0,3.865,-18.945),1.86,"К ШЛЮЗУ",0.,A_COLOR)
    # Local luminaires and handrails match the actual U around the utility core.
    lightbar(-.16,-3.09,Color("#e1d2b9"),Vector3(0.,2.03,-4.82),2.35)
    lightbar(.23,-12.605,Color("#c4d8d6"),Vector3(.23,1.68,-13.264),2.46)
    circuit(0)
    circuit(1)
    _goal()
