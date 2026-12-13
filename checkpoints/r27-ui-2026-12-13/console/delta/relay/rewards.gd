extends CanvasLayer
## An input reader at the existing H03 rewards hatch. No garage dependency.
const GOLD:=Color("#cb8658")
const INK:=Color("#e6e1d5")
const SOFT:=Color("#c6beb0")
const MINT:=Color("#8caa97")
const FADE:=Color("#51483c")
const DARK:=Color("#151817f0")
var relay:Node
var link:Node
var actor:CharacterBody3D
var eye:Camera3D
var marker:Marker3D
var earnings
var ready_now:=false
var banner:Label
var pane:Control
var name_line:Label
var stock:Label
var detail:Label
var action:Label
var caption:Label
var key:Label
var track:ColorRect
var bar:ColorRect
var pips:Array[ColorRect]=[]
var progress:=0.
var held:=false
var held_time:=0.
var gap:=1.
var receipt:=0.
var failed:=false
var earlier:=""
var completed_here:=0
var normal_face:Font
var headings:Font

func _ready()->void:
    layer=25
    process_mode=PROCESS_MODE_ALWAYS

func rectangle(parent:Control,at:Vector2,span:Vector2,color:Color)->ColorRect:
    var cell:=ColorRect.new()
    cell.mouse_filter=Control.MOUSE_FILTER_IGNORE
    cell.position=at
    cell.size=span
    cell.color=color
    parent.add_child(cell)
    return cell

func words(parent:Node,pos:Vector2,span:Vector2,pixels:int,paint:Color,dense:=false)->Label:
    var l:=Label.new()
    l.mouse_filter=Control.MOUSE_FILTER_IGNORE
    l.position=pos
    l.size=span
    l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    l.add_theme_font_override("font",headings if dense else normal_face)
    l.add_theme_font_size_override("font_size",pixels)
    l.add_theme_color_override("font_color",paint)
    parent.add_child(l)
    return l

func configure(station:Node,hud:Node,returned:bool)->void:
    relay=station
    link=hud
    if not link.get("armed"):return
    actor=link.get("actor") as CharacterBody3D
    eye=link.get("camera") as Camera3D
    var shell:=get_parent().get_node_or_null("Shell")
    if not actor or not eye or not shell:return
    marker=shell.get("markers").get("rewards") as Marker3D
    var hatch:=shell.get("shell_assets").get("rewards") as Node3D
    if not marker or not hatch or not hatch.is_visible_in_tree():return
    if not marker.global_position.is_equal_approx(Vector3(4.483776,0,-.421829)):return
    if hatch.global_position.distance_to(marker.global_position+Vector3(.36,.7,0.))>.025:return
    earnings=relay.get("earnings")
    normal_face=relay.get("book")
    headings=relay.get("bold")
    banner=words(self,Vector2(20,64),Vector2.ZERO,16,MINT)
    var style:=StyleBoxFlat.new()
    style.bg_color=DARK
    style.border_color=MINT
    style.border_width_left=3
    style.content_margin_left=13
    style.content_margin_right=14
    style.content_margin_top=6
    style.content_margin_bottom=7
    banner.add_theme_stylebox_override("normal",style)
    var balance:int=earnings.wallet(relay.get("service_runs"))
    if earnings.blocked or (returned and str(link.get("report")).contains("не сохранена")):
        banner.text="Не сохранено · Проверь сохранение"
    elif returned:
        banner.text="+25 XP · Баланс: %d XP"%balance
    elif balance>0:
        banner.text="Баланс: %d XP"%balance
    else:
        banner.text="Выход из сектора: +25 XP"
    pane=Control.new()
    pane.mouse_filter=Control.MOUSE_FILTER_IGNORE
    pane.position=Vector2(20,73)
    pane.size=Vector2(307,202)
    add_child(pane)
    rectangle(pane,Vector2.ZERO,pane.size,DARK)
    rectangle(pane,Vector2.ZERO,Vector2(3,202),GOLD)
    name_line=words(pane,Vector2(17,9),Vector2(164,25),17,GOLD,true)
    name_line.text="НАГРАДЫ"
    stock=words(pane,Vector2(150,8),Vector2(140,26),17,MINT)
    stock.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    rectangle(pane,Vector2(17,40),Vector2(273,1),FADE)
    var title:=words(pane,Vector2(17,43),Vector2(206,36),25,INK,true)
    title.text="БУФЕР ЗАПИСИ"
    for j in 3:pips.append(rectangle(pane,Vector2(233+j*20,59),Vector2(16,7),FADE))
    detail=words(pane,Vector2(17,77),Vector2(273,26),17,INK)
    caption=words(pane,Vector2(17,103),Vector2(273,24),15,SOFT)
    track=rectangle(pane,Vector2(17,138),Vector2(273,5),FADE)
    bar=rectangle(pane,Vector2(17,138),Vector2(0,5),GOLD)
    key=words(pane,Vector2(17,154),Vector2(26,29),19,Color("#151817"),true)
    key.horizontal_alignment=HORIZONTAL_ALIGNMENT_CENTER
    var cap:=StyleBoxFlat.new()
    cap.bg_color=GOLD
    key.add_theme_stylebox_override("normal",cap)
    key.text="E"
    action=words(pane,Vector2(51,154),Vector2(243,29),16,INK)
    pane.hide()
    ready_now=true
    print("REWARDS H03 live ",marker.global_position," XP=",balance," tier=",earnings.tier)

