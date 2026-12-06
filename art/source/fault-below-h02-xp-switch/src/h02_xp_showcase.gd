extends RefCounted
## H02-specific recess, item holder and moving XP switch. Legacy Workshop V9 art stays intact.
const Style=preload("res://src/bunker_style.gd")
const Workshop=preload("res://src/workshop_assets.gd")
const Cards=preload("res://src/card_catalog.gd")
const Progression=preload("res://src/progression.gd")
const Gear=preload("res://src/weapon.gd")
const Cross=preload("res://assets/h02/xp_cross_jade.glb")
const ButtonFaceDepth := .03584
const JADE_DIFFUSION=preload("res://assets/h02/xp_jade_diffusion.png")
const XP_FASCIA=preload("res://assets/h02/xp_fascia.png")
const BatteryPath: String="res://assets/h02/battery_meter_large.glb"
const XP_TICK=preload("res://assets/h02/xp_tick.wav")
const XP_OK=preload("res://assets/h02/xp_ok.wav")
const CASE:=Color("#4c5045")
const DARK:=Color("#292e29")
const RAIL:=Color("#6f6d59")
const PARCHMENT:=Color("#c8bc97")
const AMBER:=Color("#cbb177")

static func mount(g: Node, station: StaticBody3D, housing: Node3D, cards: bool, tier: int) -> void:
 # Retain the original in-project card and blueprint preview, not new stand-ins.
 Workshop.preview_window(housing,cards)
 (housing.get_node("OfferWindow") as Node3D).position.z=.302
 var preview:=housing.get_node("OfferWindow/Preview") as Node3D
 var name_plate:=Workshop.plate(preview,"OfferName","",Vector3(-.052,-.177,.074),.041,Color("#d4cdae"))
 name_plate.outline_size=2
 var price:=Workshop.plate(preview,"OfferPrice","",Vector3(.229,-.177,.074),.041,AMBER)
 price.outline_size=2
 if cards:
  var card:=preview.find_child("Card",true,false) as Node3D
  if card!=null:
   var serial:=Workshop.plate(card.get_parent(),"LotSerial","",Vector3(0,-.099,.012),.026,Color("#4b4130"))
   serial.outline_size=0
 mount_strip(g,housing)
 # WorkshopBay retains its larger V9 cutout for legacy scenes. Fit a flush
 # H02 adapter skin over that whole insert, rather than leaving a second cross.
 var adapter:=Style.bevel_panel(housing,Vector3(.621,2.224,.128),Vector3(.608,.534,.006),.008,.0015,Color("#43483c"),1)
 adapter.name="H02FlushAdapter"
 var finish:=StandardMaterial3D.new()
 finish.albedo_texture=XP_FASCIA
 finish.roughness=.94
 finish.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
 # Box-mapped UVs follow the sheet; this covers only the button-side fascia.
 finish.uv1_triplanar=true
 finish.uv1_scale=Vector3(1.7,1.9,1.7)
 adapter.material_override=finish
 var button:=Node3D.new()
 button.name="H02Cross"
 button.position=Vector3(.533,2.216,.135)
 button.scale=Vector3.ONE*1.56
 housing.add_child(button)
 var visual:=Workshop.instance(button,Cross)
 visual.name="MechanicalXP"
 var cache: Dictionary={}
 for mesh in visual.find_children("*","MeshInstance3D",true,false):
  if mesh.mesh==null: continue
  for surface in range(mesh.mesh.get_surface_count()):
   var old:=mesh.get_active_material(surface) as StandardMaterial3D
   if old==null: continue
   if not cache.has(old):
    var matte:=old.duplicate() as StandardMaterial3D
    matte.normal_enabled=false
    matte.metallic=0.0
    matte.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
    if old.resource_name.begins_with("emerald_"):
     matte.albedo_color=Color("#85b292")
    elif old.resource_name.begins_with("smoked_glass"):
     matte.albedo_color=Color("#73a984")
    cache[old]=matte
   mesh.set_surface_override_material(surface,cache[old])
 var audio:=AudioStreamPlayer3D.new()
 audio.name="MechanicalSound"
 audio.position.z=.04
 audio.max_distance=4.0
 audio.unit_size=1.0
 audio.volume_db=-12.0
 button.add_child(audio)
 var cap:=button.find_child("PressCap",true,false) as Node3D
 if cap!=null:
  cap.set_meta("rest_z",cap.position.z)
  var digits:=Label3D.new()
  digits.name="RemainingXP"
  digits.text="—"
  digits.position=Vector3(0,0,.0317)
  var bold:=FontVariation.new()
  bold.base_font=ThemeDB.fallback_font
  bold.variation_embolden=.92
  digits.font=bold
  digits.font_size=64
  digits.pixel_size=.00091
  digits.outline_size=3
  digits.outline_modulate=Color("#14271b")
  digits.modulate=Color("#dbf3d9")
  digits.shaded=false
  cap.add_child(digits)
  var outline:=cap.find_child("FocusHairline",true,false) as MeshInstance3D
  if outline!=null:
   outline.hide()
   decorate_lamp(outline,Color("#d5f3df"),.64)
   cap.set_meta("focus_line",outline)
  # A clockwise groove, with the run-up independent of the XP meter.
  for part in cap.find_children("Progress*","MeshInstance3D",true,false):
   part.hide()
  var trace:=MeshInstance3D.new()
  trace.name="ClockwiseTrace"
  trace.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  # Unlit molded guide under the live diffuser. It reads as a recess,
  # not a second outline. Both follow the moving cap, like the digits.
  var track:=MeshInstance3D.new()
  track.name="RecessedLightGuide"
  track.mesh=light_channel()
  track.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  cap.add_child(track)
  cap.add_child(trace)
  trace.hide()
  cap.set_meta("clockwise_trace",trace)
  var glass:=cap.find_child("ReadoutLens",true,false) as MeshInstance3D
  if glass!=null:
   var glass_material:=decorate_lamp(glass,Color("#daf9db"),.40)
   glass_material.emission_texture=JADE_DIFFUSION
   glass_material.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
   cap.set_meta("ReadoutLens",glass_material)
 mount_column(housing)
 mount_cassette(housing,finish)
 mount_rows(housing,finish)
 mount_badge_status(housing)

