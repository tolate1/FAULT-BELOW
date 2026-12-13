extends Node3D
## A self-contained service trip. A required isolator and the original live
## generator/airlock controller enforce progression. An optional buffer starts
## a timed recovery window; the H03 buffer extends it. It cannot block the direct route.
const STRIDE:=preload("res://relay/hub_stride.gd")
const ROOM := preload("res://relay/passage.gd")
const RESERVE := preload("res://relay/interlock.gd")
const COURIER:=preload("res://relay/courier.gd")
var bank
const TRAFFIC:=preload("res://relay/traffic.gd")
var radar
const CONTRACT:=preload("res://relay/signal_run.gd")
var contract
const TRACK:=preload("res://relay/induction.gd")
var channel
var record_limit:=26
var guard
var code_plate:Label
const GOLD := Color("#cb8658")
const MINT := Color("#8caa97")
@onready var actor:CharacterBody3D=$Player
@onready var eye:Camera3D=$Player/Camera
@onready var relay:Node=get_node("/root/StationRelay")
var room:Node3D
var power:Node3D
var required:=0
var connected:=false
var cache_active:=false
var remaining:=0.
var escaped:=false
var settled:=false
var extracted_backup:=false
var shift_number:=1
var underpass:=false
var objective:Label
var brief:Label
var timer:Label
var headlamp:SpotLight3D
var action_note:=""
var note_left:=0.
var layer:CanvasLayer
var voice:AudioStreamPlayer3D
var switch_count:=0
var prompted:=""
var prompt_times:=0

func _ready()->void:
    record_limit=relay.get("earnings").seconds()
    shift_number=int(relay.get("service_runs"))+1
    required=(shift_number-1)%2
    # Environment is local to this scene. The H03 world is not carried over.
    var world:=WorldEnvironment.new()
    var env:=Environment.new()
    env.background_mode=Environment.BG_COLOR
    env.background_color=Color("#131817")
    env.ambient_light_source=Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color=Color(.53,.59,.56)
    env.ambient_light_energy=.235
    env.tonemap_mode=Environment.TONE_MAPPER_FILMIC
    world.environment=env
    add_child(world)
    room=ROOM.new()
    room.name="DistributionLoop"
    add_child(room)
    room.set("reserve_wing",shift_number>1)
    var assignment:int=relay.get("earnings").step
    var extra:bool=shift_number>1 and assignment in [0,4] and not relay.get("earnings").blocked
    # Keep shift 1, the first jump lesson in shift 2, and the three story
    # contracts intact. There is no new save flag or change to the ledger.
    underpass=extra and shift_number>=3
    if underpass:
        actor.set_script(STRIDE)
        actor.call("bind_hub")
    room.set("crossover",underpass)
    room.set("induction_wing",extra)
    room.call("build",required,relay.get("bold"))
    if shift_number>1:
        guard=RESERVE.new()
        guard.name="Reserve"
        add_child(guard)
        guard.install(room,required,relay.get("service_codes"),relay.get("service_due"))
    power=room.get("power") as Node3D
    power.connect("finished",_extract)
    power.connect("power_ready",_power_ready)
    voice=AudioStreamPlayer3D.new()
    add_child(voice)
    voice.stream=_switch_sample()
    voice.unit_size=1.34
    voice.max_distance=5.15
    voice.volume_db=-10.
    headlamp=SpotLight3D.new()
    eye.add_child(headlamp)
    headlamp.position=Vector3.ZERO
    headlamp.light_color=Color("#f7edd7")
    headlamp.spot_range=10.4
    headlamp.spot_angle=30.
    headlamp.light_energy=.49
    headlamp.shadow_enabled=true
    headlamp.shadow_bias=.022
    headlamp.shadow_normal_bias=.289
    headlamp.visible=false
    layer=CanvasLayer.new()
    layer.layer=18
    add_child(layer)
    brief=card(19,18,19,Color("#e6e1d5"),1)
    objective=card(0,0,19,Color("#e6e1d5"),2)
    timer=card(19,59,16,Color("#c6beb0"),0)
    timer.hide()
    if guard!=null:
        code_plate=card(0,0,16,MINT,0)
        code_plate.set_anchors_preset(Control.PRESET_TOP_RIGHT)
        code_plate.offset_top=18.
        code_plate.offset_bottom=55.
        code_plate.offset_right=-19.
        code_plate.grow_horizontal=Control.GROW_DIRECTION_BEGIN
    bank=COURIER.new()
    add_child(bank)
    bank.install(self,relay.get("service_due"))
    if extra:
        channel=TRACK.new()
        channel.name="Induction"
        add_child(channel)
        channel.configure(self)
    if assignment>=1 and assignment<=3 and not relay.get("earnings").blocked:
        contract=CONTRACT.new()
        contract.name="SignalContract"
        add_child(contract)
        contract.configure(self)
    radar=TRAFFIC.new()
    layer.add_child(radar)
    radar.setup(self)
    _labels()
    print("SHIFT READY ",shift_number," circuit=",required," stock generator and airlock online")

