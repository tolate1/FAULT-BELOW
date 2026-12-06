extends RefCounted
## H02 shell and art. Existing interaction IDs, profile and campaign stay owned by main.gd.
const XPShowcase = preload("res://src/h02_xp_showcase.gd")
const Plan = preload("res://src/hub_h02_plan.gd")
const Style = preload("res://src/bunker_style.gd")
const Workshop = preload("res://src/workshop_assets.gd")
const Classes = preload("res://src/classes.gd")
const Progression = preload("res://src/progression.gd")
const Catalog = preload("res://src/card_catalog.gd")
const Finish = preload("res://src/hub_h02_finish.gdshader")
const WallA = preload("res://assets/h02/Wall_A.jpg")
const WallB = preload("res://assets/h02/Wall_B.jpg")
const FloorA = preload("res://assets/h02/Floor_A.jpg")
const FloorB = preload("res://assets/h02/Floor_B.jpg")
const Ceiling = preload("res://assets/h02/Ceiling.jpg")
const Lamp = preload("res://assets/h02/lamp_c.glb")
const Console = preload("res://assets/h02/sh04.glb")
const T17 = preload("res://assets/h02/console_t17.glb")
const Electrical = preload("res://assets/h02/e08.glb")
const Arrival = preload("res://assets/h02/d14.glb")
const Bench = preload("res://assets/model_library/r03/bench.glb")
const Locker = preload("res://assets/model_library/r03/locker.glb")
const Drum = preload("res://assets/model_library/r03/drum_a.glb")
const Radio = preload("res://assets/model_library/r03/monitor.glb")
const H := 3.0
const OPENINGS := [
 [Vector2(-1.45,.87),Vector2(-1.45,2.62),"GARAGE",PI*.5],
 [Vector2(-1.45,-3.76),Vector2(-1.45,-2.06),"PREPARATION",PI*.5],
 [Vector2(-1.45,-.83),Vector2(-1.45,.87),"PREPARATION",PI*.5],
 [Vector2(-5.15,-3.76),Vector2(-5.15,-2.06),"BLUEPRINTS",PI*.5],
 [Vector2(-4.47,.87),Vector2(-2.78,.87),"PREPARATION",0.0],
 [Vector2(1.45,.38),Vector2(1.45,2.62),"SERVICE WING",-PI*.5],
 [Vector2(5.39,.38),Vector2(7.26,.38),"ARCHIVE",0.0],
 [Vector2(6.70,2.62),Vector2(8.45,2.62),"RANGE",PI],
 [Vector2(1.45,3.35),Vector2(1.45,4.90),"REWARDS",-PI*.5],
]

static func surface(kind: int, a: Texture2D, b: Texture2D) -> ShaderMaterial:
 var m := ShaderMaterial.new()
 m.shader=Finish
 m.set_shader_parameter("kind",kind)
 m.set_shader_parameter("primary_tex",a)
 m.set_shader_parameter("alternate_tex",b)
 return m

static func solid(parent: Node3D,id: String,at: Vector3,size: Vector3,mat: Material) -> StaticBody3D:
 var body:=StaticBody3D.new()
 body.name=id
 parent.add_child(body)
 body.position=at
 var part:=MeshInstance3D.new()
 var mesh:=BoxMesh.new()
 mesh.size=size
 part.mesh=mesh
 part.material_override=mat
 body.add_child(part)
 var cs:=CollisionShape3D.new()
 var shape:=BoxShape3D.new()
 shape.size=size
 cs.shape=shape
 body.add_child(cs)
 return body

static func barrier(parent: Node3D,id: String,a: Vector2,b: Vector2,y0: float,y1: float,mat: Material) -> void:
 var p: Vector2=(a+b)*.5
 var d: Vector2=(a-b).abs()
 solid(parent,id,Vector3(p.x,(y0+y1)*.5,p.y),Vector3(maxf(.18,d.x+.04),y1-y0,maxf(.18,d.y+.04)),mat)

