extends RefCounted
## First-sector service spaces. Additions are visual: wall equipment is
## surface-mounted, floor graphics are flush, and lighting hangs overhead.
const Style=preload("res://src/bunker_style.gd")
const Entry=preload("res://src/research_entry_art.gd")
const DIRS=[Vector2i.UP,Vector2i.DOWN,Vector2i.LEFT,Vector2i.RIGHT]
const KINDS=["shop","wheel","cleanser","supply"]
const FRAMES=[Color("#b69967"),Color("#c5a477"),Color("#87b5b3"),Color("#afbd8c")]
const KEYS=["EXCHANGE","SIGNAL WHEEL","DECONTAMINATION","SUPPLY DEPOT"]
const CODES=["S / 01","S / 02","S / 03","S / 04"]
const NOTES=["STOCK TERMINALS","SIGNAL CALIBRATION","SAMPLE PROCESSING","MATERIAL DISPATCH"]
const COLORS=[Color("#535751"),Color("#55534d"),Color("#4e5e5c"),Color("#525c50")]
const WALL_PANEL:=Color("#48534e")
const DARK:=Color("#303c37")
const LIGHT_STEEL:=Color("#6b756d")

static func code(kind: String) -> int:
 return KINDS.find(kind)

static func add(parent: Node3D, layout: RefCounted, id: int, labels: Dictionary, shadows: bool) -> void:
 var slot:=code(layout.rooms[id].kind)
 var accent: Color=FRAMES[slot]
 var module: Dictionary=layout.module(id)
 var half: Vector2=module.half
 var h: float=module.height
 var art:=Node3D.new()
 art.name="ResearchService%02d"%id
 parent.add_child(art)
 art.position=layout.center(id)
 var feature:=Vector2i.ZERO
 for wall in DIRS:
  if not layout.has_opening(id,wall):
   feature=wall
   break
 for dir in DIRS:
  var face:=Node3D.new()
  art.add_child(face)
  var n:=Vector3(dir.x,0,dir.y)
  var distance:=half.x if dir.x!=0 else half.y
  face.position=n*(distance-0.218)
  face.rotation.y=atan2(-n.x,-n.z)
  var other: int=layout.id_at(layout.rooms[id].cell+dir)
  if layout.has_opening(id,dir):
   Entry.portal(face,labels.get(other,labels.passage),true)
   for s in [-1,1]:
    Style.mesh(face,Vector3(s*1.82,1.98,0.168),Vector3(0.055,0.19,0.025),accent,true)
   for s in [-1,1]:
    floor_strip(face,Vector3(s*1.47,0.014,0.74),Vector3(0.09,0.012,1.32),accent)
  else:
   var span:=half.y if dir.x!=0 else half.x
   if dir==feature: facade(face,span,slot,labels[id],labels.note,accent)
   else: secondary_wall(face,span,accent)
 var warm: Color=[Color("#f4e3c4"),Color("#f0d7b1"),Color("#dcf0eb"),Color("#eaf0d7")][slot]
 for z in [-half.y*0.68,0.0,half.y*0.68]:
  Style.bevel_panel(art,Vector3(0,h-0.12,z),Vector3(half.x*2-0.44,0.21,0.34),0.032,0.019,DARK)
 for x in [-half.x*0.60,half.x*0.60]:
  Style.pipe(art,Vector3(x,h-0.28,0),half.y*2-0.58,0.05,LIGHT_STEEL)
  for z in [-half.y*0.67,0.0,half.y*0.67]:
   Style.mesh(art,Vector3(x,h-0.23,z),Vector3(0.17,0.22,0.11),WALL_PANEL)
 for x in [-3.45,3.45]:
  for z in [-3.42,3.42]:
   Entry.practical(art,Vector3(x,h-0.28,z),warm,0.80)
 var task:=Vector3(2.93,0.65,-3.0) if slot!=0 else Vector3(0,0.65,-4.0)
 var spot:=Style.spot(art,task+Vector3(0,h-0.95,0),task,warm,0.66,47,shadows)
 spot.spot_range=6.7
 match slot:
  0:
   bay(art,Vector2(0,-4),Vector2(5.65,0.91),accent)
   bay(art,Vector2(0,4),Vector2(1.13,0.91),accent)
  1:
   signal_ring(art,Vector3(3,0,-3),accent)
  2:
   for x in [-4.0,0.0,3.5]:
    for z in [-3.0,3.0]:
     bay(art,Vector2(x,z),Vector2(0.91,0.78),accent)
  3:
   bay(art,Vector2(0,3.5),Vector2(3.49,1.04),accent)
   bay(art,Vector2(0,-3),Vector2(3.76,1.02),accent)

