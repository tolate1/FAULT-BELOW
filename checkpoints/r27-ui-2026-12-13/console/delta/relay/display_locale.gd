extends RefCounted
## Display preferences have their own record. They never imply a slot choice.
const Bank = preload("res://relay/save_slots.gd")
const PATH := "user://station-display-v1.cfg"
const ENGLISH := {
    "Авария в бункере. Доберись до шлюза.": "The bunker is failing. Reach the airlock.",
    "Сервисный путь D-14 пройден. Шлюз открыт.": "D-14 service route complete. Airlock open.",
    "Пропустить обучение и сразу попасть в хаб.": "Skip the tutorial and head straight to the hub.",
    "Питание восстановлено. Путь в хаб открыт.": "Power restored. The way to the hub is open.",
    "Экран, звук и тряска камеры.": "Display, sound and camera shake.",
    "Посмотреть расположение комнат и своё направление.": "See the rooms and your heading.",
    "Закрыть игру.": "Close the game.",
    "Вернуться в игру с того же места.": "Return to where you paused.",
    "Вернуться на главный экран.": "Return to the title screen.",
    "Посмотреть управление.": "Review the controls.",
    "Сила толчка при обвале в обучении. Меняй стрелками или нажатием.": "Set the cave-in shake. Use arrows or click.",
    "Меняй громкость мышью или стрелками ← и →.": "Adjust with the mouse or ← and →.",
    "Переключить оконный и полноэкранный режим.": "Switch between full screen and a window.",
    "Без сглаживания нагрузка на видеокарту ниже.": "Turning this off reduces the load on the GPU.",
    "Вернуться назад.": "Go back.",
    "Назад к выбору. Текущий слот не изменится.": "Back to slot selection. The active slot will not change.",
    "Начни с поста связи. Награды и покупки сохранятся.": "Start at Comms. Your rewards and purchases stay.",
    "Начало маршрута: пост связи.": "Starting point: Comms Station.",
    "Пропуск не засчитывает прохождение урока.": "Skipping will not mark the tutorial complete.",
    "Продолжить с сохранёнными наградами.": "Continue with your saved rewards.",
    "Текущий этап начнётся заново при следующем входе.": "This section will restart the next time you enter.",
    "Выйти из игры на рабочий стол?": "Quit to desktop?",
    "Не удалось открыть сцену. Проверь комплект файлов.": "Could not load this area. Check your game files.",
    "Не удалось сохранить настройки устройства.": "Could not save device settings.",
    "ЭКСПЕДИЦИЯ": "EXPEDITION",
    "ОБУЧЕНИЕ": "TUTORIAL",
    "ХАБ": "HUB",
    "ПОДЗЕМНЫЙ КОМПЛЕКС": "UNDERGROUND COMPLEX",
    "Начать обучение": "Start tutorial",
    "Перейти в хаб": "Go to hub",
    "Слот %02d": "Slot %02d",
    "Настройки": "Settings",
    "Выход": "Quit",
    "АКТИВЕН СЛОТ %02d": "ACTIVE SLOT %02d",
    "СОХРАНЕНИЯ": "SAVE SLOTS",
    "Назад": "Back",
    "ПРОДОЛЖИТЬ": "CONTINUE",
    "НОВАЯ ИГРА": "NEW GAME",
    "СЛОТ %02d": "SLOT %02d",
    "Повторить обучение": "Replay tutorial",
    "Отмена": "Cancel",
    "Смены, опыт и покупки хранятся отдельно.\nНастройки общие для всех слотов.": "Separate shifts, XP and purchases.\nSettings apply to all three slots.",
    "ПАУЗА": "PAUSED",
    "Продолжить": "Resume",
    "Схема хаба": "Hub map",
    "Управление": "Controls",
    "В главное меню": "Main menu",
    "НАСТРОЙКИ": "SETTINGS",
    "Громкость": "Volume",
    "На весь экран": "Full screen",
    "Да": "On",
    "Нет": "Off",
    "Сглаживание": "Anti-aliasing",
    "Выкл.": "Off",
    "Тряска камеры": "Camera shake",
    "Слабая": "Low",
    "Обычная": "Normal",
    "УПРАВЛЕНИЕ": "CONTROLS",
    "Движение": "Move",
    "Пробел": "Space",
    "Прыжок в обучении": "Jump in tutorial",
    "Присесть: обучение и хаб": "Crouch: tutorial and hub",
    "Фонарь в обучении": "Flashlight in tutorial",
    "Взаимодействовать": "Interact",
    "Пауза": "Pause",
    "Мышь": "Mouse",
    "Обзор": "Look around",
    "Прыжок": "Jump",
    "Присесть (удерживай)": "Crouch (hold)",
    "M / Ь": "M",
    "Фонарь": "Flashlight",
    "Пульт или шлюз": "Console or airlock",
    "Присесть": "Crouch",
    "ВЫЙТИ В МЕНЮ?": "LEAVE TO MENU?",
    "Остаться в игре": "Stay in game",
    "ЗАКРЫТЬ ИГРУ?": "QUIT GAME?",
    "Выйти из игры": "Quit game",
    "ЗАГРУЗКА": "LOADING",
    "УЗЕЛ СВЯЗИ": "RELAY STATION",
    "ПОСТ СВЯЗИ": "COMMS STATION",
    "ОШИБКА ЗАГРУЗКИ": "LOAD FAILED",
    "Не читается": "Unavailable",
    "Смены: %d": "Shifts: %d",
    "Смены: %d   ·   %d XP": "Shifts: %d   ·   %d XP",
    "Урок пройден": "Tutorial cleared",
    "Новая игра": "New game",
    "Файл сохранения не читается. Выбери другой слот. Этот не будет перезаписан.": "Cannot read this save. Choose another slot. This one has not been changed.",
    "Свободный слот. Начни обучение с поста связи или сразу перейди в хаб.": "Empty slot. Start at Comms or go straight to the hub.",
    "Урок: пройден": "Tutorial: done",
    "Урок: D-14": "Tutorial: D-14",
    "Урок: не пройден": "Tutorial: not done",
    "Буфер: %d/3   •   Коды: %d": "Buffer: %d/3   •   Codes: %d",
    "Сигнал: завершён": "Signal: complete",
    "Сигнал: %d/3": "Signal: %d/3",
    "Ждёт тайник": "Cache ready",
    "Данные изменились. Проверь слот ещё раз.": "Save changed. Please check the slot again.",
    "Не удалось сохранить итог урока. Прежние записи на месте.": "Tutorial could not be saved. Old data is intact.",
    "Не удалось прочитать выбор слота. Открыт слот 01.": "Could not read the active slot. Opened slot 01.",
    "Слот не читается. Сохранение не изменено.": "Cannot read this save. No data was changed.",
    "Профиль изменился. Открой список заново.": "Save changed. Reopen the list.",
    "Слот уже выбран в другом окне. Перезапусти игру.": "Slot selected in another window. Restart the game.",
    "Не удалось выбрать слот. Файлы прогресса не изменены.": "Could not select this slot. Progress was not changed.",
    "Играть": "Play",
    "Выбери слот и начни обучение или перейди в хаб.": "Choose a slot to start training or go straight to the hub.",
    "Сменить язык меню. Подсказки в игре остаются на русском.": "Change menu language. In-game prompts stay in Russian.",
    "Выбор языка действует только до выхода. Проверь доступ к файлам.": "Language can only be changed for this session. Check write access.",
    "Слот недоступен. Нажми «Играть» и выбери другой.": "Save unavailable. Select Play to choose a different slot.",
    "Пропустить и перейти в хаб": "Skip and enter hub",
    "Подключение…": "Connecting…",
    "Загрузка ресурсов…": "Loading resources…",
    "Подготовка сектора…": "Preparing sector…",
    "Проверка входа…": "Checking entry…",
    "Готово": "Ready",
    "ЭТАПОВ ГОТОВО  %d / 4": "STAGES READY  %d / 4",
    "Время загрузки: %.1f с": "Load time: %.1f s",
    "Чтение ресурсов: %.1f с": "Reading resources: %.1f s",
    "Ресурсы загружены за %.1f с": "Resources loaded in %.1f s",
    "Сектор подготовлен за %.1f с": "Sector prepared in %.1f s"
}