# Four real openings, separated by fixed folded steel rails. In long
# catalogs each full bank of four is followed by the next bank.
const ROWS:=4
const PITCH:=.574
const FIRST_CENTER:=2.218
const FACE_PARTS:=["OfferWindow","H02FlushAdapter","H02Cross","H02XPColumn","H02Cassette","OfferLightStrip"]
const UPPER_FINISH:=.73
const LOWER_START:=.28
const PIVOT_DEPTH:=.185
const ARC: Array[Vector2]=[
 Vector2(-.041,-.104),Vector2(-.041,-.041),Vector2(-.104,-.041),
 Vector2(-.104,.041),Vector2(-.041,.041),Vector2(-.041,.104),
 Vector2(.041,.104),Vector2(.041,.041),Vector2(.104,.041),
 Vector2(.104,-.041),Vector2(.041,-.041),Vector2(.041,-.104),Vector2(-.041,-.104)]
const TRACE_STEPS:=80
const TRACE_WIDTH:=.0126
const PRESS_TRAVEL:=.0080
static var trace_cache: Dictionary={}
static var track_cache: ArrayMesh
static var diffuser_materials: Dictionary={}

static func diffuser(id: String, tint: Color, glow: float) -> StandardMaterial3D:
 if diffuser_materials.has(id): return diffuser_materials[id]
 var led:=StandardMaterial3D.new()
 led.resource_name=id
 led.albedo_color=tint
 led.roughness=.88
 led.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
 led.cull_mode=BaseMaterial3D.CULL_DISABLED
 if glow>0:
  led.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  led.emission_enabled=true
  led.emission=tint
  led.emission_energy_multiplier=glow
 diffuser_materials[id]=led
 return led

static func inner_at(i: int) -> Vector2:
 var n:=ARC.size()-1
 var prev:=ARC[posmod(i-1,n)]
 var cur:=ARC[i%n]
 var nxt:=ARC[(i+1)%n]
 var a:=(cur-prev).normalized()
 var b:=(nxt-cur).normalized()
 return cur+Vector2(a.y+b.y,-a.x-b.x)*TRACE_WIDTH

