extends SceneTree
const UiLocale=preload("res://src/ui_locale.gd")
const AbilityHud=preload("res://src/ability_hud.gd")
var failures: int=0
func check(ok: bool,label: String) -> void:
 if not ok:
  failures+=1
  push_error(label)
func format_tokens(value: String) -> Array[String]:
 var regex:=RegEx.new()
 regex.compile("%(?:%|[+-]?(?:[0-9]+)?(?:\\\\.[0-9]+)?[dsf])")
 var result: Array[String]=[]
 for found in regex.search_all(value):
  result.append(found.get_string())
 return result
func fits_line(font: Font,value: String,max_width: float,initial_size: int) -> bool:
 var size:=initial_size
 while size>10 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x>max_width:
  size-=1
 return font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,size).x<=max_width
func _initialize() -> void:
 check(UiLocale.normalize("ru")=="ru","Russian locale is supported")
 check(UiLocale.normalize("invalid")=="en","Invalid locale falls back to English")
 check(UiLocale.message("en","FIELD ARCHIVE")=="FIELD ARCHIVE","English fallback remains unchanged")
 check(UiLocale.message("ru","FIELD ARCHIVE")=="ПОЛЕВОЙ АРХИВ","Archive title is translated")
 check(UiLocale.message("ru","Save unavailable")=="Сохранение недоступно","Safe-save errors are translated")
 check(UiLocale.message("ru","Finish active combat first")=="Сначала завершите бой","Combat save gate is translated")
 check(UiLocale.message("ru","Sector 2 / 3: Research complex | CHECKPOINT SAVED")=="Sector 2 / 3: Research complex | КОНТРОЛЬНАЯ ТОЧКА СОХРАНЕНА","Checkpoint suffix is translated without altering the formatted sector prefix")
 check(UiLocale.message("ru","Reactor stabilization: success")=="Стабилизация реактора: успешно","World-event result is translated")
 check(UiLocale.message("ru","Power routing / ACTIVE")=="Переключение питания / АКТИВНО","World-event marker is translated")
 check(UiLocale.message("ru","STABILIZING 4.5 s / Stay near terminal")=="СТАБИЛИЗАЦИЯ 4.5 с / Оставайтесь рядом с терминалом","Reactor progress is translated")
 check(UiLocale.message("ru","DEFEND / 12.4 s / Integrity 85% / 2 left")=="ЗАЩИТА / 12.4 с / Целостность 85% / Осталось 2","Defense progress is translated")
 check(UiLocale.message("ru","HUNT / 5.0 s / 1 left")=="ОХОТА / 5.0 с / Осталось 1","Hunt progress is translated")
 check(UiLocale.message("ru","ROUTE / 8.0 s / Next B (1/3)")=="МАРШРУТ / 8.0 с / Следующая точка B (1/3)","Route progress is translated")
 check(UiLocale.message("ru","6.0 s / RETURN TO TERMINAL")=="6.0 с / ВЕРНИТЕСЬ К ТЕРМИНАЛУ","Timed route return is translated")
 var event_text: String="Required channel: A\nT: cycle | E: Route channel A"
 check(UiLocale.message("ru",event_text)=="Требуемый канал: A\nT: сменить вариант | E: Направить питание по каналу A","Event selection instructions are translated")
 check(UiLocale.message("ru","Card: Calibration")=="Карта: Калибровка","Dynamic card reward is translated")
 check(UiLocale.message("ru","Cleansed Broken mirror")=="Очищено: Разбитое зеркало","Dynamic cleanse reward is translated")
 check(UiLocale.message("ru","Blueprint: Compact SMG")=="Чертёж: Компактный ПП","Dynamic blueprint reward is translated")
 check(UiLocale.message("ru","+75 CR")=="+75 кредитов","Dynamic credit reward is translated")
 check(UiLocale.message("ru","+20 HP / +36 ammo")=="+20 HP / +36 патронов","Dynamic supply reward is translated")
 check(UiLocale.message("ru","Movement course complete — 9.42s")=="Полоса препятствий пройдена — 9.42 с","Dynamic training result is translated")
 var viewport_sizes: Array[Vector2]=[Vector2(1280,720),Vector2(2560,1080),Vector2(960,540),Vector2(816,420),Vector2(640,360)]
 for viewport_size in viewport_sizes:
  var factor:=AbilityHud.effective_scale(1.5,viewport_size)
  var y:=viewport_size.y-104.0*factor
  var panels: Array[Rect2]=[
   Rect2(Vector2(24*factor,y),Vector2(230,80)*factor),
   Rect2(Vector2(viewport_size.x*0.5-142*factor,y),Vector2(284,80)*factor),
   Rect2(Vector2(viewport_size.x-254*factor,y),Vector2(230,80)*factor)]
  check(panels[0].end.x<=panels[1].position.x+0.01 and panels[1].end.x<=panels[2].position.x+0.01,"HUD panels do not overlap at "+str(viewport_size))
  for panel in panels:
   check(panel.position.x>=0 and panel.position.y>=0 and panel.end.x<=viewport_size.x+0.01 and panel.end.y<=viewport_size.y+0.01,"HUD panel remains inside "+str(viewport_size))
 var font: Font=ThemeDB.fallback_font
 var map_legend:=UiLocale.message("ru","W Wheel  P Cleanser  + Supply  ! Event  K Key vault")
 var run_objective:=UiLocale.message("ru","Clear combat rooms · %d/2")%1
 var ability_line:=UiLocale.message("ru","Q  %s  |  J %s x%d")%["Бастион","ЭМИ-ретранслятор",3]
 var ability_state:=UiLocale.message("ru","%s  |  G %s x%d")%["АКТИВНО 4.5 с","ГРАВИТАЦИЯ",2]
 check(fits_line(font,map_legend,284,11),"Expanded Russian minimap legend fits its panel")
 check(fits_line(font,run_objective,400,19),"Russian expedition objective fits the heading")
 check(fits_line(font,ability_line,260,14),"Long Russian ability/device line fits HUD center panel")
 check(fits_line(font,ability_state,260,14),"Russian ability/grenade state line fits HUD center panel")

 for key in UiLocale.RU:
  check(format_tokens(str(key))==format_tokens(str(UiLocale.RU[key])),"Translation placeholders match: "+str(key))
 print("Localization failures: ",failures,"; catalog entries: ",UiLocale.RU.size())
 quit(1 if failures>0 else 0)
