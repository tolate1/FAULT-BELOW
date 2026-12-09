extends RefCounted
## H02-specific recess, item holder and moving XP switch. Legacy Workshop V9 art stays intact.
const StackedCells=preload("res://h03_garage/src/h02_card_cells.gd")
const Style=preload("res://h03_garage/src/bunker_style.gd")
const Workshop=preload("res://h03_garage/src/workshop_assets.gd")
const Cross=preload("res://h03_garage/assets/h02/xp_cross_jade.glb")
const ButtonFaceDepth := .03584
const XP_CHARGE_MATERIAL=preload("res://h03_garage/src/h02_xp_charge.gdshader")
const JADE_DIFFUSION=preload("res://h03_garage/assets/h02/xp_jade_diffusion.png")
const XP_FASCIA=preload("res://h03_garage/assets/h02/xp_fascia.png")
const BatteryPath: String="res://h03_garage/assets/h02/battery_meter_large.glb"
const XP_TICK=preload("res://h03_garage/assets/h02/xp_tick.wav")
const XP_OK=preload("res://h03_garage/assets/h02/xp_ok.wav")
const CASE:=Color("#4c5045")
const DARK:=Color("#292e29")
const RAIL:=Color("#6f6d59")
const PARCHMENT:=Color("#c8bc97")
const AMBER:=Color("#cbb177")

static func mount(g: Node, station: StaticBody3D, housing: Node3D, cards: bool, tier: int) -> void:
 # Retain the original in-project card and blueprint preview, not new stand-ins.
 Workshop.preview_window(housing,cards,true)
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
 var jade_body: StandardMaterial3D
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
     # Restore the jade-body read, rather than a black cap with a neon outline.
     matte.albedo_color=Color("#96c2a0")
     matte.roughness=.86
     matte.emission_enabled=true
     matte.emission=Color("#479b72")
     matte.emission_energy_multiplier=.34
     jade_body=matte
    elif old.resource_name.begins_with("smoked_glass"):
     matte.albedo_color=Color("#74ac84")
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
  if jade_body!=null: cap.set_meta("jade_body",jade_body)
  var digits:=Label3D.new()
  digits.name="RemainingXP"
  digits.text="—"
  digits.position=Vector3(0,0,.02975)
  digits.font_size=64
  digits.pixel_size=.00085
  digits.outline_size=0
  digits.outline_modulate=Color("#14271b")
  digits.modulate=Color("#d9fec9")
  digits.shaded=false
  cap.add_child(digits)
  var outline:=cap.find_child("FocusHairline",true,false) as MeshInstance3D
  if outline!=null:
   outline.hide()
   decorate_lamp(outline,Color("#d5f3df"),.64)
   cap.set_meta("focus_line",outline)
  # The inherited louvers leave gaps across the horizontal readout and
  # begin down the left. Preserve the model, but don't light those meshes.
  for n in range(PROGRESS_GROUPS):
   var part:=cap.find_child("Progress%02d"%n,true,false) as MeshInstance3D
   if part!=null: part.hide()
  mount_cross_progress(cap)
  var glass:=cap.find_child("ReadoutLens",true,false) as MeshInstance3D
  if glass!=null:
   var glass_material:=decorate_lamp(glass,Color("#daf9db"),.40)
   glass_material.emission_texture=JADE_DIFFUSION
   glass_material.emission_operator=BaseMaterial3D.EMISSION_OP_MULTIPLY
   cap.set_meta("ReadoutLens",glass_material)
 mount_column(housing)
 mount_reel_well(housing)
 mount_exchange_shutter(housing)
 mount_cassette(housing,finish)
 mount_badge_status(housing)

# Casing, item, cross and all labels share a real horizontal axle. The
# station collision and original WorkshopBay casing never move.
const AXLE:=Vector3(0,2.218,.156)
const FACE_PARTS:=["OfferWindow","H02FlushAdapter","H02Cross","H02XPColumn","H02Cassette"]

static func mount_reel_well(housing: Node3D) -> void:
 # Fixed service pocket behind the moving cassette; no old cross opening can
 # appear when the moving skin turns away from the face.
 var pocket:=Node3D.new()
 pocket.name="H02ReelWell"
 housing.add_child(pocket)
 var rear:=Style.bevel_panel(pocket,Vector3(0,2.218,-.176),Vector3(1.86,.554,.019),.021,.003,Color("#242520"),1)
 rear.name="BlindBack"
 for side in [-1,1]:
  var rail:=Style.bevel_panel(pocket,Vector3(.932*side,2.211,-.019),Vector3(.025,.555,.33),.010,.007,Color("#303129"),1)
  rail.name="RollerRail"+str(side)