static func channel_point(side: int, f: float, across: float, height: float) -> Vector3:
 var outer:=ARC[side].lerp(ARC[side+1],f)
 var inner:=inner_at(side).lerp(inner_at(side+1),f)
 var p:=outer.lerp(inner,across)
 return Vector3(p.x,p.y,height)

static func channel_quad(st: SurfaceTool, side: int, a: float, b: float, c: float, d: float, narrow: float, wide: float, z0: float, z1: float) -> void:
 var x:=channel_point(side,a,narrow,z0)
 var y:=channel_point(side,b,narrow,z0)
 var z:=channel_point(side,d,wide,z1)
 var w:=channel_point(side,c,wide,z1)
 for vertex in [x,y,z,x,z,w]: st.add_vertex(vertex)

static func close_channel_surface(st: SurfaceTool, mesh: ArrayMesh, mat: Material) -> void:
 st.generate_normals()
 st.commit(mesh)
 mesh.surface_set_material(mesh.get_surface_count()-1,mat)

static func light_channel() -> ArrayMesh:
 if track_cache!=null: return track_cache
 var mesh:=ArrayMesh.new()
 var st:=SurfaceTool.new()
 st.begin(Mesh.PRIMITIVE_TRIANGLES)
 for i in range(ARC.size()-1):
  channel_quad(st,i,0,1,0,1,-.08,.085,.0352,.0355)
  channel_quad(st,i,0,1,0,1,.085,.94,.0355,.0355)
  channel_quad(st,i,0,1,0,1,.94,1.035,.0355,.0352)
 close_channel_surface(st,mesh,diffuser("Dark jade molded guide",Color("#113128"),0))
 track_cache=mesh
 return mesh

static func trace_at(step: int) -> ArrayMesh:
 step=clampi(step,1,TRACE_STEPS)
 if trace_cache.has(step): return trace_cache[step]
 var total:=0.0
 for i in range(ARC.size()-1): total+=ARC[i].distance_to(ARC[i+1])
 var budget:=total*float(step)/TRACE_STEPS
 var mesh:=ArrayMesh.new()
 var base:=SurfaceTool.new()
 var ribs:=SurfaceTool.new()
 var rim:=SurfaceTool.new()
 base.begin(Mesh.PRIMITIVE_TRIANGLES)
 ribs.begin(Mesh.PRIMITIVE_TRIANGLES)
 rim.begin(Mesh.PRIMITIVE_TRIANGLES)
 var left:=budget
 for i in range(ARC.size()-1):
  if left<.00001: break
  var length:=ARC[i].distance_to(ARC[i+1])
  var front:=minf(1.0,left/length)
  var divisions:=maxi(2,roundi(length/.0092))
  channel_quad(base,i,0,front,0,front,.075,.94,.03568,.03568)
  channel_quad(rim,i,0,front,0,front,.077,.156,.0360,.0363)
  for n in range(divisions):
   var span:=1.0/float(divisions)
   var a:=(float(n)+.14)*span
   var b:=(float(n)+.69)*span
   var c:=(float(n)+.40)*span
   var d:=(float(n)+.94)*span
   if a>=front: break
   # Saw-cut louvers in the diffuser lean into the motion. Gaps reveal a
   # continuous lower green guide, including across the concave corners.
   var edge_c:=minf(c,front)
   var edge_d:=minf(d,front)
   if edge_d-edge_c>.00001:
    channel_quad(ribs,i,a,minf(b,front),edge_c,edge_d,.185,.88,.03625,.03648)
  left-=length
 close_channel_surface(base,mesh,diffuser("Cyan green light channel",Color("#10a169"),.24))
 if step>1: close_channel_surface(ribs,mesh,diffuser("Cut diffuser ribs",Color("#24e68c"),.29))
 close_channel_surface(rim,mesh,diffuser("Edge of internal light guide",Color("#36d291"),.32))
 trace_cache[step]=mesh
 return mesh