const MENU_COPY := {
    "АКТИВЕН СЛОТ %02d": ["АКТИВЕН СЛОТ %02d", "ACTIVE SLOT %02d"],
    "  /  АКТИВЕН": ["  /  АКТИВЕН", "  /  ACTIVE"],
    "Данные не изменены": ["Данные не изменены", "No changes saved"],
    "Свободен": ["Свободен", "Empty"],
    "Старт: пост связи": ["Старт: пост связи", "Start: Comms"],
    "Esc  Назад": ["Esc  Назад", "Esc  Back"],
    "  /  Тайник": ["  /  Тайник", "  /  Cache"],
    "АУДИО": ["АУДИО", "AUDIO"],
    "ЛИСТ_СОХРАНЕНИЙ": ["СОХРАНЕНИЯ", "SAVES"],
    "D-14 ПРОЙДЕН": ["D-14 ПРОЙДЕН", "D-14 CLEAR"],
    "РЕЗЕРВ D-14": ["РЕЗЕРВ D-14", "D-14 CLEAR"],
    "ОБУЧЕНИЕ ПРОЙДЕНО": ["ОБУЧЕНИЕ ПРОЙДЕНО", "TUTORIAL CLEAR"],
    "СМЕНЫ %02d": ["СМЕНЫ %02d", "SHIFTS %02d"],
    "НЕ ЧИТАЕТСЯ": ["НЕ ЧИТАЕТСЯ", "UNREADABLE"],
    "ДОСТУПНОСТЬ": ["ДОСТУПНОСТЬ", "ACCESSIBILITY"],
    "ЭКРАН": ["ЭКРАН", "DISPLAY"],
    "← / →   Изменить": ["← / →   Изменить", "← / →   Adjust"],
    "СМЕНА %02d / В ХАБЕ": ["СМЕНА %02d / В ХАБЕ", "SHIFT %02d / HUB"],
    "ИТОГ НЕ СОХРАНЁН": ["ИТОГ НЕ СОХРАНЁН", "RESULT NOT SAVED"],
    "Баланс без изменений": ["Баланс без изменений", "Balance unchanged"],
    "ОПЫТ": ["ОПЫТ", "XP"],
    "КОДЫ": ["КОДЫ · ВСЕГО", "CODES · TOTAL"],
    "ОПЫТ · БАЛАНС": ["ОПЫТ · БАЛАНС", "XP · BALANCE"],
    "Запись +1": ["Запись +1", "Record +1"],
    "Прыжки +1": ["Прыжки +1", "Jump route +1"],
    "Расход −1": ["Расход −1", "Spent −1"],
    "Тайник в следующей смене": ["Тайник в следующей смене", "Cache next shift"],
    "Тайник забран": ["Тайник забран", "Cache recovered"],
    "Архив извлечён": ["Архив извлечён", "Archive recovered"],
    "Войти в экспедицию": ["Войти в экспедицию", "Enter expedition"],
    "Экспедиция: прямо до шлюза": ["Экспедиция: прямо до шлюза", "Expedition: straight to airlock"],
    "Авария в бункере. Доберись до шлюза.": ["Доберись до шлюза","Reach the airlock"],
    "Начни с поста связи. Награды и покупки сохранятся.": ["Награды и покупки сохранятся","Keep rewards and purchases"],
    "Начало маршрута: пост связи.": ["Пост связи","Comms"],
    "Пропуск не засчитывает прохождение урока.": ["Урок не засчитается","Tutorial stays incomplete"],
    "Продолжить с сохранёнными наградами.": ["Сохранённый прогресс","Saved progress"],
    "Текущий этап начнётся заново при следующем входе.": ["Этап начнётся заново","Current section restarts"],
    "Не удалось открыть сцену. Проверь комплект файлов.": ["Проверь файлы игры","Check game files"],
    "Не удалось сохранить настройки устройства.": ["Настройки не сохранены","Settings not saved"],
    "ПОДЗЕМНЫЙ КОМПЛЕКС": ["СТАНЦИЯ","STATION"],
    "Пропустить и перейти в хаб": ["Пропустить обучение","Skip tutorial"],
    "На весь экран": ["Полный экран","Full screen"],
    "Взаимодействовать": ["Действие","Use"],
    "Фонарь в обучении": ["Фонарь","Flashlight"],
    "Прыжок в обучении": ["Прыжок","Jump"],
    "Присесть (удерживай)": ["Присесть · удерж.","Crouch · hold"],
    "В главное меню": ["Главное меню","Main menu"],
    "Продолжить": ["Продолжить","Resume"],
    "Схема хаба": ["Карта станции","Station map"],
    "Остаться в игре": ["Продолжить игру","Stay in game"],
    "Выйти из игры": ["Выйти","Quit"],
    "ПОСТ СВЯЗИ": ["ПОСТ СВЯЗИ","COMMS"],
    "УЗЕЛ СВЯЗИ": ["ВЫЛАЗКА","SHIFT"],
    "ОШИБКА ЗАГРУЗКИ": ["СЕКТОР НЕДОСТУПЕН","AREA UNAVAILABLE"],
    "Не читается": ["Недоступен","Unavailable"],
    "Новая игра": ["Свободен","Empty"],
    "Урок пройден": ["Урок пройден","Tutorial cleared"],
    "Урок: пройден": ["Урок: пройден","Tutorial: cleared"],
    "Урок: D-14": ["Урок: D-14","Tutorial: D-14"],
    "Урок: не пройден": ["Урок: не пройден","Tutorial: open"],
    "Начать обучение": ["Начать обучение","Start tutorial"],
    "Повторить обучение": ["Повторить урок","Replay tutorial"],
    "Перейти в хаб": ["В хаб","Enter hub"],
    "Смены, опыт и покупки хранятся отдельно.\nНастройки общие для всех слотов.": ["",""],
    "Свободный слот. Начни обучение с поста связи или сразу перейди в хаб.": ["",""],
    "Не удалось прочитать выбор слота. Открыт слот 01.": ["Открыт слот 01","Slot 01 selected"],
    "Файл сохранения не читается. Выбери другой слот. Этот не будет перезаписан.": ["Ошибка чтения. Слот не изменён.","Save unreadable. No changes."],
    "Профиль изменился. Открой список заново.": ["Открой список заново","Reopen save slots"],
    "Слот уже выбран в другом окне. Перезапусти игру.": ["Слот занят. Перезапусти игру.","Slot in use. Restart game."],
    "Не удалось выбрать слот. Файлы прогресса не изменены.": ["Слот не выбран. Прогресс сохранён.","Slot not selected. Progress kept."],
    "Слот недоступен. Нажми «Играть» и выбери другой.": ["Выбери другой слот","Choose another slot"],
    "Выбор языка действует только до выхода. Проверь доступ к файлам.": ["Язык не сохранён","Language not saved"],
    "Сигнал: завершён": ["Сигнал: принят","Signal: received"],
    "ПОДГОТОВКА": ["ПОДГОТОВКА","PREPARING"],
    "Подготовка…": ["Подготовка…","Preparing…"],
}