static func floor_strip(parent: Node3D, pos: Vector3, size: Vector3, color: Color) -> void:
 var mesh:=Style.mesh(parent,pos,size,color)
 Style.wear(mesh,color,2,0.58,true)

static func bay(parent: Node3D, at: Vector2, half: Vector2, accent: Color) -> void:
 # Four painted corners, not a blocking plinth; retain the existing station floors.
 for x in [-1,1]:
  for z in [-1,1]:
   var p:=Vector3(at.x+x*half.x,0.012,at.y+z*half.y)
   floor_strip(parent,p-Vector3(x*0.23,0,0),Vector3(0.52,0.011,0.066),accent)
   floor_strip(parent,p-Vector3(0,0,z*0.22),Vector3(0.062,0.011,0.52),accent)

static func signal_ring(parent: Node3D, center: Vector3, accent: Color) -> void:
 for i in range(24):
  if i%6==0: continue
  var a:=TAU*float(i)/24.0
  var pivot:=Node3D.new()
  parent.add_child(pivot)
  pivot.position=center+Vector3(sin(a)*1.85,0,cos(a)*1.85)
  pivot.rotation.y=a
  floor_strip(pivot,Vector3(0,0.013,0),Vector3(0.30 if i%3!=0 else 0.19,0.011,0.052 if i%3!=0 else 0.103),accent)

static func secondary_wall(face: Node3D, span: float, accent: Color) -> void:
 for x in [-span*0.49,span*0.49]:
  Style.bevel_panel(face,Vector3(x,1.52,0.077),Vector3(1.63,2.52,0.135),0.065,0.019,WALL_PANEL)
  Style.vent(face,Vector3(x,1.78,0.153),0,1.14,0.38,true)
  Style.mesh(face,Vector3(x,2.57,0.153),Vector3(1.00,0.044,0.016),accent)
  for y in [0.46,2.65]:
   Style.bolt(face,Vector3(x-0.64,y,0.151),0.024,0.020,LIGHT_STEEL)
   Style.bolt(face,Vector3(x+0.64,y,0.151),0.024,0.020,LIGHT_STEEL)
 Style.bevel_panel(face,Vector3(0,0.24,0.068),Vector3(span*1.72,0.105,0.107),0.014,0.01,DARK)

static func facade(face: Node3D, span: float, slot: int, title: String, note: String, accent: Color) -> void:
 var width:=minf(span*1.53,11.3)
 Style.bevel_panel(face,Vector3(0,1.66,0.032),Vector3(width,2.88,0.12),0.095,0.022,DARK)
 Style.bevel_panel(face,Vector3(0,2.72,0.107),Vector3(width-0.26,0.52,0.095),0.055,0.016,WALL_PANEL)
 Style.mesh(face,Vector3(-width*0.5+0.36,2.72,0.162),Vector3(0.077,0.32,0.023),accent,true)
 Style.signage(face,Vector3(0,2.72,0.165),title,Color("#dce4d9"),0.0,0.0040,true)
 Style.signage(face,Vector3(width*0.5-0.62,2.72,0.163),CODES[slot],accent,0.0,0.00222)
 for x in [-width*0.5+0.20,width*0.5-0.20]:
  for y in [0.41,2.46,2.93]:
   Style.bolt(face,Vector3(x,y,0.102),0.024,0.018,LIGHT_STEEL)
 for i in range(5):
  var x: float=(i-2)*width*0.176
  var unit:=Node3D.new()
  face.add_child(unit)
  unit.position.x=x
  var variant: Color=COLORS[slot].lightened(0.035*float(i%2))
  Style.bevel_panel(unit,Vector3(0,1.40,0.12),Vector3(width*0.165,1.75,0.119),0.052,0.014,variant)
  match slot:
   0: exchange_panel(unit,i,accent)
   1: reader_panel(unit,i,accent)
   2: lab_panel(unit,i,accent)
   3: depot_panel(unit,i,accent)
 Style.mesh(face,Vector3(0,0.35,0.097),Vector3(width-0.42,0.065,0.062),LIGHT_STEEL)
 Style.signage(face,Vector3(0,0.424,0.137),note,Color("#b7c1af"),0.0,0.00215)

