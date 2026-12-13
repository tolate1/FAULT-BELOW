extends CanvasLayer
## Persistent frontend. No gameplay scene is loaded until a destination is chosen.
const Row = preload("res://relay/relay_row.gd")
const FieldHud = preload("res://relay/dispatch_hud.gd")
const ConsoleFace = preload("res://relay/console_face.gd")
const TITLE_STAGE:="res://relay/title_console_stage.gd"
const MONITOR:=Vector2i(704,656)
const MONITOR_RES:=Vector2i(1408,1312)
const CONSOLE_IDS:=["slots","saves","options","quit","language"]
const HubPlan = preload("res://relay/transit.gd")
const HubHint = preload("res://relay/hub_hint.gd")
const LadderGrip = preload("res://relay/ladder_grip.gd")
const DoorwayBeam = preload("res://relay/doorway_beam.gd")
const VentGuide = preload("res://relay/vent_guide.gd")
const Arrival = preload("res://relay/arrival.gd")
const Bypass = preload("res://relay/bypass.gd")
const HubStride = preload("res://relay/hub_stride.gd")
const HubStock = preload("res://h03_player.gd")
const OperatorDesk = preload("res://relay/operator.gd")
var signal_return:=""
const ShiftRewards = preload("res://relay/rewards.gd")
const PersonalLedger = preload("res://relay/dispatch.gd")
var earnings:=PersonalLedger.new()
const HubLink = preload("res://relay/shift.gd")
const SERVICE := "res://relay/Sortie.tscn"
const ProfileBank = preload("res://relay/save_slots.gd")
var profiles:=ProfileBank.new()
var cards:Array[Dictionary]=[]
var pending_slot:=0
var profile_ok:=true
var SERVICE_LOG:String:
    get:return profiles.LOGS[profiles.active-1]
var service_runs:=0
var service_logs:=0
var service_codes:=0
var service_bonuses:=0
var service_tracks:=0
var service_due:=false
var last_service:=""
var shift_receipt:Dictionary={}
const StairPair = preload("res://relay/stair_pair.gd")
const DECK := "res://relay/Deck.tscn"
const LESSON := "res://Review.tscn"
const HUB := "res://h03_hub.tscn"
var PREFS:String:
    get:return profiles.TRAINING[profiles.active-1]
const GOLD := Color("#cb8658")
const PAPER := Color("#e6e1d5")
const SECONDARY := Color("#bfc2b5")
const ROW_W := 348.0
const ROW_PITCH := 57.0

var canvas: Control
var content: Control
var backdrop: TextureRect
var shade: TextureRect
var lower: TextureRect
var bold: FontFile
var book: FontFile
var rows: Array[Button]=[]
var description: Label
var detail_pane: Control
var current_page := ""
var current_route := ""
var selected := ""
var pause_root := false
var completed := false
# D-14 is a separate service route, not a mark for the original workshop task.
var d14_complete := false
var d14_run:Node
var previous_menu := ""
var volume := 80
var tremor := 1
var fullscreen := false
var aa := 1
var changing := false
var write_failed := false
var chart:Control
var hint:Control
var chart_from_pause:=false
var header: Label
var menu_plate: ImageTexture
var paused_plate: ImageTexture
var saved_render_flag := false
var game_limit := 0

const MenuDisplay = preload("res://relay/display_locale.gd")
var display:=MenuDisplay.new()
var dust:Control
var field_hud:CanvasLayer
var title_stage:Control
var title_stage_script:GDScript
var console_screen:SubViewport
var console_frame:Control
var console_face:Control
var console_pick:=0
var console_click:=-1
var load_label:Label
var load_count:Label
var load_ratio:Label
var load_time:Label
var load_bar:ColorRect
var begun_at:=0
var last_mark:=0
var stage:=-1

func _txt(value:String)->String:
    return display.tr_menu(value)

func _flag(row:Button,code:String)->void:
    var icon:=MenuDisplay.Flag.new()
    icon.size=Vector2(30,18)
    icon.position=Vector2(row.size.x-49,17)
    icon.code=code
    row.add_child(icon)

func _place_language()->void:
    if current_page!="main" or rows.is_empty() or rows.back().name!="language":return
    var scale_factor:=content.scale.x
    var at:Vector2=canvas.size-Vector2(27.,25.)-rows.back().size*scale_factor
    rows.back().position=(at.round()-content.position)/scale_factor

func _show_stage(done:int)->void:
    # The bar counts four completed checkpoints, not bytes or elapsed time.
    # Loading never waits on an invented timer or a simulated transfer speed.
    if current_page!="loading" or done<0 or done>4:return
    stage=done
    var messages:=["Подготовка…","Загрузка ресурсов…","Подготовка сектора…","Проверка входа…","Готово"]
    load_label.text=_txt(messages[done])
    load_count.text=_txt("ЭТАПОВ ГОТОВО  %d / 4")%done
    load_ratio.text=str(done*25)+" %"
    load_bar.size.x=ROW_W*float(done)/4.
    var now:=Time.get_ticks_msec()
    if done==2:load_time.text=_txt("Ресурсы загружены за %.1f с")%((now-last_mark)/1000.)
    elif done==3:load_time.text=_txt("Сектор подготовлен за %.1f с")%((now-last_mark)/1000.)
    elif done==4:load_time.text=_txt("Время загрузки: %.1f с")%((now-begun_at)/1000.)
    else:load_time.text=""
    last_mark=now
    print("RELAY loading ",done,"/4 at_ms=",Time.get_ticks_msec()-begun_at)

func _bar()->void:
    load_label=_label("",Vector2(0,213),Vector2(405,41),24,PAPER,book)
    _box(Vector2(0,278),Vector2(ROW_W,7),Color("#ecedd03d"))
    load_bar=ColorRect.new()
    load_bar.color=GOLD
    load_bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
    load_bar.position=Vector2(0,278)
    load_bar.size=Vector2(0,7)
    content.add_child(load_bar)
    for i in range(1,4):_box(Vector2(i*ROW_W/4.-1,278),Vector2(2,7),Color("#0b0e0d"))
    load_count=_label("",Vector2(0,304),Vector2(260,38),16,SECONDARY,book)
    load_count.hide()
    load_ratio=_label("",Vector2(244,301),Vector2(104,40),23,PAPER,bold)
    load_ratio.horizontal_alignment=HORIZONTAL_ALIGNMENT_RIGHT
    load_time=_label("",Vector2(0,349),Vector2(388,30),15,SECONDARY,book)
    load_time.hide()
    _show_stage(0)