var current:="ru"
var welcome:=false
var write_failed:=false
var state:Dictionary

func boot(bank:Bank)->void:
    state=bank._snapshot(PATH)
    if state.sig!="" or not state.valid:
        var data:ConfigFile=state.data
        var language:Variant=data.get_value("display","menu",null)
        var version:Variant=data.get_value("display","version",0)
        state.valid=state.valid and typeof(version)==TYPE_INT and version==1 and typeof(language)==TYPE_STRING and language in ["ru","en"]
        if state.valid:current=language
        else:write_failed=true
        return
    # R20 and earlier: do not ask a returning player to onboard again.
    for p in Bank.LOGS+Bank.TRAINING+[Bank.SETTINGS,Bank.INDEX]:
        if FileAccess.file_exists(p) or FileAccess.file_exists(p+".prev"):return
    welcome=true

func choose(bank:Bank, code:String)->void:
    if code not in ["ru","en"]:return
    welcome=false
    current=code
    if not bank._same(state):
        write_failed=true
        return
    if state.sig!="" and state.data.get_value("display","menu","")==code and not state.backup:
        write_failed=false
        return
    var saved:=bank._copy(state)
    saved.set_value("display","version",1)
    saved.set_value("display","menu",code)
    write_failed=not bank._publish(state,saved)

