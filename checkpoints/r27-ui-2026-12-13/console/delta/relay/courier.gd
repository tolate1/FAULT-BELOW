extends Node3D
## Optional courier contract: an archive may be deposited instead of taking
## its code immediately. The next trip alone has the side passage and locker.
## Changes are provisional until the existing extraction signal fires.
const MAIL:=Vector3(-1.554,2.462,-20.232)
const LOCKER:=Vector3(17.772,2.449,-4.023)
const DUR:=.62
const BASE:=1.195
const TEAL:=Color("#86dfc8")
const WARM:=Color("#f6bd62")
var shift
var bay
var side:=1.
var due:=false
var sealed:=false
var picked:=false
var target:=Vector3.ZERO
var receiver:=Vector3.ZERO
var lock_lamp:StandardMaterial3D
var mail_lamp:StandardMaterial3D
var mailbox:MeshInstance3D
var latch:MeshInstance3D
var held:=0.
var holding:=false
var notes:AudioStreamPlayer3D
var deposits:=0
var returns:=0
var claims:=0

func install(host:Node,is_due:bool)->void:
    shift=host
    bay=shift.room
    side=1. if shift.required==1 else -1.
    due=is_due and shift.guard!=null
    receiver=MAIL+Vector3.RIGHT*.219
    mailbox=_cabinet(MAIL,PI*.5,WARM)
    bay.plate(MAIL+Vector3(.046,.694,0.),1.58,"В ТАЙНИК",PI*.5,WARM,.0044)
    bay.piece(Vector3(-1.54,1.761,MAIL.z),Vector3(.055,.84,.067),bay.charcoal)
    bay.piece(Vector3(-1.54,3.77,MAIL.z),Vector3(.055,.973,.067),bay.seal)
    bay.piece(Vector3(-1.135,BASE+.008,MAIL.z),Vector3(.704,.01,.067),bay._coat(WARM,.08,.06))
    if due:_extension()
    notes=AudioStreamPlayer3D.new()
    add_child(notes)
    notes.stream=shift._switch_sample()
    notes.max_distance=5.
    notes.unit_size=1.35
    notes.volume_db=-12.
    print("DISPATCH due=",due," side=",side," mail=",receiver," locker=",target)

# Local nameplates sit on the two measured plaque faces of these instances.
# No edits to imported materials, shared cabinet files, power panels or hub.
func _tag(where:Vector3,yaw:float,upper:bool,tint:Color,copy:String)->void:
    var frame:=Basis(Vector3.UP,yaw)
    var dimensions:=Vector3(.420,.094,.0023) if upper else Vector3(.358,.052,.0023)
    var face:=where+frame*Vector3(0.,.139 if upper else -.181,.21829 if upper else .21728)
    var plate:MeshInstance3D=bay.piece(face,dimensions,bay.seal,false,yaw)
    plate.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var ink:=Label3D.new()
    ink.position=face+frame*Vector3(.002,0.,.00162)
    ink.rotation.y=yaw
    ink.font=bay.font
    ink.font_size=48
    ink.pixel_size=.00111 if upper else .000702
    ink.outline_size=0
    ink.modulate=tint
    ink.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    ink.text=copy
    add_child(ink)
    if upper:
        for scale0 in [-1.,1.]:
            var corner:Vector3=face+frame*Vector3(.19*scale0,0.,.001346)
            bay.piece(corner,Vector3(.006,.058,.0008),bay._coat(tint,.05,.29),false,yaw)

