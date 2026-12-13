extends CanvasLayer
## H03 scene linkage. The only action handled here is E at the
## existing expedition marker, facing its authored northern airlock.
signal depart
var actor:CharacterBody3D
var camera:Camera3D
var pin:Marker3D
var label:Label
var intro:=0.
var report:=""
var armed:=false
var bridge:Node
var return_values:Dictionary={}
var receipt_face:Control
var action_face:Control
var origin_status:Label
var status_alpha:=1.
const RUST:=Color("#cb8658")
const PAPER:=Color("#e6e1d5")
const MUTE:=Color("#bfc2b5")
const DARK:=Color("#0d1211eb")
const GOOD:=Color("#a2bba4")
func has_receipt()->bool:
    return not return_values.is_empty()

func _t(value:String)->String:
    return bridge.call("_txt",value)

func _cell(parent:Control,p:Vector2,span:Vector2,tone:Color)->void:
    var shape:=ColorRect.new()
    shape.mouse_filter=Control.MOUSE_FILTER_IGNORE
    shape.position=p
    shape.size=span
    shape.color=tone
    parent.add_child(shape)

func _word(parent:Control,value:String,p:Vector2,span:Vector2,pixels:int,tone:Color,bold:=false)->Label:
    var l:=Label.new()
    l.mouse_filter=Control.MOUSE_FILTER_IGNORE
    l.text=value
    l.position=p
    l.size=span
    l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    l.add_theme_color_override("font_color",tone)
    l.add_theme_font_size_override("font_size",pixels)
    l.add_theme_font_override("font",bridge.get("bold") if bold else bridge.get("book"))
    parent.add_child(l)
    return l

func _piece(dim:Vector2)->Control:
    var ui:=Control.new()
    ui.mouse_filter=Control.MOUSE_FILTER_IGNORE
    ui.size=dim
    _cell(ui,Vector2.ZERO,dim,DARK)
    _cell(ui,Vector2.ZERO,Vector2(2,dim.y),RUST)
    add_child(ui)
    return ui

func _construct_paper()->void:
    action_face=_piece(Vector2(263,38))
    _cell(action_face,Vector2(11,7),Vector2(25,24),Color("#81654e"))
    _word(action_face,"E",Vector2(18,6),Vector2(23,26),17,PAPER,true)
    _word(action_face,_t("Войти в экспедицию"),Vector2(47,4),Vector2(208,31),20,PAPER,true)
    action_face.hide()
    if not has_receipt():
        receipt_face=_piece(Vector2(283,38))
        _word(receipt_face,_t("Экспедиция: прямо до шлюза"),Vector2(13,0),Vector2(260,38),19,PAPER,true)
    elif return_values.get("failed",false):
        receipt_face=_piece(Vector2(284,73))
        _word(receipt_face,_t("ИТОГ НЕ СОХРАНЁН"),Vector2(13,5),Vector2(260,28),20,PAPER,true)
        _word(receipt_face,_t("Баланс без изменений"),Vector2(13,39),Vector2(260,25),16,MUTE)
    else:
        var note:=""
        if int(return_values.get("signal",0))==4:note=_t("Сигнал: завершён")
        elif return_values.claimed:note=_t("Тайник забран")
        elif return_values.banked:note=_t("Тайник в следующей смене")
        elif int(return_values.get("signal",0))>0:note=_t("Сигнал: %d/3")%int(return_values.get("signal",0))
        elif return_values.archive:note=_t("Архив извлечён")
        var code_steps:=PackedStringArray()
        if return_values.fallback:code_steps.append(_t("Запись +1"))
        if return_values.clean:code_steps.append(_t("Прыжки +1"))
        if return_values.redeemed:code_steps.append(_t("Расход −1"))
        var body_rows:=int(note!="")+int(not code_steps.is_empty())
        receipt_face=_piece(Vector2(312,91+25*body_rows))
        _word(receipt_face,_t("СМЕНА %02d / В ХАБЕ")%return_values.id,Vector2(13,4),Vector2(281,29),18,PAPER,true)
        _cell(receipt_face,Vector2(13,36),Vector2(286,1),Color("#41473c"))
        _word(receipt_face,_t("ОПЫТ · БАЛАНС"),Vector2(13,39),Vector2(150,21),13,MUTE)
        _word(receipt_face,_t("КОДЫ"),Vector2(175,39),Vector2(128,21),13,MUTE)
        _word(receipt_face,"%+d  /  %d"%[return_values.xp,return_values.wallet],Vector2(13,58),Vector2(150,24),20,GOOD,true)
        _word(receipt_face,"%+d  /  %d"%[return_values.codes,return_values.code_total],Vector2(175,58),Vector2(121,24),20,GOOD if return_values.codes>=0 else RUST,true)
        if note!="":_word(receipt_face,note,Vector2(13,88),Vector2(286,19),14,MUTE)
        if not code_steps.is_empty():_word(receipt_face,"  ·  ".join(code_steps),Vector2(13,88+25*int(note!="")),Vector2(286,19),14,MUTE)
    receipt_face.hide()