static func prop(parent: Node3D,id: String,asset: PackedScene,at: Vector3,yaw: float=0.0,scale_factor: float=1.0) -> Node3D:
 var instance := asset.instantiate() as Node3D
 instance.name=id
 parent.add_child(instance)
 instance.position=at
 instance.rotation.y=yaw
 instance.scale=Vector3.ONE*scale_factor
 for mesh in instance.find_children("*","MeshInstance3D",true,false):
  if mesh.mesh==null: continue
  for i in range(mesh.mesh.get_surface_count()):
   var raw:=mesh.get_active_material(i) as StandardMaterial3D
   if raw==null: continue
   var m := raw.duplicate() as StandardMaterial3D
   m.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
   m.metallic=0.0
   m.normal_enabled=false
   if m.emission_enabled and asset==Lamp:
    m.emission_energy_multiplier=1.45
   mesh.set_surface_override_material(i,m)
 return instance

static func local_pool(g: Node, shell: Node3D, id: String, p: Vector3, target: Vector3, tint: Color, power: float, reach: float, yaw: float=0.0) -> void:
 prop(shell,"Fixture_"+id,Lamp,p,yaw)
 var key:=Style.spot(shell,p+Vector3(0,-.24,0),target,tint,power*g.graphics_brightness,67,g.graphics_shadows)
 key.name="Key_"+id
 key.spot_range=reach
 key.spot_angle_attenuation=.94
 var spill:=OmniLight3D.new()
 spill.name="Spill_"+id
 shell.add_child(spill)
 spill.position=p+Vector3(0,-.28,0)
 spill.light_color=tint
 spill.light_energy=.21*g.graphics_brightness
 spill.omni_range=1.48
 spill.omni_attenuation=2.3
 spill.shadow_enabled=g.graphics_shadows

static func orient(body: StaticBody3D,yaw: float) -> void:
 body.rotation.y=yaw
 body.set_meta("front_yaw",yaw)

static func skin_station(body: StaticBody3D,w: Vector3,center_y: float) -> void:
 for c in body.get_children():
  if c is VisualInstance3D: c.hide()
 var col:=body.get_child(1) as CollisionShape3D
 (col.shape as BoxShape3D).size=w
 col.position.y=center_y-body.position.y

static func research_plate(body: StaticBody3D,stage: int,cards: bool,at: Vector3) -> void:
 body.set_meta("h02_research",true)
 body.set_meta("h02_cards",cards)
 body.set_meta("h02_index",stage)
 var status := Workshop.plate(body,"H02State","",at,.081,Color("#d1c097"))
 status.name="H02State"

static func ready_workshop(g: Node, at: Vector3, stage: int, cards: bool, yaw: float, fit: float=1.0) -> void:
 var category: String = g.loc("CARDS" if cards else "BLUEPRINTS")
 g.station(at,category,100+stage if cards else stage)
 var body:=g.stations.back() as StaticBody3D
 Workshop.mount(body,category,cards,yaw,true)
 var housing:=body.get_node("WorkshopV9") as Node3D
 housing.scale*=fit
 var col:=body.get_child(1) as CollisionShape3D
 var shape:=col.shape as BoxShape3D
 shape.size*=fit
 col.position.y=shape.size.y*.5-body.position.y
 var category_plate:=housing.get_node("Category") as Label3D
 category_plate.text="%s / %02d"%[category,stage+1]
 XPShowcase.mount(g,body,housing,cards,stage)
 research_plate(body,stage,cards,Vector3.ZERO)
 var state:=body.get_node("H02State") as Label3D
 state.reparent(housing,false)
 state.position=Vector3(.27,2.639,.449)
 state.pixel_size*=.85
 body.set_meta("h02_model","workshop_v9")
 
static func refresh(g: Node) -> void:
 for it in g.stations:
  if not it.has_meta("h02_research") or it==g.h02_pending_visual: continue
  var index: int=it.get_meta("h02_index")
  var cards: bool=it.get_meta("h02_cards")
  var available: bool=g.profile.card_stage_available(index) if cards else g.profile.available(index)
  var total: int=Catalog.RESEARCH[index].size() if cards else Progression.STAGES[index].size()
  var level: int=g.profile.card_stage_level(index) if cards else g.profile.level(index)
  Workshop.set_state(it,available,level<total)
  XPShowcase.update_offer(g,it,available,level,total)
  var label:=it.get_node("WorkshopV9/H02State") as Label3D
  var locked: String=g.loc("LOCKED")
  if not available:
   label.text="%s · %02d → %02d"%[locked,index,index+1]
  else:
   var ru:=TranslationServer.get_locale().begins_with("ru")
   label.text="%s · %d/%d"%[g.loc("COMPLETE") if level>=total else ("ДОСТУПНО" if ru else "AVAILABLE"),level,total]
  label.modulate=Color("#d4c99b") if available else Color("#b6a195")