static func mount_cassette(housing: Node3D, finish: StandardMaterial3D) -> void:
 var assembly:=Node3D.new()
 assembly.name="H02Cassette"
 housing.add_child(assembly)
 var back:=Style.bevel_panel(assembly,Vector3(-.311,2.225,.129),Vector3(1.244,.534,.010),.012,.003,Color("#43483c"),1)
 back.name="DarkCassettePocket"
 back.material_override=finish
 var tray:=Style.bevel_panel(assembly,Vector3(-.307,1.976,.247),Vector3(1.23,.035,.25),.016,.005,Color("#373831"),1)
 tray.name="FoldedItemTray"
 var rim:=Style.bevel_panel(assembly,Vector3(0,2.482,.155),Vector3(1.84,.022,.035),.009,.004,Color("#515044"),1)
 rim.name="UpperReturnLip"
 var edge:=Style.bevel_panel(assembly,Vector3(0,1.959,.24),Vector3(1.83,.023,.16),.009,.005,Color("#383930"),1)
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
 if housing.has_meta("badge_lamps"):
  var lamps: Array=housing.get_meta("badge_lamps")
  var count:=maxi(0,index)
  var total:=int(housing.get_meta("stack_offers",4))
  var lit_count:=count
  if total>4 and count>4:lit_count=posmod(count-1,4)+1
  for i in range(lamps.size()):
   for lamp: StandardMaterial3D in lamps[i]:
    lamp.emission_energy_multiplier=.86 if i<lit_count else 0.0
  for legacy:MeshInstance3D in housing.get_meta("badge_charge",[]):
   legacy.hide()
  return
 var parts: Array=housing.get_meta("badge_charge",[])
 for i in range(parts.size()):
  (parts[i] as MeshInstance3D).visible=i<index

# An independently mounted roller shutter covers the moment the two faces pass edge-on.
static func mount_exchange_shutter(housing: Node3D) -> void:
 var shutter:=Node3D.new()
 shutter.name="H02ExchangeShutter"
 housing.add_child(shutter)
 for i in range(6):
  var leaf:=Style.bevel_panel(shutter,Vector3.ZERO,Vector3(1.81,.086,.029),.008,.003,Color("#3a392e"),1)
  leaf.name="TurnSlat%02d"%i
  var ridge:=Style.mesh(leaf,Vector3(0,.026,.015),Vector3(1.742,.011,.004),Color("#585444"))
  ridge.name="PressedRidge"
  leaf.hide()

static func pose_exchange_shutter(housing: Node3D, t: float) -> void:
 var shutter:=housing.get_node_or_null("H02ExchangeShutter") as Node3D
 if shutter==null: return
 var progress:=smoothstep(.38,.48,t)*(1.0-smoothstep(.55,.74,t))
 # Unfurl behind the upper lip; blank rows are physically out of the aperture.
 var travel:=.544*progress
 for i in range(shutter.get_child_count()):
  var slat:=shutter.get_child(i) as Node3D
  var exposed:=clampf(travel-float(i)*.090,0,.086)
  slat.visible=exposed>.001
  slat.scale.y=maxf(exposed/.086,.001)
  slat.position=Vector3(0,2.489-float(i)*.090-exposed*.5,.405)

# Copy only the outgoing visual tree, with no scripts, sound, collisions or callbacks.
static func copy_reel_visual(source: Node3D, parent: Node3D) -> Node3D:
 if not source.visible or source is AudioStreamPlayer3D: return null
 var copy: Node3D
 if source is MeshInstance3D:
  var live:=source as MeshInstance3D
  var still:=MeshInstance3D.new()
  still.mesh=live.mesh
  still.cast_shadow=live.cast_shadow
  still.material_override=live.material_override
  for i in range(live.get_surface_override_material_count()):
   still.set_surface_override_material(i,live.get_surface_override_material(i))
  copy=still
 elif source is Label3D:
  copy=source.duplicate(0) as Node3D
 else:
  copy=Node3D.new()
 copy.name=source.name
 parent.add_child(copy)
 copy.transform=source.transform
 if not source is Label3D:
  for child in source.get_children():
   if child is Node3D: copy_reel_visual(child as Node3D,copy)
 return copy

