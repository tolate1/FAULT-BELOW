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
func panel_size() -> Vector2:
 return Vector2(510,304) if expanded else Vector2(176,212)

func _draw() -> void:
 if layout==null: return
 var known:=visible_rooms()
 if known.is_empty(): return
 var panel:=panel_size()
 var font:=ThemeDB.fallback_font
 var paper:=Color("#dbe0d0")
 draw_rect(Rect2(Vector2.ZERO,panel),Color(0.06,0.09,0.10,0.91))
 draw_rect(Rect2(Vector2.ZERO,panel),Color("#566f70"),false,1.0)
 if expanded:
  draw_string(font,Vector2(17,26),loc("SECTOR MAP"),HORIZONTAL_ALIGNMENT_LEFT,230,18,paper)
  draw_string(font,Vector2(panel.x-184,26),"[%s] %s"%[toggle_binding,loc("Close map")],HORIZONTAL_ALIGNMENT_RIGHT,168,13,paper)
  draw_line(Vector2(17,37),Vector2(panel.x-17,37),Color("#50686a"))
  draw_floor(known,Rect2(24,54,panel.x-48,panel.y-92),3.7)
  draw_string(font,Vector2(17,panel.y-13),loc("Rooms discovered: %d / %d")%[visited.size(),layout.rooms.size()],HORIZONTAL_ALIGNMENT_LEFT,270,13,paper)
 else:
  draw_floor(known,Rect2(10,10,panel.x-20,156),2.1)
  draw_string(font,Vector2(8,190),"[%s] %s   %d/%d"%[toggle_binding,loc("Map"),visited.size(),layout.rooms.size()],HORIZONTAL_ALIGNMENT_LEFT,-1,12,paper)
  draw_string(font,Vector2(8,206),objective(),HORIZONTAL_ALIGNMENT_LEFT,-1,12,paper)

func room_center(id: int) -> Vector2:
 var center:=layout.center(id)
 return Vector2(center.x,center.z)

func shown(edge: Vector2i,known: Dictionary) -> bool:
 return known.has(edge.x) and known.has(edge.y) and (visited.has(edge.x) or visited.has(edge.y))

func room_palette(id: int) -> Array[Color]:
 var fill:=Color("#1a292b")
 var border:=Color("#50686a")
 if visited.has(id):
  fill=Color("#2b3d3f")
  border=Color("#8eaaa8")
 if cleared.has(id) or (exploration!=null and exploration.room==id and exploration.claimed):
  fill=Color("#30423a")
  border=Color("#a8d58a")
 if events.has(id):
  match events[id].state:
   "success": border=Color("#a8d58a")
   "active": border=Color("#edbd6c")
   "failed","declined": border=Color("#72797a")
 if id==current: border=border.lerp(Color.WHITE,0.55)
 return [fill,border]

func draw_floor(known: Dictionary, region: Rect2, max_scale: float) -> void:
 var lower:=Vector2(INF,INF)
 var upper:=Vector2(-INF,-INF)
 for id in known:
  var center:=room_center(id)
  var half: Vector2=layout.module(id).half
  lower=lower.min(center-half)
  upper=upper.max(center+half)
 var extent: Vector2=(upper-lower).max(Vector2.ONE)
 var factor:=minf(max_scale,minf(region.size.x/extent.x,region.size.y/extent.y))
 var origin: Vector2=region.get_center()-(lower+upper)*0.5*factor
 var outline:=Color("#8eaaa8")
 var amber:=Color("#edbd6c")
 var font:=ThemeDB.fallback_font
 var door_marks:=PackedVector2Array()
 var doors_by_room: Dictionary={}
 for edge in layout.links:
  if not shown(edge,known): continue
  var a:=room_center(edge.x)
  var b:=room_center(edge.y)
  var d: Vector2=(b-a).normalized()
  var h1: Vector2=layout.module(edge.x).half
  var h2: Vector2=layout.module(edge.y).half
  var first:=origin+(a+d*(h1.x if d.x!=0.0 else h1.y))*factor
  var last:=origin+(b-d*(h2.x if d.x!=0.0 else h2.y))*factor
  var normal:=d.orthogonal()*Layout.Footprint.DOOR_CLEAR_HALF*factor
  draw_colored_polygon(PackedVector2Array([first+normal,first-normal,last-normal,last+normal]),Color("#26383b"))
  draw_line(first+normal,last+normal,outline,1.2,true)
  draw_line(first-normal,last-normal,outline,1.2,true)
  if not doors_by_room.has(edge.x): doors_by_room[edge.x]=[]
  if not doors_by_room.has(edge.y): doors_by_room[edge.y]=[]
  doors_by_room[edge.x].append(Vector2i(d))
  doors_by_room[edge.y].append(-Vector2i(d))
  var closed: bool=(edge==Vector2i(2,3) and not (cleared.has(1) and cleared.has(2))) or (edge==Vector2i(3,4) and exit_locked and not cleared.has(3))
  if closed:
   door_marks.append((first+last)*0.5)
 for id in known:
  var p:=origin+room_center(id)*factor
  var colors:=room_palette(id)
  var raw:=layout.outline(id)
  var polygon:=PackedVector2Array()
  for point in raw: polygon.append(p+point*factor)
  var hole:=layout.interior(id)
  if hole.is_empty():
   draw_colored_polygon(polygon,colors[0])
  else:
   for deck in Layout.Footprint.decks(raw,hole):
    draw_rect(Rect2(p+deck.position*factor,deck.size*factor),colors[0])
   var core:=PackedVector2Array()
   for point in hole: core.append(p+point*factor)
   core.append(core[0])
   draw_polyline(core,colors[1],1.3,true)
  var actual_doors: Array[Vector2i]=[]
  actual_doors.assign(doors_by_room.get(id,[]))
  for segment in Layout.Footprint.edges(raw,layout.module(id).half,actual_doors):
   if segment.header: continue
   draw_line(p+segment.a*factor,p+segment.b*factor,colors[1],1.3,true)
  if id!=current:
   var symbol: String="✓" if cleared.has(id) else (SYMBOLS.get(layout.rooms[id].kind,"?") if visited.has(id) else "?")
   var symbol_size:=13 if expanded else 10
   var symbol_at:=p+Vector2(0,4.35)*factor if not hole.is_empty() else p
   draw_string(font,symbol_at-Vector2(10,-4),symbol,HORIZONTAL_ALIGNMENT_CENTER,20,symbol_size,Color("#dbe0d0"))
 for p in door_marks:
  draw_rect(Rect2(p-Vector2(3.5,2),Vector2(7,6)),amber)
  draw_arc(p-Vector2(0,2),2.3,PI,TAU,8,amber,1.3,true)
 var player_on_map:=origin+Vector2(player_position.x,player_position.z)*factor
 if region.grow(4).has_point(player_on_map):
  var forward:=Vector2(-sin(player_yaw),-cos(player_yaw))
  var side:=forward.orthogonal()
  var arrow:=PackedVector2Array([player_on_map+forward*7,player_on_map-forward*4+side*4,player_on_map-forward*4-side*4])
  draw_colored_polygon(arrow,Color("#f7e694"))
  arrow.append(arrow[0])
  draw_polyline(arrow,Color("#121a1b"),1.1,true)
