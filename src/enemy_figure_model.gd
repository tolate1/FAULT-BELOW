extends RefCounted
## Low-poly wardrobe meshes, batched by articulated part (one surface each).
## Colour lives in the mesh; the rig supplies a shared material per NPC.
static var cache: Dictionary={}
var tool: SurfaceTool

func start() -> void:
 tool=SurfaceTool.new()
 tool.begin(Mesh.PRIMITIVE_TRIANGLES)

# IDs into the authored 4×4 material tile atlas, not per-NPC resources.
enum {TWILL,CANVAS,ENAMEL,HOOD,KNIT,RUBBER,COTTON,GLASS,APRON,HARDWARE,SKIN,TROUSERS,BIB,KNIT_BODY,GAUNTLET,WORK_BOOT}
var material_tile:int=TWILL
var keeper_finish:=false

func face(points: Array, color: Color, coords: Array=[], material_override: int=-1, planar: bool=false) -> void:
 var id:=material_tile if material_override<0 else material_override
 for i in range(points.size()):
  var pt: Vector3=points[i]
  var uv: Vector2=coords[i] if not coords.is_empty() else Vector2(0.5+pt.x*2.7,0.5-pt.y*2.7)
  tool.set_color(color)
  tool.set_uv(uv)
  tool.set_uv2(Vector2(float(id),float(planar)))
  tool.add_vertex(pt)

func rings(levels: Array, sides: int, color: Color, corners: bool=false, tile: int=-1, visor_row: int=-1) -> void:
 # rows: y, half width, half depth, x offset, z offset
 var rows: Array=[]
 for row: Array in levels:
  var ring: Array[Vector3]=[]
  for j in range(sides):
   var c:=cos(TAU*float(j)/float(sides))
   var s:=sin(TAU*float(j)/float(sides))
   if corners:
    c=signf(c)*pow(absf(c),0.38)
    s=signf(s)*pow(absf(s),0.38)
   ring.append(Vector3(row[3]+row[1]*c,row[0],row[4]+row[2]*s))
  rows.append(ring)
 # Lay out U by measured edge length, rather than assigning the same
 # fraction to a bevel, long visor face and short segment. Measure the
 # widest section to keep rows aligned and keep the front seam anchor.
 var reference: Array=rows[floori(float(rows.size())*0.5)]
 var perimeter: Array[float]=[0.0]
 for j in range(sides):
  var pa: Vector3=reference[j]
  var pb: Vector3=reference[(j+1)%sides]
  perimeter.append(perimeter[j]+pa.distance_to(pb))
 var full:=maxf(0.001,perimeter[-1])
 var front_sample:=float(sides)*0.75
 var idx:=floori(front_sample)
 var prior_u:=lerpf(perimeter[idx],perimeter[idx+1],front_sample-float(idx))/full
 var y_min: float=levels[0][0]
 var span_y:=maxf(0.001,float(levels[-1][0])-y_min)
 for k in range(rows.size()-1):
  for j in range(sides):
   if k==visor_row and j in [5,6]: continue
   var n:=(j+1)%sides
   # On the Keeper a per-quad swatch reads as a printed checkerboard.
   # The mesh still has its original low-poly profile and lighting.
   var tint:=color if keeper_finish else color.darkened(0.087*float((j+2*k)%4)/3.0)
   var a: Vector3=rows[k][j]
   var b: Vector3=rows[k][n]
   var c: Vector3=rows[k+1][n]
   var d: Vector3=rows[k+1][j]
   var u0:=1.5+perimeter[j]/full-prior_u
   var u1:=1.5+perimeter[j+1]/full-prior_u
   if tile==BIB:
    u0=3.0-u0
    u1=3.0-u1
   var low:=1.0-(a.y-y_min)/span_y
   var high:=1.0-(d.y-y_min)/span_y
   var uv0:=Vector2(u0,low)
   var uv1:=Vector2(u1,low)
   var uv2:=Vector2(u1,high)
   var uv3:=Vector2(u0,high)
   face([a,b,c,a,c,d],tint,[uv0,uv1,uv2,uv0,uv2,uv3],tile)
 for cap in [0,rows.size()-1]:
  var r: Array=rows[cap]
  var center:=Vector3(levels[cap][3],levels[cap][0],levels[cap][4])
  for j in range(sides):
   var n:=(j+1)%sides
   var v_center:=Vector2(0.5,0.5)
   var point_j: Vector3=r[j]-center
   var point_n: Vector3=r[n]-center
   var extents:=Vector2(float(levels[cap][1]),float(levels[cap][2])).max(Vector2(0.001,0.001))
   var v_j:=v_center+Vector2(point_j.x,point_j.z)/extents*0.49
   var v_n:=v_center+Vector2(point_n.x,point_n.z)/extents*0.49
   face([center,r[n],r[j]] if cap==0 else [center,r[j],r[n]],color,[v_center,v_n,v_j] if cap==0 else [v_center,v_j,v_n],tile,true)

