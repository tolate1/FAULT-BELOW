extends Control
const Layout=preload("res://src/floor_layout.gd")
const Text=preload("res://src/onboarding_text.gd")
const SYMBOLS={"start":"S","combat":"C","boss":"B","exit":"X","shop":"$","wheel":"W","cleanser":"P","supply":"+","event":"!","explore":"K"}
var layout: Layout
var visited: Dictionary={}
var cleared: Dictionary={}
var events: Dictionary={}
var exploration: RefCounted
var exit_locked: bool=true
var current: int=-1
var expanded: bool=false
var high_contrast: bool=false
var map_key: String="M"
var language: String="en"
var player_position: Vector3=Vector3.ZERO
var player_yaw: float=0
func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE
func visible_rooms() -> Dictionary:
 var known: Dictionary={}
 if layout==null:
  return known
 for id in visited:
  known[id]=true
  for edge in layout.links:
   if edge.x==id: known[edge.y]=true
   if edge.y==id: known[edge.x]=true
 return known
func objective() -> String:
 if cleared.has(3): return "Reach exit"
 if cleared.has(1) and cleared.has(2): return "Defeat guardian"
 return "Clear combat rooms"
func objectives_in(known: Dictionary) -> Array[int]:
 var targets: Array[int]=[]
 if cleared.has(3):
  targets.append(4)
 elif cleared.has(1) and cleared.has(2):
  targets.append(3)
 else:
  for id in [1,2]:
   if not cleared.has(id): targets.append(id)
 for i in range(targets.size()-1,-1,-1):
  if not known.has(targets[i]): targets.remove_at(i)
 return targets
func display_size() -> Vector2:
 return Vector2(300,368) if expanded else Vector2(176,212)
func _draw() -> void:
 if layout==null: return
 var panel:=Rect2(Vector2.ZERO,display_size())
 var side:=panel.size.x
 var caption_color:=Color.WHITE if high_contrast else Color(0.78,0.84,0.83)
 draw_rect(panel,Color(0.0,0.015,0.02,0.98) if high_contrast else Color(0.06,0.09,0.10,0.88))
 if high_contrast:
  draw_rect(panel,Color(0.9,0.97,1.0),false,1.5)
 var known:=visible_rooms()
 var targets:=objectives_in(known)
 if known.is_empty(): return
 var lo:=Vector2(999,999)
 var hi:=Vector2(-999,-999)
 for id in known:
  var p:=Vector2(layout.rooms[id].cell)
  lo=lo.min(p)
  hi=hi.max(p)
 var unit:=minf(38.0,(side-36.0)/maxf(1.0,maxf(hi.x-lo.x,hi.y-lo.y)))
 var offset:=Vector2(side/2.0,side/2.0)-(lo+hi)*0.5*unit
 var locked:=not (cleared.has(1) and cleared.has(2))
 for edge in layout.links:
  if known.has(edge.x) and known.has(edge.y) and (visited.has(edge.x) or visited.has(edge.y)):
   var a:=offset+Vector2(layout.rooms[edge.x].cell)*unit
   var b:=offset+Vector2(layout.rooms[edge.y].cell)*unit
   var closed: bool=(edge==Vector2i(2,3) and locked) or (edge==Vector2i(3,4) and exit_locked and not cleared.has(3))
   draw_line(a,b,Color(0.75,0.32,0.24) if closed else Color(0.37,0.49,0.49),3.0)
   if closed:
    var normal: Vector2=(b-a).normalized().orthogonal()*5.0
    var mid: Vector2=(a+b)*0.5
    draw_line(mid-normal,mid+normal,Color(0.96,0.60,0.45),3.0)
 var font:=ThemeDB.fallback_font
 var marker_size:=minf(24,unit*0.76)
 var font_size:=clampi(int(marker_size*0.65),9,15)
 for id in known:
  var p:=offset+Vector2(layout.rooms[id].cell)*unit
  var color:=Color(0.22,0.29,0.3)
  if cleared.has(id): color=Color(0.32,0.58,0.40)
  elif visited.has(id):
   color=Color(0.36,0.47,0.54)
   if exploration!=null and exploration.room==id and exploration.claimed:
    color=Color(0.32,0.58,0.40)
   if events.has(id):
    match events[id].state:
     "success": color=Color(0.32,0.58,0.40)
     "active": color=Color(0.68,0.48,0.20)
     "failed","declined": color=Color(0.29,0.31,0.32)
  var rect:=Rect2(p-Vector2.ONE*marker_size*0.5,Vector2.ONE*marker_size)
  draw_rect(rect,color)
  if high_contrast:
   draw_rect(rect,Color.WHITE if current==id else Color(0.74,0.85,0.9),false,2.0 if current==id else 1.0)
   if cleared.has(id):
    var badge:=p+Vector2(marker_size*0.5,-marker_size*0.5)
    draw_circle(badge,4,Color.BLACK)
    draw_polyline(PackedVector2Array([badge+Vector2(-2,0),badge+Vector2(-0.5,1.5),badge+Vector2(2.5,-2)]),Color.WHITE,1.4,true)
  else:
   draw_rect(rect,Color(0.85,0.89,0.85) if current==id else Color(0.47,0.57,0.57),false,1.5)
  if id in targets:
   var target:=p+Vector2(-marker_size*0.5,-marker_size*0.5)
   var icon:=PackedVector2Array([target+Vector2(0,-4),target+Vector2(4,0),target+Vector2(0,4),target+Vector2(-4,0)])
   draw_colored_polygon(icon,Color(1.0,0.89,0.46))
   icon.append(icon[0])
   draw_polyline(icon,Color.BLACK,1.0,true)
  var symbol: String=SYMBOLS.get(layout.rooms[id].kind,"?") if visited.has(id) else "?"
  var text_size:=font.get_string_size(symbol,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size)
  draw_string(font,p+Vector2(-text_size.x*0.5,font_size*0.35),symbol,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,Color.WHITE)
 var player_map:=offset+Vector2(player_position.x,player_position.z)/Layout.STEP*unit
 if Rect2(4,4,side-8,side-8).has_point(player_map):
  var forward:=Vector2(-sin(player_yaw),-cos(player_yaw))
  var side_vector:=forward.orthogonal()
  var arrow:=PackedVector2Array([player_map+forward*7,player_map-forward*4+side_vector*4,player_map-forward*4-side_vector*4])
  draw_colored_polygon(arrow,Color(0.97,0.90,0.58))
  arrow.append(arrow[0])
  draw_polyline(arrow,Color(0.07,0.10,0.11),1.5,true)
 draw_string(font,Vector2(8,side+14),Text.message(language,"%s: map · %d/%d")%[map_key,visited.size(),layout.rooms.size()],HORIZONTAL_ALIGNMENT_LEFT,-1,12,caption_color)
 draw_string(font,Vector2(8,side+30),Text.message(language,objective()),HORIZONTAL_ALIGNMENT_LEFT,-1,12,caption_color)
 if expanded:
  draw_string(font,Vector2(8,side+45),Text.message(language,"◆ Objective  S Start  C Combat  B Boss  X Exit"),HORIZONTAL_ALIGNMENT_LEFT,-1,11,caption_color)
  draw_string(font,Vector2(8,side+59),Text.message(language,"$ Shop  W Wheel  P Cleanser  + Supply  ! Event  K Vault"),HORIZONTAL_ALIGNMENT_LEFT,-1,11,caption_color)
