extends Control
# A fixed-center aiming cross with an additional diagonal X on hit.
# Geometry is independent of color, including in reduced-flash mode.
var hit_active: bool=false
var reduced_flashes: bool=false
func _ready() -> void:
 mouse_filter=Control.MOUSE_FILTER_IGNORE
func marker_segments(hit: bool) -> PackedVector2Array:
 var points:=PackedVector2Array([Vector2(-10,0),Vector2(-3,0),Vector2(3,0),Vector2(10,0),Vector2(0,-10),Vector2(0,-3),Vector2(0,3),Vector2(0,10)])
 if hit:
  for x in [-1,1]:
   for y in [-1,1]:
    points.append(Vector2(x,y)*5.0)
    points.append(Vector2(x,y)*13.0)
 return points
func marker_color() -> Color:
 return Color(1,0.5,0.3) if hit_active and not reduced_flashes else Color.WHITE
func set_feedback(hit: bool,quiet: bool) -> void:
 if hit_active==hit and reduced_flashes==quiet:
  return
 hit_active=hit
 reduced_flashes=quiet
 queue_redraw()
func _draw() -> void:
 var factor:=size.x/40.0
 var center:=size*0.5
 var points:=marker_segments(hit_active)
 for i in range(0,points.size(),2):
  var a:=center+points[i]*factor
  var b:=center+points[i+1]*factor
  draw_line(a,b,Color(0.03,0.04,0.04),maxf(2.5,4.0*factor),true)
  draw_line(a,b,marker_color(),maxf(1.0,2.0*factor),true)
