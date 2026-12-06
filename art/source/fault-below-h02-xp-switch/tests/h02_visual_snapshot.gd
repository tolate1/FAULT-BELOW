extends SceneTree
## Export the H02 game meshes/placement and light positions for offline image review;
## does not modify the authored assets and does not pretend to render Godot.
var game: Node
var shot: Node3D
var lights: Array = []
var labels: Array = []
var fitted: Dictionary={}
var n:=0
func _initialize() -> void: call_deferred("run")
func xyz(v: Vector3) -> Array: return [v.x,v.y,v.z]
func rgba(c: Color) -> Array: return [c.r,c.g,c.b,c.a]
func collect(node: Node) -> void:
 if node is MeshInstance3D and node.mesh!=null and node.is_visible_in_tree():
  var clone:=MeshInstance3D.new()
  var box_tag:String=node.get_parent().name
  # The primitive exports have no portable Godot shader. Texture the H02
  # shell in Blender using the same photos and meter-scaled world projection.
  clone.name="%s_%04d"%[node.name if node.name in ["H02FlushAdapter","DarkCassettePocket"] else box_tag,n]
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
  labels.append({"at":xyz(node.global_position),"right":xyz(node.global_basis.x),"up":xyz(node.global_basis.y),"forward":xyz(node.global_basis.z),"size":node.font_size*node.pixel_size,"text":node.text,"color":rgba(node.modulate)})
 if node is Light3D and node.is_visible_in_tree() and not node is DirectionalLight3D:
  lights.append({"name":node.name,"at":xyz(node.global_position),"toward":xyz(-node.global_basis.z),"color":rgba(node.light_color),"power":node.light_energy,"spot":node.spot_angle if node is SpotLight3D else 0.0})
 if node.name in ["BlueprintBench","E27_Locker","ArchiveRadio","ArchiveBench","RewardLocker","AuthoredTerminal","GarageDrum","E08_Service","D14_Arrival","Sh04_Range"]:
  var a:=AABB()
  var ms:=node.find_children("*","MeshInstance3D",true,false)
  for c in ms:
   var mi:=c as MeshInstance3D
   var b:=mi.global_transform*mi.get_aabb()
   a=b if a.size==Vector3.ZERO else a.merge(b)
  fitted[String(node.name)]=[xyz(a.position),xyz(a.end)]
 for child in node.get_children(): collect(child)
func run() -> void:
 game=preload("res://main.tscn").instantiate()
 root.add_child(game)
 await process_frame
 game.apply_language("ru")
 game.build_world(false)
 await process_frame
 game.profile.xp=250
 game.refresh_workshop_cabinets()
 var stage:=OS.get_environment("H02_XP_SAMPLE")
 var showcase:=load("res://src/h02_xp_showcase.gd")
 for station in game.stations:
  if int(station.get_meta("stage"))!=100: continue
  if stage=="1":
   showcase.focus_visual(station,true)
   showcase.payment_visual(station,.42,.53,10,false,.68,250)
  elif stage in ["2","3","4","5","6","7"]:
   showcase.focus_visual(station,false)
   showcase.payment_visual(station,1.0,0.0,25,true,1.0,225)
   game.h02_pending_visual=station
   game.profile.research_card(0)
   game.workshop_xp.receipt=station
   game.workshop_xp.receipt_progress=game.H02_RECEIPT_LENGTH
   var amount: Dictionary={"2":-1.10,"3":-.12,"4":.48,"5":.70,"6":1.0,"7":.32}
   game.tick_h02_receipt(game.H02_RECEIPT_HOLD+game.H02_REEL_SECONDS*float(amount[stage])+.00001)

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
 f.store_string(JSON.stringify({"lights":lights,"bounds":fitted,"labels":labels},"  "))
 f.close()
 print("PASS actual Godot mesh snapshot: ",n," meshes, ",lights.size()," lights")
 quit(0)