func _ready() -> void:
    process_mode=Node.PROCESS_MODE_ALWAYS
    layer=112
    game_limit=Engine.max_fps
    DisplayServer.window_set_title("FAULT BELOW")
    bold=_font("OpenSans-CondBold.ttf")
    book=_font("OpenSans-Semibold.ttf")
    _load_preferences()
    display.boot(profiles)
    _bind_profile(profiles.peek(profiles.active))
    _apply_preferences()
    canvas=Control.new()
    canvas.name="Display"
    add_child(canvas)
    canvas.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    backdrop=_cover()
    var plate:=Image.new()
    if plate.load_png_from_buffer(FileAccess.get_file_as_bytes("res://relay/post.png"))==OK:
        menu_plate=ImageTexture.create_from_image(plate)
        backdrop.texture=menu_plate
    backdrop.stretch_mode=TextureRect.STRETCH_KEEP_ASPECT_COVERED
    shade=_cover()
    shade.texture=_veil(false)
    lower=_cover()
    lower.texture=_veil(true)
    dust=MenuDisplay.Drift.new()
    canvas.add_child(dust)
    dust.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    content=Control.new()
    canvas.add_child(content)
    content.mouse_filter=Control.MOUSE_FILTER_IGNORE
    content.size=Vector2(500,580)
    chart=HubPlan.new()
    chart.name="HubMap"
    canvas.add_child(chart)
    chart.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    chart.setup(bold,book)
    chart.dismissed.connect(_close_plan)
    chart.hide()
    hint=HubHint.new()
    hint.name="HubMapHint"
    hint.face=book
    hint.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(hint)
    hint.set_anchors_preset(Control.PRESET_TOP_RIGHT)
    hint.offset_left=-178.
    hint.offset_right=-20.
    hint.offset_top=19.
    hint.offset_bottom=59.
    hint.hide()
    field_hud=FieldHud.new()
    field_hud.call("bind_relay",self,bold,book)
    add_child(field_hud)
    canvas.resized.connect(_layout)
    _layout()
    if display.welcome:_show("language","ru")
    else:_show("main","slots")
    print("RELAY main ready, t_ms=",Time.get_ticks_msec()," language=",display.current," first=",display.welcome)

func _font(path: String) -> FontFile:
    var f:=FontFile.new()
    f.data=FileAccess.get_file_as_bytes("res://relay/"+path)
    return f

func _cover() -> TextureRect:
    var t:=TextureRect.new()
    canvas.add_child(t)
    t.expand_mode=TextureRect.EXPAND_IGNORE_SIZE
    t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    t.mouse_filter=Control.MOUSE_FILTER_IGNORE
    return t

func _veil(vertical: bool) -> GradientTexture2D:
    var g:=Gradient.new()
    if vertical:
        g.offsets=PackedFloat32Array([0,.22,.63,1])
        g.colors=PackedColorArray([Color("#0509064d"),Color("#05090600"),Color("#0509060b"),Color("#050906dc")])
    else:
        g.offsets=PackedFloat32Array([0,.27,.46,.73,1])
        g.colors=PackedColorArray([Color("#060c0af8"),Color("#060c0ae4"),Color("#060c0a85"),Color("#060c0a10"),Color("#060c0a00")])
    var tex:=GradientTexture2D.new()
    tex.gradient=g
    tex.width=4 if vertical else 640
    tex.height=480 if vertical else 4
    tex.fill_to=Vector2.DOWN if vertical else Vector2.RIGHT
    return tex

func _console_on()->bool:
    return is_instance_valid(title_stage) and is_instance_valid(console_screen) and is_instance_valid(console_frame)

func _layout() -> void:
    if not is_instance_valid(content): return
    if _console_on() and current_page=="main":return
    var span:Vector2=Vector2(MONITOR) if _console_on() and not _first_language_page() else canvas.size
    content.size=Vector2(500,580)
    var scale_factor:=clampf(minf(span.y/594.0,span.x/732.0),.58,1.0)
    content.scale=Vector2.ONE*scale_factor
    content.position=Vector2(roundf(clampf(span.x*.07,24,156)),roundf((span.y-580.0*scale_factor)*.5))
    _place_language()

func _console_create()->void:
    console_screen=SubViewport.new()
    console_screen.name="OperatorScreen"
    console_screen.size=MONITOR_RES
    console_screen.disable_3d=true
    console_screen.handle_input_locally=true
    console_screen.render_target_update_mode=SubViewport.UPDATE_ALWAYS
    add_child(console_screen)
    console_frame=Control.new()
    console_frame.mouse_filter=Control.MOUSE_FILTER_IGNORE
    console_screen.add_child(console_frame)
    console_frame.size=Vector2(MONITOR)
    console_frame.scale=Vector2(MONITOR_RES)/Vector2(MONITOR)
    var dark:=ColorRect.new()
    dark.color=Color("#181c16")
    dark.mouse_filter=Control.MOUSE_FILTER_IGNORE
    console_frame.add_child(dark)
    dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    console_face=ConsoleFace.new()
    console_frame.add_child(console_face)
    title_stage.call("set_display",console_screen.get_texture())

func _console_stop()->void:
    if is_instance_valid(content) and content.get_parent()!=canvas:content.reparent(canvas,false)
    if is_instance_valid(title_stage):
        title_stage.call("set_live",false)
        title_stage.call("set_display",null)
        title_stage.queue_free()
        title_stage=null
    if is_instance_valid(console_screen):
        console_screen.render_target_update_mode=SubViewport.UPDATE_DISABLED
        console_screen.queue_free()
    console_screen=null
    console_face=null
    console_frame=null
    console_click=-1
    Input.set_default_cursor_shape(Input.CURSOR_ARROW)

func _first_language_page()->bool:
    return current_page=="language" and display.welcome

func _stage_for(page:String)->void:
    var world_menu:=current_route=="" and page in ["main","slots","profile","options","language","keys","exit"]
    if not world_menu:
        _console_stop()
        backdrop.modulate=Color.WHITE
        shade.modulate.a=1.
        lower.modulate.a=1.
        return
    if not _console_on() and DisplayServer.get_name()!="headless" and ResourceLoader.exists(TITLE_STAGE):
        if title_stage_script==null:title_stage_script=load(TITLE_STAGE) as GDScript
        if title_stage_script!=null and title_stage_script.can_instantiate():
            title_stage=title_stage_script.new() as Control
            if is_instance_valid(title_stage):
                title_stage.name="ConsoleRoom"
                canvas.add_child(title_stage)
                canvas.move_child(title_stage,1)
                title_stage.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
                _console_create()
    if _console_on():
        if _first_language_page():
            # Keep full-window native input readable instantly while the
            # physical console renders its hero pose underneath. This first
            # handoff changes the display's face, never its cold 3D camera.
            if content.get_parent()!=canvas:content.reparent(canvas,false)
            console_click=-1
            console_face.visible=false
            content.visible=true
            title_stage.call("set_quality",aa)
            title_stage.call("set_transition",false)
            title_stage.call("set_screen_zoom",false)
            title_stage.call("set_motion",false)
            title_stage.call("set_live",true)
            backdrop.modulate=Color.WHITE
            shade.modulate.a=1.
            lower.modulate.a=1.
            return
        if content.get_parent()!=console_frame:content.reparent(console_frame,false)
        console_click=-1
        console_face.visible=page=="main"
        content.visible=page!="main"
        title_stage.call("set_quality",aa)
        title_stage.call("set_transition",tremor>0)
        title_stage.call("set_screen_zoom",page!="main")
        title_stage.call("set_motion",page=="main" and tremor>0)
        title_stage.call("set_live",true)
        backdrop.modulate=Color(.035,.038,.031,1.)
        shade.modulate.a=.06
        lower.modulate.a=.10
    else:
        backdrop.modulate=Color.WHITE
        shade.modulate.a=1.
        lower.modulate.a=1.