func tr_menu(original:String)->String:
    if MENU_COPY.has(original):return String(MENU_COPY[original][1 if current=="en" else 0])
    return ENGLISH.get(original,original) if current=="en" else original

class Flag extends Control:
    var code:="ru"
    func _ready()->void:
        mouse_filter=Control.MOUSE_FILTER_IGNORE
        clip_contents=true
    func _draw()->void:
        if code=="ru":
            draw_rect(Rect2(0,0,30,6),Color("#f3f6f3"))
            draw_rect(Rect2(0,6,30,6),Color("#245aa8"))
            draw_rect(Rect2(0,12,30,6),Color("#bc3037"))
        else:
            draw_rect(Rect2(0,0,30,18),Color("#153367"))
            var red:=Color("#bf263e")
            var white:=Color("#f0f1ed")
            for t in [1,-1]:
                var a:=Vector2(15,9)
                var v:=Vector2(17,10.2*t)
                draw_line(a-v,a+v,white,4.5,true)
                var n:=v.normalized().orthogonal()*.8
                draw_line(a-v+n,a+n,red,1.6,true)
                draw_line(a-n,a+v-n,red,1.6,true)
            for c in [white,red]:
                var w:=4. if c==white else 2.
                draw_rect(Rect2(15-w,0,2*w,18),c)
                draw_rect(Rect2(0,9-w,30,2*w),c)
        draw_rect(Rect2(0,0,30,18),Color("#17191376"),false,1.)

class Drift extends Control:
    ## A few warm motes caught in the light on the title plate only. Never
    ## alter gameplay lighting or the frozen frame behind the pause screen.
    var elapsed:=0.
    func _ready()->void:
        mouse_filter=Control.MOUSE_FILTER_IGNORE
    func _process(delta:float)->void:
        if not is_visible_in_tree():return
        elapsed+=minf(delta,.08)
        queue_redraw()
    func _draw()->void:
        var ratio:=maxf(size.x/1120.,size.y/700.)
        var margin:=(size-Vector2(1120,700)*ratio)*.5
        for i in 23:
            var t:=fposmod(.61803*i+elapsed*(.037+.006*(i%5)),1.)
            var x:=985.-fmod(83.23*i,249.)-67.*t+sin(i+5.*t)*14.
            var y:=197.+t*257.+43.*sin(i*.83)
            var a:=sin(t*PI)*(.35+.4*(x-660.)/330.)
            var p:=margin+Vector2(x,y)*ratio
            var r:=ratio*(.67+.17*(i%4))
            draw_circle(p,2.2*r,Color(1.,.77,.39,a*.065))
            draw_circle(p,r,Color(.95,.84,.6,a*.40),true,-1.,true)

