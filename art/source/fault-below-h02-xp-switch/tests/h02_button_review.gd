extends SceneTree
## Export the H02 game meshes/placement and light positions for offline image review;
## does not modify the authored assets and does not pretend to render Godot.
var game: Node
var shot: Node3D
var lights: Array = []
var labels: Array = []
var fitted: Dictionary={}
var n:=0
var active_housing:Node3D
var movie:Dictionary={}
func _initialize() -> void: call_deferred("run")
func xyz(v: Vector3) -> Array: return [v.x,v.y,v.z]
func rgba(c: Color) -> Array: return [c.r,c.g,c.b,c.a]
func collect(node: Node, role: String="") -> void:
 if node.get_parent()==active_housing and str(node.name) in game.H02Showcase.FACE_PARTS: role="NEW_"
 if node.get_parent()==active_housing and str(node.name)=="H02Outgoing": role="OLD_"
 if str(node.name).begins_with("Slat") and node.get_parent() and node.get_parent().get_parent() and node.get_parent().get_parent().get_parent()==active_housing:
  var row:=str(node.get_parent().name).trim_prefix("RowDoor")
  if row in ["0","1"]: role="D%sS%s_"%[row,str(node.name).trim_prefix("Slat")]
 var own:=str(node.name)
 if role=="OLD_" and own=="PressCap": role="PUSH_"

 if node is MeshInstance3D and node.mesh!=null and node.is_visible_in_tree():
  var clone:=MeshInstance3D.new()
  var box_tag:String=node.get_parent().name
  # The primitive exports have no portable Godot shader. Texture the H02
  # shell in Blender using the same photos and meter-scaled world projection.
  var styling: String=node.name if node.name in ["H02FlushAdapter","DarkCassettePocket"] else box_tag
  if own.begins_with("BadgeCharge"): styling=own
  if role in ["OLD_","PUSH_"] and (own.begins_with("Glow") or own.begins_with("FilmTrace") or own=="FocusHairline"): styling=own
  clone.name="%s%s_%04d"%[role,styling,n]
  n+=1
  clone.mesh=node.mesh
  shot.add_child(clone)
  clone.global_transform=node.global_transform
  for i in range(clone.mesh.get_surface_count()):
   var m:Material=node.get_active_material(i)
   if m is ShaderMaterial:
    var sm:=StandardMaterial3D.new()
    var tint:Variant=m.get_shader_parameter("tint")
    sm.albedo_color=tint if tint is Color else Color("#838075")
    sm.roughness=.92
    sm.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
    m=sm
   if m!=null: clone.set_surface_override_material(i,m)
 if node is Label3D and not node.text.is_empty() and node.is_visible_in_tree() and node.billboard==BaseMaterial3D.BILLBOARD_DISABLED:
  labels.append({"role":role,"id":own,"at":xyz(node.global_position),"right":xyz(node.global_basis.x),"up":xyz(node.global_basis.y),"forward":xyz(node.global_basis.z),"size":node.font_size*node.pixel_size,"text":node.text,"color":rgba(node.modulate)})
 if node is Light3D and node.is_visible_in_tree() and not node is DirectionalLight3D:
  lights.append({"role":role,"name":node.name,"at":xyz(node.global_position),"toward":xyz(-node.global_basis.z),"color":rgba(node.light_color),"power":node.light_energy,"spot":node.spot_angle if node is SpotLight3D else 0.0})
 if node.name in ["BlueprintBench","E27_Locker","ArchiveRadio","ArchiveBench","RewardLocker","AuthoredTerminal","GarageDrum","E08_Service","D14_Arrival","Sh04_Range"]:
  var a:=AABB()
  var ms:=node.find_children("*","MeshInstance3D",true,false)
  for c in ms:
   var mi:=c as MeshInstance3D
   var b:=mi.global_transform*mi.get_aabb()
   a=b if a.size==Vector3.ZERO else a.merge(b)
  fitted[String(node.name)]=[xyz(a.position),xyz(a.end)]
 for child in node.get_children(): collect(child,role)
