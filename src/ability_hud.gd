extends Control
const UiLocale=preload("res://src/ui_locale.gd")
func loc(source: String) -> String:
 return UiLocale.message(TranslationServer.get_locale(),source)
var snapshot: Dictionary={}
var training_display: bool=false
var time_left: float=0
var active_left: float=0
var cooldown_total: float=1
var charges: int=0
var devices: int=0
var device_name: String="—"
var grenade_name: String="FRAG"
var ability_name: String=""
var gun_name: String=""
var magazine: int=0
var reserve: int=0
var last_balance: int=-1
var credit_gain: int=0
var credit_left: float=0.0
var health: int=0
var armor: int=0
var shield: int=0
var status_text: String=""
var low_ammo: bool=false
var ability_binding: String="Q"
var device_binding: String="J"
var grenade_binding: String="G"
func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE
# Keep the three panels separate at every requested scale. Coordinates are
# computed in viewport space; each panel draws in its own local units.
var hud_scale: float=1.0
static func effective_scale(requested: float,viewport_size: Vector2) -> float:
 return minf(clampf(requested,0.75,1.5),minf(viewport_size.x/816.0,viewport_size.y/420.0))
func panel_rects(viewport_size: Vector2) -> Array[Rect2]:
 var factor:=effective_scale(hud_scale,viewport_size)
 var y:=viewport_size.y-104.0*factor
 return [
  Rect2(Vector2(24*factor,y),Vector2(230,80)*factor),
  Rect2(Vector2(viewport_size.x*0.5-142*factor,y),Vector2(284,80)*factor),
  Rect2(Vector2(viewport_size.x-254*factor,y),Vector2(230,80)*factor)
 ]
func line(value: String,pos: Vector2,font_size: int=16,color: Color=Color(0.9,0.94,0.92),max_width: float=206.0) -> void:
 var font:=ThemeDB.fallback_font
 var fitted:=font_size
 while fitted>10 and font.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,fitted).x>max_width:
  fitted-=1
 draw_string_outline(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,max_width,fitted,5,Color(0.035,0.055,0.06,0.92))
 draw_string(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,max_width,fitted,color)
func bar(rect: Rect2,value: float,color: Color) -> void:
 draw_rect(rect,Color(0.16,0.21,0.22))
 draw_rect(Rect2(rect.position,Vector2(rect.size.x*clampf(value,0,1),rect.size.y)),color)
func observe_credits(balance: int, delta: float) -> void:
 credit_left=maxf(0.0,credit_left-delta)
 if last_balance>=0 and balance>last_balance:
  credit_gain=(credit_gain if credit_left>0 else 0)+balance-last_balance
  credit_left=2.2
 last_balance=balance

func shield_mark(at: Vector2, tint: Color) -> void:
 var points:=PackedVector2Array([at,at+Vector2(12,0),at+Vector2(12,7),at+Vector2(6,12),at+Vector2(0,7),at])
 draw_polyline(points,tint,1.35,true)

func _draw() -> void:
 if snapshot.is_empty():
  return
 var viewport_size:=get_viewport_rect().size
 var factor:=effective_scale(hud_scale,viewport_size)
 var rects:=panel_rects(viewport_size)
 var paper:=Color("#eeebd9")
 var green:=Color("#a8d58a")
 var warning:=Color("#ff7865")
 var amber:=Color("#edc680")
 var quiet:=Color("#c1cbca")
 var low_health:=float(health)/maxf(1.0,float(snapshot.max_hp))<=0.25
 if credit_left>0:
  draw_set_transform(Vector2(24,102)*factor,0.0,Vector2.ONE*factor)
  line("+%d CR"%credit_gain,Vector2.ZERO,18,amber,190.0)
 draw_set_transform(rects[0].position,0.0,Vector2.ONE*factor)
 line(str(health),Vector2(0,45),36,warning if low_health else paper,88.0)
 var icon_x:=maxf(54.0,ThemeDB.fallback_font.get_string_size(str(health),HORIZONTAL_ALIGNMENT_LEFT,-1,36).x+11.0)
 shield_mark(Vector2(icon_x,31),quiet)
 line(str(armor),Vector2(icon_x+17,43),18,quiet,46.0)
 bar(Rect2(0,52,148,5),float(health)/maxf(1.0,float(snapshot.max_hp)),warning if low_health else green)
 if low_health:
  line("! "+loc("LOW HEALTH"),Vector2(0,73),14,warning,218.0)
 elif shield>0:
  line(loc("SHIELD %d")%shield,Vector2(0,73),15,quiet)
 if devices>0:
  draw_set_transform(rects[1].position,0.0,Vector2.ONE*factor)
  line("[%s] %s ×%d"%[device_binding,device_name,devices],Vector2(76,70),14,quiet,196.0)
 draw_set_transform(rects[2].position,0.0,Vector2.ONE*factor)
 if not training_display and (active_left>0.0 or time_left>0.0):
  var state := loc("ACTIVE %.1fs")%active_left if active_left>0.0 else loc("%.1fs")%time_left
  line("[%s] %s  ·  %s"%[ability_binding,ability_name,state],Vector2(0,23),15,green if active_left>0 else amber,218.0)
  bar(Rect2(0,28,212,3),1.0-time_left/maxf(1.0,cooldown_total),green)
 elif not training_display:
  line("[%s]"%ability_binding,Vector2(0,23),14,quiet,58.0)
  draw_circle(Vector2(53,18),3.0,green)
 line(gun_name,Vector2(0,49),14,quiet,78.0)
 line(str(magazine),Vector2(91,52),31,warning if low_ammo else paper,55.0)
 line("/ %d"%reserve,Vector2(149,51),20,quiet,78.0)
 if not status_text.is_empty() or not training_display:
  line(status_text if not status_text.is_empty() else "[%s] %s ×%d"%[grenade_binding,grenade_name,charges],Vector2(0,72),14,amber if not status_text.is_empty() else quiet,218.0)
 draw_set_transform(Vector2.ZERO)