func configure(relay:Node, text:String)->void:
    bridge=relay
    actor=get_parent().get_node_or_null("Player") as CharacterBody3D
    camera=get_parent().get_node_or_null("Player/Camera") as Camera3D
    var shell:=get_parent().get_node_or_null("Shell")
    if actor==null or camera==null or shell==null:return
    var pins:Dictionary=shell.get("markers")
    pin=pins.get("expedition") as Marker3D
    if pin==null or not pin.global_position.is_equal_approx(Vector3(0,1.36,-6.14)):return
    var hud:=get_parent().get("status") as Label
    if hud!=null and hud.text=="ХАБ H03   •   WASD — движение   •   E — витрина":
        hud.text="ХАБ H03   •   WASD — движение   •   E — действие"
    label=Label.new()
    label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    label.add_theme_font_override("font",relay.get("book"))
    label.add_theme_font_size_override("font_size",17)
    label.add_theme_color_override("font_color",Color("#f8e6b5"))
    var box:=StyleBoxFlat.new()
    box.bg_color=Color("#0d1717e5")
    box.border_color=Color("#efb657")
    box.border_width_left=3
    box.content_margin_left=13
    box.content_margin_right=14
    box.content_margin_top=7
    box.content_margin_bottom=8
    label.add_theme_stylebox_override("normal",box)
    add_child(label)
    label.position=Vector2(20,19)
    intro=8. if not text.is_empty() else 6.
    report=text if not text.is_empty() else "Экспедиция  •  К шлюзу прямо по коридору"
    label.text=report
    # Existing label contents remain the canonical presentation state.
    label.self_modulate.a=0.
    origin_status=hud
    if is_instance_valid(origin_status):status_alpha=origin_status.self_modulate.a
    _construct_paper()
    armed=true
    print("H03 EXPEDITION ",pin.global_position)
func _ready()->void:
    process_mode=PROCESS_MODE_PAUSABLE
    layer=24

func at_door()->bool:
    if not armed or not is_instance_valid(pin) or not actor.is_on_floor():return false
    if bridge.get("changing") or bridge.get("current_page")!="play":return false
    var p:=pin.global_position-actor.global_position
    if absf(p.x)>1.34 or p.z>-.28 or p.z< -2.12:return false
    var look:=-camera.global_basis.z
    return -look.z>.61 and absf(look.y)<.78

func _process(dt:float)->void:
    if not armed:return
    intro=maxf(0.,intro-dt)
    var near:=at_door()
    label.visible=near or (intro>0. and actor.position.z> -3.1)
    var playing:bool=bridge.get("current_page")=="play" and not bridge.get("changing")
    var other:=false
    for n in ["ShiftRewards","SignalOperator"]:
        var unit:=get_parent().get_node_or_null(n)
        var pane:Control=unit.get("pane") as Control if unit else null
        if is_instance_valid(pane) and pane.visible:other=true
    var screen:=get_viewport().get_visible_rect().size
    var zoom:=clampf(screen.x/1000.,.62,1.17)
    var at:=Vector2(roundf(clampf(screen.x*.034,19.,49.)),roundf(clampf(screen.y*.045,19.,48.)))
    action_face.scale=Vector2.ONE*zoom
    action_face.position=Vector2(at.x,screen.y-86.*zoom)
    action_face.visible=playing and near and not other
    receipt_face.scale=Vector2.ONE*zoom
    receipt_face.position=at
    receipt_face.visible=playing and not near and not other and intro>0. and actor.position.z> -3.1
    if is_instance_valid(origin_status):
        var is_default:=origin_status.text in ["ХАБ H03   •   WASD — движение   •   E — витрина","ХАБ H03   •   WASD — движение   •   E — действие"]
        origin_status.self_modulate.a=0. if is_default else status_alpha
    var body:="E   •   Выйти в экспедицию" if near else report
    if label.text!=body:
        label.text=body
        label.reset_size()

func _input(event:InputEvent)->void:
    if event is InputEventKey and event.pressed and not event.echo and event.physical_keycode==KEY_E:
        if Input.mouse_mode==Input.MOUSE_MODE_CAPTURED and at_door():
            armed=false
            label.hide()
            action_face.hide()
            receipt_face.hide()
            get_viewport().set_input_as_handled()
            depart.emit()
