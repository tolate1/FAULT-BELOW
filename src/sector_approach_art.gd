extends Node3D

const IOArt=preload("res://src/interactive_art.gd")
const Art=preload("res://src/first_arena_art.gd")
const DARK=Color(0.13,0.18,0.19)
const STEEL=Color(0.30,0.37,0.35)
const ZINC=Color(0.55,0.57,0.48)
const OCHRE=Color(0.64,0.45,0.23)
const AMBER=Color(0.94,0.54,0.24)
const GREEN=Color(0.38,0.76,0.64)
var floor_pilot: StandardMaterial3D
var gates: Dictionary={}
var transfer_title: Label3D
var transfer_panel: Label3D
var transfer_badge: StandardMaterial3D

func strip(parent: Node3D,start: Vector3,finish: Vector3,color: Color,width: float=0.065) -> void:
 var line:=Art.block(parent,(start+finish)*0.5+Vector3.UP*0.018,Vector3(width,0.013,start.distance_to(finish)),color)
 var span:=finish-start
 line.rotation.y=atan2(span.x,span.z)

func suspended_frame(center: Vector3,half: Vector2,height: float,axis: float) -> void:
 var hoist:=Node3D.new()
 add_child(hoist)
 hoist.position=center+Vector3(axis,height-0.49,-2.6)
 # The hoist stays above the player's standing clearance on the upper deck.
 for side in [-1,1]:
  Art.block(hoist,Vector3(0,0,side*0.69),Vector3(half.x*1.58,0.29,0.23),DARK)
  for x in [-4.6,4.6]:
   Art.block(hoist,Vector3(x,0.26,side*0.69),Vector3(0.165,0.57,0.22),ZINC)
  for x in [-4.2,-2.1,0.0,2.1,4.2]:
   Art.block(hoist,Vector3(x,-0.03,0),Vector3(0.117,0.12,1.62),ZINC)
 Art.block(hoist,Vector3(0,-0.24,0),Vector3(2.0,0.32,1.44),OCHRE)
 Art.block(hoist,Vector3(0.35,-0.43,0),Vector3(0.78,0.15,0.61),DARK)
 Art.block(hoist,Vector3(-0.36,-0.43,0),Vector3(0.40,0.19,0.86),STEEL)
 for x in [-0.96,0.96]:
  Art.block(hoist,Vector3(x,-0.24,0),Vector3(0.073,0.37,1.49),ZINC)
 Art.marker(hoist,Vector3(0.34,-0.41,0.37),Vector3(0.14,0.033,0.026),AMBER)
 Art.block(hoist,Vector3(1.71,-0.15,0.58),Vector3(1.2,0.105,0.22),DARK)
 Art.marker(hoist,Vector3(1.71,-0.217,0.58),Vector3(1.09,0.026,0.10),Color(0.77,0.86,0.76))
 var pool:=OmniLight3D.new()
 pool.light_color=Color(0.84,0.86,0.68)
 pool.light_energy=1.13
 pool.omni_range=7.1
 hoist.add_child(pool)
 pool.position=Vector3(0,-0.54,0.45)

func dress_approach(center: Vector3,half: Vector2,height: float,incoming: Vector3,outgoing: Vector3,axis: float) -> void:
 suspended_frame(center,half,height,axis)
 var begin:=center+incoming*((half.x if absf(incoming.x)>0.5 else half.y)-0.38)
 var end:=center+outgoing*((half.x if absf(outgoing.x)>0.5 else half.y)-0.38)
 strip(self,begin,center,ZINC)
 strip(self,center,end,OCHRE)
 var signal_strip:=Art.block(self,end-outgoing*0.3+Vector3.UP*0.028,Vector3(0.54,0.022,0.13),AMBER)
 signal_strip.rotation.y=atan2(outgoing.x,outgoing.z)
 floor_pilot=Art.matte(AMBER,0.65)
 signal_strip.material_override=floor_pilot

func dress_stair(stair: StaticBody3D,width: float,tread: float,rise: float) -> void:
 var mesh:=stair.get_child(0) as MeshInstance3D
 mesh.material_override=Art.matte(STEEL)
 for side in [-1,1]:
  Art.block(stair,Vector3(side*(width*0.5-0.064),rise*0.5+0.008,0),Vector3(0.085,0.013,tread*0.95),OCHRE)
 for groove in [-0.15,0.0,0.15]:
  Art.block(stair,Vector3(0,rise*0.5+0.006,groove),Vector3(width-0.24,0.009,0.023),DARK)

func dress_deck(deck: StaticBody3D,width: float,length: float) -> void:
 Art.dress_landing(deck,width,length)
 for side in [-1,1]:
  Art.block(deck,Vector3(side*(width*0.5-0.055),-0.34,0),Vector3(0.085,0.59,length-0.12),DARK)
  for z in [-0.70,0.70]:
   Art.block(deck,Vector3(side*(width*0.5-0.08),-0.57,z),Vector3(0.14,0.68,0.14),STEEL)