static func exchange_panel(unit: Node3D, i: int, accent: Color) -> void:
 Style.bevel_panel(unit,Vector3(0,1.78,0.175),Vector3(1.28,0.43,0.075),0.032,0.014,DARK)
 Style.signage(unit,Vector3(-0.25,1.78,0.218),"%02d"%(i+1),accent,0.0,0.0030,true)
 for j in range(4):
  Style.mesh(unit,Vector3(0.13+float(j)*0.103,1.73+float((i+j)%3)*0.048,0.223),Vector3(0.049,0.069+float(j)*0.012,0.018),accent,j<2)
 Style.vent(unit,Vector3(0,1.19,0.183),0,1.19,0.35,true)
 Style.bevel_panel(unit,Vector3(0,0.82,0.18),Vector3(0.50,0.092,0.112),0.025,0.014,LIGHT_STEEL)

static func reader_panel(unit: Node3D, i: int, accent: Color) -> void:
 Style.bevel_panel(unit,Vector3(0,1.56,0.180),Vector3(1.36,0.92,0.075),0.086,0.016,DARK)
 for j in range(8):
  var h:=0.075+float((j*j+i*3)%9)*0.041
  Style.mesh(unit,Vector3((j-3.5)*0.121,1.30+h*0.5,0.226),Vector3(0.068,h,0.014),accent.lerp(DARK,0.12*float((j+i)%4)),j==i or i==2)
 Style.signage(unit,Vector3(0,1.83,0.226),"CH / %02d"%(i+1),accent,0.0,0.00204)
 for x in [-0.56,0.56]:
  Style.bolt(unit,Vector3(x,0.79,0.190),0.029,0.024,LIGHT_STEEL)

static func lab_panel(unit: Node3D, i: int, accent: Color) -> void:
 Style.bevel_panel(unit,Vector3(0,1.55,0.173),Vector3(1.38,1.00,0.086),0.062,0.019,DARK)
 for x in [-0.40,0.0,0.40]:
  Style.pipe(unit,Vector3(x,1.51,0.235),0.69,0.068,LIGHT_STEEL,false)
  Style.pipe(unit,Vector3(x,1.48,0.247),0.35+0.08*float(i%3),0.073,accent,false)
  for y in [1.19,1.83]:
   Style.mesh(unit,Vector3(x,y,0.235),Vector3(0.228,0.073,0.12),WALL_PANEL)
 Style.bevel_panel(unit,Vector3(0,0.82,0.180),Vector3(0.84,0.115,0.08),0.022,0.012,LIGHT_STEEL)
 for x in [-0.22,0.0,0.22]:
  Style.mesh(unit,Vector3(x,0.82,0.225),Vector3(0.043,0.037,0.017),accent,x==0.0)

static func depot_panel(unit: Node3D, i: int, accent: Color) -> void:
 for y in [0.96,1.53,2.05]:
  Style.bevel_panel(unit,Vector3(0,y,0.166),Vector3(1.42,0.058,0.16),0.021,0.012,LIGHT_STEEL)
 for y in [1.25,1.80]:
  for s in [-1,1]:
   var x: float=0.34*s
   var tint:=Color("#5d6656") if (i+s)%2==0 else Color("#4b584e")
   Style.bevel_panel(unit,Vector3(x,y,0.206),Vector3(0.60,0.42,0.23),0.048,0.015,tint)
   Style.mesh(unit,Vector3(x,y+0.08,0.325),Vector3(0.44,0.029,0.017),accent)
   Style.bevel_panel(unit,Vector3(x,y-0.031,0.332),Vector3(0.19,0.075,0.032),0.019,0.009,DARK)