static func mount_rows(housing: Node3D, finish: StandardMaterial3D) -> void:
 var frame:=Node3D.new()
 frame.name="H02FixedRows"
 housing.add_child(frame)
 var rear:=Style.bevel_panel(frame,Vector3(0,1.36,-.117),Vector3(1.86,2.27,.033),.021,.003,Color("#242520"),1)
 rear.name="BlindBack"
 for side in [-1,1]:
  var rail:=Style.bevel_panel(frame,Vector3(.961*side,1.357,.294),Vector3(.037,2.276,.24),.009,.003,Color("#434439"),1)
  rail.name="ShutterGuide"+str(side)
 for i in range(ROWS+1):
  var y:=FIRST_CENTER+PITCH*(.5-float(i))
  var rim:=Style.bevel_panel(frame,Vector3(0,y,.392),Vector3(1.912,.036,.105),.010,.006,Color("#515044"),1)
  rim.name="FixedDivider"+str(i)
 var shutters: Array[Node3D]=[]
 for row in range(ROWS):
  var gate:=Node3D.new()
  gate.name="RowDoor%d"%row
  gate.position.y=FIRST_CENTER-float(row)*PITCH
  frame.add_child(gate)
  for n in range(6):
   var slat:=Style.bevel_panel(gate,Vector3(0,.222-float(n)*.089,.413),Vector3(1.869,.092,.032),.010,.005,Color("#44463c"),1)
   slat.name="Slat%d"%n
   slat.material_override=finish
   var edge:=Style.mesh(slat,Vector3(0,-.041,.017),Vector3(1.80,.004,.002),Color("#58594a"))
   edge.name="FoldEdge"
  shutters.append(gate)
 housing.set_meta("row_doors",shutters)

static func openness(gate: Node3D, amount: float) -> void:
 var f:=clampf(amount,0,1)
 gate.visible=f<.999
 gate.set_meta("open_amount",f)
 for n in range(6):
  var leaf:=gate.get_child(n) as Node3D
  var start:=.222-float(n)*.089
  var y:=start+f*.542
  # The top edge wraps back behind its own divider, never into its neighbor.
  var wrap:=smoothstep(.213,.29,y)
  leaf.position.y=minf(.261,y)
  leaf.position.z=lerpf(.413,.093,wrap)
  leaf.rotation.x=-wrap*1.48
  leaf.visible=y<.333

static func set_door(housing: Node3D, row: int, amount: float) -> void:
 var shutters: Array=housing.get_meta("row_doors",[])
 if row>=0 and row<shutters.size(): openness(shutters[row],amount)

static func seat_face(housing: Node3D, row: int, active: bool) -> void:
 var rest: Dictionary=housing.get_meta("cassette_rest",{})
 for id in FACE_PARTS:
  var face:=housing.get_node(id) as Node3D
  var tr:Transform3D=rest[id]
  tr.origin.y-=PITCH*float(row)
  face.transform=tr
  face.visible=active

static func dock(station: Node3D, row: int, active: bool) -> void:
 var housing:=station.get_node("WorkshopV9") as Node3D
 seat_face(housing,row,active)
 for i in range(ROWS): set_door(housing,i,1.0 if active and i==row else 0.0)

static func hinge(row: int, folded: float) -> Transform3D:
 var pivot:=Vector3(0,FIRST_CENTER-PITCH*float(row),PIVOT_DEPTH)
 var basis:=Basis(Vector3.RIGHT,-1.47*folded)
 return Transform3D(basis,pivot-basis*pivot+Vector3(0,0,-.116*folded))

static func freeze_receipt(station: Node3D) -> void:
 var housing:=station.get_node("WorkshopV9") as Node3D
 var old:=Node3D.new()
 old.name="H02Outgoing"
 old.set_meta("row",int(station.get_meta("h02_row",0)))
 housing.add_child(old)
 for id in FACE_PARTS:
  var live:=housing.get_node(id) as Node3D
  var copy:=live.duplicate(0) as Node3D
  old.add_child(copy)
  copy.set_meta("local_rest",live.transform)
  for audio in copy.find_children("*","AudioStreamPlayer3D",true,false): audio.free()
  var original_lens:=live.find_child("ReadoutLens",true,false) as MeshInstance3D
  var frozen_lens:=copy.find_child("ReadoutLens",true,false) as MeshInstance3D
  if original_lens!=null and frozen_lens!=null:
   frozen_lens.set_surface_override_material(0,original_lens.get_active_material(0).duplicate())