func apron(front: bool, pigment: Color) -> void:
 # A cloth panel, not a closed cylinder: knees never cut through its sides.
 var layers: Array=[]
 var s:=1.0 if front else -1.0
 for j in range(5):
  var y: float=[-0.372,-0.307,-0.188,-0.060,0.103][j]
  var w: float=[0.319,0.317,0.304,0.275,0.260][j]
  var z: float=[-0.286,-0.282,-0.272,-0.232,-0.185][j]
  var row: Array[Vector3]=[]
  for i in range(9):
   var u: float=(i-4)/4.0
   var crease:=sin(float(i*2+j)*1.62)*0.0045*(1.0-float(j)/6.0)
   row.append(Vector3(w*u,y + absf(u)*0.015,s*(z+u*u*0.095+crease)))
  layers.append(row)
 for j in range(4):
  for i in range(8):
   var a: Vector3=layers[j][i]
   var b: Vector3=layers[j][i+1]
   var c: Vector3=layers[j+1][i+1]
   var d: Vector3=layers[j+1][i]
   var tint:=pigment
   var forward_winding: Array=[a,b,c,a,c,d]
   var reverse_winding: Array=[a,c,b,a,d,c]
   # The row spacing is not uniform along the drape. Use actual heights;
   # trim stitches still follow the width of the pattern at each side.
   var uv_a:=Vector2(float(i)/8.0,clampf((0.115-a.y)/0.487,0,1))
   var uv_b:=Vector2(float(i+1)/8.0,clampf((0.115-b.y)/0.487,0,1))
   var uv_c:=Vector2(uv_b.x,clampf((0.115-c.y)/0.487,0,1))
   var uv_d:=Vector2(uv_a.x,clampf((0.115-d.y)/0.487,0,1))
   var front_uv: Array=[uv_a,uv_b,uv_c,uv_a,uv_c,uv_d]
   var back_uv: Array=[uv_a,uv_c,uv_b,uv_a,uv_d,uv_c]
   face(forward_winding if front else reverse_winding,tint,front_uv if front else back_uv,APRON if front else CANVAS,true)
   var depth:=Vector3(0,0,s*0.005)
   for k in range(6):
    forward_winding[k]+=depth
    reverse_winding[k]+=depth
   face(reverse_winding if front else forward_winding,tint.darkened(0.08),back_uv if front else front_uv,CANVAS,true)

func block(at: Vector3, size: Vector3, color: Color, tile: int=-1) -> void:
 var x:=size.x*0.5
 var z:=size.z*0.5
 var y:=size.y*0.5
 var fillet:=minf(0.015,minf(y*0.34,minf(x,z)*0.28))
 rings([[at.y-y,x-fillet,z-fillet,at.x,at.z],
  [at.y-y+fillet,x,z,at.x,at.z],[at.y+y-fillet,x,z,at.x,at.z],
  [at.y+y,x-fillet,z-fillet,at.x,at.z]],8,color,true,tile)

