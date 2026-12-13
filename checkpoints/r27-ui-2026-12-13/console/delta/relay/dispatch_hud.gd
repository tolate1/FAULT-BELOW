extends CanvasLayer
## Presentation only. Source labels remain visible to game code; text and
## scene/actor state are never assigned. Unknown stock cues stay native.
const PAPER := Color("#e6e1d5")
const MUTE := Color("#bfc2b5")
const RUST := Color("#cb8658")
const WARN := Color("#d2aa71")
const PLATE := Color("#151817ed")
const EDGES := Color("#a5aa9868")
const EMPTY := ["","","",""]
const COPY := {
    "Авария в бункере • Доберись до шлюза": ["g","","Доберись до шлюза","Reach the airlock"],
    "Выйди с поста связи": ["g","","Выйди с поста связи","Leave Comms"],
    "Обойди провал справа": ["g","","Обойди провал справа","Go around the gap"],
    "Крепления сорваны": ["n","","Решётка снята","Grate removed"],
    "Возврат к краю провала": ["n","","Возврат к краю","Returned to the edge"],
    "Возврат перед провалом. Держись дорожки справа.": ["n","","Возврат к краю","Returned to the edge"],
    "Провал": ["w","","Провал","Drop"],
    "W • Вперёд до приземления": ["a","W","Держи ход","Keep moving"],
    "Встань для прыжка / Обход справа": ["g","","Встань или обойди справа","Stand or go right"],
    "С белой черты: W + Пробел / Обход справа": ["a","W + SPACE","Прыжок с белой черты","Jump from the white line"],
    "W + Пробел • Прыгай сейчас": ["a","W + SPACE","Прыгай","Jump now"],
    "Дойди до лестницы А": ["g","","Дойди до лестницы А","Reach ladder A"],
    "Обернись к проходу": ["g","","Развернись к проходу","Face the passage"],
    "D • К правой стене": ["a","D","К правой стене","Move right"],
    "Держись жёлтой линии": ["g","","Иди по жёлтой линии","Follow the yellow line"],
    "W • По жёлтой линии": ["a","W","По жёлтой линии","Follow the yellow line"],
    "Поднимись на верхнюю площадку": ["g","","Поднимись на площадку","Reach the landing"],
    "Поднимись к низкой балке": ["g","","Поднимись к балке","Reach the beam"],
    "W • Поднимись по поперечному маршу": ["a","W","Поднимись по маршу","Climb the stairs"],
    "Удерживай Ctrl, чтобы пройти под балкой": ["a","CTRL","Пригнись под балкой","Crouch under the beam"],
    "Подойди к люку воздуховода": ["g","","Найди люк","Find the vent hatch"],
    "Ctrl • Пролезь в открытый канал": ["a","CTRL","Пролезь в канал","Crawl into the vent"],
    "Подойди к решётке справа": ["g","","Подойди к решётке справа","Approach the grate on the right"],
    "Решётка за спиной": ["g","","Развернись к решётке","Face the grate"],
    "Повернись вправо к решётке": ["g","","Люк справа","Hatch to the right"],
    "Повернись влево к решётке": ["g","","Люк слева","Hatch to the left"],
    "Подойди к решётке внизу": ["g","","Спустись к решётке","Reach the lower grate"],
    "E • Сорви решётку воздуховода": ["a","E","Сорви решётку","Pull off the grate"],
    "E • Выбей выходную решётку": ["a","E","Сними выходную решётку","Remove the exit grate"],
    "Дверь завалена. Справа есть вентиляция": ["g","","Иди в люк справа","Use the vent on the right"],
    "Ctrl + W • Проползи в канал": ["a","CTRL + W","Проползи в канал","Enter the vent"],
    "Ctrl + W • Ползи до поворота": ["a","CTRL + W","До поворота","Crawl to the turn"],
    "Ctrl + W • Вдоль шахты": ["a","CTRL + W","Ползи вперёд","Crawl forward"],
    "Ctrl + W • Спустись в мастерскую": ["a","CTRL + W","Спустись в мастерскую","Drop into the workshop"],
    "Ctrl + W • К выходной решётке": ["a","CTRL + W","К выходной решётке","Head for the exit grate"],
    "Поверни налево": ["g","","Налево","Turn left"],
    "Поверни направо": ["g","","Направо","Turn right"],
    "Развернись к выходу": ["g","","Развернись к выходу","Face the exit"],
    "W • Ползи до выхода": ["a","W","Ползи до выхода","Crawl to the exit"],
    "Выход из канала за спиной": ["g","","Развернись к выходу","Face the exit"],
    "Выход из канала справа": ["g","","Выход справа","Exit on the right"],
    "Выход из канала слева": ["g","","Выход слева","Exit on the left"],
    "D • Сместись вправо к решётке": ["a","D","К решётке","Move to the grate"],
    "A • Сместись влево к решётке": ["a","A","К решётке","Move to the grate"],
    "Резерв D-14 • Подойди к щиту слева от верстака": ["g","","Щит D-14 слева от верстака","D-14 panel: left of the bench"],
    "D-14 заперта • Нужен резерв у верстака": ["g","","Запусти резерв у верстака","Start backup at the bench"],
    "Удерживай E • Запусти резерв D-14": ["a","E","Резерв · удерживай","Start backup · hold"],
    "Удерживай E • Отпусти между рисками": ["a","E","Отпусти на зелёной метке","Release in the green band"],
    "Рано. Отпусти E между рисками": ["w","E","Рано. Отпусти на зелёной метке","Too soon. Release in the green band"],
    "Поздно. Повтори на зелёной метке": ["w","E","Поздно. Повтори на зелёной метке","Too late. Retry in the green band"],
    "Отпусти E сейчас": ["a","E","Отпусти сейчас","Release now"],
    "Поздно • Отпусти E и попробуй снова": ["w","E","Отпусти и повтори","Release and retry"],
    "Поздно. Удерживай E ещё раз": ["w","E","Поздно. Повтори","Too late. Retry"],
    "Рано. Удерживай E ещё раз": ["w","E","Рано. Повтори","Too soon. Retry"],
    "Резерв отключён. Удерживай E заново": ["w","E","Резерв сброшен. Повтори","Backup reset. Retry"],
    "Резерв включён • Подойди к двери D-14": ["g","","Иди к D-14","Go to D-14"],
    "E • Открыть D-14": ["a","E","Открой D-14","Open D-14"],
    "D-14 открывается…": ["n","","D-14 открывается","D-14 opening"],
    "D-14 открыта • Войди в генераторную": ["g","","Войди в генераторную","Enter the generator room"],
    "Пройди за генератор • Зажги обе лампы": ["g","","Пройди за генератор","Go behind the generator"],
    "Обойди генератор слева • Зажги обе лампы": ["g","","Обойди генератор слева","Pass left of the generator"],
    "Два рычага на стене за спиной": ["g","","Рычаги за спиной","Levers behind you"],
    "Зажги обе лампы • Слева обе, справа только II": ["g","","Зажги обе лампы","Light both lamps"],
    "E • Переключить обе": ["a","E","Переключи I и II","Toggle I and II"],
    "E • Переключить II": ["a","E","Переключи II","Toggle II"],
    "Обе горят • Вернись к щиту у входа": ["g","","Вернись к щиту у входа","Return to the entry panel"],
    "Подойди ближе к пульту шлюза": ["g","","Подойди к пульту","Approach the console"],
    "Подойди ближе к щиту": ["g","","Подойди к щиту","Approach the panel"],
    "Вернись к щиту в генераторной": ["g","","Вернись к щиту","Return to the panel"],
    "Подай питание на шлюз • Щит на правой стене": ["g","","Подай питание со щита справа","Power the airlock at the right panel"],
    "Подай питание в генераторной": ["g","","Подай питание в генераторной","Start power in the generator room"],
    "Нет питания • Вернись в генераторную": ["w","","Нет питания. В генераторную","No power. Return to generator"],
    "Нет питания. Включи щит в генераторной.": ["w","","Нет питания · Щит в генераторной","No power · Generator panel"],
    "E Включить питание шлюза": ["a","E","Подай питание","Power the airlock"],
    "Генератор набирает обороты…": ["n","","Генератор запускается","Generator starting"],
    "Питание подано. Иди к шлюзу.": ["n","","Питание подано","Power online"],
    "Питание подано. Шлюз в конце прохода.": ["g","","Иди к шлюзу","Head to the airlock"],
    "Питание есть • Пульт справа от шлюза": ["g","","Пульт справа от шлюза","Console right of the airlock"],
    "Разблокируй шлюз": ["g","","Открой шлюз","Open the airlock"],
    "E Открыть шлюз": ["a","E","Открой шлюз","Open the airlock"],
    "Шлюз открывается…": ["n","","Шлюз открывается","Airlock opening"],
    "Пройди через шлюз": ["g","","Пройди через шлюз","Go through the airlock"],
    "E Взяться за лестницу": ["a","E","Взяться за лестницу","Grip the ladder"],
    "W Подъём · E Взяться": ["a","W / E","Поднимись","Climb"],
    "S Спуск · E Взяться": ["a","S / E","Спустись","Descend"],
    "W / S Подъём / спуск · E Отпустить": ["a","W / S","Вверх / вниз","Climb / descend","E:RELEASE"],
    "WASD Движение · Пробел Прыжок · F Фонарь": ["h","","WASD  Движение     ПРОБЕЛ  Прыжок     F  Фонарь","WASD  Move     SPACE  Jump     F  Flashlight"],
}

