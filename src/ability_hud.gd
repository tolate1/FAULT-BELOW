extends Control

const Text=preload("res://src/onboarding_text.gd")
const MARGIN := 24.0
const HEALTH_WIDTH := 230.0
const ACTION_WIDTH := 284.0
const GAP := 16.0
const PANEL_HEIGHT := 80.0
const MIN_ROW_WIDTH := 2.0*(MARGIN+HEALTH_WIDTH+GAP)+ACTION_WIDTH

var hud_scale: float=1.0
var high_contrast: bool=false
var language: String="en"
var draw_scale: float=1.0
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
var health_status: String=""
var weapon_status: String=""
var ability_blocked: bool=false
var low_health: bool=false
var health: int=0
var armor: int=0
var ability_key: String="Q"
var grenade_key: String="G"
var device_key: String="J"

func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE

func layout_scale(viewport_size: Vector2) -> float:
 return minf(hud_scale,minf(viewport_size.x/MIN_ROW_WIDTH,viewport_size.y/(4.0*(PANEL_HEIGHT+MARGIN))))

func draw_panel(rect: Rect2) -> void:
 draw_rect(rect,Color(0.0,0.015,0.02,0.98) if high_contrast else Color(0.045,0.075,0.08,0.88))
 if high_contrast:
  draw_rect(rect,Color(0.9,0.97,1.0),false,1.5)

func line(text: String,pos: Vector2,width: float,font_size: int=16,color: Color=Color(0.9,0.94,0.92)) -> void:
 var font:=ThemeDB.fallback_font
 var scaled_font:=maxi(1,roundi(font_size*draw_scale))
 var limit:=maxf(1.0,width*draw_scale)
 var text_width:=font.get_string_size(text,HORIZONTAL_ALIGNMENT_LEFT,-1,scaled_font).x
 var fitted:=maxi(roundi(11*draw_scale),floori(scaled_font*minf(1.0,limit/maxf(1.0,text_width))))
 # Rasterize at the chosen size so large HUD text stays sharp.
 draw_set_transform(Vector2.ZERO)
 draw_string(font,pos*draw_scale,text,HORIZONTAL_ALIGNMENT_LEFT,limit,maxi(1,fitted),Color.WHITE if high_contrast else color)
 draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE*draw_scale)

func bar(rect: Rect2,value: float,color: Color) -> void:
 draw_rect(rect,Color(0.28,0.34,0.36) if high_contrast else Color(0.16,0.21,0.22))
 draw_rect(Rect2(rect.position,Vector2(rect.size.x*clampf(value,0,1),rect.size.y)),Color(0.92,1.0,0.76) if high_contrast else color)

func _draw() -> void:
 if snapshot.is_empty():
  return
 var viewport_size:=get_viewport_rect().size
 draw_scale=layout_scale(viewport_size)
 if draw_scale<=0.0:
  return
 draw_set_transform(Vector2.ZERO,0.0,Vector2.ONE*draw_scale)
 var width:=viewport_size.x/draw_scale
 var y:=viewport_size.y/draw_scale-MARGIN-PANEL_HEIGHT
 draw_panel(Rect2(MARGIN,y,HEALTH_WIDTH,PANEL_HEIGHT))
 line(Text.message(language,"HP %d / %d  |  AR %d") % [health,snapshot.max_hp,armor],Vector2(MARGIN+12,y+23),HEALTH_WIDTH-24)
 bar(Rect2(MARGIN+12,y+31,HEALTH_WIDTH-24,7),float(health)/maxf(1.0,float(snapshot.max_hp)),Color(0.95,0.41,0.30) if low_health else Color(0.37,0.72,0.53))
 line(health_status,Vector2(MARGIN+12,y+59),HEALTH_WIDTH-24,14,Color(1.0,0.62,0.48) if low_health else Color(0.5,0.78,0.9))
 var x:=(width-ACTION_WIDTH)*0.5
 draw_panel(Rect2(x,y,ACTION_WIDTH,PANEL_HEIGHT))
 line("%s  %s  |  %s  %s x%d"%[ability_key,ability_name,device_key,device_name,devices],Vector2(x+12,y+23),ACTION_WIDTH-24,14)
 var state: String=Text.message(language,"LOCKED") if ability_blocked else (Text.message(language,"ACTIVE %.1fs")%active_left if active_left>0 else (Text.message(language,"READY") if time_left<=0 else Text.message(language,"%.1fs")%time_left))
 line("%s  |  %s  %s x%d"%[state,grenade_key,grenade_name,charges],Vector2(x+12,y+47),ACTION_WIDTH-24,14)
 bar(Rect2(x+12,y+58,ACTION_WIDTH-24,6),1.0-time_left/maxf(1.0,cooldown_total),Color(0.45,0.67,0.8))
 x=width-MARGIN-HEALTH_WIDTH
 draw_panel(Rect2(x,y,HEALTH_WIDTH,PANEL_HEIGHT))
 line(gun_name,Vector2(x+12,y+21),HEALTH_WIDTH-24)
 line(ammo,Vector2(x+12,y+48),HEALTH_WIDTH-24,21)
 if not weapon_status.is_empty():
  line(weapon_status,Vector2(x+12,y+68),HEALTH_WIDTH-24,13,Color(1.0,0.71,0.43))