func card(x:float,y:float,px:int,colour:Color,kind:int)->Label:
    var note:=Label.new()
    note.mouse_filter=Control.MOUSE_FILTER_IGNORE
    note.add_theme_font_override("font",relay.get("book"))
    note.add_theme_font_size_override("font_size",px)
    note.add_theme_color_override("font_color",colour)
    var style:=StyleBoxFlat.new()
    style.bg_color=Color("#151817e8")
    style.border_width_left=3 if kind==1 else 0
    style.border_color=GOLD
    style.content_margin_left=12
    style.content_margin_right=12
    style.content_margin_top=4
    style.content_margin_bottom=5
    note.add_theme_stylebox_override("normal",style)
    layer.add_child(note)
    note.position=Vector2(x,y)
    if kind==2:
        note.grow_horizontal=Control.GROW_DIRECTION_BOTH
        note.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
        note.offset_bottom=-40
        note.offset_top=-82
        note.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
        note.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    return note

func _switch_sample()->AudioStreamWAV:
    var w:=AudioStreamWAV.new()
    w.format=AudioStreamWAV.FORMAT_16_BITS
    w.mix_rate=22050
    var pcm:=PackedByteArray()
    pcm.resize(14000)
    for i in 7000:
        var t:=i/22050.
        var a:=.45*exp(-73.*t)*(sin(t*1623.)+.7*sin(t*5164.))
        if t>.094:a+=.27*exp(-24.*(t-.094))*(sin(t*512.)+.6*sin(t*1387.))
        pcm.encode_s16(2*i,roundi(a*28431.))
    w.data=pcm
    return w

func _side(i:int)->String:return "А" if i==0 else "Б"
func _front()->Vector3:
    var d:=-eye.global_basis.z
    return Vector3(d.x,0,d.z).normalized()
func _near_panel()->int:
    if not actor.is_on_floor():return -1
    var pins:Array=room.get("relays")
    for i in 2:
        var panel:Vector3=pins[i]
        var diff:=Vector3(panel.x-actor.position.x,0.,panel.z-actor.position.z)
        if diff.length()>1.33 or absf(diff.z)>.85:continue
        if _front().dot(diff.normalized())>.55 and absf(eye.global_basis.z.y)<.84:return i
    return -1
func _ping(text:String,duration:=1.84)->void:
    note_left=duration
    action_note=text
func _chirp(i:int)->void:
    voice.position=room.get("relays")[i]
    voice.play()
func _interact()->void:
    var i:=_near_panel()
    if contract!=null and contract.intercept(i):return
    if i==required:
        if connected:return
        connected=true
        switch_count+=1
        room.call("set_relay",i,true)
        _chirp(i)
        _ping("Линия "+_side(i)+" включена")
        print("SHIFT ISOLATOR ",i," ",actor.position)
        return
    if i!=-1:
        if not connected:
            _ping("Включи линию "+_side(required))
        elif not cache_active:
            cache_active=true
            remaining=float(record_limit)
            room.call("set_relay",i,true)
            _chirp(i)
            _ping("Вынеси запись за %d с"%record_limit)
            if channel!=null:_ping("Выход: +1 код · Два чистых прыжка: +2",2.24)
            print("SHIFT RECORD ",i," ",actor.position)
        return
    if guard!=null and actor.is_on_floor():
        var ack:String=guard.interact(actor.position,_front(),connected)
        if not ack.is_empty():
            if ack=="hold" or guard.started:note_left=0.
            else:_ping(ack)
            return
    if bank.interact(actor.position,_front()):return
    var msg:String=power.call("hint",actor.position,_front())
    if msg.is_empty():return
    if not connected:
        _ping("Нет питания · Линия "+_side(required))
        return
    if guard!=null and not guard.open:
        _ping("Открой резервную решётку")
        return
    power.call("use",actor.position,_front())