var owner_relay: Node
var narrow: Font
var body: Font
var ink: Control
var scene: Node
var goal: Label
var notice: Label
var ladder: Label
var masks: Dictionary={}
var items: Array=[]
var meter_data: Array=[]
var lang:="ru"
var render_key:=""

func bind_relay(relay:Node,heading:Font,detail:Font)->void:
    owner_relay=relay
    narrow=heading
    body=detail

func _ready()->void:
    layer=105
    process_mode=Node.PROCESS_MODE_ALWAYS
    process_priority=200
    ink=Control.new()
    ink.name="FieldReadout"
    ink.mouse_filter=Control.MOUSE_FILTER_IGNORE
    add_child(ink)
    ink.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    ink.draw.connect(_paint)
    ink.resized.connect(ink.queue_redraw)
    ink.hide()

func _shown(c:Control)->bool:
    return is_instance_valid(c) and c.is_visible_in_tree()

func _flatten(s:String)->String:
    return " ".join(s.replace("\n"," ").replace("\t"," ").split(" ",false)).strip_edges()

func _entry(s:String)->Array:
    var name:=_flatten(s)
    if COPY.has(name):return COPY[name].duplicate()
    # F is an independent action. Do not repeat the movement cue on its own row.
    if name.begins_with("F • Фонарь / "):
        var part:=_entry(name.trim_prefix("F • Фонарь / "))
        if part[0]!="":
            part.append("F")
            return part
    if name.begins_with("E • Переключить ") and name.contains(" / I: "):
        var part:=name.split(" / ",true,1)
        var row:Array=COPY.get(part[0],EMPTY).duplicate()
        if row[0]!="":
            row.append(part[1])
            return row
    return EMPTY