static func capture_outgoing_face(station: Node3D) -> void:
 var housing:=station.get_node_or_null("WorkshopV9") as Node3D
 if housing==null or housing.has_node("H02OutgoingFace"): return
 var old:=Node3D.new()
 old.name="H02OutgoingFace"
 housing.add_child(old)
 var rest: Dictionary=housing.get_meta("cassette_rest",{})
 for id in FACE_PARTS:
  var source:=housing.get_node_or_null(id) as Node3D
  if source!=null and rest.has(id):
   var part:=copy_reel_visual(source,old)
   if part!=null: part.transform=rest[id]

static func cassette_pose(station: Node3D, amount: float) -> void:
 var housing:=station.get_node_or_null("WorkshopV9") as Node3D
 if housing==null: return
 var t:=clampf(amount,0,1)
 if StackedCells.pose(housing,t):
  station.set_meta("h02_turn",t)
  return
 var smooth:=t*t*(3-2*t)
 var turn:=Basis(Vector3.RIGHT,-PI*smooth)
 var recess:=Vector3(0,0,-.045*sin(PI*smooth))
 var outgoing:=Transform3D(turn,AXLE-turn*AXLE+recess)
 # The second physical face is half a turn behind the first one.
 var counter:=Basis(Vector3.RIGHT,PI*(1.0-smooth))
 var incoming:=Transform3D(counter,AXLE-counter*AXLE+recess)
 var rest: Dictionary=housing.get_meta("cassette_rest",{})
 for id in FACE_PARTS:
  if rest.has(id):
   (housing.get_node(id) as Node3D).transform=(outgoing if t<.5 else incoming)*rest[id]
 var old:=housing.get_node_or_null("H02OutgoingFace") as Node3D
 if old!=null:
  old.transform=outgoing
  if t>=1.0:
   housing.remove_child(old)
   old.queue_free()
 pose_exchange_shutter(housing,t)
 station.set_meta("h02_turn",t)

# Paired edges of a rounded cross, going right from the top-center seam.
# Positive Z faces the player. This band sits on the cap's rolled shoulder,
# outside the engraved XP display and inside the independent hover hairline.
const PROGRESS_GROUPS:=16
const PROGRESS_DEPTH:=.03625

static func progress_outline(length: float, width: float, bevel: float) -> PackedVector2Array:
 var corners:=PackedVector2Array([
  Vector2(-width,length),Vector2(width,length),Vector2(width,width),Vector2(length,width),
  Vector2(length,-width),Vector2(width,-width),Vector2(width,-length),Vector2(-width,-length),
  Vector2(-width,-width),Vector2(-length,-width),Vector2(-length,width),Vector2(-width,width)
 ])
 var result:=PackedVector2Array([Vector2(0,length)])
 # Start with the upper-right corner, finish with the upper-left.
 for k in range(1,corners.size()+1):
  var i:=k%corners.size()
  var point:=corners[i]
  var a:=point.move_toward(corners[(i+corners.size()-1)%corners.size()],bevel)
  var b:=point.move_toward(corners[(i+1)%corners.size()],bevel)
  for j in range(6):
   var t:=float(j)/5.0
   result.append(a.lerp(point,t).lerp(point.lerp(b,t),t))
 result.append(result[0])
 return result

static func progress_mesh(outer: PackedVector2Array, inner: PackedVector2Array, lengths: PackedFloat32Array, from: float, to: float) -> ArrayMesh:
 var vertices:=PackedVector3Array()
 var normals:=PackedVector3Array()
 var uv:=PackedVector2Array()
 for i in range(lengths.size()-1):
  var span:=lengths[i+1]-lengths[i]
  var a:=maxf(from,lengths[i])
  var b:=minf(to,lengths[i+1])
  if b-a<=.000001 or span<=.0: continue
  var f0:=(a-lengths[i])/span
  var f1:=(b-lengths[i])/span
  var o0:=outer[i].lerp(outer[i+1],f0)
  var o1:=outer[i].lerp(outer[i+1],f1)
  var i0:=inner[i].lerp(inner[i+1],f0)
  var i1:=inner[i].lerp(inner[i+1],f1)
  for point: Vector2 in [o0,o1,i1,o0,i1,i0]:
   vertices.append(Vector3(point.x,point.y,PROGRESS_DEPTH))
   normals.append(Vector3.BACK)
  var total:=lengths[lengths.size()-1]
  uv.append_array(PackedVector2Array([Vector2(a/total,0),Vector2(b/total,0),Vector2(b/total,1),Vector2(a/total,0),Vector2(b/total,1),Vector2(a/total,1)]))
 var out:=ArrayMesh.new()
 if not vertices.is_empty():
  var arrays: Array=[]
  arrays.resize(Mesh.ARRAY_MAX)
  arrays[Mesh.ARRAY_VERTEX]=vertices
  arrays[Mesh.ARRAY_NORMAL]=normals
  arrays[Mesh.ARRAY_TEX_UV]=uv
  out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 return out

