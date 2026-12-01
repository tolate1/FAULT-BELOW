extends Control
const Layout = preload("res://src/floor_layout.gd")
var layout: Layout
var visited: Dictionary={}
var cleared: Dictionary={}
var current: int=-1
var expanded: bool=false
func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE
func _draw() -> void:
 if layout==null:
  return
 var side := 300.0 if expanded else 176.0
 draw_rect(Rect2(0,0,side,side+20),Color(0.06,0.09,0.10,0.88))
 var known: Dictionary={}
 for id in visited:
  known[id]=true
  for edge in layout.links:
   if edge.x==id:
    known[edge.y]=true
   if edge.y==id:
    known[edge.x]=true
 if known.is_empty():
  return
 var lo := Vector2(999,999)
 var hi := Vector2(-999,-999)
 for id in known:
  var p := Vector2(layout.rooms[id].cell)
  lo=lo.min(p)
  hi=hi.max(p)
 var unit := minf(38.0,(side-36.0)/maxf(1.0,maxf(hi.x-lo.x,hi.y-lo.y)))
 var offset := Vector2(side/2.0,side/2.0)-(lo+hi)*0.5*unit
 for edge in layout.links:
  if known.has(edge.x) and known.has(edge.y) and (visited.has(edge.x) or visited.has(edge.y)):
   draw_line(offset+Vector2(layout.rooms[edge.x].cell)*unit,offset+Vector2(layout.rooms[edge.y].cell)*unit,Color(0.37,0.49,0.49),3.0)
 var font := ThemeDB.fallback_font
 for id in known:
  var p := offset+Vector2(layout.rooms[id].cell)*unit
  var color := Color(0.22,0.29,0.3)
  if cleared.has(id):
   color=Color(0.32,0.58,0.40)
  elif visited.has(id):
   color=Color(0.36,0.47,0.54)
  var rect := Rect2(p-Vector2(12,12),Vector2(24,24))
  draw_rect(rect,color)
  draw_rect(rect,Color(0.85,0.89,0.85) if current==id else Color(0.47,0.57,0.57),false,2.0)
  var symbol := "?"
  if visited.has(id):
   symbol=str(layout.rooms[id].kind).substr(0,1).to_upper()
  draw_string(font,p+Vector2(-5,5),symbol,HORIZONTAL_ALIGNMENT_LEFT,-1,14,Color.WHITE)
 draw_string(font,Vector2(8,side+14),"M: map | "+str(visited.size())+"/"+str(layout.rooms.size()),HORIZONTAL_ALIGNMENT_LEFT,-1,12,Color(0.78,0.84,0.83))