func _console_copy()->void:
    var card:=profiles.peek(profiles.active)
    var returning:bool=bool(card.ready) and _old_game(card)
    var entries:Array[String]=[_txt("Продолжить") if returning else _txt("Играть"), _txt("ЛИСТ_СОХРАНЕНИЙ"), _txt("Настройки"), _txt("Выход"), display.current.to_upper()]
    var state:=_txt("НОВАЯ ИГРА")
    if not card.ready:state=_txt("НЕ ЧИТАЕТСЯ")
    elif card.runs>0:state=_txt("СМЕНЫ %02d")%card.runs
    elif card.finished:state=_txt("ОБУЧЕНИЕ ПРОЙДЕНО")
    elif card.d14:state=_txt("D-14 ПРОЙДЕН")
    console_face.call("configure",bold,book,entries,_txt("СЛОТ %02d")%profiles.active,state)

func _console_focus(where:int)->void:
    console_pick=posmod(where,CONSOLE_IDS.size())
    selected=CONSOLE_IDS[console_pick]
    if is_instance_valid(console_face):console_face.call("set_active",console_pick)

func _console_event(event:InputEvent)->bool:
    if not _console_on() or current_route!="" or _first_language_page():return false
    if event is InputEventKey:
        var k:Key=event.physical_keycode if event.physical_keycode!=KEY_NONE else event.keycode
        if k==KEY_ESCAPE:return false
        if event.is_command_or_control_pressed() or event.alt_pressed:return false
        if current_page=="options" and k in [KEY_LEFT,KEY_RIGHT] and selected in ["volume","aa","full","tremor"]:return false
        if current_page=="main":
            if event.pressed and not event.echo:
                if k in [KEY_UP,KEY_LEFT]:_console_focus(console_pick-1)
                elif k in [KEY_DOWN,KEY_RIGHT]:_console_focus(console_pick+1)
                elif k==KEY_TAB:_console_focus(console_pick-1 if event.shift_pressed else console_pick+1)
                elif k in [KEY_ENTER,KEY_KP_ENTER,KEY_SPACE]:_act(CONSOLE_IDS[console_pick])
        else:console_screen.push_input(event,true)
        return true
    if not (event is InputEventMouseMotion or event is InputEventMouseButton):return false
    var uv:Vector2=title_stage.call("screen_uv_at",title_stage.get_local_mouse_position())
    var active_at:=uv.x>=0. and uv.y>=0. and uv.x<=1. and uv.y<=1.
    if current_page=="main":
        var index:int=console_face.call("focus_at",uv) if active_at else -1
        Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if index>=0 else Input.CURSOR_ARROW)
        if index>=0:_console_focus(index)
        if event is InputEventMouseButton and event.button_index==MOUSE_BUTTON_LEFT:
            if event.pressed:console_click=index
            else:
                var launched:=index>=0 and console_click==index
                console_click=-1
                if launched:_act(CONSOLE_IDS[index])
    else:
        var local:InputEvent=event.duplicate()
        local.position=uv*Vector2(MONITOR_RES) if active_at else Vector2(-8.,-8.)
        local.global_position=local.position
        console_screen.push_input(local,true)
    return true

func _label(text_value: String, at: Vector2, dimensions: Vector2, sz: int, ink: Color, face: Font) -> Label:
    var l:=Label.new()
    l.mouse_filter=Control.MOUSE_FILTER_IGNORE
    l.text=text_value
    l.add_theme_font_override("font",face)
    l.add_theme_font_size_override("font_size",sz)
    l.add_theme_color_override("font_color", ink)
    l.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    l.text_overrun_behavior=TextServer.OVERRUN_TRIM_ELLIPSIS
    l.position=at
    l.size=dimensions
    content.add_child(l)
    return l

func _box(at: Vector2, dimensions: Vector2, ink: Color) -> void:
    var p:=ColorRect.new()
    p.color=ink
    p.mouse_filter=Control.MOUSE_FILTER_IGNORE
    p.position=at
    p.size=dimensions
    content.add_child(p)

func _heading(upper: String, title: String, title_size:=67) -> void:
    var sz:=mini(title_size,73)
    if not upper.is_empty():
        _label(upper,Vector2(1,52),Vector2(445,24),14,SECONDARY,book)
    header=_label(title,Vector2(-4,72),Vector2(535,92),sz,PAPER,bold)
    _box(Vector2(1,181),Vector2(ROW_W-1,1),Color("#a5aa9838"))

func _row(key: String, title: String, value: String="") -> void:
    var b:=Row.new()
    b.configure(key,title,value,bold,book)
    b.position=Vector2(0,216+ROW_PITCH*rows.size())
    b.size=Vector2(ROW_W,52)
    b.pressed.connect(func(): _act(key,b.step))
    b.focus_entered.connect(_focused.bind(key))
    content.add_child(b)
    rows.append(b)

func _focused(key: String) -> void:
    selected=key
    _show_detail(key)
    if not is_instance_valid(description): return
    description.text=""
    if (current_page=="slots" or current_page=="main") and profiles.fault!="":
        description.text=_txt(profiles.fault)
    elif current_page=="main" and not profile_ok:
        description.text=_txt("Слот недоступен. Нажми «Играть» и выбери другой.")
    elif current_page=="main" and display.write_failed:
        description.text=_txt("Выбор языка действует только до выхода. Проверь доступ к файлам.")
    elif current_page=="profile":
        if key=="begin_hub" and not _old_game(cards[pending_slot-1]):
            description.text=_txt("Пропуск не засчитывает прохождение урока.")
        elif key=="begin_lesson" and _old_game(cards[pending_slot-1]):
            description.text=_txt("Начни с поста связи. Награды и покупки сохранятся.")
    elif current_page=="leave":
        description.text=_txt("Текущий этап начнётся заново при следующем входе.")
    elif current_page=="error":
        description.text=_txt("Не удалось открыть сцену. Проверь комплект файлов.")
    elif write_failed:
        description.text=_txt("Не удалось сохранить настройки устройства.")