func shutter(body: StaticBody3D,facing: Vector3,sector_exit: bool) -> void:
 var pivot:=Node3D.new()
 body.add_child(pivot)
 pivot.rotation.y=atan2(facing.x,facing.z)
 IOArt.replace_box(body,"pressure_door",pivot.rotation.y,IOArt.LEAF,true)
 for x in [-1.48,1.48]:
  Art.block(pivot,Vector3(x,0,0.228),Vector3(0.16,3.13,0.047),OCHRE)
 Art.block(pivot,Vector3(0,0.11,0.245),Vector3(1.72,0.57,0.057),DARK)
 var leaf:=Art.plate(pivot,"",Vector3(0,0.11,0.279),0.103 if sector_exit else 0.135)
 var frame:=Node3D.new()
 add_child(frame)
 frame.position=body.position
 frame.rotation.y=pivot.rotation.y
 # Lamps stay on the stationary frame when the existing shutter rises.
 for x in [-1.67,1.67]:
  Art.block(frame,Vector3(x,0,0.34),Vector3(0.13,3.19,0.22),STEEL)
  Art.block(frame,Vector3(x,-1.04,0.469),Vector3(0.104,0.32,0.031),ZINC)
 Art.block(frame,Vector3(0,1.63,0.35),Vector3(3.46,0.24,0.26),STEEL)
 var glow:=Art.marker(frame,Vector3(1.57,0.52,0.49),Vector3(0.12,0.23,0.049),AMBER)
 var interlock:=IOArt.mount(frame,"guardian_interlock",AABB(Vector3(-1.72,-0.68,0.42),Vector3(0.40,0.65,0.18)))
 var glass:=interlock.find_child("Indicator glass",true,false) as MeshInstance3D
 var lamp:=StandardMaterial3D.new()
 lamp.emission_enabled=true
 glass.material_override=lamp
 var outline:=Node3D.new()
 outline.name="GuardianExitOutline"
 frame.add_child(outline)
 outline.hide()
 if sector_exit:
  for x in [-1.56,1.56]:
   Art.marker(outline,Vector3(x,-0.10,0.50),Vector3(0.046,2.45,0.022),GREEN)
  Art.marker(outline,Vector3(0,1.13,0.50),Vector3(3.16,0.047,0.022),GREEN)
 var sign:=Art.plate(frame,"",Vector3(0,1.62,0.491),0.13)
 gates[sector_exit]={"leaf":leaf,"lamp":glow,"header":sign,"indicator":lamp,"outline":outline}

func dress_transfer(body: Node3D,entry: Vector3,center: Vector3,half: Vector2,canopy:=true) -> void:
 var approach:=center+entry*((half.x if absf(entry.x)>0.5 else half.y)-0.15)
 var side:=Vector3(-entry.z,0,entry.x)
 var station_floor:=Vector3(body.position.x,0,body.position.z)
 for lane in [-1,1]:
  var offset:=side*0.24*float(lane)
  strip(self,approach+offset,center+offset,STEEL,0.11)
  strip(self,center+offset,station_floor+offset,GREEN,0.09)
 (body.get_child(2) as Label3D).hide()
 var console:=Node3D.new()
 body.add_child(console)
 var face: Vector3=(center+entry*2.0-station_floor).normalized()
 console.rotation.y=atan2(face.x,face.z)
 var hardware:=body.get_node("InteractiveArt_sector") as Node3D
 hardware.rotate_y(console.rotation.y)
 Art.block(console,Vector3(0,0.35,0.413),Vector3(1.25,0.40,0.045),STEEL)
 transfer_panel=Art.plate(console,"",Vector3(0,0.35,0.444),0.115)
 transfer_badge=Art.marker(console,Vector3(-0.45,0.603,0.404),Vector3(0.24,0.074,0.072),GREEN)
 if not canopy:
  return
 var brow:=Node3D.new()
 add_child(brow)
 brow.position=station_floor+Vector3.UP*2.20
 brow.rotation.y=console.rotation.y
 Art.block(brow,Vector3(0,0,0),Vector3(2.10,0.24,0.63),STEEL)
 for x in [-0.94,0.94]:
  Art.block(brow,Vector3(x,-0.18,-0.24),Vector3(0.091,0.85,0.10),DARK)
 Art.marker(brow,Vector3(0,-0.13,0.19),Vector3(1.67,0.028,0.13),GREEN)
 transfer_title=Art.plate(brow,"",Vector3(0,0,0.328),0.123)
 var pool:=OmniLight3D.new()
 pool.light_color=GREEN
 pool.light_energy=0.96
 pool.omni_range=4.9
 brow.add_child(pool)
 pool.position=Vector3(0,-0.21,0.42)

func show_gates(boss_ready: bool,exit_ready: bool,boss_status: String,exit_status: String,boss_name: String,exit_name: String,exit_color: Color,mark_exit: bool) -> void:
 if gates.has(false):
  update_frame(gates[false],boss_ready,boss_status,boss_name)
 if gates.has(true):
  update_frame(gates[true],exit_ready,exit_status,exit_name)
  tint(gates[true].indicator,exit_color)
  gates[true].outline.visible=mark_exit and exit_ready
 if is_instance_valid(floor_pilot):
  tint(floor_pilot,GREEN if boss_ready else AMBER)
 if is_instance_valid(transfer_title):
  transfer_title.text=exit_name
 if is_instance_valid(transfer_panel):
  transfer_panel.text=exit_status
  tint(transfer_badge,GREEN if exit_ready else AMBER)

func update_frame(data: Dictionary,ready: bool,status: String,title: String) -> void:
 data.leaf.text=status
 data.header.text=title
 tint(data.lamp,GREEN if ready else AMBER)
 tint(data.indicator,GREEN if ready else AMBER)

func tint(mat: StandardMaterial3D,color: Color) -> void:
 mat.albedo_color=color
 mat.emission=color