static func transfer_pose(station: Node3D,t: float) -> void:
 var housing:=station.get_node("WorkshopV9") as Node3D
 var old:=housing.get_node_or_null("H02Outgoing") as Node3D
 if old==null: return
 var previous:=int(old.get_meta("row",0))
 var next:=int(station.get_meta("h02_row",0))
 var has_next:=station.has_meta("h02_cost")
 var shut:=smoothstep(0.0,UPPER_FINISH,t)
 var open:=smoothstep(LOWER_START,1.0,t)
 # Distinct fixed pivots; during overlap both interior faces can be visible.
 var old_motion:=hinge(previous,shut)
 var new_motion:=hinge(next,1.0-open)
 set_door(housing,previous,1.0-smoothstep(.52,.87,t))
 if has_next: set_door(housing,next,smoothstep(.20,.49,t))
 old.visible=t<.805
 var base: Dictionary=housing.get_meta("cassette_rest",{})
 for id in FACE_PARTS:
  var copy:=old.get_node(id) as Node3D
  var old_rest:Transform3D=copy.get_meta("local_rest")
  copy.transform=old_motion*old_rest if id!="OfferLightStrip" else old_rest
  if has_next:
   var target:=housing.get_node(id) as Node3D
   var tr:Transform3D=base[id]
   tr.origin.y-=PITCH*float(next)
   target.transform=new_motion*tr if id!="OfferLightStrip" else tr
   target.visible=open>.001
 if t>=1.0:
  dock(station,next,has_next)
  housing.remove_child(old)
  old.queue_free()

static func finish_receipt(station: Node3D) -> void:
 var cap:=station.get_node("WorkshopV9/H02Cross").find_child("PressCap",true,false) as Node3D
 if cap==null: return
 var trace:=cap.get_node("ClockwiseTrace") as MeshInstance3D
 trace.hide()
 var lens:=cap.get_meta("ReadoutLens",null) as StandardMaterial3D
 if lens!=null: lens.emission_energy_multiplier=.42
 focus_visual(station,false)

static func mount_cassette(housing: Node3D, finish: StandardMaterial3D) -> void:
 var assembly:=Node3D.new()
 assembly.name="H02Cassette"
 housing.add_child(assembly)
 var back:=Style.bevel_panel(assembly,Vector3(-.311,2.225,.129),Vector3(1.244,.534,.010),.012,.003,Color("#43483c"),1)
 back.name="DarkCassettePocket"
 back.material_override=finish
 var tray:=Style.bevel_panel(assembly,Vector3(-.307,1.976,.212),Vector3(1.23,.035,.188),.016,.005,Color("#373831"),1)
 tray.name="FoldedItemTray"
 var rim:=Style.bevel_panel(assembly,Vector3(0,2.482,.155),Vector3(1.84,.022,.035),.009,.004,Color("#515044"),1)
 rim.name="UpperReturnLip"
 var edge:=Style.bevel_panel(assembly,Vector3(-.097,1.959,.207),Vector3(1.64,.023,.16),.009,.005,Color("#383930"),1)
 edge.name="LowerReturnLip"
 for side in [-1,1]:
  var cheek:=Style.bevel_panel(assembly,Vector3(.924*side,2.22,.168),Vector3(.022,.52,.085),.009,.006,Color("#35362f"),1)
  cheek.name="AxleCheek"+str(side)
 var rest: Dictionary={}
 for id in FACE_PARTS:
  rest[id]=(housing.get_node(id) as Node3D).transform
 housing.set_meta("cassette_rest",rest)