func _sheet(pos:Vector2,span:Vector2)->void:
    detail_pane=Control.new()
    detail_pane.mouse_filter=Control.MOUSE_FILTER_IGNORE
    detail_pane.position=pos
    detail_pane.size=span
    content.add_child(detail_pane)

func _detail_label(text_value:String, at:Vector2, px:int, ink:Color, face:Font, span:=234.)->Label:
    var label:=Label.new()
    label.name="DeskLabel"
    label.mouse_filter=Control.MOUSE_FILTER_IGNORE
    label.position=at
    label.size=Vector2(span,34.)
    label.add_theme_font_override("font",face)
    label.add_theme_font_size_override("font_size",px)
    label.add_theme_color_override("font_color",ink)
    label.vertical_alignment=VERTICAL_ALIGNMENT_CENTER
    label.text=text_value
    detail_pane.add_child(label)
    return label

func _detail_cell(at:Vector2,span:Vector2,color:Color)->void:
    var cell:=ColorRect.new()
    cell.mouse_filter=Control.MOUSE_FILTER_IGNORE
    cell.position=at
    cell.size=span
    cell.color=color
    detail_pane.add_child(cell)

func _show_detail(key:String)->void:
    if not is_instance_valid(detail_pane):return
    for child in detail_pane.get_children():
        detail_pane.remove_child(child)
        child.queue_free()
    var is_slot:=key in ["slot1","slot2","slot3"] or current_page=="profile"
    if not is_slot and (current_page!="options" or key not in ["volume","full","aa","tremor"]):
        detail_pane.hide()
        return
    detail_pane.show()
    _detail_cell(Vector2.ZERO,detail_pane.size,Color("#0f1513da"))
    _detail_cell(Vector2(0,4),Vector2(2,29),GOLD)
    if is_slot:
        var id:int=pending_slot if current_page=="profile" else int(key.right(1))
        var card:Dictionary=cards[id-1]
        var label:=_txt("СЛОТ %02d")%id
        if id==profiles.active:label+=_txt("  /  АКТИВЕН")
        _detail_label(label,Vector2(13,2),15,SECONDARY,book)
        if not card.ready:
            _detail_label(_txt("Не читается"),Vector2(13,30),28,PAPER,bold)
            _detail_label(_txt("Данные не изменены"),Vector2(13,76),16,SECONDARY,book)
            return
        if not _old_game(card):
            _detail_label(_txt("Свободен"),Vector2(13,30),28,PAPER,bold)
            _detail_label(_txt("Старт: пост связи"),Vector2(13,81),16,SECONDARY,book)
            _detail_label(_txt("Esc  Назад"),Vector2(13,122),14,SECONDARY,book)
            return
        _detail_label(_txt("%d XP")%card.wallet.wallet(card.runs),Vector2(13,30),28,PAPER,bold)
        _detail_label(_txt("Смены: %d")%card.runs,Vector2(13,68),16,SECONDARY,book)
        _detail_label(_txt("Буфер: %d/3   •   Коды: %d")%[card.wallet.tier,card.codes],Vector2(13,95),16,SECONDARY,book)
        var state:=_txt("Сигнал: завершён") if card.wallet.step==4 else (_txt("Сигнал: %d/3")%card.wallet.step if card.wallet.step>0 else (_txt("Урок: пройден") if card.finished else (_txt("Урок: D-14") if card.d14 else _txt("Урок: не пройден"))))
        if card.due:state+=_txt("  /  Тайник")
        _detail_label(state,Vector2(13,121),15,SECONDARY,book)
    else:
        var area:=_txt("АУДИО") if key=="volume" else (_txt("ДОСТУПНОСТЬ") if key=="tremor" else _txt("ЭКРАН"))
        _detail_label(area,Vector2(13,2),15,SECONDARY,book)
        var value:=""
        var count:=0
        var total:=0
        match key:
            "volume":
                value="%d %%"%volume
                count=roundi(volume*.1)
                total=10
            "full": value=_txt("Да") if fullscreen else _txt("Нет")
            "aa":
                value=[_txt("Выкл."),"2×","4×"][aa]
                count=aa
                total=2
            "tremor":
                value=[_txt("Выкл."),_txt("Слабая"),_txt("Обычная")][tremor]
                count=tremor
                total=2
        _detail_label(value,Vector2(13,32),29,PAPER,bold)
        for i in total:
            var step_size:=176./float(total)
            _detail_cell(Vector2(14+step_size*i,83),Vector2(step_size-3.,5.),GOLD if i<count else Color("#454a41"))
        _detail_label(_txt("← / →   Изменить"),Vector2(13,121),15,SECONDARY,book)