func _cabinet(where:Vector3,yaw:float,tint:Color)->MeshInstance3D:
    var model:Node3D=bay.mount(bay.CABINET,where,yaw)
    var knob:=model.find_child("CabinetLever",true,false) as MeshInstance3D
    var bulb:=model.find_child("CabinetLens",true,false) as MeshInstance3D
    knob.rotation.z=-.24
    var coating:StandardMaterial3D=bay._coat(tint,.09,.48)
    bulb.material_override=coating
    if where==MAIL:mail_lamp=coating
    else:lock_lamp=coating
    _tag(where,yaw,true,tint,"ПРИЁМ ЗАПИСИ" if where==MAIL else "ТАЙНИК")
    _tag(where,yaw,false,tint,"ПРИЁМ 01" if where==MAIL else "ВЫДАЧА 02")
    var rect:AABB=bay.bounds(model)
    bay.body(rect.get_center(),rect.size)
    print("DISPATCH fixture ",rect)
    return knob

func _extension()->void:
    var x:=side
    # A continuous L off the far turn. Full-height walls on all four free
    # edges, no trigger warp; floor and roof share the existing datum.
    bay.segment(minf(14.12*x,18.944*x),maxf(14.12*x,18.944*x),-9.72,-7.345)
    bay.segment(minf(16.60*x,18.944*x),maxf(16.60*x,18.944*x),-7.345,-3.895)
    bay.bulkhead(16.532*x,-9.72,5.044,.22)
    bay.bulkhead(15.36*x,-7.345,2.70,.22)
    bay.bulkhead(16.60*x,-5.62,.22,3.67)
    bay.bulkhead(18.944*x,-6.8075,.22,6.045)
    bay.bulkhead(17.772*x,-3.895,2.564,.22)
    var tint=bay._coat(TEAL,.11,.125)
    for z in [-7.66,-9.39]:
        bay.piece(Vector3(x*14.12,2.31,z),Vector3(.326,2.26,.09),bay.seal,true)
        bay.piece(Vector3(x*14.12,2.25,z),Vector3(.360,.285,.113),tint)
    for z in [-9.522,-7.536]:
        bay.piece(Vector3(15.716*x,2.797,z),Vector3(.103,3.20,.121),bay.zinc)
    for x0 in [16.798,18.748]:
        bay.piece(Vector3(x0*x,2.797,-6.26),Vector3(.118,3.20,.113),bay.zinc)
        bay.piece(Vector3(x0*x,2.192,-6.26),Vector3(.129,.33,.12),tint)
    for y in [2.24,2.398,2.556]:
        bay.piece(Vector3(16.43*x,y,-9.576),Vector3(4.69,.061,.05),bay.zinc)
        bay.piece(Vector3(18.797*x,y,-6.834),Vector3(.064,.061,5.66),bay.zinc)
    bay.piece(Vector3(15.24*x,BASE+.01,-8.53),Vector3(5.04,.008,.065),tint)
    bay.piece(Vector3(17.772*x,BASE+.01,-6.345),Vector3(.066,.008,4.425),tint)
    bay.piece(Vector3(17.772*x,BASE+.01,-4.44),Vector3(1.278,.008,.063),tint)
    bay.plate(Vector3(18.784*x,2.834,-8.384),1.747,"ТАЙНИК   ›" if x>0. else "‹   ТАЙНИК",-x*PI*.5,TEAL,.0045)
    bay.plate(Vector3(14.297*x,3.839,-8.53),1.568,"К ЩИТУ",x*PI*.5,WARM,.004)
    bay.plate(Vector3(17.772*x,3.18,-4.064),1.94,"ТАЙНИК   +2",PI,TEAL,.0045)
    bay.lightbar(15.592*x,-8.566,Color("#bacfd9"),Vector3(16.678*x,2.25,-8.69),2.03)
    bay.lightbar(17.771*x,-5.763,Color("#f1ddaa"),Vector3(17.772*x,2.22,-4.15),2.17)
    var home:=Vector3(LOCKER.x*x,LOCKER.y,LOCKER.z)
    target=home-Vector3.BACK*.228
    latch=_cabinet(home,PI,TEAL)
    bay.piece(Vector3(home.x,3.766,-4.034),Vector3(.057,.94,.07),bay.seal)
    bay.piece(Vector3(home.x,1.716,-4.034),Vector3(.065,.806,.07),bay.seal)
    for offset in [-.727,.727]:
        bay._locker(Vector3(home.x+offset,0.,-4.769),-signf(offset)*PI*.5)