func visor_outline(width: float, height: float, depth: float) -> Array[Vector3]:
 var center_y:=0.161
 return [
  Vector3(-width,center_y-height,depth), Vector3(0,center_y-height,depth),
  Vector3(width,center_y-height,depth), Vector3(width,center_y,depth),
  Vector3(width,center_y+height,depth), Vector3(0,center_y+height,depth),
  Vector3(-width,center_y+height,depth), Vector3(-width,center_y,depth),
 ]

func visor_strip(a: Array[Vector3], b: Array[Vector3], pigment: Color, slot: int) -> void:
 for i in range(8):
  var j: int=(i+1)%8
  var points: Array=[a[i],a[j],b[j],a[i],b[j],b[i]]
  var coords: Array=[]
  for t: Vector3 in points:
   coords.append(Vector2(0.5+t.x/0.331,(0.225-t.y)/0.139))
  face(points,pigment,coords,slot,true)

func keeper_visor(ochre: Color) -> void:
 # The outer loop is exactly the opening cut from the shell, not a box
 # placed on top of it. One flange turns inward to an inset pane.
 var half_diag:=pow(sqrt(0.5),0.38)
 var w:=0.174*half_diag
 var z:=-0.018-0.155*half_diag
 var mid_z:=-0.173
 var shell_opening: Array[Vector3]=[
  Vector3(-w,0.102,z),Vector3(0,0.102,mid_z),Vector3(w,0.102,z),
  Vector3(w,0.161,z),Vector3(w,0.220,z),Vector3(0,0.220,mid_z),
  Vector3(-w,0.220,z),Vector3(-w,0.161,z)
 ]
 var front:=visor_outline(0.139,0.047,-0.183)
 var aperture:=visor_outline(0.126,0.036,-0.189)
 var seat:=visor_outline(0.119,0.031,-0.162)
 var glass:=visor_outline(0.116,0.029,-0.161)
 visor_strip(shell_opening,front,ochre.darkened(0.08),ENAMEL)
 visor_strip(front,aperture,ochre,ENAMEL)
 visor_strip(aperture,seat,Color("#41382c"),HARDWARE)
 visor_strip(seat,glass,Color("#343029"),RUBBER)
 var center:=Vector3(0,0.161,-0.161)
 for i in range(8):
  var j: int=(i+1)%8
  var a:=glass[i]
  var b:=glass[j]
  face([center,a,b],Color("#474236"),[Vector2(0.5,0.5),Vector2(.5+a.x/.232,.5+(.161-a.y)/.232),Vector2(.5+b.x/.232,.5+(.161-b.y)/.232)],GLASS,true)

func collar_keeper(color: Color) -> void:
 # A narrow shaped folded collar instead of an oversized plain front block.
 rings([[0.445,0.105,0.091,0,0.008],[0.487,0.112,0.098,0,0.006],[0.538,0.096,0.082,0,0.010]],10,color.darkened(0.17))
 var left: Array=[Vector3(-0.109,0.491,-0.097),Vector3(-0.030,0.496,-0.105),Vector3(-0.018,0.451,-0.139),Vector3(-0.084,0.427,-0.169),Vector3(-0.119,0.466,-0.146)]
 var right: Array=[]
 for v: Vector3 in left: right.append(Vector3(-v.x,v.y,v.z))
 for panel: Array in [left,right]:
  for i in range(1,4):
   var points: Array=[panel[0],panel[i+1],panel[i]] if panel==left else [panel[0],panel[i],panel[i+1]]
   face(points,color.darkened(0.11 if panel==left else 0.17),[Vector2(.18,.18),Vector2(.75,.85),Vector2(.87,.41)],TWILL,true)