func _show(page: String, initial: String="") -> void:
    header=null
    detail_pane=null
    for child in content.get_children():
        content.remove_child(child)
        child.queue_free()
    rows.clear()
    selected=""
    current_page=page
    canvas.show()
    content.visible=page!="map"
    dust.hide()
    chart.visible=page=="map"
    hint.hide()
    Engine.max_fps=60 if game_limit==0 else mini(game_limit,60)
    backdrop.visible=not pause_root or is_instance_valid(paused_plate)
    backdrop.texture=paused_plate if pause_root else menu_plate
    _stage_for(page)
    print("RELAY page=",page)
    Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    if page=="map":
        chart.read_scene(get_tree().current_scene)
        return
    var upper:=_txt("ЭКСПЕДИЦИЯ") if current_route==SERVICE else (_txt("ОБУЧЕНИЕ") if current_route!=HUB else _txt("ХАБ"))
    match page:
        "main":
            if _console_on():
                _console_copy()
                var picked:=CONSOLE_IDS.find(initial)
                _console_focus(picked if picked>=0 else 0)
                return
            _heading("","FAULT BELOW",73)
            var card:=profiles.peek(profiles.active)
            _row("slots",_txt("Продолжить") if card.ready and _old_game(card) else _txt("Играть"),_txt("Слот %02d")%profiles.active)
            _row("saves",_txt("ЛИСТ_СОХРАНЕНИЙ"))
            _row("options",_txt("Настройки"))
            _row("quit",_txt("Выход"))
            _row("language","Русский" if display.current=="ru" else "English"," ")
            rows.back().size=Vector2(173,52)
            _flag(rows.back(),display.current)
        "language":
            _heading("FAULT BELOW","ЯЗЫК / LANGUAGE",58)
            _row("ru","Русский"," ")
            _flag(rows.back(),"ru")
            _row("en","English"," ")
            _flag(rows.back(),"en")
            if not display.welcome:_row("back",_txt("Назад"))
            _label("Часть игры на русском.\nSome game text is Russian.",Vector2(1,394),Vector2(442,50),17,PAPER,book)
            _label("Мерцание. Тряска отключается.\nFlashing lights. Shake can be disabled.",Vector2(1,463),Vector2(449,49),16,SECONDARY,book)
        "slots":
            _read_cards()
            _heading(_txt("АКТИВЕН СЛОТ %02d")%profiles.active,_txt("СОХРАНЕНИЯ"),61)
            for card in cards:
                _row("slot%d"%card.id,_txt("Слот %02d")%card.id,_slot_value(card))
                rows.back().locked=not card.ready
            _row("back",_txt("Назад"))
            _sheet(Vector2(392,217),Vector2(251,164))
        "profile":
            var card:Dictionary=cards[pending_slot-1]
            _heading(_txt("ПРОДОЛЖИТЬ") if _old_game(card) else _txt("НОВАЯ ИГРА"),_txt("СЛОТ %02d")%pending_slot,74)
            _row("begin_lesson",_txt("Повторить обучение") if (card.d14 or card.finished) else _txt("Начать обучение"))
            _row("begin_hub",_txt("Перейти в хаб") if _old_game(card) else _txt("Пропустить и перейти в хаб"))
            _row("cancel",_txt("Отмена"))
            _sheet(Vector2(392,217),Vector2(251,164))
        "pause":
            _heading(upper,_txt("ПАУЗА"),81)
            _row("resume",_txt("Продолжить"))
            if current_route==HUB: _row("map",_txt("Схема хаба"),"M")
            _row("options",_txt("Настройки"))
            _row("keys",_txt("Управление"))
            _row("deck",_txt("В главное меню"))
        "options":
            _heading("",_txt("НАСТРОЙКИ"))
            _row("volume",_txt("Громкость"),"‹   %d %%   ›"%volume)
            _row("full",_txt("На весь экран"),_txt("Да") if fullscreen else _txt("Нет"))
            _row("aa",_txt("Сглаживание"),[_txt("Выкл."),"2×","4×"][aa])
            _row("tremor",_txt("Тряска камеры"),[_txt("Выкл."),_txt("Слабая"),_txt("Обычная")][tremor])
            _row("keys",_txt("Управление"))
            _row("back",_txt("Назад"))
            for n in rows.size():
                rows[n].position.y=198+54*n
            _sheet(Vector2(392,199),Vector2(251,164))
        "keys":
            _heading(upper,_txt("УПРАВЛЕНИЕ"),62)
            var pairs:=[["W A S D",_txt("Движение")],[_txt("Пробел"),_txt("Прыжок в обучении")],["Ctrl",_txt("Присесть (удерживай)")],["F",_txt("Фонарь в обучении")],["E",_txt("Взаимодействовать")],["Esc",_txt("Пауза")]]
            if current_route==HUB:
                pairs=[["W A S D",_txt("Движение")],[_txt("Мышь"),_txt("Обзор")],[_txt("Пробел"),_txt("Прыжок")],["Ctrl",_txt("Присесть (удерживай)")],["E",_txt("Взаимодействовать")],[_txt("M / Ь"),_txt("Схема хаба")],["Esc",_txt("Пауза")]]
            elif current_route==SERVICE:
                pairs=[["W A S D",_txt("Движение")],[_txt("Мышь"),_txt("Обзор")],[_txt("Пробел"),_txt("Прыжок")],["F",_txt("Фонарь")],["E",_txt("Пульт или шлюз")],["Esc",_txt("Пауза")]]
                var current:=get_tree().current_scene
                if current and current.has_method("offers_crossover") and current.call("offers_crossover"):
                    pairs.insert(3,["Ctrl",_txt("Присесть (удерживай)")])
            elif current_route==LESSON:
                pairs=[["W A S D",_txt("Движение")],[_txt("Пробел"),_txt("Прыжок")],["Ctrl",_txt("Присесть")],["F",_txt("Фонарь")],["E",_txt("Взаимодействовать")],["Esc",_txt("Пауза")]]
            var pitch:=33 if pairs.size()>6 else 37
            for i in pairs.size():
                _label(pairs[i][0],Vector2(0,204+i*pitch),Vector2(98,pitch-3),19,GOLD,bold)
                _label(pairs[i][1],Vector2(101,204+i*pitch),Vector2(284,pitch-3),17,PAPER,book)
            _row("back",_txt("Назад"))
            rows[0].position.y=443
        "leave":
            _heading(upper,_txt("ВЫЙТИ В МЕНЮ?"),56)
            _row("cancel",_txt("Остаться в игре"))
            _row("leave",_txt("В главное меню"))
        "exit":
            _heading("FAULT BELOW",_txt("ЗАКРЫТЬ ИГРУ?"),57)
            _row("cancel",_txt("Назад"))
            _row("exit",_txt("Выйти из игры"))
        "loading":
            _heading(_txt("ПОДГОТОВКА"),_txt("УЗЕЛ СВЯЗИ") if current_route==SERVICE else (_txt("ПОСТ СВЯЗИ") if current_route==LESSON else _txt("ХАБ")))
            _bar()
        "error":
            _heading("FAULT BELOW",_txt("ОШИБКА ЗАГРУЗКИ"),49)
            _row("retry",_txt("Назад"))
    description=_label("",Vector2(1,507 if rows.size()>=5 or page=="keys" else 457),Vector2(425,56),16,SECONDARY,book)
    if page=="language":description.hide()
    if page=="profile":description.position.y=477
    if page=="options":
        description.position.y=529
        description.size.y=50
    description.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
    description.vertical_alignment=VERTICAL_ALIGNMENT_TOP
    _layout()
    if rows.is_empty(): return
    var focus:Button=rows[0]
    for i in rows.size():
        rows[i].focus_neighbor_top=rows[i].get_path_to(rows[posmod(i-1,rows.size())])
        rows[i].focus_neighbor_bottom=rows[i].get_path_to(rows[(i+1)%rows.size()])
        if page=="main":
            rows[i].focus_neighbor_left=rows[i].focus_neighbor_top
            rows[i].focus_neighbor_right=rows[i].focus_neighbor_bottom
        if rows[i].name==initial: focus=rows[i]
    focus.grab_focus()
    _focused(focus.name)

func _act(key: String, step:=1) -> void:
    if changing: return
    match key:
        "language":
            _show("language",display.current)
        "ru","en":
            if current_page!="language":return
            var first:=display.welcome
            display.choose(profiles,key)
            print("RELAY display language=",display.current," saved=",not display.write_failed)
            _show("main","slots" if first else "language")
        "slots","saves":
            profiles.fault=""
            pending_slot=profiles.active
            var card:=profiles.peek(pending_slot)
            var jump:bool=key=="slots" and card.ready and _old_game(card)
            _show("slots","slot%d"%pending_slot)
            if jump:
                _choose_slot(pending_slot)
                if current_page=="profile":_enter_slot(HUB)
        "slot1","slot2","slot3": _choose_slot(int(key.right(1)))
        "begin_lesson": _enter_slot(LESSON)
        "begin_hub": _enter_slot(HUB)
        "options": _show("options")
        "keys":
            previous_menu=current_page
            _show("keys")
        "back","cancel": _back()
        "resume": _resume()
        "map": _open_plan()
        "deck": _show("leave")
        "leave": _return_to_deck()
        "retry": _return_to_deck()
        "quit": _show("exit")
        "exit": get_tree().quit()
        "full","aa","volume","tremor":
            if key=="full": fullscreen=not fullscreen
            elif key=="tremor": tremor=posmod(tremor+step,3)
            elif key=="aa": aa=posmod(aa+step,3)
            else: volume=clampi(volume+step*10,0,100)
            _apply_preferences()
            _save_preferences()
            _show("options",key)

