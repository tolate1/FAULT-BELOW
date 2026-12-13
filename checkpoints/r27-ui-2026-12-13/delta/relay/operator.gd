extends CanvasLayer
## New purpose for the existing H03 operator. The model is read-only.
## Holding E here is the sole way to join. The regular door is independent.
const MINT:=Color("#8caa97")
const GOLD:=Color("#cb8658")
const INK:=Color("#e6e1d5")
const MUTED:=Color("#c6beb0")
const EDGE:=Color("#51483c")
const DARK:=Color("#151817f0")
const TITLES:=["ВЫЗОВ СНИЗУ","01 · ОТПРАВЬ ЗАПИСЬ","02 · ПРИМИ ОТВЕТ","03 · ПЕРЕДАЙ СИГНАЛ","СВЯЗЬ ВОССТАНОВЛЕНА"]
const BODY1:=["Снизу повторяют наш позывной.","Включи линию. Забери запись","Забери ответ из тайника.","После пуска генератора нажми E","«Видим ваш маяк. Все семеро здесь."]
const BODY2:=["3 этапа · Награда: 2 кода","у другого щита. После пуска","Подними решётки. Удерживай E","ещё раз. За 22 с передай сигнал","Вывели смену по вашему сигналу."]
const BODY3:=["Принятие по желанию","сдай запись слева от шлюза.","у щита резерва. Мимо: этап 1.","с первой линии и выйди.","Спасибо, что не выключили эфир»."]
var relay:Node
var link:Node
var counter:Node
var actor:CharacterBody3D
var eye:Camera3D
var marker:Marker3D
var earnings
var ready_now:=false
var pane:Control
var title:Label
var desc:Array[Label]=[]
var hint:Label
var bar:ColorRect
var banner:Label
var held:=false
var progress:=0.
var denied:=false
var receipt:=""
var display_time:=0.
var was_maxed:=false
var visible_id:=""

func _ready()->void:
    layer=26
    process_mode=PROCESS_MODE_ALWAYS

func configure(station:Node,hud:Node,cash:Node,news:String)->void:
    relay=station
    link=hud
    counter=cash
    if not hud.get("armed") or not cash.get("ready_now"):return
    actor=hud.get("actor") as CharacterBody3D
    eye=hud.get("camera") as Camera3D
    var shell:=get_parent().get_node_or_null("Shell")
    if not actor or not eye or not shell:return
    marker=shell.get("markers").get("agent") as Marker3D
    var machine:=shell.get("shell_assets").get("agent") as Node3D
    if not marker or not machine or not machine.is_visible_in_tree():return
    if marker.global_position.distance_to(Vector3(3.569321,0.,-4.522123))>.025:return
    if machine.global_position.distance_to(marker.global_position+Vector3(.46,.70,-.46))>.025:return
    earnings=station.get("earnings")
    receipt=news
    was_maxed=earnings.maxed()
    if was_maxed:display_time=10. if news=="final" else 7.
    banner=cash.call("words",self,Vector2(20,108),Vector2.ZERO,16,GOLD)
    var style:=StyleBoxFlat.new()
    style.bg_color=DARK
    style.border_color=GOLD
    style.border_width_left=3
    style.content_margin_left=13
    style.content_margin_right=14
    style.content_margin_top=6
    style.content_margin_bottom=7
    banner.add_theme_stylebox_override("normal",style)
    banner.hide()
    pane=Control.new()
    pane.mouse_filter=Control.MOUSE_FILTER_IGNORE
    pane.position=Vector2(20,109)
    pane.size=Vector2(343,227)
    add_child(pane)
    pane.hide()
    cash.call("rectangle",pane,Vector2.ZERO,pane.size,DARK)
    cash.call("rectangle",pane,Vector2.ZERO,Vector2(3,227),MINT)
    var a:Label=cash.call("words",pane,Vector2(17,10),Vector2(307,24),16,MINT,true)
    a.text="ПОСЛЕДНИЙ СИГНАЛ"
    cash.call("rectangle",pane,Vector2(17,41),Vector2(308,1),EDGE)
    title=cash.call("words",pane,Vector2(17,45),Vector2(308,37),23,INK,true)
    for i in 3:
        desc.append(cash.call("words",pane,Vector2(17,83+i*24),Vector2(311,24),16,MUTED))
    cash.call("rectangle",pane,Vector2(17,171),Vector2(308,4),EDGE)
    bar=cash.call("rectangle",pane,Vector2(17,171),Vector2(0,4),GOLD)
    hint=cash.call("words",pane,Vector2(17,184),Vector2(310,29),17,GOLD,true)
    ready_now=true