func keeper_boot(rubber: Color) -> void:
 # Flat bottom stays exactly at y=0. Heel is separated from toe by the
 # midsole and a narrow waist on top; boot still fits the old capsule.
 rings([[0.0,0.102,0.169,0,-0.047],[0.016,0.112,0.175,0,-0.053],
  [0.034,0.111,0.176,0,-0.054],[0.045,0.104,0.173,0,-0.054]],12,rubber.darkened(0.28),true,WORK_BOOT)
 rings([[0.040,0.104,0.172,0,-0.054],[0.056,0.106,0.172,0,-0.056],
  [0.079,0.104,0.164,0,-0.053],[0.104,0.096,0.154,0,-0.044],
  [0.129,0.085,0.120,0,-0.017],[0.153,0.076,0.082,0,0.009],
  [0.187,0.075,0.069,0,0.011]],12,rubber, true,WORK_BOOT)
 # Small tread edges visible only at the toe and heel, none below the floor.
 for side in [-1,1]:
  for z in [-0.149,-0.105,0.027,0.071]:
   block(Vector3(side*0.101,0.012,z),Vector3(.022,.023,.024),rubber.darkened(.37),WORK_BOOT)

static func mesh(part: String, keeper: bool) -> ArrayMesh:
 var key:=part+str(keeper)
 if cache.has(key): return cache[key]
 var maker: RefCounted=load("res://src/enemy_figure_model.gd").new()
 maker.start()
 maker.sculpt(part,keeper)
 maker.tool.generate_normals()
 maker.tool.index()
 var result: ArrayMesh=maker.tool.commit()
 cache[key]=result
 return result