func _back() -> void:
    if changing: return
    match current_page:
        "main": _show("exit")
        "language":
            if display.welcome:_show("exit")
            else:_show("main","language")
        "profile": _show("slots","slot%d"%pending_slot)
        "slots":
            profiles.fault=""
            pending_slot=0
            cards.clear()
            _show("main","slots")
        "exit":
            if display.welcome:_show("language","ru")
            else:_show("main","quit")
        "options": _show("pause" if pause_root else "main","options")
        "keys": _show(previous_menu,"keys")
        "pause": _resume()
        "map": _close_plan()
        "leave": _show("pause","deck")
        "play": _pause_game()
        "error": _return_to_deck()

func _input(event: InputEvent) -> void:
    if changing:
        get_viewport().set_input_as_handled()
        return
    if _console_event(event):
        get_viewport().set_input_as_handled()
        return
    if event is InputEventKey and event.pressed and not event.echo:
        if (event.physical_keycode==KEY_M or event.keycode==KEY_M) and current_route==HUB and current_page in ["play","pause","map"] and not event.is_command_or_control_pressed() and not event.alt_pressed:
            get_viewport().set_input_as_handled()
            if current_page=="map": _close_plan()
            else: _open_plan()
        elif event.keycode==KEY_ESCAPE or event.physical_keycode==KEY_ESCAPE:
            get_viewport().set_input_as_handled()
            _back()
        elif current_page=="options" and event.keycode in [KEY_LEFT,KEY_RIGHT] and selected in ["volume","aa","full","tremor"]:
            get_viewport().set_input_as_handled()
            _act(selected,1 if event.keycode==KEY_RIGHT else -1)

func _notification(what: int) -> void:
    if what==NOTIFICATION_APPLICATION_FOCUS_OUT and current_page=="play": _pause_game()

func _launch(path: String) -> void:
    if changing:return
    changing=true
    current_route=path
    begun_at=Time.get_ticks_msec()
    _show("loading")
    if not path in [LESSON,HUB,SERVICE] or not ResourceLoader.exists(path):
        changing=false
        _show("error")
        return
    _show_stage(1)
    var packed:PackedScene
    var deck:=get_tree().current_scene
    if is_instance_valid(deck) and deck.scene_file_path==DECK and (OS.has_feature("windows") or OS.has_feature("linux")):
        # The deck has no running mission. Yield while its destination loads.
        # Never leave a live countdown or a player moving behind this screen.
        var started:=ResourceLoader.load_threaded_request(path,"PackedScene",false)
        if started==OK:
            var samples:=0
            while true:
                var status:=ResourceLoader.load_threaded_get_status(path)
                if status==ResourceLoader.THREAD_LOAD_LOADED:
                    packed=ResourceLoader.load_threaded_get(path) as PackedScene
                    break
                if status!=ResourceLoader.THREAD_LOAD_IN_PROGRESS:break
                load_time.text=_txt("Чтение ресурсов: %.1f с")%((Time.get_ticks_msec()-last_mark)/1000.)
                samples+=1
                await get_tree().process_frame
            print("RELAY background scene samples=",samples)
        elif started==ERR_UNAVAILABLE:packed=ResourceLoader.load(path) as PackedScene
    else:
        await get_tree().process_frame
        await get_tree().process_frame
        packed=ResourceLoader.load(path) as PackedScene
    if packed==null or not packed.can_instantiate():
        changing=false
        _show("error")
        return
    # The three sectors build their real geometry synchronously in _ready.
    # Paint this checkpoint before control passes to them.
    _show_stage(2)
    await get_tree().process_frame
    await get_tree().process_frame
    if get_tree().change_scene_to_packed(packed)!=OK:
        changing=false
        _show("error")
        return
    for i in 8:
        var live:=get_tree().current_scene
        if is_instance_valid(live) and live.scene_file_path==path and live.is_node_ready():break
        await get_tree().process_frame
    var loaded:=get_tree().current_scene
    if not is_instance_valid(loaded) or loaded.scene_file_path!=path or not loaded.is_node_ready():
        changing=false
        _show("error")
        return
    _show_stage(3)
    for i in 3:await get_tree().physics_frame
    _show_stage(4)
    await get_tree().process_frame
    changing=false
    _resume()

func _open_plan() -> void:
    if current_route!=HUB or changing: return
    chart_from_pause=current_page=="pause"
    if chart_from_pause:
        _show("map")
    elif current_page=="play":
        _pause_game("map")

func _close_plan() -> void:
    if current_page!="map" or changing:return
    if chart_from_pause: _show("pause","map")
    else: _resume()

func _pause_game(target: String="pause") -> void:
    if changing or current_page!="play": return
    get_tree().paused=true
    # Preserve exactly the last displayed view. Do not draw the whole level while the player reads the menu.
    var vp:=get_viewport()
    saved_render_flag=vp.disable_3d
    if DisplayServer.get_name()!="headless" and not vp.disable_3d:
        var frame:=vp.get_texture().get_image()
        if is_instance_valid(frame) and not frame.is_empty():
            paused_plate=ImageTexture.create_from_image(frame)
            vp.disable_3d=true
    pause_root=true
    _show(target)

func _release_still() -> void:
    if is_instance_valid(paused_plate):
        get_viewport().disable_3d=saved_render_flag
        backdrop.texture=menu_plate
        paused_plate=null
    pause_root=false

