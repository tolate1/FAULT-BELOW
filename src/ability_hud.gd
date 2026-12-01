extends Control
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
func line(text: String,pos: Vector2,font_size: int=16,color: Color=Color(0.9,0.94,0.92)) -> void:
 draw_string(ThemeDB.fallback_font,pos,text,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,color)
func bar(rect: Rect2,value: float,color: Color) -> void:
 draw_rect(rect,Color(0.16,0.21,0.22))
 draw_rect(Rect2(rect.position,Vector2(rect.size.x*clampf(value,0,1),rect.size.y)),color)
func _draw() -> void:
 if snapshot.is_empty():
  return
 var width:=get_viewport_rect().size.x
 var height:=get_viewport_rect().size.y
 var y:=height-104
 var bg:=Color(0.045,0.075,0.08,0.88)
 draw_rect(Rect2(24,y,230,80),bg)
 line("HP %d / %d  |  AR %d" % [health,snapshot.max_hp,armor],Vector2(36,y+23))
 bar(Rect2(36,y+31,206,7),float(health)/maxf(1.0,float(snapshot.max_hp)),Color(0.37,0.72,0.53))
 line("SHIELD %d" % shield,Vector2(36,y+59),14,Color(0.5,0.78,0.9))
 var x:=width/2.0-142
 draw_rect(Rect2(x,y,284,80),bg)
 line("Q  "+ability_name+"  |  J "+device_name+" x%d"%devices,Vector2(x+12,y+23),14)
 var state: String="READY" if time_left<=0 else ("ACTIVE %.1fs"%active_left if active_left>0 else "%.1fs"%time_left)
 line(state+"  |  G %s x%d"%[grenade_name,charges],Vector2(x+12,y+47),14)
 bar(Rect2(x+12,y+58,260,6),1.0-time_left/maxf(1.0,cooldown_total),Color(0.45,0.67,0.8))
 x=width-254
 draw_rect(Rect2(x,y,230,80),bg)
 line(gun_name,Vector2(x+12,y+23))
 line(ammo,Vector2(x+12,y+53),22)