static func mount_cross_progress(cap: Node3D) -> void:
 var outer:=progress_outline(.1085,.0445,.0060)
 var inner:=progress_outline(.0995,.0355,.0045)
 var lengths:=PackedFloat32Array([0.0])
 var total:=0.0
 for i in range(1,outer.size()):
  total+=((outer[i]+inner[i])*.5).distance_to((outer[i-1]+inner[i-1])*.5)
  lengths.append(total)
 total=lengths[lengths.size()-1]
 cap.set_meta("progress_path",{ "outer":outer, "inner":inner, "lengths":lengths, "total":total })
 var green:=ShaderMaterial.new()
 green.shader=XP_CHARGE_MATERIAL
 var groups: Array[MeshInstance3D]=[]
 for i in range(PROGRESS_GROUPS):
  var node:=MeshInstance3D.new()
  node.name="ContinuousCharge%02d"%i
  node.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
  node.material_override=green
  var full:=progress_mesh(outer,inner,lengths,total*float(i)/PROGRESS_GROUPS,total*float(i+1)/PROGRESS_GROUPS)
  node.set_meta("full_progress_mesh",full)
  node.mesh=full
  cap.add_child(node)
  node.hide()
  groups.append(node)
 cap.set_meta("progress_groups",groups)
 cap.set_meta("progress_fill",-1.0)
 set_cross_progress(cap,0.0)

static func set_cross_progress(cap: Node3D, amount: float) -> void:
 var fill:=clampf(amount,0.0,1.0)
 if fill==float(cap.get_meta("progress_fill",-1.0)): return
 var path: Dictionary=cap.get_meta("progress_path",{})
 if path.is_empty(): return
 var groups: Array=cap.get_meta("progress_groups",[])
 var scaled:=fill*groups.size()
 var total: float=path.total
 for i in range(groups.size()):
  var part:=groups[i] as MeshInstance3D
  var fraction:=clampf(scaled-i,0.0,1.0)
  part.visible=fraction>0.0
  if fraction>=1.0:
   part.mesh=part.get_meta("full_progress_mesh") as ArrayMesh
  elif part.visible:
   part.mesh=progress_mesh(path.outer,path.inner,path.lengths,total*float(i)/groups.size(),total*scaled/groups.size())
 cap.set_meta("progress_fill",fill)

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
 bar.position=Vector3(.881,2.190,.155)
 bar.scale=Vector3.ONE*1.56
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
    m.emission=Color("#3ce578")
    m.emission_energy_multiplier=.92
    glow.set_surface_override_material(slot,m)
   cells.append(glow)
 bar.set_meta("cells",cells)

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
  cap.position.z=float(cap.get_meta("rest_z",cap.position.z))-.004*clampf(pulse,0,1)
  var cost: int=station.get_meta("h02_cost",-1)
  var digits:=cap.get_node("RemainingXP") as Label3D
  digits.text="0" if success else ("—" if cost<0 else str(maxi(cost-credited,0)))
  set_cross_progress(cap,1.0 if success else (ratio if sweep<0.0 else sweep))
  var body:=cap.get_meta("jade_body",null) as StandardMaterial3D
  if body!=null: body.emission_energy_multiplier=.22 if cost<0 else (.48 if success else (.44 if ratio>0.0 else .34))
  var lens:=cap.get_meta("ReadoutLens",null) as StandardMaterial3D
  if lens!=null:
   lens.emission_energy_multiplier=.015 if cost<0 else (.51 if success else (.44 if ratio>0.0 else .37))
  digits.pixel_size=.00085 if digits.text.length()<4 else .00071
  digits.modulate=Color("#d9fec9") if cost>=0 or success else Color("#63786a")
 var bar:=housing.get_node("H02XPColumn") as Node3D
 var count:=clampi(floori(ratio*10.0+.00001),0,10)
 var cells: Array=bar.get_meta("cells",[])
 for i in range(cells.size()):
  var glow:=cells[i] as MeshInstance3D
  glow.visible=i<count
 var price:=preview.get_node_or_null("OfferPrice") as Label3D
 if price!=null:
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