static func finished_console(g: Node, at: Vector3, stage: int, title: String, yaw: float, art: PackedScene, fit: float=1.0) -> StaticBody3D:
 g.station(at,title,stage)
 var body:=g.stations.back() as StaticBody3D
 orient(body,yaw)
 var sh:=art==Console
 var base:=Vector3(.74,1.37,.66) if sh else Vector3(.938,1.486,.680)
 skin_station(body,base*fit,base.y*.5*fit)
 prop(body,"AuthoredTerminal",art,Vector3(0,-body.position.y,0),0,fit)
 body.set_meta("h02_model","sh04" if sh else "h02_control_console")
 var face_y:=base.y*fit+.36-body.position.y
 var face_z:=-.372 if stage==106 else -.407
 var sign_text:=title.to_upper()
 var lang_ru:=TranslationServer.get_locale().begins_with("ru")
 if stage==105: sign_text="ЭКОНОМИКА" if lang_ru else "ECONOMY"
 if stage==106: sign_text="ЛОКАЦИИ" if lang_ru else "LOCATIONS"
 Style.mesh(body,Vector3(0,face_y,face_z-.02),Vector3(.83,.15,.036),Style.FRAME)
 Workshop.plate(body,"H02StationTitle",sign_text,Vector3(0,face_y,face_z),.074,Style.PAPER)
 var display_pos:=Vector3(-.111*fit,1.201*fit-body.position.y,.177*fit)
 if stage==-8:
  var label:=Workshop.plate(body,"H02AgentReadout","",display_pos,.051*fit,Color("#b5d1c0"))
  label.outline_size=0
 else:
  var content: Dictionary={
   105:["КРЕДИТЫ\nРЕЗЕРВ","CREDITS\nRESERVE"],
   -9:["КАТАЛОГ\nСНАРЯЖЕНИЯ","EQUIPMENT\nCATALOG"],
   106:["КАРТОТЕКА\nЛОКАЦИЙ","LOCATION\nINDEX"]
  }
  if content.has(stage):
   var line:=Workshop.plate(body,"H02Display",content[stage][0 if lang_ru else 1],display_pos,.055*fit,Color("#a9caad"))
   line.outline_size=0
 return body

static func class_readout(body: Node3D, caption: String, hp: int, armor: int) -> bool:
 var label:=body.get_node_or_null("H02AgentReadout") as Label3D
 if label==null: return false
 label.text="%s\nHP %d  ARM %d"%[caption.to_upper(),hp,armor]
 return true

