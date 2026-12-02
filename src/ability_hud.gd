extends Control
const UiLocale=preload("res://src/ui_locale.gd")
func loc(source: String) -> String:
 return UiLocale.message(TranslationServer.get_locale(),source)
var snapshot: Dictionary={}
var time_left: float=0
var active_left: float=0
var cooldown_total: float=1
var charges: int=0
var devices: int=0
var device_name: String="—"
var grenade_name: String="FRAG"
var ability_name: String=""
var gun_name: String=""
var ammo: String=""
var health: int=0
var armor: int=0
var shield: int=0
var status_text: String=""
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
 draw_string(font,pos,value,HORIZONTAL_ALIGNMENT_LEFT,max_width,fitted,color)
func bar(rect: Rect2,value: float,color: Color) -> void:
 draw_rect(rect,Color(0.16,0.21,0.22))
 draw_rect(Rect2(rect.position,Vector2(rect.size.x*clampf(value,0,1),rect.size.y)),color)
func _draw() -> void:
 if snapshot.is_empty():
  return
 var viewport_size:=get_viewport_rect().size
 var factor:=effective_scale(hud_scale,viewport_size)
 var rects:=panel_rects(viewport_size)
 var bg:=Color(0.045,0.075,0.08,0.88)
 draw_set_transform(rects[0].position,0.0,Vector2.ONE*factor)
 draw_rect(Rect2(0,0,230,80),bg)
 line(loc("HP %d / %d  |  AR %d") % [health,snapshot.max_hp,armor],Vector2(12,23))
 bar(Rect2(12,31,206,7),float(health)/maxf(1.0,float(snapshot.max_hp)),Color(0.37,0.72,0.53))
 line(loc("SHIELD %d") % shield,Vector2(12,59),14,Color(0.5,0.78,0.9))
 draw_set_transform(rects[1].position,0.0,Vector2.ONE*factor)
 draw_rect(Rect2(0,0,284,80),bg)
 line(loc("Q  %s  |  J %s x%d")%[ability_name,device_name,devices],Vector2(12,23),14,Color(0.9,0.94,0.92),260.0)
 var state: String=loc("READY") if time_left<=0 else (loc("ACTIVE %.1fs")%active_left if active_left>0 else loc("%.1fs")%time_left)
 line(loc("%s  |  G %s x%d")%[state,grenade_name,charges],Vector2(12,47),14,Color(0.9,0.94,0.92),260.0)
 bar(Rect2(12,58,260,6),1.0-time_left/maxf(1.0,cooldown_total),Color(0.45,0.67,0.8))
 draw_set_transform(rects[2].position,0.0,Vector2.ONE*factor)
 draw_rect(Rect2(0,0,230,80),bg)
 line(gun_name,Vector2(12,23))
 line(ammo,Vector2(12,53),22)
 draw_set_transform(Vector2.ZERO)