func _notice(what:String)->void:
    shift._ping(what,1.86)

func _ring(at:Vector3,knob:MeshInstance3D,on:bool)->void:
    notes.position=at
    notes.pitch_scale=1.26 if on else .79
    notes.play()
    create_tween().tween_property(knob,"rotation:z",.36 if on else -.24,.14)

func _port(p:Vector3,look:Vector3)->int:
    if not shift.actor.is_on_floor() or absf(shift.eye.global_basis.z.y)>.79:return 0
    if p.x> -1.61 and p.x< -.16 and absf(p.z-receiver.z)<.655 and look.x<-.68:return 1
    if due and absf(p.x-target.x)<.517 and p.z< -4.185 and p.z> -5.515 and look.z>.68:return 2
    return 0

func can_bank()->bool:
    return shift.power.powered and shift.cache_active and shift.remaining>0.

func interact(p:Vector3,look:Vector3)->bool:
    var at:=_port(p,look)
    if at==0:return false
    if at==2:
        if picked:
            _notice("Тайник пуст · +2 на выходе")
        elif not shift.connected:
            _notice("Включи линию")
        else:
            picked=true
            claims+=1
            lock_lamp.emission_energy_multiplier=.028
            lock_lamp.albedo_color=Color("#3b5149")
            _ring(target,latch,true)
            _notice("Тайник взят · +2 на выходе")
            print("DISPATCH CLAIM ",p," provisional")
        return true
    if can_bank():
        holding=true
        held=0.
        shift.note_left=0.
    else:_notice("Нужны запись и питание")
    return true

func cancel_hold()->void:
    holding=false
    held=0.

func _notification(what:int)->void:
    if what==NOTIFICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT:cancel_hold()

func tick(dt:float,p:Vector3,look:Vector3)->void:
    if not holding:return
    if not can_bank() or _port(p,look)!=1 or not Input.is_physical_key_pressed(KEY_E):
        cancel_hold()
        return
    held+=dt
    if held<DUR:return
    cancel_hold()
    sealed=not sealed
    _ring(receiver,mailbox,sealed)
    mail_lamp.emission=TEAL if sealed else WARM
    mail_lamp.albedo_color=mail_lamp.emission
    if sealed:
        deposits+=1
        # The undo command belongs to the receiver. hint() supplies it only while facing the port.
        shift.note_left=0.
    else:
        returns+=1
        _notice("Запись у тебя · К шлюзу")
    print("DISPATCH BANK ",sealed," at ",p," left ",shift.remaining)
    
func hint(p:Vector3,look:Vector3)->String:
    var port:=_port(p,look)
    if holding:
        var prefix:="Возврат записи" if sealed else "В тайник"
        return prefix+" · Держи E: %d %%"%(floori(held/DUR*10.)*10)
    if port==1:
        if not can_bank():return "Нужны запись и питание"
        if sealed:return "Удерживай E · Вернуть запись"
        return "Выход +1 сейчас · Удерживай E: +2 через обход в следующей смене"
    if port==2:return "Тайник уже пуст" if picked else "E   •   Забрать тайник · +2 на выходе"
    if due and not picked and shift.connected and p.x*side>11.77 and p.x*side<13.63 and p.z> -9.36:
        return "Бирюзовая линия · Тайник +2"
    if due and not picked and shift.connected and p.x*side>13.57:
        return "Тайник +2 за поворотом"
    if due and picked and p.x*side>13.57:
        return "Обратно по бирюзовой линии"
    if can_bank() and p.z< -18.615 and p.z> -20.685:
        if sealed:return "Запись сдана · К шлюзу"
        return "Приёмник слева: +2 в следующей смене"
    return ""