func run() -> void:
 game=preload("res://main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 game.apply_language("ru")
 game.build_world(false)
 await process_frame
 game.profile.xp=250
 game.refresh_workshop_cabinets()
 for station in game.stations:
  if int(station.get_meta("stage"))!=100: continue
  active_housing=station.get_node("WorkshopV9")
  var showcase=game.H02Showcase
  var payment=game.H02Payment.new()
  payment.begin(station,"cross",{"cost":25})
  var pay: Array=[]
  for i in range(ceili(payment.duration*24.0)):
   payment.elapsed=float(i)/24.0
   pay.append([payment.credited(),payment.ratio(),payment.lamp_fill(),payment.pulse(),payment.press_rate()])
  var w:Transform3D=active_housing.global_transform
  var axis0:Vector3=Vector3(0,showcase.FIRST_CENTER,showcase.PIVOT_DEPTH)
  movie={"axis":xyz(w.basis.x.normalized()),"up":xyz(w.basis.y),"front":xyz(w.basis.z),"pay":pay,"hold":game.H02_RECEIPT_HOLD,"turn":game.H02_REEL_SECONDS,"upper_finish":showcase.UPPER_FINISH,"lower_start":showcase.LOWER_START,"pitch":showcase.PITCH,"pay_duration":payment.duration,"pivots":[xyz(w*axis0),xyz(w*(axis0-Vector3.UP*showcase.PITCH))]}
  showcase.payment_visual(station,1.0,0.0,25,true,1.0,225)
  game.h02_pending_visual=station
  game.profile.research_card(0)
  game.workshop_xp.receipt=station
  game.workshop_xp.receipt_progress=game.H02_RECEIPT_LENGTH
  game.tick_h02_receipt(game.H02_RECEIPT_HOLD+game.H02_REEL_SECONDS*.48)
  var old:=active_housing.get_node("H02Outgoing") as Node3D
  old.show()
  for part in old.get_children(): part.transform=part.get_meta("local_rest")
  showcase.seat_face(active_housing,1,true)
  var leaves: Array=[]
  for row in range(2):
   showcase.set_door(active_housing,row,0.0)
   var positions: Array=[]
   for n in range(6):
    positions.append(xyz(active_housing.get_node("H02FixedRows/RowDoor%d/Slat%d"%[row,n]).global_position))
   leaves.append(positions)
  movie["leaves"]=leaves
  var cap:=old.get_node("H02Cross").find_child("PressCap",true,false) as Node3D
  movie["cap_vector"]=xyz(cap.global_basis.z*showcase.PRESS_TRAVEL)
  var trace:=cap.get_node("ClockwiseTrace") as MeshInstance3D
  trace.hide()
  cap.get_node("FocusHairline").show()
  for i in range(1,17):
   var sample:=MeshInstance3D.new()
   sample.name="FilmTrace%02d"%i
   sample.mesh=showcase.trace_at(i*5)
   sample.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
   cap.add_child(sample)
  break
 shot=Node3D.new()
 shot.name="H02"
 root.add_child(shot)
 collect(game.world)
 var folder:=OS.get_environment("H02_SNAPSHOT")
 if folder.is_empty():quit(2);return
 var state:=GLTFState.new()
 var writer:=GLTFDocument.new()
 if writer.append_from_scene(shot,state)!=OK:quit(3);return
 if writer.write_to_filesystem(state,folder.path_join("scene.glb"))!=OK:quit(4);return
 var f:=FileAccess.open(folder.path_join("lights.json"),FileAccess.WRITE)
 f.store_string(JSON.stringify({"lights":lights,"bounds":fitted,"labels":labels,"movie":movie},"  "))
 f.close()
 print("PASS actual Godot mesh snapshot: ",n," meshes, ",lights.size()," lights")
 quit(0)