static func mount_badge_status(housing: Node3D) -> void:
 var lit_parts: Array[MeshInstance3D]=[]
 var lit:=StandardMaterial3D.new()
 lit.albedo_color=Color("#12341e")
 lit.emission_enabled=true
 lit.emission=Color("#23cb5c")
 lit.emission_energy_multiplier=.54
 lit.cull_mode=BaseMaterial3D.CULL_DISABLED
 lit.roughness=.92
 for i in range(5):
  var surface:=SurfaceTool.new()
  surface.begin(Mesh.PRIMITIVE_TRIANGLES)
  for j in range(5):
   var a:=deg_to_rad(-57+i*25+j*4.4)
   var b:=a+deg_to_rad(4.4)
   for pair in [Vector2(a,.183),Vector2(b,.183),Vector2(b,.169),Vector2(a,.183),Vector2(b,.169),Vector2(a,.169)]:
    surface.add_vertex(Vector3(-.6592+cos(pair.x)*pair.y,2.7763+sin(pair.x)*pair.y,.452))
  surface.generate_normals()
  var arc:=MeshInstance3D.new()
  arc.name="BadgeCharge%d"%i
  arc.mesh=surface.commit()
  arc.material_override=lit
  arc.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  housing.add_child(arc)
  arc.hide()
  lit_parts.append(arc)
 housing.set_meta("badge_charge",lit_parts)

static func badge_progress(station: Node3D, index: int) -> void:
 var housing:=station.get_node_or_null("WorkshopV9")
 if housing==null: return
 var parts: Array=housing.get_meta("badge_charge",[])
 for i in range(parts.size()):
  (parts[i] as MeshInstance3D).visible=i<index

static func decorate_lamp(part: MeshInstance3D, tint: Color, level: float) -> StandardMaterial3D:
 part.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
 var material:=part.get_active_material(0) as StandardMaterial3D
 material=material.duplicate() as StandardMaterial3D
 material.cull_mode=BaseMaterial3D.CULL_DISABLED
 material.emission_enabled=true
 material.emission=tint
 material.emission_energy_multiplier=level
 part.set_surface_override_material(0,material)
 return material

static func focus_visual(station: Node3D, active: bool) -> void:
 if not is_instance_valid(station): return
 var button:=station.get_node_or_null("WorkshopV9/H02Cross") as Node3D
 if button==null: return
 var cap:=button.find_child("PressCap",true,false) as Node3D
 if cap==null: return
 var line:=cap.get_meta("focus_line",null) as MeshInstance3D
 if line!=null: line.visible=active and station.has_meta("h02_cost")

static func mount_strip(g: Node, housing: Node3D) -> void:
 # Reference: the existing upper folded lip is the mount. One long diffuser,
 # dark narrow metal trough and two end retainers, not an external lamp.
 var strip:=Node3D.new()
 strip.name="OfferLightStrip"
 strip.position=Vector3(0,2.486,.322)
 housing.add_child(strip)
 var channel:=Style.bevel_panel(strip,Vector3.ZERO,Vector3(1.81,.026,.057),.007,.003,DARK,1)
 channel.name="RecessedChannel"
 var lens:=Style.mesh(strip,Vector3(0,-.013,.003),Vector3(1.746,.012,.030),Color("#d6ceb1"),true)
 lens.name="ContinuousDiffuser"
 for side in [-1,1]:
  var end:=Style.bevel_panel(strip,Vector3(side*.885,-.007,0),Vector3(.026,.027,.059),.004,.003,CASE,1)
  end.name="EndRetainer"+str(side)
 # GL Compatibility has no line light. Spread five weak non-specular sources
 # along the existing recess; they combine into one wash without five shadows.
 for i in range(5):
  var x:=-.72+float(i)*.36
  var spill:=Style.spot(strip,Vector3(x,-.037,.076),Vector3(x,-.355,-.081),Color("#e9dfc4"),.062*g.graphics_brightness,61,false)
  spill.name="StripWash%d"%i
  spill.spot_range=.72
  spill.spot_attenuation=1.75
  spill.spot_angle_attenuation=.75
  spill.light_specular=0.0

 # A restrained reflected spill from the opening: enough to read the
 # position from the aisle, no ceiling source or full-room wash.
 var bounce:=Style.spot(strip,Vector3(0,-.074,.095),Vector3(-.04,-.85,.89),Color("#d8cdb5"),.42*g.graphics_brightness,60,g.graphics_shadows)
 bounce.name="CabinetBounce"
 bounce.spot_range=1.68
 bounce.spot_attenuation=1.58
 bounce.spot_angle_attenuation=1.23
 bounce.light_specular=0.0
 # Amber-neutral reflected ambient at the mouth, not another ceiling lamp.
 # It lifts the nearby face and upper fascia without lighting closed bays as showcases.
 var room_return:=OmniLight3D.new()
 room_return.name="CabinetReturn"
 room_return.position=Vector3(0,-.22,.25)
 room_return.light_color=Color("#ded5c0")
 room_return.light_energy=.33*g.graphics_brightness
 room_return.omni_range=2.58
 room_return.omni_attenuation=2.15
 room_return.light_specular=0.0
 room_return.shadow_enabled=false
 strip.add_child(room_return)