func _mask(c:CanvasItem,keep:Dictionary)->void:
    if not is_instance_valid(c):return
    var id:=c.get_instance_id()
    if not masks.has(id):masks[id]=[weakref(c),c.self_modulate.a]
    keep[id]=true
    if c.self_modulate.a!=0:
        var coeff:=c.self_modulate
        coeff.a=0.
        c.self_modulate=coeff

func _restore(keep:Dictionary)->void:
    for id in masks.keys():
        if keep.has(id):continue
        var record:Array=masks[id]
        var c:=record[0].get_ref() as CanvasItem
        if is_instance_valid(c):
            var coeff:=c.self_modulate
            coeff.a=float(record[1])
            c.self_modulate=coeff
        masks.erase(id)

func _meter(keep:Dictionary)->Array:
    if not is_instance_valid(goal):return []
    for ext in goal.get_children():
        if ext is ColorRect and ext.size.is_equal_approx(Vector2(282,14)) and _shown(ext) and ext.get_child_count()==4:
            var bars:Array=[]
            for c in ext.get_children():
                if not c is ColorRect:return []
                bars.append([c.position.x,c.size.x,c.color])
            if bars.size()!=4:return []
            # Keep the original meter and band/needle bindings. Only its
            # pixels are mirrored at the new position.
            _mask(ext,keep)
            for c in ext.get_children():_mask(c,keep)
            return bars
    return []

