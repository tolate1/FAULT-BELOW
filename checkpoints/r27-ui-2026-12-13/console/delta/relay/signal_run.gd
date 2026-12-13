extends Node
## Three shifts, three independent physical objectives. No timer on signup,
## on room entry, or on generator activation. The normal exit stays usable.
const LIMIT:=22.
const HOLD:=.8
var field
var phase:=0
var brief:Label
var pending:=false
var held:=0.
var decoded:=false
var live:=false
var flashed:=false
var expired:=false
var clock:=0.
var tries:=0
var attempts:=0
var activations:=0
var transmitter:=Vector2.ZERO
var shown:=""

func configure(game:Node)->void:
    field=game
    phase=field.relay.get("earnings").step
    var pos:Vector3=field.power.get_script().get_script_constant_map()["CONTROL_POINT"]
    transmitter=Vector2(pos.x,pos.z)
    brief=field.card(19.,97.,16,Color("#c6beb0"),1)
    brief.hide()
    print("SIGNAL BEGIN phase=",phase," near=",transmitter)

func need_decode()->bool:
    return phase==2 and field.bank.picked and field.guard!=null and field.guard.open and not decoded
# Beyond the reserve opening a player can deliberately leave without the
# reply. In the main block it is a second dotted path, not a fake hard lock.
func guide_decode()->bool:
    return need_decode() and field.actor.position.x*field.guard.dir>field.room.SIDE
func need_relay()->bool:
    return phase==3 and live and not flashed
func at_reserve()->bool:
    if not need_decode() or not field.actor.is_on_floor() or absf(field.eye.global_basis.z.y)>.8:return false
    return field.guard.panel_at(field.actor.position,field._front())==1
func at_beacon()->bool:
    if phase!=3 or not field.power.powered or not field.actor.is_on_floor():return false
    if absf(field.eye.global_basis.z.y)>.8:return false
    var d:=transmitter-Vector2(field.actor.position.x,field.actor.position.z)
    if d.x<.04 or d.length()>1.43 or absf(d.y)>.75:return false
    var look:Vector3=field._front()
    return look.x>.52 and Vector2(look.x,look.z).dot(d.normalized())>.62

func intercept(slot:int)->bool:
    if at_reserve():
        field.note_left=0.
        pending=true
        held=0.
        return true
    if phase!=3:return false
    if at_beacon():
        if not live:
            tries+=1
            live=true
            clock=LIMIT
            flashed=false
            expired=false
            field._ping("Вернись к линии "+field._side(field.required),1.02)
            print("SIGNAL START #",tries," at ",field.actor.position)
        return true
    if need_relay() and slot==field.required:
        flashed=true
        activations+=1
        field._chirp(slot)
        field._ping("Маяк принят · К шлюзу",1.1)
        print("SIGNAL CONTACT ",field.actor.position," remaining=",clock)
        return true
    return false

func release()->void:
    pending=false
    held=0.
func _notification(what:int)->void:
    if what==NOTIFICATION_PAUSED or what==NOTIFICATION_APPLICATION_FOCUS_OUT or what==NOTIFICATION_WM_WINDOW_FOCUS_OUT:release()
func tick(dt:float)->void:
    if pending:
        if not at_reserve() or not Input.is_physical_key_pressed(KEY_E):
            release()
        else:
            held+=dt
            if held>=HOLD:
                release()
                decoded=true
                attempts+=1
                field._ping("«Смена семь, мы здесь. Подайте свет!»",2.85)
                print("SIGNAL REPLY ",field.actor.position)
    if live:
        clock=maxf(0.,clock-dt)
        if clock<=0.:
            expired=true
            flashed=false
            live=false
            field._ping("Нет связи · Повтори у генератора",2.2)
            print("SIGNAL TIMEOUT ",field.actor.position)

# The assignment was accepted voluntarily at the Agent. Never change the
# physical locks or settle it here: a regular extraction is still allowed.
func reply_goal()->String:
    if phase!=2 or decoded or not field.connected or field.guard==null:return ""
    if field.guard.started and not field.guard.open:return ""
    if field.bank.due and not field.bank.picked:return "locker"
    return "answer" if need_decode() else ""