static func build(g: Node, environment: Environment, sun: DirectionalLight3D) -> void:
 environment.background_color=Color("#101519")
 environment.ambient_light_color=Color("#bbc1b6")
 environment.ambient_light_energy=.24*g.graphics_brightness
 sun.light_energy=0.0
 var shell:=Node3D.new()
 shell.name="HubH02"
 shell.set_meta("plan","H02")
 g.world.add_child(shell)
 var wall_mat:=surface(0,WallA,WallB)
 solid(shell,"Floor",Vector3(-.8,-.11,-.10),Vector3(20.3,.22,12.15),surface(1,FloorA,FloorB))
 solid(shell,"Ceiling",Vector3(-.8,3.10,-.1),Vector3(20.3,.20,12.15),surface(2,Ceiling,Ceiling))
 var n:=0
 for edge in Plan.WALLS:
  barrier(shell,"Wall_%02d"%n,edge[0],edge[1],0.0,H,wall_mat)
  n+=1
 for opening in OPENINGS:
  var at:Vector2=(opening[1]+opening[0])*.5
  barrier(shell,"Lintel_"+str(n),opening[0],opening[1],2.39,H,wall_mat)
  var yaw:float=opening[3]
  var board:=Node3D.new()
  shell.add_child(board)
  board.rotation.y=yaw
  board.position=Vector3(at.x,2.65,at.y)+Vector3(0,0,.105).rotated(Vector3.UP,yaw)
  var title: String=g.loc(opening[2])
  if TranslationServer.get_locale().begins_with("ru"):
   if opening[2]=="GARAGE": title="ГАРАЖ"
   if opening[2]=="PREPARATION": title="ПОДГОТОВКА"
  Style.mesh(board,Vector3.ZERO,Vector3(1.27,.175,.034),Style.FRAME)
  Style.signage(board,Vector3(0,0,.020),title,Style.PAPER,0,.0035,true)
  n+=1
 barrier(shell,"AirlockLintel",Vector2(-1.07,-6),Vector2(1.07,-6),2.44,H,wall_mat)
 # Keep the actual airlock interaction, body and model on the central sightline.
 var air:=g.box_at(Vector3(0,1.22,-6.17),Vector3(2.22,2.44,.30),Style.STEEL) as StaticBody3D
 air.set_meta("stage",-1)
 g.stations.append(air)
 Style.airlock(air)
 var leaf:=air.get_node("SteelLeaves") as Node3D
 leaf.scale=Vector3(.70,.93,1.0)
 Style.signage(shell,Vector3(0,2.69,-5.89),g.loc("EXPEDITION"),Style.PAPER,0,.0047)
 # Re-use the service door behind spawn; it is explicitly non-interactive here.
 prop(shell,"D14_Arrival",Arrival,Vector3(0,0,5.642),PI)
 prop(shell,"E08_Service",Electrical,Vector3(8.914,1.55,-.35),-PI*.5)
 var drum:=solid(shell,"DrumCollision",Vector3(-6.21,.415,-4.24),Vector3(.62,.83,.62),wall_mat)
 drum.get_child(0).hide()
 prop(drum,"GarageDrum",Drum,Vector3(0,-.415,0))
 # Both groups now use the exact ready Workshop V9 asset family:
 # normal housing, original control, category badge and working shutter.
 for i in range(Catalog.RESEARCH.size()):
  ready_workshop(g,Vector3(-10.23,.70,1.56-i*1.38),i,true,PI*.5,.94)
 for i in range(Progression.STAGES.size()):
  ready_workshop(g,Vector3(-9.12+i*1.12,.70,-4.46),i,false,0.0,.77)
 Style.signage(shell,Vector3(-10.578,2.48,1.26),g.loc("CARDS"),Style.PAPER,PI*.5,.0044)
 Style.signage(shell,Vector3(-7.46,2.31,-4.746),g.loc("BLUEPRINTS"),Style.PAPER,0.0,.0044)
 # The earlier bench is retained as real set dressing and no longer fakes an upgrade terminal.
 var bench:=solid(shell,"BenchCollision",Vector3(-9.06,.425,2.13),Vector3(1.65,.85,.58),wall_mat)
 bench.get_child(0).hide()
 bench.rotation.y=PI
 prop(bench,"BlueprintBench",Bench,Vector3(0,-.425,0),0.0,.81)
 Style.mesh(bench,Vector3(-.24,.43,.10),Vector3(.43,.006,.30),Color("#537580"))
 Style.mesh(bench,Vector3(.20,.43,.06),Vector3(.29,.006,.225),Color("#d0c6a9"))
 for i in range(4):
  Style.mesh(bench,Vector3(-.24,.435,.02+i*.043),Vector3(.37,.002,.003),Color("#95aeaa"))
 # Reuse the approved E27, tucked against the short prep wall.
 var locker_mat:=StandardMaterial3D.new()
 locker_mat.albedo_color=Style.FRAME
 var locker_base:=solid(shell,"E27Collision",Vector3(-4.826,.95,-1.17),Vector3(.57,1.90,.95),locker_mat)
 locker_base.get_child(0).hide()
 prop(locker_base,"E27_Locker",Locker,Vector3(0,-.95,0),PI*.5,.92)
 var terminal:=T17
 # Maintain interaction IDs and original data while replacing procedural bodies only in H02.
 finished_console(g,Vector3(-3.25,.70,-4.33),105,g.loc("Economy research"),0.0,terminal)
 finished_console(g,Vector3(-2.10,.70,-4.33),-9,g.loc("Grenade research"),0.0,terminal)
 var agent:=finished_console(g,Vector3(-4.40,.70,-4.33),-8,g.loc("AGENT"),0.0,terminal)
 g.show_agent_profile(agent,g.profile.selected_class)
 # Physical E27 reward locker, not another monitor or fake booth.
 g.station(Vector3(2.45,.70,5.10),g.loc("REWARDS"),113)
 var reward:=g.stations.back() as StaticBody3D
 orient(reward,PI)
 skin_station(reward,Vector3(1.02,1.90,.59),.95)
 prop(reward,"RewardLocker",Locker,Vector3(0,-.70,0))
 reward.set_meta("h02_model","e27_locker")
 Style.mesh(reward,Vector3(0,1.40,-.345),Vector3(.91,.18,.038),Style.FRAME)
 Workshop.plate(reward,"H02StationTitle",g.loc("REWARDS"),Vector3(0,1.40,-.324),.089,Style.PAPER)
 # Field archive uses the authored CRT/radio on a real bench. The station collision covers the screen.
 g.station(Vector3(5.55,.70,-2.49),g.loc("Field archive"),107)
 var archive:=g.stations.back() as StaticBody3D
 orient(archive,0)
 skin_station(archive,Vector3(1.65,1.42,.67),.71)
 prop(archive,"ArchiveBench",Bench,Vector3(0,-.70,0),0,.81)
 prop(archive,"ArchiveRadio",Radio,Vector3(0,.154,-.02),0,1.28)
 archive.set_meta("h02_model","r03_archive_desk")
 Style.mesh(archive,Vector3(0,1.15,-.422),Vector3(1.48,.16,.037),Style.FRAME)
 Workshop.plate(archive,"H02StationTitle",g.loc("Field archive"),Vector3(0,1.15,-.401),.085,Style.PAPER)
 finished_console(g,Vector3(7.81,.70,-2.50),106,g.loc("Location research"),0.0,terminal)
 # Approved console is also the training interaction, not a duplicate door trigger.
 g.station(Vector3(7.67,.70,4.70),g.loc("Training range"),108)
 var range_station:=g.stations.back() as StaticBody3D
 range_station.set_meta("h02_model","sh04")
 orient(range_station,PI)
 skin_station(range_station,Vector3(.71,1.35,.60),.675)
 prop(range_station,"Sh04_Range",Console,Vector3(0,-.70,0))
 Style.signage(shell,Vector3(7.66,2.17,5.048),g.loc("RANGE"),Style.PAPER,PI,.0035)
 # Each zone has a local source. Keep colors subtle and leave quieter stretches between lamps.
 var neutral:=Color("#e2eacb")
 var cool:=Color("#a5cfdf")
 var warm:=Color("#ebe0be")
 local_pool(g,shell,"Arrival",Vector3(0,H,3.88),Vector3(-.20,.15,2.62),neutral,2.25,4.2)
 local_pool(g,shell,"Expedition",Vector3(0,H,-4.66),Vector3(.02,1.15,-5.93),neutral,3.10,4.4)
 # Garage is intentionally lit by its cabinet recesses. Keep the hub's
 # other sources and overall ambient unchanged for the approved route.
 local_pool(g,shell,"Prep",Vector3(-3.38,H,-2.69),Vector3(-3.38,.82,-4.45),neutral,2.62,4.45)
 local_pool(g,shell,"Service",Vector3(4.55,H,1.35),Vector3(5.36,.3,1.66),cool,2.75,4.3,PI*.5)
 local_pool(g,shell,"Archive",Vector3(6.72,H,-1.10),Vector3(6.65,.58,-2.18),cool,2.42,4.4)
 local_pool(g,shell,"Range",Vector3(7.58,H,3.69),Vector3(7.72,.87,4.85),cool,2.54,3.75)
 local_pool(g,shell,"Rewards",Vector3(2.56,H,4.00),Vector3(2.51,.50,5.07),warm,1.86,3.05)
 for mark in [[Vector3(0,.016,.13),0.0],[Vector3(0,.016,-3.56),0.0],[Vector3(-3.36,.016,2.06),PI*.5],[Vector3(-7.65,.016,1.53),0.0],[Vector3(-5.99,.016,-2.91),-PI*.5],[Vector3(2.14,.016,1.82),-PI*.5]]:
  Style.route_arrow(shell,mark[0],mark[1],.71,Color("#a8aa91"))
 g.refresh_workshop_cabinets()
 g.class_index=Classes.IDS.find(g.profile.selected_class)