func _process(_dt:float)->void:
    var s:=get_tree().current_scene
    var enabled:bool=is_instance_valid(owner_relay) and owner_relay.get("current_page")=="play" and not get_tree().paused and s!=null and s.scene_file_path=="res://Review.tscn"
    if not enabled:
        _restore({})
        ink.hide()
        render_key=""
        return
    if s!=scene:
        _restore({})
        scene=s
        goal=s.get("objective") as Label
        notice=s.get("notice") as Label
        ladder=s.get("ladder_note") as Label
    var display:RefCounted=owner_relay.get("display")
    lang=String(display.get("current")) if display!=null else "ru"
    var keep:Dictionary={}
    var pending:Array=[]
    for node in [goal,ladder,notice]:
        if not _shown(node):continue
        var copy:=_entry(node.text)
        if copy[0]=="":continue
        _mask(node,keep)
        if node==notice and copy[0]=="a":copy[0]="n"
        pending.append(copy)
    if pending.size()>1 and pending[0][2]==pending[1][2]:pending.remove_at(1)
    var sample:=_meter(keep)
    _restore(keep)
    var ident:=str(lang,pending,sample)
    if ident==render_key:return
    render_key=ident
    items=pending
    meter_data=sample
    ink.visible=not items.is_empty() or not sample.is_empty()
    if ink.visible:ink.queue_redraw()

func _line(text_value:String,pos:Vector2,f:Font,px:int,col:Color,cap:float)->void:
    var baseline:=f.get_ascent(px)
    ink.draw_string(f,pos+Vector2(0,baseline),text_value,HORIZONTAL_ALIGNMENT_LEFT,cap,px,col)