func reply_hint(slot:int)->String:
    var goal:=reply_goal()
    if goal.is_empty():return ""
    var p:Vector3=field.actor.position
    var facing:Vector3=field._front()
    var port:int=field.bank._port(p,facing)
    if port==2 and goal=="locker":return "E   •   Взять ответ · +2 на выходе"
    if port!=0 or slot!=-1:return ""
    if not field.guard.open and (field.guard.charging or field.guard.panel_at(p,facing)!=0):
        return field.guard.label(p,facing)
    var local:String=field.power.hint(p,facing)
    if local.begins_with("E "):return local
    if p.z< -18.68:
        if field.power.opened:
            if field.bank.sealed:return "За порогом: этап 2 сохранится"
            return "За порогом без ответа: возврат к этапу 1"
        if field.power.opening:return local
        if field.bank.can_bank() and p.z> -20.685:return ""
    if goal=="answer":
        if p.distance_to(field.guard.control)<1.95:return "Удерживай E у щита резерва"
        return "Вернись к дальнему щиту"
    var u:float=p.x*field.guard.dir
    if u>13.57:return "Ответ за поворотом"
    if u>5.16 and p.z> -9.66:return "К тайнику по бирюзовой линии"
    if u>5.16:return "Тайник за поворотом · M: карта"
    if p.z< -14.55:return "Вернись в галерею "+field._side(field.required)
    return "Ответ в галерее "+field._side(field.required)+" · M: карта"

func local_hint(slot:int)->String:
    if at_reserve():
        if pending:return "Приём · Держи E: %d %%"%(floori(held/HOLD*20.)*5)
        return "Удерживай E · Расшифровать"
    if phase==2:return reply_hint(slot)
    if at_beacon() and not live:
        return "E   •   %s сеанс · %d с · Линия %s"%["Повторить" if expired else "Начать",LIMIT,field._side(field.required)]
    if need_relay() and slot==field.required:return "E   •   Передать сигнал"
    return ""
func instructions()->String:
    if phase==1:
        if field.bank.sealed:return "Запись сдана"
        if field.cache_active:
            if field.remaining<=0.:return "Повтор в следующей смене"
            if not field.power.powered:return "После пуска сдай запись у шлюза"
            return "Приёмник слева от шлюза"
        if not field.connected:return "После пуска линии забери запись"
        return "Забери запись у линии "+field._side(1-field.required)
    if phase==2:
        if decoded:return "Вынеси ответ через шлюз"
        if not field.bank.picked:
            if field.bank.sealed:return "Новый тайник сохранит этап 2"
            return "Выход без ответа: возврат к этапу 1"
        if not field.guard.open:return "Подними решётки к щиту резерва"
        if field.bank.sealed:return "Новый тайник сохранит этап 2"
        if not guide_decode():return "Выход без ответа: возврат к этапу 1"
        return "Расшифруй ответ у щита резерва"
    if phase==3:
        if live:
            if flashed:return "%02d с · К шлюзу"%ceili(clock)
            return "%02d с · Передай сигнал с линии %s"%[ceili(clock),field._side(field.required)]
        if expired:return "Этап сохранён · Повтори у генератора"
        if field.power.powered:return "E у генератора · Сеанс %d с"%LIMIT
        return "Сеанс %d с · После пуска нажми E ещё раз"%LIMIT
    return ""
func refresh()->void:
    var line:="Сигнал %d/3   ·   "%phase+instructions()
    if line==shown:return
    shown=line
    brief.text=line
    brief.reset_size()
    brief.add_theme_color_override("font_color",Color("#bc9b63") if live and clock<7. else Color("#c6beb0"))
    brief.show()

# Called by the settlement transaction only after the actor crossed the exit.
func outcome(banked:bool,claimed:bool)->int:
    if phase==1:return 2 if banked else 1
    if phase==2:
        if claimed and decoded:return 3
        return 2 if banked else 1
    if phase==3:return 4 if live and flashed and clock>0. else 3
    return phase