func _resume() -> void:
    _release_still()
    Engine.max_fps=game_limit
    print("RELAY playing=",current_route)
    current_page="play"
    if current_route==LESSON:
        var lesson:=get_tree().current_scene
        if is_instance_valid(lesson) and lesson.scene_file_path==LESSON and not lesson.has_node("TR02LadderGrip"):
            var grip:=LadderGrip.new()
            grip.name="TR02LadderGrip"
            lesson.add_child(grip)
        if is_instance_valid(lesson) and lesson.scene_file_path==LESSON and not lesson.has_node("TR02DoorBeam"):
            var receiver:=DoorwayBeam.new()
            receiver.name="TR02DoorBeam"
            lesson.add_child(receiver)
        if is_instance_valid(lesson) and lesson.scene_file_path==LESSON and not lesson.has_node("TR02VentGuide"):
            var guide:=VentGuide.new()
            guide.name="TR02VentGuide"
            lesson.add_child(guide)
        if is_instance_valid(lesson) and lesson.scene_file_path==LESSON and not lesson.has_node("TR02StairPair"):
            var pairing:=StairPair.new()
            pairing.name="TR02StairPair"
            lesson.add_child(pairing)
        if is_instance_valid(lesson) and lesson.scene_file_path==LESSON and not lesson.has_node("TR02Bypass"):
            var route:=Bypass.new()
            route.name="TR02Bypass"
            lesson.add_child(route)
            d14_run=route.get_node_or_null("D14Service")
        if is_instance_valid(lesson) and lesson.scene_file_path==LESSON and not lesson.has_node("TR02Arrival"):
            var start:=Arrival.new()
            start.name="TR02Arrival"
            lesson.add_child(start)
            start.set_strength(tremor)
    elif current_route==HUB:
        var hub:=get_tree().current_scene
        if is_instance_valid(hub) and hub.scene_file_path==HUB:
            var actor:=hub.get_node_or_null("Player") as CharacterBody3D
            if actor and actor.get_script()==HubStock and actor.get_node_or_null("Camera")==get_viewport().get_camera_3d():
                var volume:=actor.get_node_or_null("Capsule") as CollisionShape3D
                if volume and volume.shape is CapsuleShape3D and is_equal_approx(volume.shape.height,1.72):
                    actor.set_script(HubStride)
                    actor.call("bind_hub")
        if is_instance_valid(hub) and not hub.has_node("ServiceLink"):
            var link:=HubLink.new()
            link.name="ServiceLink"
            hub.add_child(link)
            link.return_values=shift_receipt.duplicate()
            link.configure(self,last_service)
            var counter:=ShiftRewards.new()
            counter.name="ShiftRewards"
            hub.add_child(counter)
            counter.configure(self,link,not last_service.is_empty())
            var contact:=OperatorDesk.new()
            contact.name="SignalOperator"
            hub.add_child(contact)
            contact.configure(self,link,counter,signal_return)
            signal_return=""
            last_service=""
            shift_receipt.clear()
            link.depart.connect(_request_expedition)
    canvas.hide()
    chart.hide()
    hint.visible=current_route==HUB
    get_tree().paused=false
    Input.mouse_mode=Input.MOUSE_MODE_CAPTURED

func _return_to_deck() -> void:
    if changing: return
    changing=true
    get_tree().paused=false
    _release_still()
    current_route=""
    if get_tree().change_scene_to_file(DECK)!=OK:
        changing=false
        _show("error")
        return
    # Unload the old world before creating the title render target. No save
    # state, score or route changes are performed during this handoff.
    await get_tree().process_frame
    await get_tree().process_frame
    _show("main","slots")
    await get_tree().process_frame
    changing=false

func _process(_dt: float) -> void:
    if changing or not is_instance_valid(get_tree().current_scene): return
    var scene:=get_tree().current_scene
    if current_page=="main" and scene.scene_file_path in [LESSON,HUB]:
        current_route=scene.scene_file_path
        _resume()
    if current_page=="play" and current_route==SERVICE and scene.get("escaped")==true:
        _service_finish(scene)
        return
    if current_page=="play" and current_route==LESSON:
        # Only a real finished signal at the actual powered airlock sets this
        # route-specific record. Nothing alters the legacy lesson or its gates.
        if is_instance_valid(d14_run) and d14_run.get("escaped")==true and d14_run.get_parent().get_parent()==scene:
            _record_training(true)
            _return_to_deck()
        elif scene.get("lesson_done")==true:
            _record_training(false)
            _return_to_deck()

func _load_preferences() -> void:
    var ini:=profiles.boot()
    volume=clampi(roundi(float(ini.get_value("sound","volume",80))/10.)*10,0,100)
    tremor=clampi(int(ini.get_value("video","arrival_motion",1)),0,2)
    fullscreen=bool(ini.get_value("video","fullscreen",false))
    aa=clampi(int(ini.get_value("video","msaa",1)),0,2)

func _apply_preferences() -> void:
    if DisplayServer.get_name()!="headless":
        var mode:=DisplayServer.WINDOW_MODE_FULLSCREEN if fullscreen else DisplayServer.WINDOW_MODE_WINDOWED
        if DisplayServer.window_get_mode()!=mode: DisplayServer.window_set_mode(mode)
    if current_route==LESSON and is_instance_valid(get_tree().current_scene):
        var intro:=get_tree().current_scene.get_node_or_null("TR02Arrival")
        if intro: intro.call("set_strength",tremor)
    AudioServer.set_bus_mute(0,volume==0)
    AudioServer.set_bus_volume_db(0,linear_to_db(maxf(.01,volume/100.0)))
    get_viewport().msaa_3d=[Viewport.MSAA_DISABLED,Viewport.MSAA_2X,Viewport.MSAA_4X][aa]


func _bind_profile(card:Dictionary)->void:
    # Replace, don't merge: no pending outcome, old upgrade or D-14 node
    # from the previous play session may reach the next hub.
    profiles.leaf=card.route
    completed=card.finished
    d14_complete=card.d14
    d14_run=null
    last_service=""
    shift_receipt.clear()
    signal_return=""
    earnings=card.wallet
    service_runs=card.runs
    service_logs=card.logs
    service_codes=card.codes
    service_bonuses=card.bonuses
    service_tracks=card.tracks
    service_due=card.due
    profile_ok=card.ready

func _read_cards()->void:
    cards.clear()
    for id in range(1,4):cards.append(profiles.peek(id))

func _slot_value(card:Dictionary)->String:
    if not card.ready:return _txt("Не читается")
    if card.runs>=10000:return _txt("Смены: %d")%card.runs
    if card.runs>0:return _txt("Смены: %d   ·   %d XP")%[card.runs,card.wallet.wallet(card.runs)]
    if card.finished or card.d14:return _txt("Урок пройден")
    return _txt("Новая игра")

func _slot_note(card:Dictionary)->String:
    if not card.ready:return _txt("Файл сохранения не читается. Выбери другой слот. Этот не будет перезаписан.")
    if not _old_game(card):
        return _txt("Свободный слот. Начни обучение с поста связи или сразу перейди в хаб.")
    var entry:=_txt("Урок: пройден") if card.finished else (_txt("Урок: D-14") if card.d14 else _txt("Урок: не пройден"))
    var detail:=_txt("Буфер: %d/3   •   Коды: %d")%[card.wallet.tier,card.codes]
    var state:=_txt("Сигнал: завершён") if card.wallet.step==4 else (_txt("Сигнал: %d/3")%card.wallet.step if card.wallet.step>0 else "")
    if card.due:state+=("   •   " if state!="" else "")+_txt("Ждёт тайник")
    return entry+"   •   "+detail+("\n"+state if state!="" else "")