func _plate_line(bit:Array,where:Vector2,mult:float,limit:float)->void:
    var variant:String=bit[0]
    var k:String=bit[1]
    var wtext:String=bit[3] if lang=="en" else bit[2]
    var extra:String=bit[4] if bit.size()>4 else ""
    var px:=roundi((22.0 if variant in ["g","a","w"] else 18.0)*mult)
    var kp:=roundi(17.*mult)
    var xx:=narrow.get_string_size(wtext,HORIZONTAL_ALIGNMENT_LEFT,-1,px).x
    var prefix:=maxf(33.*mult,body.get_string_size(k,HORIZONTAL_ALIGNMENT_LEFT,-1,kp).x+17.*mult) if k!="" else 0.0
    var whole:=minf(xx+prefix+32.*mult,limit)
    var h:=roundf(39.*mult)
    ink.draw_rect(Rect2(where,Vector2(whole,h)),PLATE)
    ink.draw_rect(Rect2(where,Vector2(2.*mult,h)),WARN if variant=="w" else RUST)
    var offset:=17.*mult
    if k!="":
        ink.draw_rect(Rect2(where+Vector2(10.*mult,7.*mult),Vector2(prefix-5.*mult,h-14.*mult)),EDGES,false,1.)
        _line(k,where+Vector2(15.*mult,roundf((h-body.get_height(kp))*.5)),body,kp,PAPER,prefix)
        offset+=prefix
    _line(wtext,where+Vector2(offset,roundf((h-narrow.get_height(px))*.5)),narrow,px,WARN if variant=="w" else PAPER,maxf(16.,whole-offset-8.*mult))
    if extra=="F":
        var hint:="F   Flashlight" if lang=="en" else "F   Фонарь"
        var small:=roundi(15.*mult)
        var span:=body.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,small).x+22.*mult
        if whole+span+12.*mult<=limit:
            ink.draw_rect(Rect2(where+Vector2(whole+8.*mult,0),Vector2(span,h)),PLATE)
            _line(hint,where+Vector2(whole+19.*mult,10.*mult),body,small,MUTE,span-12.)
        else:
            _line(hint,where+Vector2(12.*mult,h+3.*mult),body,small,PAPER,limit)
    elif extra=="E:RELEASE":
        var hint:="E   Release" if lang=="en" else "E   Отпустить"
        var small:=roundi(15.*mult)
        var span:=body.get_string_size(hint,HORIZONTAL_ALIGNMENT_LEFT,-1,small).x+22.*mult
        if whole+span+12.*mult<=limit:
            ink.draw_rect(Rect2(where+Vector2(whole+8.*mult,0),Vector2(span,h)),PLATE)
            _line(hint,where+Vector2(whole+19.*mult,10.*mult),body,small,MUTE,span-12.)
        else:
            _line(hint,where+Vector2(12.*mult,h+3.*mult),body,small,PAPER,limit)
    elif extra.begins_with("I:"):
        var status:=extra
        if lang=="en":status=status.replace("ВЫКЛ","OFF").replace("ВКЛ","ON")
        var small:=roundi(15.*mult)
        var width:=body.get_string_size(status,HORIZONTAL_ALIGNMENT_LEFT,-1,small).x+18.*mult
        ink.draw_rect(Rect2(where+Vector2(0,h+3.),Vector2(width,25.*mult)),PLATE)
        _line(status,where+Vector2(9.*mult,h+6.),body,small,MUTE,width-14.)

func _paint()->void:
    if narrow==null or body==null:return
    var rect:=ink.size
    var mult:=clampf(rect.y/680.,.78,1.22)
    var left:=roundf(clampf(rect.x*.033,22.,55.))
    var top:=roundf(clampf(rect.y*.045,19.,45.))
    var limit:=minf(rect.x-left*2.,rect.x*.58)
    var low:=roundf(rect.y-86.*mult)
    var high:=top
    for role in ["g","n","a","w","h"]:
        for item in items:
            if item[0]!=role:continue
            if role in ["a","w"] and (item[1]!="" or role=="a"):
                _plate_line(item,Vector2(left,low),mult,limit)
                low-=46.*mult
            elif role=="h":
                var span:=minf(body.get_string_size(item[3] if lang=="en" else item[2],HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(15.*mult)).x+28.*mult,limit)
                ink.draw_rect(Rect2(left,rect.y-36.*mult,span,25.*mult),PLATE)
                _line(item[3] if lang=="en" else item[2],Vector2(left+13.*mult,rect.y-34.*mult),body,roundi(15.*mult),MUTE,span)
            else:
                _plate_line(item,Vector2(left,high),mult,limit)
                high+=45.*mult
    if meter_data.size()==4:
        # 282 source pixels map to a narrow 224-unit readout. Its clear band
        # and active needle still come from the actual charge, not a new timer.
        var sx:=.794*mult
        var y:=rect.y-105.*mult
        ink.draw_rect(Rect2(left,y,282.*sx,11.*mult),Color("#2c3028"))
        for i in meter_data.size():
            var b:Array=meter_data[i]
            var c:Color=b[2]
            ink.draw_rect(Rect2(left+float(b[0])*sx,y+1.*mult,float(b[1])*sx,9.*mult),c)