func used_code()->bool:
    return guard!=null and guard.spent

func _power_ready()->void:
    if bank.can_bank():
        _ping("Выход: +1 сейчас · Приёмник: +2 в следующей смене",1.23)
    else:_ping("Генератор запущен")
    print("SHIFT POWER ",actor.position)
func _extract()->void:
    if escaped or not connected or not power.get("opened") or not power.get("powered"):return
    if actor.position.z> -22.65 or absf(actor.position.x)>.71:return
    extracted_backup=cache_active and remaining>0.
    escaped=true
    actor.set_physics_process(false)
    layer.hide()
    print("SHIFT EXTRACT ",actor.position," logs=",extracted_backup," gates=",power.get("finish_count"))

func _unhandled_input(ev:InputEvent)->void:
    if escaped or relay.get("changing") or relay.get("current_page")!="play":return
    if ev is InputEventKey and ev.pressed and not ev.echo and Input.mouse_mode==Input.MOUSE_MODE_CAPTURED:
        if ev.physical_keycode==KEY_E:
            _interact()
            get_viewport().set_input_as_handled()
        elif (ev.physical_keycode==KEY_M or ev.keycode==KEY_M) and not ev.is_command_or_control_pressed() and not ev.alt_pressed:
            radar.flip()
            get_viewport().set_input_as_handled()
        elif ev.physical_keycode==KEY_F:
            headlamp.visible=not headlamp.visible
            get_viewport().set_input_as_handled()

func _physics_process(dt:float)->void:
    if escaped or relay.get("changing"):return
    if guard!=null:guard.tick(dt,actor.position,_front(),connected and actor.is_on_floor() and absf(eye.global_basis.z.y)<.84)
    if cache_active and remaining>0. and not bank.sealed:
        remaining=maxf(0.,remaining-dt)
        if remaining<=0.:
            room.call("set_relay",1-required,false)
            _ping("Запись потеряна",2.48)
    bank.tick(dt,actor.position,_front())
    if channel!=null:channel.tick(dt)
    if contract!=null:contract.tick(dt)
    power.call("advance",dt,actor.position)
func _process(dt:float)->void:
    if escaped:return
    note_left=maxf(0.,note_left-dt)
    _labels()

func _labels()->void:
    var status:="Включи линию "+_side(required)
    if connected:status="Запусти генератор"
    if connected and guard!=null and not guard.open:status="Включи резерв "+guard.side_name()
    if power.get("powered"):status="Открой шлюз"
    if power.get("opened"):status="Выйди в хаб"
    if contract!=null:
        contract.refresh()
        var lead:String=contract.reply_goal()
        if lead=="locker":status="Забери ответ из тайника"
        elif lead=="answer":status="Расшифруй ответ у щита"
        if contract.need_relay():status="Вернись к линии "+_side(required)
    var top:="Смена %02d   ·   "%shift_number+status
    if guard!=null:
        var available:int=guard.stock
        var value:="Коды: "+str(available)
        if guard.spent:value+="   ·   −1 на выходе"
        if code_plate.text!=value:
            code_plate.text=value
            code_plate.offset_left=-19.-code_plate.get_combined_minimum_size().x
            code_plate.offset_right=-19.
    if top!=brief.text:
        brief.text=top
        brief.reset_size()
    var prompt:=_hint()
    if note_left>0. and not (bank.can_bank() and bank._port(actor.position,_front())==1):
        # At the live gate, show its actual E action instead of a fading notice.
        if not power.get("powered") or String(power.call("hint",actor.position,_front())).is_empty():
            prompt=action_note
    if contract!=null:
        var local:String=contract.local_hint(_near_panel())
        if not local.is_empty():prompt=local
    if prompted!=prompt:
        prompted=prompt
        prompt_times+=1
        objective.text=prompt
        objective.reset_size()
        var side:=objective.get_combined_minimum_size().x*.5
        objective.offset_left=-side
        objective.offset_right=side
    objective.visible=not prompt.is_empty()
    var sub:=""
    if connected and not cache_active and not power.get("powered"):
        sub="Запись: линия "+_side(1-required)+" · %d с"%record_limit
    if bank.due and not cache_active:
        if bank.picked:sub="Тайник взят · +2 на выходе"
        elif not power.get("powered"):sub="Тайник: +2 · Выход без тайника: +1"
        else:sub="Выход без тайника: +1"
    if cache_active:
        sub="Запись · %02d с"%ceili(maxf(0.,remaining-.00001)) if remaining>0. else "Запись потеряна"
        if bank.sealed:sub="Запись сдана · Тайник в следующей смене"
        if channel!=null and remaining>0.:
            if channel.eligible():sub+="   •   Прыжки +1 на выходе"
            elif channel.failed:sub+="   •   Без надбавки"
            elif channel.seeking():sub+="   •   Прыжки %d/2"%channel.next_band
        if timer.text!=sub:timer.add_theme_color_override("font_color",GOLD if remaining<7. and not bank.sealed else MINT)
    timer.visible=not sub.is_empty()
    if timer.text!=sub:
        timer.text=sub
        timer.reset_size()