static func mount_column(housing: Node3D) -> void:
 var bar:=Node3D.new()
 bar.name="H02XPColumn"
 bar.position=Vector3(.881,2.218,.155)
 # Fit all ten lenses inside the opening without narrowing the scale.
 bar.scale=Vector3(1.56,1.34,1.56)
 housing.add_child(bar)
 var cells: Array[MeshInstance3D]=[]
 if ResourceLoader.exists(BatteryPath):
  var imported:=Workshop.instance(bar,load(BatteryPath) as PackedScene)
  imported.name="BatteryAssembly"
  for mesh in imported.find_children("*","MeshInstance3D",true,false):
   var old:=mesh.get_active_material(0) as StandardMaterial3D
   if old==null or not old.resource_name.begins_with("Dark idle molded"): continue
   var smoke:=old.duplicate() as StandardMaterial3D
   smoke.albedo_color=Color("#0e1e15")
   smoke.albedo_texture=null
   smoke.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
   smoke.emission_enabled=false
   mesh.set_surface_override_material(0,smoke)
  for i in range(10):
   var glow:=imported.find_child("Glow%d"%i,true,false) as MeshInstance3D
   if glow==null: break
   glow.hide()
   glow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   for slot in range(glow.mesh.get_surface_count()):
    var raw:=glow.get_active_material(slot) as StandardMaterial3D
    if raw==null: continue
    var m:=raw.duplicate() as StandardMaterial3D
    m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
    m.roughness=.92
    m.emission_enabled=true
    m.albedo_color=Color("#173c28")
    m.albedo_texture=null
    m.emission=Color("#19a745")
    m.emission_energy_multiplier=.55
    glow.set_surface_override_material(slot,m)
   cells.append(glow)
 # Short marks cut into the painted bezel; longer markers divide it in halves.
 for i in range(cells.size()):
  var from_cell:=bar.to_local(cells[i].to_global(cells[i].get_aabb().get_center()))
  var tick_width:=.010 if i in [0,4,9] else .006
  var pos:=Vector3(-.060,from_cell.y,.04765)
  var tick:=Style.mesh(bar,pos,Vector3(tick_width,.0018,.001),Color("#858473") if i in [0,4,9] else Color("#646657"))
  tick.name="MeterEtch%02d"%i
 for mark in range(2 if cells.size()==10 else 0):
  var end_cell:=cells[0 if mark==0 else cells.size()-1]
  var end_y:=bar.to_local(end_cell.to_global(end_cell.get_aabb().get_center())).y
  var scale_plate:=Workshop.plate(bar,"ScaleEnd%d"%mark,"0" if mark==0 else "10",Vector3(-.060,end_y+(-.023 if mark==0 else .023),.050),.012,Color("#a3a18a"))
  scale_plate.outline_size=0
 bar.set_meta("cells",cells)

static func update_offer(g: Node, station: Node3D, available: bool, index: int, total: int) -> void:
 var housing:=station.get_node("WorkshopV9") as Node3D
 var preview:=housing.get_node("OfferWindow/Preview") as Node3D
 var active:=available and index<total
 var row:=posmod(index,ROWS)
 station.set_meta("h02_row",row)
 dock(station,row,active)
 if g.workshop_xp.receipt==station and not g.h02_pending_visual==station and active:
  set_door(housing,row,0.0)
 station.set_meta("h02_available",available)
 station.set_meta("h02_balance",int(g.profile.xp))
 station.set_meta("h02_level",index)
 badge_progress(station,index)
 if not active:
  station.remove_meta("h02_cost")
  focus_visual(station,false)
  payment_visual(station,0.0,0.0,0)
  return
 var tier: int=station.get_meta("h02_index")
 var cards: bool=station.get_meta("h02_cards")
 var id: String=Cards.RESEARCH[tier][index] if cards else Progression.STAGES[tier][index]
 var label: String=g.loc(str(Cards.DATA[id][0])) if cards else g.loc(str(Gear.DATA[id][0]))
 var cost: int=Cards.RESEARCH_COSTS[tier] if cards else Progression.COSTS[tier]
 var plate:=preview.get_node("OfferName") as Label3D
 plate.text=label.to_upper()
 plate.pixel_size=minf(.052,.680/maxf(8.0,float(label.length())))/42.0
 station.set_meta("h02_cost",cost)
 var serial:=preview.find_child("LotSerial",true,false) as Label3D
 if serial!=null: serial.text="%02d"%(index+1)
 var price:=preview.get_node("OfferPrice") as Label3D
 price.text="XP %d"%int(g.profile.xp)
 payment_visual(station,0.0,0.0,0)