func in_range()->bool:
    if not ready_now or not is_instance_valid(marker) or not is_instance_valid(eye):return false
    if relay.get("changing") or relay.get("current_page")!="play" or get_tree().paused:return false
    if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED or not actor.is_on_floor():return false
    var d:=marker.global_position-actor.global_position
    var approach:=-marker.global_basis.z
    var depth:=d.dot(approach)
    if depth<-.12 or depth>2.08 or absf(d.dot(marker.global_basis.x))>1.05 or absf(d.y)>.16:return false
    var view:=-eye.global_basis.z
    if view.y>.61 or view.y<-.87 or view.dot(approach)<.44:return false
    var to_console:=d+approach*.46
    return Vector2(view.x,view.z).normalized().dot(Vector2(to_console.x,to_console.z).normalized())>.72

func reset()->void:
    progress=0.
    held=false

func _notification(what:int)->void:
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:reset()

func _input(event:InputEvent)->void:
    if not ready_now or not event is InputEventKey or event.physical_keycode!=KEY_E or event.echo:return
    if not event.pressed:
        reset()
        return
    if not in_range() or held or earnings.step!=0 or not earnings.maxed() or earnings.blocked:return
    get_viewport().set_input_as_handled()
    denied=false
    held=true

func _process(dt:float)->void:
    if not ready_now:return
    var visit:=in_range()
    var playing:bool=not get_tree().paused and relay.get("current_page")=="play" and not relay.get("changing")
    if not was_maxed and earnings.maxed():
        was_maxed=true
        display_time=8.
    var finished:=receipt=="final"
    var readback:bool=playing and actor.position.z> -3.10 and not counter.get("pane").visible and not visit
    if held and (not visit or not Input.is_physical_key_pressed(KEY_E)):reset()
    if held:
        progress=minf(1.,progress+minf(.075,dt)/.85)
        if progress>=1.:
            denied=not relay.call("join_signal",self)
            reset()
            if not denied:
                display_time=7.
                receipt=""
    if playing and not counter.get("pane").visible:display_time=maxf(0.,display_time-dt)
    pane.visible=visit or (readback and finished and display_time>0.)
    banner.visible=readback and not finished and display_time>0. and earnings.maxed() and earnings.step<4 and not earnings.blocked
    if pane.visible or banner.visible:update_text()

func update_text()->void:
    var n:int=earnings.step
    bar.size.x=roundf(308.*(progress if n==0 else (n-1)/3.))
    var key:="%d:%s:%s:%s"%[n,earnings.maxed(),denied,receipt]
    if key==visible_id:return
    visible_id=key
    var welcome:="Последний сигнал · Агент у шлюза"
    if n>0:welcome="Последний сигнал · "+TITLES[n].to_lower()
    banner.text=receipt if not receipt.is_empty() else welcome
    banner.reset_size()
    title.text=TITLES[n]
    desc[0].text=BODY1[n]
    desc[1].text=BODY2[n]
    desc[2].text=BODY3[n]
    hint.text="Шлюз доступен"
    if n==0:hint.text="Удерживай E · Принять"
    if n==4:hint.text="Два кода получены"
    if not earnings.maxed():
        title.text="НЕТ СВЯЗИ"
        desc[0].text="Нужен буфер записи уровня 3."
        desc[1].text="Улучшай буфер у «Наград»."
        desc[2].text=""
        hint.text="Буфер: %d/3"%earnings.tier
    elif earnings.blocked or denied:hint.text="Не сохранено · Баланс прежний"