func offers_crossover()->bool:return underpass

func _cross_hint()->String:
    if not underpass:return ""
    var pos:=actor.position
    if absf(pos.z-room.PANEL_Z)>.67 or absf(pos.x)>4.5:return ""
    var gap:=absf(pos.x)
    # At x=0.45 a standing player is still *in front* of the beam. Never
    # tell them to release before the body has actually moved under it.
    if gap<.39 and eye.position.y<1.01:
        return "Отпусти Ctrl и продолжай"
    if pos.x*_front().x>-.48*gap:
        if connected and not cache_active and gap<2.95 and (pos.x>0.)!=(required==1):
            return "Запись у щита впереди" if pos.x*_front().x>.72*gap else ""
        return ""
    if gap<1.87:
        if eye.position.y<1.01:return "Держи Ctrl до середины прохода"
        return "Удерживай Ctrl под балкой"
    if connected and not cache_active and (pos.x>0.)==(required==1):
        return "К записи: Ctrl под балкой или в обход"
    return "Переход · Ctrl под балкой"

func _hint()->String:
    var slot:=_near_panel()
    if slot==required:
        return "Линия "+_side(slot)+" включена" if connected else "E   •   Включить линию "+_side(slot)
    if slot!=-1:
        if not connected:return "Нужна линия "+_side(required)+" в другой галерее"
        if not cache_active:return "E   •   Забрать запись · %d с"%record_limit
    if underpass:
        var cross_hint:=_cross_hint()
        if not cross_hint.is_empty():return cross_hint
    if channel!=null:
        var special_lane:String=channel.hint()
        if not special_lane.is_empty():return special_lane
    var special:String=bank.hint(actor.position,_front())
    if not special.is_empty():return special
    if contract!=null and contract.guide_decode():return "Удерживай E у щита резерва"
    if guard!=null and connected:
        var guide:String=guard.label(actor.position,_front())
        if not guide.is_empty():return guide
    var local:String=power.call("hint",actor.position,_front())
    if not local.is_empty():
        if not connected:return "Нет питания · Линия "+_side(required)
        return local
    var p:=actor.position
    if not connected:
        if p.z< -11.4:return "К рубильнику в боковой галерее"
        if p.z> -5.55:
            if _front().z>-.57:return "К щиту в галерее "+_side(required)
            return ("Налево, в галерею А" if required==0 else "Направо, в галерею Б")
        if absf(p.z+8.265)<1.24:return "Рубильник на внешней стене"
        return "Найди щит с маркировкой "+_side(required)
    if not power.get("powered"):
        if p.z> -11.4:return "Обойди шахту к генератору"
        if p.z> -14.7:return "К генератору через центр"
        if p.z< -19.1:return "Генератор в соседней комнате"
        return "Рубильник у таблички «Питание»"
    if contract!=null:
        if contract.need_relay():return "Обойди шахту к первой линии"
    if power.get("opened"):return "Пройди через шлюз"
    if p.z> -19.1:return "Шлюз за генераторной"
    return "Пульт справа от шлюза"