# Dress the existing interactive bodies without changing their shell,
# callback, indicator, or the dynamic label used by the game.
static func counter(body: StaticBody3D, accent: Color, tag: String) -> void:
 body.get_child(0).hide()
 var skin:=Node3D.new()
 skin.name="ResearchTerminalSkin"
 body.add_child(skin)
 body.move_child(skin,body.get_child_count()-2) # Existing billboard remains last.
 Style.bevel_panel(skin,Vector3(0,-0.618,0),Vector3(1.25,0.158,0.77),0.065,0.026,DARK)
 Style.bevel_panel(skin,Vector3(0,-0.11,0),Vector3(1.23,1.08,0.76),0.058,0.031,WALL_PANEL)
 Style.bevel_panel(skin,Vector3(0,0.491,0),Vector3(1.30,0.386,0.80),0.071,0.027,DARK)
 for side in [-1,1]:
  var face:=Node3D.new()
  skin.add_child(face)
  if side<0: face.rotation.y=PI
  Style.bevel_panel(face,Vector3(0,0.375,0.371),Vector3(0.90,0.40,0.050),0.046,0.014,LIGHT_STEEL)
  Style.bevel_panel(face,Vector3(0,0.394,0.388),Vector3(0.74,0.263,0.024),0.022,0.008,DARK)
  Style.signage(face,Vector3(0,0.392,0.413),tag,accent.lightened(0.24),0.0,0.00222,true)
  Style.mesh(face,Vector3(0,0.11,0.386),Vector3(0.76,0.025,0.018),accent,true)
  Style.vent(face,Vector3(0,-0.31,0.369),0,0.73,0.30,true)
  for x in [-0.47,0.47]:
   Style.bolt(face,Vector3(x,-0.49,0.377),0.020,0.019,LIGHT_STEEL)

static func display(body: StaticBody3D, accent: Color) -> void:
 body.get_child(0).hide()
 var skin:=Node3D.new()
 skin.name="ResearchDisplaySkin"
 body.add_child(skin)
 Style.bevel_panel(skin,Vector3(0,0.074,0),Vector3(1.04,0.148,0.78),0.082,0.021,DARK)
 Style.bevel_panel(skin,Vector3(0,0.365,0),Vector3(0.79,0.503,0.60),0.073,0.032,WALL_PANEL)
 Style.bevel_panel(skin,Vector3(0,0.672,0),Vector3(1.02,0.147,0.78),0.064,0.020,DARK)
 for side in [-1,1]:
  Style.mesh(skin,Vector3(0,0.70,side*0.386),Vector3(0.66,0.033,0.018),accent,true)
  Style.vent(skin,Vector3(0,0.356,side*0.307),0.0 if side>0 else PI,0.48,0.186,true)
 for x in [-0.41,0.41]:
  Style.mesh(skin,Vector3(x,0.756,0.0),Vector3(0.045,0.019,0.48),LIGHT_STEEL)

static func wheel_shell(body: StaticBody3D) -> void:
 for child: Node in body.get_children():
  if child is MeshInstance3D: child.hide()
 var skin:=Node3D.new()
 skin.name="ResearchWheelSkin"
 body.add_child(skin)
 var accent: Color=FRAMES[1]
 Style.bevel_panel(skin,Vector3(0,1.58,-0.23),Vector3(2.58,3.10,0.23),0.22,0.044,DARK)
 Style.bevel_panel(skin,Vector3(0,0.17,0),Vector3(2.60,0.34,0.69),0.096,0.025,WALL_PANEL)
 Style.bevel_panel(skin,Vector3(0,2.95,0),Vector3(2.57,0.48,0.69),0.105,0.030,WALL_PANEL)
 Style.signage(skin,Vector3(0,2.98,0.359),"S / 02",accent,0,0.0027,true)
 Style.bevel_panel(skin,Vector3(0,2.704,0.34),Vector3(0.101,0.206,0.06),0.038,0.013,accent.lightened(0.31))
 for x in [-1.184,1.184]:
  Style.bevel_panel(skin,Vector3(x,1.60,0),Vector3(0.226,2.70,0.67),0.049,0.022,WALL_PANEL)
  for y in [0.41,2.69]:
   Style.bolt(skin,Vector3(x,y,0.343),0.036,0.02,LIGHT_STEEL)
  Style.mesh(skin,Vector3(x,1.59,0.338),Vector3(0.044,0.96,0.014),accent,true)
  Style.vent(skin,Vector3(x*0.62,1.43,-0.351),PI,0.86,1.07,true)
 for y in [0.44,2.61]:
  Style.bevel_panel(skin,Vector3(0,y,-0.339),Vector3(1.77,0.12,0.025),0.020,0.008,LIGHT_STEEL)