func at_hatch()->bool:
    if not ready_now or not is_instance_valid(marker) or not is_instance_valid(eye):return false
    if relay.get("changing") or relay.get("current_page")!="play" or get_tree().paused:return false
    if Input.mouse_mode!=Input.MOUSE_MODE_CAPTURED or not actor.is_on_floor():return false
    var d:=marker.global_position-actor.global_position
    if d.x<-.12 or d.x>2.06 or absf(d.z)>1.06 or absf(d.y)>.16:return false
    var view:=-eye.global_basis.z
    var look:=Vector2(view.x,view.z)
    if view.y>.61 or view.y<-.87 or look.x<.31:return false
    return look.normalized().dot(Vector2(d.x+.34,d.z).normalized())>.73

func reset()->void:
    progress=0.
    held=false
    held_time=0.
    gap=1.

func _notification(what:int)->void:
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:
        reset()

func _advance(delta:float)->void:
    progress=minf(1.,progress+delta)
    if progress<1.:return
    failed=not relay.call("buy_buffer",self)
    if not failed:completed_here+=1
    receipt=2.6
    reset()

func _input(event:InputEvent)->void:
    if not ready_now or not event is InputEventKey or event.physical_keycode!=KEY_E or event.echo:return
    if not event.pressed:
        held=false
        held_time=0.
        return
    if not at_hatch() or held:return
    get_viewport().set_input_as_handled()
    if receipt>0. or not earnings.can_pay(relay.get("service_runs")):return
    held=true
    held_time=0.
    _advance(.14 if gap<.4 else .085)
    gap=0.

func _process(dt:float)->void:
    if not ready_now:return
    var visit:=at_hatch()
    var playing:bool=not get_tree().paused and relay.get("current_page")=="play" and not relay.get("changing")
    banner.visible=playing and not visit and link.get("intro")>0. and not link.call("has_receipt") and actor.position.z> -3.1
    pane.visible=visit
    if playing:receipt=maxf(0.,receipt-dt)
    if not visit:
        if progress>0. or held:reset()
        return
    gap+=dt
    if held and not Input.is_physical_key_pressed(KEY_E):
        held=false
        held_time=0.
    if held:
        var elapsed:=minf(.075,dt)
        held_time+=elapsed
        _advance(elapsed*minf(1.05,.36+held_time*.68))
    display()

func display()->void:
    var balance:int=earnings.wallet(relay.get("service_runs"))
    var key_id:="%d:%d:%d:%d"%[balance,earnings.tier,int(receipt>0.),int(failed)]
    bar.size.x=roundf(273.*progress)
    if earlier==key_id:
        if receipt>0. and not failed:bar.size.x=273.
        return
    earlier=key_id
    stock.text="%d XP"%balance
    for j in 3:pips[j].color=MINT if j<earnings.tier else FADE
    key.visible=false
    action.position.x=17
    action.size.x=273
    bar.color=GOLD
    var cost:int=earnings.required()
    detail.text="Вынос: %d → %d с"%[earnings.seconds(),earnings.next_seconds()]
    caption.text="Цена: %d XP"%cost
    if earnings.blocked or (receipt>0. and failed):
        detail.text="Покупка недоступна"
        caption.text="Не сохранено"
        action.text="XP не списаны"
    elif receipt>0.:
        bar.color=MINT
        bar.size.x=273.
        detail.text="Вынос: %d с"%earnings.seconds()
        caption.text="Куплено"
        action.text="Со следующей смены"
        banner.text="Буфер: %d с · Баланс: %d XP"%[earnings.seconds(),balance]
    elif earnings.maxed():
        detail.text="Вынос: %d с"%earnings.seconds()
        caption.text="Уровень 3/3"
        action.text="Буфер заполнен"
    elif balance<cost:
        action.text="Ещё %d XP · Выход: +25"%(cost-balance)
    else:
        action.position.x=51
        action.size.x=239
        key.visible=true
        action.text="Купить · держи или жми"