func _old_game(card:Dictionary)->bool:
    return card.runs>0 or card.d14 or card.finished

func _choose_slot(id:int)->void:
    if current_page!="slots" or id<1 or id>3:return
    pending_slot=id
    if not cards[id-1].ready:return
    profiles.fault=""
    _show("profile","begin_hub" if _old_game(cards[id-1]) else "begin_lesson")

func _enter_slot(path:String)->void:
    if current_page!="profile" or pause_root or current_route!="" or pending_slot<1 or pending_slot>3:return
    var old:Dictionary=cards[pending_slot-1]
    var data:=profiles.peek(pending_slot)
    if data.route.sig!=old.route.sig or data.wallet.signature!=old.wallet.signature:
        profiles.fault=_txt("Данные изменились. Проверь слот ещё раз.")
        _show("slots","slot%d"%pending_slot)
        return
    if not profiles.begin(data):
        _show("slots","slot%d"%pending_slot)
        return
    _bind_profile(data)
    cards.clear()
    pending_slot=0
    _launch(path)

func _save_preferences()->void:
    write_failed=not profiles.save_options(volume,tremor,fullscreen,aa)

func _record_training(d14:bool)->void:
    if profiles.save_training(completed or not d14,d14_complete or d14):
        if d14:d14_complete=true
        else:completed=true
    else:
        profiles.fault=_txt("Не удалось сохранить итог урока. Прежние записи на месте.")

func _ledger_state()->Dictionary:
    var current:={"exits":service_runs,"recovered":service_logs,"codes":service_codes,"due":service_due,"bonuses":service_bonuses}
    if service_tracks>0:current["tracks"]=service_tracks
    return current

func buy_buffer(counter:Node)->bool:
    if current_route!=HUB or current_page!="play" or changing or get_tree().paused:return false
    if get_tree().current_scene.get_node_or_null("ShiftRewards")!=counter:return false
    if counter.get("progress")<1. or not counter.call("at_hatch"):return false
    if not earnings.commit(_ledger_state(),true):return false
    print("BUFFER SAVED tier=",earnings.tier," seconds=",earnings.seconds()," XP=",earnings.wallet(service_runs))
    return true

func join_signal(desk:Node)->bool:
    if current_route!=HUB or current_page!="play" or changing or get_tree().paused:return false
    if get_tree().current_scene.get_node_or_null("SignalOperator")!=desk:return false
    if desk.get("progress")<1. or not desk.call("in_range"):return false
    if not earnings.commit(_ledger_state(),false,1,true):return false
    print("SIGNAL JOIN ledger unchanged exits=",service_runs," codes=",service_codes)
    return true

func _service_finish(sector:Node)->void:
    if current_route!=SERVICE or changing or sector!=get_tree().current_scene:return
    if not sector.get("escaped") or sector.get("settled"):return
    sector.set("settled",true)
    var before:=_ledger_state()
    var starting_xp:int=earnings.wallet(service_runs)
    var reserve:bool=sector.get("extracted_backup")==true
    var lane:Node=sector.get("channel")
    var clean:bool=reserve and is_instance_valid(lane) and lane.call("eligible")==true
    var redeemed:bool=sector.call("used_code")==true and service_codes>0
    var banked:bool=reserve and sector.get("bank").sealed==true
    var claimed:bool=service_due and sector.get("bank").picked==true
    var fallback:bool=service_due and not claimed
    # Unopened on extraction? Settle yesterday's record for the ordinary
    # one code. Claiming the locker is worth that base code plus one.
    service_codes+=int(reserve and not banked)+int(service_due)+int(claimed)-int(redeemed)
    service_bonuses+=int(claimed)
    service_tracks+=int(clean)
    service_codes+=int(clean)
    service_due=banked
    service_runs+=1
    if reserve:service_logs+=1
    var prior:int=earnings.step
    var next:=prior
    var mission:Node=sector.get("contract")
    if is_instance_valid(mission):
        next=mission.call("outcome",banked,claimed)
    if prior==3 and next==4:service_codes+=earnings.THANKS
    if not earnings.commit(_ledger_state(),false,next):
        service_runs=before.exits
        service_logs=before.recovered
        service_codes=before.codes
        service_due=before.due
        service_bonuses=before.bonuses
        service_tracks=before.get("tracks",0)
        last_service="Смена не сохранена. Баланс и коды не изменились."
        shift_receipt={"failed":true}
        print("SERVICE RETURN not saved; history unchanged")
        _launch(HUB)
        return
    if prior==1 and next==2:signal_return="Запись передана. В следующей смене забери ответ в тайнике."
    if prior==2 and next==1:signal_return="Сеанс пропущен. Отправь новую запись. Коды за смену сохранены."
    if prior==2 and next==2:signal_return="Передана новая запись. Следующий тайник даст ещё один шанс."
    if prior==2 and next==3:signal_return="Ответ из нижнего отсека. В следующей смене запусти маяк."
    if prior==3 and next==3:signal_return="Повтори сеанс у генератора в новой смене. Этап сохранён."
    if prior==3 and next==4:signal_return="final"
    print("SIGNAL EXIT stage=",prior," -> ",next)
    var items:=PackedStringArray()
    if prior==3 and next==4:items.append("Маяк +2")
    if claimed:items.append("Тайник +2")
    if fallback:items.append("Запись из тайника +1")
    if reserve:items.append("Тайник в следующей смене" if banked else "Архив +1")
    if clean:items.append("Прыжки +1")
    if redeemed:items.append("Код −1")
    var result:=" / ".join(items) if items.size()>0 else "Выход"
    if clean:print("STRIP PAID +1 total=",service_tracks)
    print("DISPATCH EXIT banked=",banked," claimed=",claimed," fallback=",fallback," bonuses=",service_bonuses)
    last_service="Смена %02d завершена   •   "%service_runs+result+"   •   Коды: "+str(service_codes)
    print("SERVICE RETURN shifts=",service_runs," archives=",service_logs," codes=",service_codes," spent=",redeemed," saved=true")
    shift_receipt={"id":service_runs,"xp":earnings.wallet(service_runs)-starting_xp,"wallet":earnings.wallet(service_runs),"codes":service_codes-int(before.codes),"code_total":service_codes,"banked":banked,"claimed":claimed,"archive":reserve,"fallback":fallback,"clean":clean,"redeemed":redeemed,"signal":next if next!=prior else 0}
    print("SERVICE XP exits=",service_runs," earned=",earnings.UNIT," balance=",earnings.wallet(service_runs)," buffer=",earnings.tier)
    _launch(HUB)

func _request_expedition()->void:
    if current_route!=HUB or current_page!="play" or changing or get_tree().paused:return
    _launch(SERVICE)