static func cross_aimed(station: Node3D, origin: Vector3, direction: Vector3) -> bool:
 var button:=station.get_node_or_null("WorkshopV9/H02Cross") as Node3D
 if button==null: return false
 var start:=button.to_local(origin)
 var v:=button.to_local(origin+direction)-start
 if v.z>=-.0001: return false
 var distance:=(ButtonFaceDepth-start.z)/v.z
 if distance<0.0 or distance>2.68: return false
 var x:=absf(start.x+v.x*distance)
 var y:=absf(start.y+v.y*distance)
 # Match the stepped moving cap's physical arms, including the chamfer.
 var long_axis:=maxf(x,y)
 var short_axis:=minf(x,y)
 return long_axis<=.119 and short_axis<=.054 and long_axis+short_axis<=.169

static func payment_visual(station: Node3D, ratio: float, pulse: float, credited: int, success: bool=false, sweep: float=-1.0, balance: int=-1) -> void:
 var housing:=station.get_node_or_null("WorkshopV9") as Node3D
 if housing==null: return
 var preview:=housing.get_node("OfferWindow/Preview") as Node3D
 var cap:=housing.get_node("H02Cross").find_child("PressCap",true,false) as Node3D
 if cap!=null:
  cap.position.z=float(cap.get_meta("rest_z",cap.position.z))-PRESS_TRAVEL*clampf(pulse,0,1)
  var cost: int=station.get_meta("h02_cost",-1)
  var digits:=cap.get_node("RemainingXP") as Label3D
  digits.text="0" if success else ("—" if cost<0 else str(maxi(cost-credited,0)))
  var trace:=cap.get_meta("clockwise_trace",null) as MeshInstance3D
  var filled:=clampf(ratio if sweep<0.0 else sweep,0,1)
  var step:=ceili(filled*TRACE_STEPS)
  if trace!=null:
   trace.visible=step>0
   if step>0: trace.mesh=trace_at(step)
   trace.set_meta("arc_step",step)
  var lens:=cap.get_meta("ReadoutLens",null) as StandardMaterial3D
  if lens!=null:
   lens.emission_energy_multiplier=.015 if cost<0 else (.94 if success else (.72 if ratio>0.0 else .42))
  digits.pixel_size=.00091 if digits.text.length()<4 else .00074
  digits.modulate=Color("#dbf3d9") if cost>=0 or success else Color("#63786a")
 var bar:=housing.get_node("H02XPColumn") as Node3D
 var count:=clampi(floori(ratio*10.0+.00001),0,10)
 var cells: Array=bar.get_meta("cells",[])
 for i in range(cells.size()):
  var glow:=cells[i] as MeshInstance3D
  glow.visible=i<count
 var price:=preview.get_node("OfferPrice") as Label3D
 if success:
  price.text="XP %d"%balance if balance>=0 else "OK"
 elif station.has_meta("h02_cost"):
  var starting_xp:=balance if balance>=0 else int(station.get_meta("h02_balance",0))
  price.text="XP %d"%maxi(0,starting_xp-credited)

static func click_sound(station: Node3D, success: bool=false) -> void:
 var source:=station.get_node_or_null("WorkshopV9/H02Cross/MechanicalSound") as AudioStreamPlayer3D
 if source==null: return
 source.stream=XP_OK if success else XP_TICK
 source.play()
