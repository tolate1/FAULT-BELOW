extends Control
const Layout=preload("res://src/floor_layout.gd")
const UiLocale=preload("res://src/ui_locale.gd")
func loc(source: String) -> String:
 return UiLocale.message(TranslationServer.get_locale(),source)
const SYMBOLS={"start":"S","combat":"C","boss":"B","exit":"X","shop":"$","wheel":"W","cleanser":"P","supply":"+","event":"!","explore":"K"}
var layout: Layout
var visited: Dictionary={}
var cleared: Dictionary={}
var events: Dictionary={}
var exploration: RefCounted
var exit_locked: bool=true
var current: int=-1
var expanded: bool=false
var toggle_binding: String="M"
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
 if cleared.has(3): return loc("Reach exit")
 if cleared.has(1) and cleared.has(2): return loc("Defeat guardian")
 return loc("Clear combat rooms")
func _draw() -> void:
 if layout==null: return
 var known:=visible_rooms()
 if known.is_empty(): return
 if expanded:
  draw_sector_map(known)
  return
 var side:=176.0
 var footer:=36.0
 draw_rect(Rect2(0,0,side,side+footer),Color(0.06,0.09,0.10,0.88))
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
  draw_rect(rect,Color(0.85,0.89,0.85) if current==id else Color(0.47,0.57,0.57),false,1.5)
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
 draw_string(font,Vector2(8,side+14),"[%s] %s   %d/%d"%[toggle_binding,loc("Map"),visited.size(),layout.rooms.size()],HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(0.78,0.84,0.83))
 draw_string(font,Vector2(8,side+30),objective(),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(0.78,0.84,0.83))

func panel_size() -> Vector2:
 return Vector2(510,304) if expanded else Vector2(176,212)

func draw_sector_map(known: Dictionary) -> void:
 var theme_font:=ThemeDB.fallback_font
 var paper:=Color("#dbe0d0")
 var outline:=Color("#8eaaa8")
 var active:=Color("#a8d58a")
 var unknown_color:=Color("#50686a")
 var amber:=Color("#edbd6c")
 var panel:=panel_size()
 draw_rect(Rect2(Vector2.ZERO,panel),Color(0.09,0.14,0.15,0.94))
 draw_rect(Rect2(Vector2.ZERO,panel),Color("#566f70"),false,1.0)
 draw_string(theme_font,Vector2(17,26),loc("SECTOR MAP"),HORIZONTAL_ALIGNMENT_LEFT,230,18,paper)
 var close_hint: String="[%s] %s"%[toggle_binding,loc("Close map")]
 draw_string(theme_font,Vector2(panel.x-184,26),close_hint,HORIZONTAL_ALIGNMENT_RIGHT,168,13,paper)
 draw_line(Vector2(17,37),Vector2(panel.x-17,37),unknown_color)
 var lower:=Vector2(INF,INF)
 var upper:=Vector2(-INF,-INF)
 for id in known:
  var p:=Vector2(layout.rooms[id].cell)
  var half: Vector2=layout.module(id).half/Layout.STEP
  lower=lower.min(p-half)
  upper=upper.max(p+half)
 var region:=Rect2(24,54,panel.x-48,panel.y-92)
 var extent: Vector2=(upper-lower).max(Vector2.ONE)
 var unit:=minf(92.0,minf(region.size.x/extent.x,region.size.y/extent.y))
 var origin: Vector2=region.get_center()-(lower+upper)*0.5*unit
 for edge: Vector2i in layout.links:
  if not known.has(edge.x) or not known.has(edge.y) or (not visited.has(edge.x) and not visited.has(edge.y)):
   continue
  var a:=origin+Vector2(layout.rooms[edge.x].cell)*unit
  var b:=origin+Vector2(layout.rooms[edge.y].cell)*unit
  draw_line(a,b,outline,9.0,true)
  draw_line(a,b,Color("#26383b"),6.0,true)
  var closed: bool=(edge==Vector2i(2,3) and not (cleared.has(1) and cleared.has(2))) or (edge==Vector2i(3,4) and exit_locked and not cleared.has(3))
  if closed:
   var midpoint:=a.lerp(b,0.5)
   draw_rect(Rect2(midpoint-Vector2(4,3),Vector2(8,7)),amber)
   draw_arc(midpoint-Vector2(0,3),2.6,PI,TAU,8,amber,1.6,true)
 for id in known:
  var p:=origin+Vector2(layout.rooms[id].cell)*unit
  var half: Vector2=layout.module(id).half/Layout.STEP*unit
  var room_rect:=Rect2(p-half,2.0*half)
  draw_rect(room_rect,Color("#2b3d3f") if visited.has(id) else Color("#1f3033"))
  draw_rect(room_rect,active if cleared.has(id) else (outline if visited.has(id) else unknown_color),false,1.4)
  var symbol: String="✓" if cleared.has(id) else (SYMBOLS.get(layout.rooms[id].kind,"?") if visited.has(id) else "?")
  if current!=id:
   draw_string(theme_font,p-Vector2(10,-5),symbol,HORIZONTAL_ALIGNMENT_CENTER,20,13,paper)
 var player_on_map:=origin+Vector2(player_position.x,player_position.z)/Layout.STEP*unit
 if region.grow(4).has_point(player_on_map):
  var forward:=Vector2(-sin(player_yaw),-cos(player_yaw))
  draw_colored_polygon(PackedVector2Array([player_on_map+forward*7,player_on_map-forward*4+forward.orthogonal()*4,player_on_map-forward*4-forward.orthogonal()*4]),paper)
 draw_string(theme_font,Vector2(17,panel.y-13),loc("Rooms discovered: %d / %d")%[visited.size(),layout.rooms.size()],HORIZONTAL_ALIGNMENT_LEFT,270,13,outline)