func sculpt(part: String, keeper: bool) -> void:
 keeper_finish=keeper
 var grey:=Color("#484b49")
 var shirt:=Color("#758079")
 var ochre:=Color("#a77d37")
 var dark_ochre:=Color("#846334")
 var card:=Color("#5c5346")
 var charcoal:=Color("#49413a")
 var rubber:=Color("#353532")
 var linen:=Color("#bcac88")
 var hand:=Color("#a48a6f")
 material_tile={
  "chest":TWILL if keeper else KNIT_BODY, "head":ENAMEL if keeper else HOOD,
  "hips":TWILL if keeper else TROUSERS, "upper_leg":TWILL if keeper else TROUSERS,
  "lower_leg":TWILL if keeper else TROUSERS, "shoe":WORK_BOOT if keeper else RUBBER,
  "upper_arm":TWILL if keeper else KNIT, "lower_arm":GAUNTLET if keeper else KNIT,
  "hand":RUBBER if keeper else SKIN
 }.get(part,CANVAS)
 match part:
  "chest":
   if keeper:
    rings([[-0.06,0.253,0.152,0,0],[0.06,0.282,0.174,0,0],[0.23,0.310,0.193,0,0.009],[0.35,0.337,0.195,0,0.014],[0.423,0.323,0.173,0,0.014],[0.468,0.257,0.143,0,0.010],[0.504,0.154,0.117,0,0.008]],14,grey)
    # Broad bib, rounded at the top; fixed strap runs on both faces.
    rings([[-0.09,0.241,0.043,0,-0.166],[0.095,0.229,0.039,0,-0.183],[0.294,0.160,0.028,0,-0.192],[0.315,0.151,0.025,0,-0.189]],12,ochre,false,BIB)
    for x in [-0.154,0.154]:
     block(Vector3(x,0.390,-0.169),Vector3(0.058,0.204,0.028),ochre,CANVAS)
     block(Vector3(x,0.394,0.172),Vector3(0.058,0.207,0.028),dark_ochre.lightened(0.065),CANVAS)
     block(Vector3(x,0.147,0.192),Vector3(0.058,0.326,0.024),dark_ochre,CANVAS)
     block(Vector3(x,0.485,0.008),Vector3(0.058,0.028,0.338),ochre,CANVAS)
     block(Vector3(x,0.300,-0.216),Vector3(0.034,0.034,0.015),rubber.lightened(0.26),HARDWARE)
    collar_keeper(shirt.darkened(0.34))
   else:
    rings([[-0.08,0.183,0.106,0,0],[0.11,0.168,0.114,0,0.004],[0.37,0.197,0.125,0,0],[0.51,0.209,0.116,0,0],[0.56,0.099,0.079,0,0]],12,card)
    rings([[-0.085,0.183,0.109,0,0],[-0.024,0.19,0.117,0,0]],12,card.darkened(0.14))
    rings([[0.08,0.095,0.027,0,-0.111],[0.30,0.061,0.024,0,-0.124],[0.481,0.070,0.026,0,-0.112],[0.548,0.057,0.025,0,-0.080]],8,linen,false,COTTON)
    # Broad stripe of old navy tie, under the cardigan.
    rings([[0.127,0.019,0.006,0,-0.146],[0.205,0.031,0.008,0,-0.152],[0.456,0.013,0.006,0,-0.147],[0.477,0.019,0.007,0,-0.143]],8,Color("#394047"),false,COTTON)
    for v in [0.02,0.100,0.183,0.275,0.370]:
     var x: float=lerpf(0.077,0.047,float(v)/0.37)
     block(Vector3(x,v,-0.122),Vector3(0.018,0.017,0.012),Color("#423a30"),HARDWARE)
  "head":
   if keeper:
    rings([[0.012,0.145,0.135,0,0],[0.050,0.177,0.148,0,-0.010],[0.102,0.174,0.155,0,-0.018],[0.220,0.174,0.155,0,-0.018],[0.264,0.170,0.151,0,0.001],[0.319,0.145,0.140,0,0.016]],8,dark_ochre,true,ENAMEL,2)
    keeper_visor(ochre)
    for s in [-1,1]:
     block(Vector3(s*0.164,0.123,0.025),Vector3(0.028,0.200,0.160),dark_ochre.darkened(0.115))
     for y in [0.056,0.211]:
      block(Vector3(s*0.181,y,0.036),Vector3(0.012,0.023,0.021),Color("#5b5140"),HARDWARE)
   else:
    rings([[-0.026,0.077,0.074,0,0],[0.022,0.102,0.094,-0.006,0],[0.083,0.088,0.101,-0.004,-0.004],[0.161,0.100,0.117,0.003,-0.004],[0.223,0.110,0.104,0.004,0.002],[0.267,0.092,0.086,-0.003,0.012],[0.297,0.048,0.049,-0.015,0.013],[0.309,0.019,0.020,-0.020,0.013]],12,linen)
    # Stitched centre seam follows the hood profile instead of floating over it.
    var seam: Array[Vector3]=[Vector3(-0.005,0.045,-0.103),Vector3(-0.002,0.089,-0.110),Vector3(0.003,0.157,-0.125),Vector3(0.004,0.220,-0.105),Vector3(-0.007,0.263,-0.078),Vector3(-0.018,0.296,-0.037)]
    for i in range(seam.size()-1):
     var a:=seam[i]
     var b:=seam[i+1]
     var l:=0.0033
     face([a-Vector3(l,0,0),b+Vector3(l,0,0),b-Vector3(l,0,0),a-Vector3(l,0,0),a+Vector3(l,0,0),b+Vector3(l,0,0)],card.darkened(0.10))
     block(a+Vector3(0,0,-0.001),Vector3(0.018,0.004,0.006),card)
  "hips":
   if keeper:
    rings([[-0.119,0.244,0.146,0,0],[-0.040,0.272,0.169,0,0.003],[0.076,0.262,0.169,0,0],[0.151,0.249,0.163,0,0]],12,grey)
    rings([[0.021,0.273,0.199,0,-0.009],[0.056,0.270,0.194,0,-0.009]],14,dark_ochre,false,CANVAS)
   else:
    rings([[-0.094,0.136,0.099,0,0.016],[-0.050,0.173,0.116,0,0.014],[0.085,0.174,0.108,0,0.006],[0.116,0.158,0.103,0,0]],12,charcoal)
  "apron_front":
   apron(true,ochre)
  "apron_back":
   apron(false,dark_ochre.lightened(0.075))
  "upper_leg":
   var u:=0.367 if keeper else 0.438
   var w:=0.152 if keeper else 0.088
   var d:=0.155 if keeper else 0.103
   rings([[-u-0.034,w*0.62,d*0.62,0,0],[-u+0.048,w*0.84,d*0.86,0,-0.010],[-u*0.50,w*0.97,d*0.94,0,0.003],[-0.063,w,d,0,0],[0.052,w*0.81,d*0.85,0,0]],10,grey if keeper else charcoal)
  "lower_leg":
   var l:=0.371 if keeper else 0.463
   var w:=0.111 if keeper else 0.077
   var d:=0.106 if keeper else 0.084
   rings([[-l+0.027,w*0.77,d*0.74,0,0],[-l+0.073,w*0.99,d,0,0.002],[-l*0.49,w*0.85,d*0.91,0,0.012],[-0.079,w,d,0,0],[0.047,w*0.69,d*0.72,0,0]],10,grey if keeper else charcoal)
  "shoe":
   if keeper:
    keeper_boot(rubber)
   else:
    var width:=0.108 if keeper else 0.072
    var depth:=0.174 if keeper else 0.132
    rings([[0.0,width*0.91,depth,0,-0.055],[0.038,width,depth,0,-0.055],[0.077,width*0.93,depth*0.94,0,-0.053],[0.136,width*0.76,depth*0.62,0,-0.012],[0.171,width*0.65,depth*0.57,0,0.006]],10,rubber if keeper else charcoal.darkened(0.22),true)
    rings([[0.009,width*0.99,depth,0,-0.055],[0.035,width*1.01,depth*1.02,0,-0.055]],10,rubber.darkened(0.24),true)
  "upper_arm":
   var u:=0.314 if keeper else 0.283
   var w:=0.134 if keeper else 0.084
   var c:=grey if keeper else card
   if keeper:
    rings([[-0.354,0.078,0.086,0,0.009],[-0.285,0.088,0.097,0,0.009],[-0.205,0.112,0.112,0,0.007],[-0.124,0.115,0.119,0,0.004],[-0.047,0.125,0.124,0,0.001],[0.020,0.106,0.108,-0.006,0.002],[0.065,0.068,0.077,-0.007,0.005]],12,c)
   else:
    rings([[-u-0.051,w*0.58,w*0.61,0,0],[-u+0.017,w*0.72,w*0.76,0,0],[-u*0.42,w*0.86,w*0.91,0,0],[-0.048,w,w*1.04,0,0],[0.069,w*0.69,w*0.76,0,0]],10,c)
  "lower_arm":
   var l:=0.294 if keeper else 0.270
   var w:=0.096 if keeper else 0.062
   var c:=rubber if keeper else card
   rings([[-l,w*0.65,w*0.63,0,0],[-l+0.044,w*0.76,w*0.71,0,0],[-l*0.47,w*0.90,w,0,0],[-0.032,w,w*1.05,0,0],[0.039,w*0.75,w*0.83,0,0]],10,c)
   if keeper:
    rings([[-0.048,w*1.08,w*1.12,0,0],[-0.011,w*1.04,w*1.11,0,0]],10,rubber.lightened(0.08))
  "hand":
   var w:=0.064 if keeper else 0.043
   var c:=rubber if keeper else hand
   rings([[-0.115,w*0.69,w*0.48,0,-0.008],[-0.078,w,w*0.55,0,-0.007],[-0.030,w,w*0.57,0,0],[0.027,w*0.65,w*0.65,0,0]],10,c)
   for i in range(4):
    var end: float=[-0.146,-0.154,-0.150,-0.137][i]
    if keeper:
     var x: float=(i-1.5)*w*0.42
     rings([[end+0.003,w*0.13,w*0.18,x,-0.020],[end+0.015,w*0.18,w*0.24,x,-0.019],[-0.119,w*0.19,w*0.25,x,-0.012],[-0.097,w*0.19,w*0.26,x,-0.010]],6,c)
    else:
     block(Vector3((i-1.5)*w*0.43,(end-0.100)*0.5,-0.013),Vector3(w*0.37,-end-0.088,w*0.56),c)
   block(Vector3(-w*0.77,-0.065,-0.018),Vector3(w*0.53,0.066,w*0.55),c)
