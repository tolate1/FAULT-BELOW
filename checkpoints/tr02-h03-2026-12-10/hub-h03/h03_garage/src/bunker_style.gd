extends RefCounted
## Procedural presentation only. Interaction bodies stay under the game world.

const CONCRETE := Color("#79766f")
const LOWER := Color("#34413b")
const STEEL := Color("#364347")
const FRAME := Color("#202928")
const PAPER := Color("#e6e5d4")
const AMBER := Color("#ddaa54")
const GREEN := Color("#a9cd8b")
const COLD := Color("#c3e3ed")
const PANEL := Color("#162021")
const SURFACE := preload("res://h03_garage/src/bunker_concrete.gdshader")
const CAST_DETAIL := preload("res://h03_garage/assets/bunker_materials/cast_concrete.png")
const FLOOR_DETAIL := preload("res://h03_garage/assets/bunker_materials/trowelled_floor.png")
const STEEL_DETAIL := preload("res://h03_garage/assets/bunker_materials/powder_steel.png")

static func wear(part: MeshInstance3D, tint: Color, finish: int=0, detail: float=1.0, full_width: bool=false) -> void:
 var material:=ShaderMaterial.new()
 material.shader=SURFACE
 material.set_shader_parameter("tint",tint)
 material.set_shader_parameter("finish",finish)
 var tex: Texture2D=CAST_DETAIL
 if finish==2 or finish==2 or finish==4 or finish==5 or finish==7:
  tex=FLOOR_DETAIL
 elif finish==1 or finish==6 or finish==8 or finish==9:
  tex=STEEL_DETAIL
 material.set_shader_parameter("detail_map",tex)
 material.set_shader_parameter("texture_stage",0 if finish==0 else 1)
 material.set_shader_parameter("edge_profile",Vector3.ZERO)
 material.set_shader_parameter("room_wide_detail",full_width)
 material.set_shader_parameter("detail_strength",detail)
 part.material_override=material

static func spot(parent: Node3D, at: Vector3, target: Vector3, tint: Color, energy: float, cone: float, shadow: bool) -> SpotLight3D:
 var light:=SpotLight3D.new()
 light.light_color=tint
 light.light_energy=energy
 light.spot_angle=cone
 light.spot_range=9.0
 light.spot_attenuation=1.35
 light.spot_angle_attenuation=1.25
 light.shadow_enabled=shadow
 parent.add_child(light)
 light.position=at
 light.look_at(parent.to_global(target),Vector3.FORWARD if absf((target-at).normalized().dot(Vector3.UP))>0.97 else Vector3.UP)
 return light

static func mesh(parent: Node3D, at: Vector3, dimensions: Vector3, color: Color, glow: bool=false) -> MeshInstance3D:
 var part := MeshInstance3D.new()
 var box := BoxMesh.new()
 box.size=dimensions
 part.mesh=box
 var mat := StandardMaterial3D.new()
 mat.albedo_color=color
 mat.roughness=0.85
 if glow:
  mat.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 part.material_override=mat
 parent.add_child(part)
 part.position=at
 return part

static func signage(parent: Node3D, at: Vector3, caption: String, tint: Color=PAPER, yaw: float=0.0, text_scale: float=0.004, heavy: bool=false) -> void:
 var label := Label3D.new()
 label.text=caption
 label.position=at
 label.rotation.y=yaw
 label.modulate=tint
 label.font_size=42
 label.outline_size=4
 label.outline_modulate=FRAME
 label.pixel_size=text_scale
 if heavy:
  var ink:=FontVariation.new()
  ink.base_font=ThemeDB.fallback_font
  ink.variation_embolden=0.52
  label.font=ink
 parent.add_child(label)

static func lamp(parent: Node3D, at: Vector3, color: Color, energy: float=1.1) -> void:
 mesh(parent,at,Vector3(1.48,0.085,0.29),Color("#424744"))
 for z in [-0.052,0.052]:
  mesh(parent,at-Vector3(0,0.049,z),Vector3(1.27,0.019,0.067),color.lightened(0.46),true)
 for x in [-0.69,0.69]:
  mesh(parent,at-Vector3(x,0.050,0),Vector3(0.067,0.040,0.24),FRAME)
 var light := OmniLight3D.new()
 light.light_color=color
 light.light_energy=energy
 light.omni_range=7.0
 light.omni_attenuation=1.3
 parent.add_child(light)
 light.position=at-Vector3(0,0.45,0)

static func cabinet(body: StaticBody3D, category: String, index: int, rotation_y: float, accent: Color) -> void:
 # Keep the station collider aligned to the orientation of the cabinet.
 body.get_child(0).hide()
 body.get_child(body.get_child_count()-1).hide()
 var model := Node3D.new()
 body.add_child(model)
 body.rotation.y=rotation_y
 body.set_meta("front_yaw",rotation_y)
 var collision:=body.get_child(1) as CollisionShape3D
 (collision.shape as BoxShape3D).size=Vector3(1.37,1.84,0.88)
 cabinet_skin(model,category,index,accent)

static func cabinet_skin(model: Node3D, category: String, index: int, accent: Color) -> void:
 mesh(model,Vector3(0,0.22,0),Vector3(1.37,1.84,0.84),STEEL)
 wear(mesh(model,Vector3(0,0.92,0.43),Vector3(1.30,0.36,0.08),FRAME),Color("#5a5a51"),1)
 signage(model,Vector3(0,0.92,0.477),"%s / %02d"%[category,index],PAPER,0,0.0025)
 for x in [-0.62,0.62]:
  mesh(model,Vector3(x,0.14,0.43),Vector3(0.10,1.58,0.07),CONCRETE)
 for i in range(8):
  var y:= -0.61+0.102*i
  mesh(model,Vector3(0,y,0.452),Vector3(1.1,0.085,0.07),FRAME)
  mesh(model,Vector3(0,y+0.026,0.49),Vector3(1.07,0.016,0.016),Color("#68675a"))
 mesh(model,Vector3(-0.25,0.39,0.457),Vector3(0.39,0.36,0.07),FRAME)
 mesh(model,Vector3(-0.25,0.38,0.502),Vector3(0.20,0.25,0.022),accent.darkened(0.55),true)
 mesh(model,Vector3(-0.25,0.38,0.515),Vector3(0.159,0.205,0.015),FRAME)
 mesh(model,Vector3(-0.25,0.38,0.525),Vector3(0.067,0.084,0.012),accent,true)
 for row in range(7):
  mesh(model,Vector3(-0.52,0.26+row*0.039,0.462),Vector3(0.039,0.018,0.009),accent if row<2 else STEEL,row<2)
 mesh(model,Vector3(0.36,0.39,0.46),Vector3(0.31,0.31,0.06),FRAME)
 mesh(model,Vector3(0.36,0.39,0.50),Vector3(0.21,0.065,0.02),GREEN,true)
 mesh(model,Vector3(0.36,0.39,0.50),Vector3(0.065,0.21,0.02),GREEN,true)

static func hazard_bar(parent: Node3D, at: Vector3, tint: Color) -> void:
 var profile:=[Vector3(-0.110,-0.095,0),Vector3(-0.006,-0.095,0),
  Vector3(0.118,0.095,0),Vector3(0.014,0.095,0)]
 var faces:=SurfaceTool.new()
 faces.begin(Mesh.PRIMITIVE_TRIANGLES)
 faces.set_normal(Vector3.BACK)
 for index in [0,2,1,0,3,2]:
  faces.add_vertex(profile[index])
 var part:=MeshInstance3D.new()
 part.mesh=faces.commit()
 parent.add_child(part)
 part.position=at
 wear(part,tint,9,0.70)

# A solid chamfered panel with a flat face and actual side faces for close views.
static func cut_panel(parent: Node3D, at: Vector3, size: Vector3, corner: float, tint: Color, finish: int=1) -> MeshInstance3D:
 var x:=size.x*0.5
 var y:=size.y*0.5
 var c:=clampf(corner,0.001,minf(x,y)*0.90)
 var outline: Array[Vector3]=[
  Vector3(-x+c,-y,0),Vector3(x-c,-y,0),Vector3(x,-y+c,0),Vector3(x,y-c,0),
  Vector3(x-c,y,0),Vector3(-x+c,y,0),Vector3(-x,y-c,0),Vector3(-x,-y+c,0)]
 var faces:=SurfaceTool.new()
 faces.begin(Mesh.PRIMITIVE_TRIANGLES)
 faces.set_smooth_group(-1)
 var face:=Vector3(0,0,size.z*0.5)
 for i in range(1,outline.size()-1):
  for vertex in [outline[0]+face,outline[i+1]+face,outline[i]+face,outline[0]-face,outline[i]-face,outline[i+1]-face]:
   faces.add_vertex(vertex)
 for i in range(outline.size()):
  var v:=outline[i]
  var w:=outline[(i+1)%outline.size()]
  for vertex in [v+face,w+face,w-face,v+face,w-face,v-face]:
   faces.add_vertex(vertex)
 faces.generate_normals()
 var part:=MeshInstance3D.new()
 part.mesh=faces.commit()
 parent.add_child(part)
 part.position=at
 wear(part,tint,finish,0.68)
 return part

# Three rings per side give a real highlight on the edges, including at grazing angles.
static func bevel_panel(parent: Node3D, at: Vector3, size: Vector3, cut: float, bevel: float, tint: Color, finish: int=1) -> MeshInstance3D:
 var bevel_size:=clampf(bevel,0.001,minf(size.x,minf(size.y,size.z))*0.45)
 var half:=size*0.5
 var rings: Array[PackedVector3Array]=[]
 for ring in range(4):
  var end:=ring==0 or ring==3
  var inset:=bevel_size if end else 0.0
  var x:=half.x-inset
  var y:=half.y-inset
  var c:=clampf(cut-inset*0.35,0.001,minf(x,y)*0.90)
  var z:=(-1.0 if ring<2 else 1.0)*(half.z-(0.0 if end else bevel_size))
  rings.append(PackedVector3Array([Vector3(-x+c,-y,z),Vector3(x-c,-y,z),Vector3(x,-y+c,z),
   Vector3(x,y-c,z),Vector3(x-c,y,z),Vector3(-x+c,y,z),Vector3(-x,y-c,z),Vector3(-x,-y+c,z)]))
 var faces:=SurfaceTool.new()
 faces.begin(Mesh.PRIMITIVE_TRIANGLES)
 faces.set_smooth_group(-1)
 for i in range(1,7):
  for vertex in [rings[0][0],rings[0][i],rings[0][i+1],rings[3][0],rings[3][i+1],rings[3][i]]:
   faces.add_vertex(vertex)
 for r in range(3):
  for i in range(8):
   var j:=(i+1)%8
   for vertex in [rings[r+1][i],rings[r+1][j],rings[r][j],rings[r+1][i],rings[r][j],rings[r][i]]:
    faces.add_vertex(vertex)
 faces.generate_normals()
 var part:=MeshInstance3D.new()
 part.mesh=faces.commit()
 parent.add_child(part)
 part.position=at
 wear(part,tint,finish,0.76)
 if finish==1 or finish==6 or finish==7 or finish==8:
  (part.material_override as ShaderMaterial).set_shader_parameter("edge_profile",half)
 return part

static func airlock(body: StaticBody3D) -> void:
 body.get_child(0).hide()
 var assembly:=Node3D.new()
 assembly.name="SteelLeaves"
 body.add_child(assembly)
 assembly.scale=Vector3(1.23,1.08,1.0)
 var tone:=Color("#484c4a")
 for direction in [-1,1]:
  var x: float=direction*0.75
  var leaf:=Node3D.new()
  leaf.name="PressureLeaf"+str(direction)
  assembly.add_child(leaf)
  leaf.position.x=x
  bevel_panel(leaf,Vector3(0,0,0.071),Vector3(1.48,2.50,0.225),0.105,0.033,tone,6)
  bevel_panel(leaf,Vector3(0,0.028,0.175),Vector3(1.372,2.343,0.075),0.105,0.021,Color("#383e3c"),6)
  bevel_panel(leaf,Vector3(0,0.044,0.199),Vector3(1.321,2.274,0.056),0.091,0.016,Color("#555d5b"),6)
  # Recessed grille, fasteners, and latch with a visible gap behind its grip.
  bevel_panel(leaf,Vector3(0,-0.65,0.226),Vector3(0.65,0.29,0.043),0.035,0.012,Color("#414743"))
  vent(leaf,Vector3(0,-0.65,0.238),0.0,0.57,0.22,true)
  var latch:=Vector3(-direction*0.573,-0.154,0.235)
  bevel_panel(leaf,latch,Vector3(0.142,0.356,0.033),0.018,0.009,Color("#373d37"))
  for dy in [-0.103,0.103]:
   bevel_panel(leaf,latch+Vector3(0,dy,0.028),Vector3(0.062,0.042,0.06),0.008,0.008,Color("#7d8170"))
  bevel_panel(leaf,latch+Vector3(0,0,0.063),Vector3(0.041,0.24,0.032),0.009,0.009,Color("#72796e"))
  for side in [-1,1]:
   for height in [-0.80,0.16,0.89]:
    bevel_panel(leaf,Vector3(side*0.610,height,0.230),Vector3(0.021,0.023,0.014),0.005,0.004,Color("#444c45"))
  for height in [-0.49,0.71]:
   bevel_panel(leaf,Vector3(direction*0.700,height,0.219),Vector3(0.080,0.238,0.101),0.014,0.016,Color("#4a524c"))
  bevel_panel(leaf,Vector3(0,-1.053,0.228),Vector3(1.278,0.218,0.041),0.021,0.009,Color("#383e37"),6)
  for stripe in range(5):
   hazard_bar(leaf,Vector3(-0.49+stripe*0.235,-1.053,0.251),Color("#a28c50"))
  signage(leaf,Vector3(direction*0.471,0.938,0.231),"01" if direction<0 else "02",Color("#929a87"),0,0.0017)
 for x in [-1.57,1.57]:
  bevel_panel(assembly,Vector3(x,0,0.188),Vector3(0.18,2.69,0.44),0.018,0.021,Color("#46504a"))
  mesh(assembly,Vector3(x,0,0.421),Vector3(0.036,2.58,0.02),Color("#6b6a60"))
 threshold_grate(assembly)

# Fasteners are real low-poly heads, with the cap facing local +Z.
static func bolt(parent: Node3D, at: Vector3, radius: float, depth: float, color: Color) -> MeshInstance3D:
 var part:=MeshInstance3D.new()
 var head:=CylinderMesh.new()
 head.radial_segments=6
 head.rings=1
 head.top_radius=radius*0.86
 head.bottom_radius=radius
 head.height=depth
 part.mesh=head
 parent.add_child(part)
 part.position=at
 part.rotation.x=PI*0.5
 wear(part,color,1,0.48)
 return part

# The sump is shallow art sitting over the unchanged floor collider. The grate
# is assembled from individual crossbars with dark gaps, not painted lines.
static func threshold_grate(parent: Node3D) -> void:
 var drain:=Node3D.new()
 drain.name="ThresholdGrate"
 parent.add_child(drain)
 drain.position=Vector3(0,-1.243,0.428)
 bevel_panel(drain,Vector3(0,-0.002,0),Vector3(3.43,0.021,0.463),0.018,0.006,Color("#4f5651"))
 var trough:=mesh(drain,Vector3(0,0.009,0),Vector3(3.26,0.005,0.356),Color("#252b27"))
 wear(trough,Color("#252b27"),1,0.57)
 var steel:=Color("#545951")
 for z in [-0.202,0.202]:
  mesh(drain,Vector3(0,0.015,z),Vector3(3.42,0.023,0.052),steel)
 for x in [-1.679,1.679]:
  mesh(drain,Vector3(x,0.015,0),Vector3(0.055,0.023,0.403),steel)
 var bar:=BoxMesh.new()
 bar.size=Vector3(0.035,0.029,0.376)
 var joined:=SurfaceTool.new()
 for i in range(34):
  joined.append_from(bar,0,Transform3D(Basis.IDENTITY,Vector3(-1.6+i*3.2/33.0,0.011,0)))
 var bars:=MeshInstance3D.new()
 bars.name="GrateCrossbars"
 bars.mesh=joined.commit()
 drain.add_child(bars)
 wear(bars,Color("#5a605b"),1,0.60)
 for x in [-1.49,-0.5,0.5,1.49]:
  for z in [-0.201,0.201]:
   var screw:=bolt(drain,Vector3(x,0.028,z),0.014,0.009,Color("#85877a"))
   screw.rotation=Vector3.ZERO

static func vent(parent: Node3D, at: Vector3, yaw: float, width: float, height: float, dark: bool=false) -> void:
 var housing:=Node3D.new()
 housing.name="LouverHousing"
 parent.add_child(housing)
 housing.position=at
 housing.rotation.y=yaw
 var trim:=Color("#4a524f") if dark else Color("#646964")
 var rim_x:=minf(width*0.15,0.035)
 var rim_y:=minf(height*0.17,0.032)
 var open_width:=width-rim_x*2.0
 var open_height:=height-rim_y*2.0
 mesh(housing,Vector3(0,0,0.027),Vector3(width,height,0.020),Color("#182120"))
 for sign_value in [-1,1]:
  var upright:=mesh(housing,Vector3(sign_value*(width-rim_x)*0.5,0,0.054),Vector3(rim_x,height,0.057),trim)
  wear(upright,trim,1,0.58)
  var rail:=mesh(housing,Vector3(0,sign_value*(height-rim_y)*0.5,0.054),Vector3(open_width,rim_y,0.057),trim)
  wear(rail,trim,1,0.58)
 var blades:=4 if height<0.20 else (5 if height<0.28 else 6)
 for i in range(blades):
  var y: float=-open_height*0.5+(i+0.5)*open_height/float(blades)
  var blade:=mesh(housing,Vector3(0,y,0.057),Vector3(open_width,open_height/float(blades)*0.33,0.052),Color("#343e3b") if dark else Color("#59615c"))
  blade.rotation.x=0.47
 for x in [-1,1]:
  for y in [-1,1]:
   bolt(housing,Vector3(x*(width-rim_x)*0.5,y*(height-rim_y)*0.5,0.086),minf(rim_x,rim_y)*0.22,0.005,trim.lightened(0.13))

static func case_box(parent: Node3D, at: Vector3, scale_value: float) -> void:
 var case_root:=Node3D.new()
 parent.add_child(case_root)
 case_root.position=at
 case_root.scale=Vector3.ONE*scale_value
 mesh(case_root,Vector3.ZERO,Vector3(0.58,0.34,0.41),LOWER)
 mesh(case_root,Vector3(0,0.174,0),Vector3(0.60,0.05,0.43),STEEL)
 mesh(case_root,Vector3(0,0.05,0.215),Vector3(0.17,0.043,0.02),FRAME)
 for x in [-0.19,0.19]:
  mesh(case_root,Vector3(x,0.112,0.221),Vector3(0.042,0.075,0.017),AMBER)

static func surface(fill: Color, edge: Color, inset: int=12) -> StyleBoxFlat:
 var s := StyleBoxFlat.new()
 s.bg_color=fill
 s.border_color=edge
 s.set_border_width_all(1)
 s.set_corner_radius_all(3)
 s.content_margin_left=inset
 s.content_margin_right=inset
 s.content_margin_top=8
 s.content_margin_bottom=8
 return s

static func theme() -> Theme:
 var out := Theme.new()
 out.default_font_size=17
 for type in ["Button","OptionButton","CheckButton"]:
  out.set_color("font_color",type,PAPER)
  out.set_color("font_hover_color",type,Color.WHITE)
  out.set_color("font_disabled_color",type,Color("#8b9490"))
  out.set_stylebox("normal",type,surface(Color("#293534"),Color("#41504d")))
  out.set_stylebox("hover",type,surface(Color("#38473d"),GREEN))
  out.set_stylebox("pressed",type,surface(Color("#2e3b2e"),GREEN))
  out.set_stylebox("disabled",type,surface(Color("#202a29"),Color("#343f3d")))
  out.set_stylebox("focus",type,surface(Color(0,0,0,0),AMBER))
 out.set_stylebox("normal","LineEdit",surface(PANEL,Color("#53645d")))
 out.set_stylebox("focus","LineEdit",surface(PANEL,GREEN))
 out.set_type_variation("BunkerPrimary","Button")
 out.set_type_variation("BunkerVictory","Button")
 out.set_stylebox("normal","BunkerVictory",surface(Color("#d4a557"),AMBER))
 out.set_stylebox("hover","BunkerVictory",surface(Color("#ebbc6a"),PAPER))
 out.set_color("font_color","BunkerVictory",FRAME)
 out.set_color("font_hover_color","BunkerVictory",FRAME)
 out.set_stylebox("normal","BunkerPrimary",surface(Color("#29392d"),GREEN))
 return out

static func frame(panel: VBoxContainer, title: String) -> void:
 panel.theme=theme()
 panel.add_theme_constant_override("separation",7)
 var eyebrow:=Label.new()
 eyebrow.text="FAULT BELOW   /   "+title
 eyebrow.add_theme_font_size_override("font_size",13)
 eyebrow.modulate=GREEN
 panel.add_child(eyebrow)
 var rule:=ColorRect.new()
 rule.color=Color("#566550")
 rule.custom_minimum_size.y=1
 rule.mouse_filter=Control.MOUSE_FILTER_IGNORE
 panel.add_child(rule)

static func mount_sign(parent: Node3D, at: Vector3, title: String, width: float, tint: Color, yaw: float=0.0, text_scale: float=0.005) -> void:
 var mounting:=Node3D.new()
 parent.add_child(mounting)
 mounting.position=at
 mounting.rotation.y=yaw
 mesh(mounting,Vector3.ZERO,Vector3(width,0.42,0.11),FRAME)
 mesh(mounting,Vector3(-width*0.5+0.04,0,0.063),Vector3(0.045,0.28,0.012),tint,true)
 signage(mounting,Vector3(0.025,0,0.065),title,tint,0.0,text_scale)

static func route_arrow(parent: Node3D, at: Vector3, yaw: float, scale_factor: float, tint: Color) -> void:
 var marking:=Node3D.new()
 parent.add_child(marking)
 marking.position=at
 marking.rotation.y=yaw
 marking.scale=Vector3.ONE*scale_factor
 var shaft:=mesh(marking,Vector3(0,0,0.16),Vector3(0.13,0.012,0.57),tint)
 wear(shaft,tint,2)
 (shaft.material_override as ShaderMaterial).set_shader_parameter("texture_stage",0)
 var arrow_mesh:=SurfaceTool.new()
 arrow_mesh.begin(Mesh.PRIMITIVE_TRIANGLES)
 arrow_mesh.set_normal(Vector3.UP)
 for p in [Vector3(0.25,0,-0.055),Vector3(-0.25,0,-0.055),Vector3(0,0,-0.36)]:
  arrow_mesh.add_vertex(p)
 var point:=MeshInstance3D.new()
 point.mesh=arrow_mesh.commit()
 point.position.y=0.007
 point.material_override=marking.get_child(0).material_override
 marking.add_child(point)

static func shutter(gate: StaticBody3D, width: float, index: int, tint: Color) -> void:
 var model:=Node3D.new()
 gate.add_child(model)
 model.rotation.y=PI*0.5
 for i in range(9):
  mesh(model,Vector3(0,-1.31+0.29*i,0.127),Vector3(width-0.14,0.08,0.04),FRAME)
 mesh(model,Vector3(0,1.26,0.13),Vector3(width-0.12,0.32,0.055),FRAME)
 signage(model,Vector3(0,1.25,0.17),"%02d"%index,tint,0,0.0028)

static func console(body: StaticBody3D, title: String, yaw: float, accent: Color) -> void:
 body.get_child(0).hide()
 body.get_child(body.get_child_count()-1).hide()
 body.rotation.y=yaw
 body.set_meta("front_yaw",yaw)
 var collision := body.get_child(1) as CollisionShape3D
 (collision.shape as BoxShape3D).size=Vector3(1.28,1.7,0.84)
 var housing:=Color("#4c514a")
 wear(mesh(body,Vector3(0,0.00,0.0),Vector3(1.29,1.40,0.82),housing),housing,1)
 mesh(body,Vector3(0,0.53,0.398),Vector3(0.98,0.53,0.13),Color("#252e2e"))
 mesh(body,Vector3(0,0.55,0.477),Vector3(0.81,0.39,0.03),Color("#354b54"),true)
 if body.get_meta("stage",-1)==-8:
  var face:=MeshInstance3D.new()
  var ring:=TorusMesh.new()
  ring.inner_radius=0.057
  ring.outer_radius=0.072
  ring.rings=18
  ring.ring_segments=8
  face.mesh=ring
  face.rotation.x=PI*0.5
  face.position=Vector3(-0.232,0.616,0.50)
  var ink:=StandardMaterial3D.new()
  ink.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
  ink.albedo_color=Color("#b1c8cc")
  face.material_override=ink
  body.add_child(face)
  for side in [-1,1]:
   var shoulder:=mesh(body,Vector3(-0.232+side*0.065,0.49,0.502),Vector3(0.018,0.125,0.010),Color("#b1c8cc"),true)
   shoulder.rotation.z=-side*0.46
  mesh(body,Vector3(-0.232,0.448,0.502),Vector3(0.129,0.015,0.01),Color("#b1c8cc"),true)
 else:
  for i in range(4):
   mesh(body,Vector3(-0.19,0.67-0.074*i,0.50),Vector3(0.29-0.03*i,0.016,0.01),accent,true)
 for i in range(4):
  mesh(body,Vector3(0.19,0.67-0.075*i,0.50),Vector3(0.22,0.017,0.01),Color("#75949d"),true)
 var control_deck:=mesh(body,Vector3(0,0.21,0.49),Vector3(1.21,0.09,0.37),Color("#646459"))
 control_deck.rotation.x=0.35
 for i in range(5):
  mesh(body,Vector3(-0.32+i*0.13,0.249,0.58),Vector3(0.06,0.013,0.046),AMBER if i==4 else FRAME,i==4)
 if body.get_meta("stage",-1)!=-8:
  mount_sign(body,Vector3(0,1.015,0.30),title.to_upper(),1.43,accent,0.0,0.0026)

static func modal(backdrop: ColorRect, viewport: Vector2) -> VBoxContainer:
 backdrop.color=Color(0.025,0.04,0.045,0.68)
 backdrop.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var center:=CenterContainer.new()
 backdrop.add_child(center)
 center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var plate:=PanelContainer.new()
 plate.theme=theme()
 plate.add_theme_stylebox_override("panel",surface(PANEL,Color("#68766a"),22))
 center.add_child(plate)
 var panel:=VBoxContainer.new()
 panel.custom_minimum_size.x=minf(352.0,viewport.x-58.0)
 panel.add_theme_constant_override("separation",7)
 plate.add_child(panel)
 return panel

## Utility hardware is decorative and does not change the walkable shell.
static func pipe(parent: Node3D, at: Vector3, length: float, radius: float, tint: Color, horizontal: bool=true) -> void:
 var part:=MeshInstance3D.new()
 var tube:=CylinderMesh.new()
 tube.top_radius=radius
 tube.bottom_radius=radius
 tube.height=length
 tube.radial_segments=14
 part.mesh=tube
 var finish:=StandardMaterial3D.new()
 finish.albedo_color=tint
 finish.roughness=0.56
 part.material_override=finish
 parent.add_child(part)
 part.position=at
 if horizontal:
  part.rotation.x=PI*0.5

static func utilities(parent: Node3D) -> void:
 for i in range(2):
  var x: float=-2.30-i*0.26
  pipe(parent,Vector3(x,3.54-i*0.07,-0.36),11.3,0.091-i*0.032,Color("#72736a").darkened(i*0.17))
  for z in range(-5,6,2):
   pipe(parent,Vector3(x,3.54-i*0.07,z),0.16,0.114-i*0.027,Color("#50554e"))
 # Wall-hung ladder keeps the cable bundles and the steel rungs visibly
 # separate. Brackets have a return plate anchored to the slab above them.
 var rail:=Color("#484b45")
 for x in [2.23,2.73]:
  var side_part:=mesh(parent,Vector3(x,3.54,-0.35),Vector3(0.047,0.135,11.3),rail)
  wear(side_part,rail,1,0.50)
  mesh(parent,Vector3(x,3.476,-0.35),Vector3(0.085,0.028,11.3),Color("#575b52"))
 for i in range(32):
  var rung:=mesh(parent,Vector3(2.48,3.487,-5.80+i*0.35),Vector3(0.52,0.029,0.061),Color("#53554e"))
  if i%4==0:
   wear(rung,Color("#4e544b"),1,0.54)
 for x in [2.40,2.46,2.54,2.61]:
  pipe(parent,Vector3(x,3.556,-0.35),11.27,0.019 if x<2.48 else 0.024,Color("#363d39"))
 for z in [-5.55,-3.20,-0.85,1.50,3.85]:
  mesh(parent,Vector3(2.67,3.57,z),Vector3(0.055,0.32,0.068),rail)
  mesh(parent,Vector3(2.67,3.711,z),Vector3(0.162,0.025,0.147),Color("#5a5d53"))
  mesh(parent,Vector3(2.50,3.443,z),Vector3(0.48,0.030,0.091),rail)
  for x in [2.31,2.65]:
   var screw:=bolt(parent,Vector3(x,3.423,z),0.018,0.012,Color("#696b61"))
   screw.rotation=Vector3(PI,0,0)
 pipe(parent,Vector3(-2.39,2.60,-5.67),1.69,0.032,Color("#3c433d"),false)
 mesh(parent,Vector3(-2.39,1.58,-5.67),Vector3(0.19,0.24,0.10),Color("#74776e"))
 mesh(parent,Vector3(-2.39,1.60,-5.61),Vector3(0.053,0.075,0.013),FRAME)

# Right lintel services and the separate panel beside the expedition portal.
static func corridor_service(parent: Node3D) -> void:
 var conduit:=Color("#3a4039")
 for y in [3.36,3.43]:
  pipe(parent,Vector3(2.651,y,0.10),4.19,0.019,conduit)
 for z in [-1.76,-0.87,0.02,0.91,1.80]:
  mesh(parent,Vector3(2.652,3.395,z),Vector3(0.041,0.12,0.042),Color("#494d45"))
 var panel:=Node3D.new()
 panel.name="ExpeditionServicePanel"
 parent.add_child(panel)
 panel.position=Vector3(-2.66,1.39,-3.69)
 panel.rotation.y=PI*0.5
 var enamel:=Color("#62635b")
 wear(mesh(panel,Vector3.ZERO,Vector3(0.23,0.37,0.085),enamel),enamel,1,0.38)
 mesh(panel,Vector3(0,0.005,0.048),Vector3(0.165,0.265,0.022),enamel.darkened(0.14))
 mesh(panel,Vector3(0,0.048,0.062),Vector3(0.052,0.061,0.009),FRAME)
 mesh(panel,Vector3(0,-0.079,0.063),Vector3(0.043,0.028,0.009),Color("#74776e"))
 pipe(panel,Vector3(0.022,1.13,0.026),1.89,0.017,conduit,false)
 for y in [0.39,0.95,1.54]:
  mesh(panel,Vector3(0.022,y,0.025),Vector3(0.073,0.043,0.052),Color("#52554e"))

# Closed chamfered lintel; its wider shoulder over the Agent is overhead only.
static func portal_fascia(parent: Node3D, tint: Color) -> void:
 var profile: Array[Vector3]=[Vector3(-2.87,2.81,0),Vector3(3.08,2.81,0),Vector3(3.08,3.22,0),
  Vector3(2.90,3.39,0),Vector3(-2.69,3.39,0),Vector3(-2.87,3.22,0)]
 var rear:=Vector3(0,0,-0.43)
 var faces:=SurfaceTool.new()
 faces.begin(Mesh.PRIMITIVE_TRIANGLES)
 faces.set_smooth_group(-1)
 for i in range(1,profile.size()-1):
  for vertex in [profile[0],profile[i+1],profile[i],profile[0]+rear,profile[i]+rear,profile[i+1]+rear]:
   faces.add_vertex(vertex)
 for i in range(profile.size()):
  var a:=profile[i]
  var b:=profile[(i+1)%profile.size()]
  for vertex in [a,b,b+rear,a,b+rear,a+rear]:
   faces.add_vertex(vertex)
 faces.generate_normals()
 var fascia:=MeshInstance3D.new()
 fascia.name="ExpeditionLintel"
 fascia.mesh=faces.commit()
 parent.add_child(fascia)
 fascia.position=Vector3(0,-0.108,-3.899)
 wear(fascia,tint,1,0.39)

static func portal(parent: Node3D, caption: String) -> void:
 var trim:=Color("#3e4745")
 # Place the painted outer surround in front of the deep, cool-lit inner frame.
 for x in [-2.32,2.32]:
  wear(mesh(parent,Vector3(x,1.44,-4.16),Vector3(0.33,2.88,0.43),trim),trim,1,0.36)
  wear(mesh(parent,Vector3(x*0.937,1.43,-4.86),Vector3(0.074,2.86,1.83),trim),Color("#454c48"),1,0.37)
  var kick:=mesh(parent,Vector3(x*0.967,0.34,-4.65),Vector3(0.085,0.64,1.22),Color("#323c35"))
  wear(kick,Color("#343d35"),1,0.45)
 portal_fascia(parent,trim)
 # Sill, bump faces and the darker secondary surround make the entry legible
 # from both quarter views, without jutting into the walkable clear opening.
 var under:=Color("#353d39")
 bevel_panel(parent,Vector3(0,2.678,-3.963),Vector3(4.44,0.093,0.36),0.025,0.021,under)
 for side in [-1,1]:
  var x: float=side*2.311
  bevel_panel(parent,Vector3(x,1.37,-3.912),Vector3(0.279,2.731,0.111),0.037,0.025,Color("#4a5049"))
  bevel_panel(parent,Vector3(x,0.22,-3.833),Vector3(0.226,0.397,0.078),0.026,0.014,under)
  for y in [0.19,1.41,2.60]:
   bevel_panel(parent,Vector3(x+side*0.072,y,-3.847),Vector3(0.022,0.026,0.013),0.006,0.004,Color("#676a5d"))
 # Splayed shoulders tie the surround into the central wall without narrowing the route.
 for side in [-1,1]:
  var width:=0.20 if side>0 else 0.31
  var shoulder:=Vector3(side*2.59,1.40,-4.12)
  wear(mesh(parent,shoulder,Vector3(width,2.81,0.34),trim),Color("#575853"),3)
  wear(mesh(parent,shoulder+Vector3(-side*0.12,0,0.178),Vector3(0.05,2.80,0.025),trim),Color("#494d45"),3)
 wear(mesh(parent,Vector3(0,2.827,-4.97),Vector3(4.38,0.085,1.92),trim),Color("#333a39"),1,0.32)
 # Inset construction seams give the lit ceiling and side returns a readable depth.
 for z in [-4.25,-5.27]:
  wear(mesh(parent,Vector3(0,2.779,z),Vector3(4.23,0.029,0.075),trim),Color("#292e2b"),1,0.44)
  for side in [-1,1]:
   wear(mesh(parent,Vector3(side*2.119,1.40,z),Vector3(0.040,2.75,0.080),trim),Color("#303834"),1,0.53)
 # Recessed service box and conduit on the airlock wall, not in the workshop.
 pipe(parent,Vector3(-2.075,2.15,-4.64),1.25,0.024,Color("#555c55"),false)
 var service:=Node3D.new()
 parent.add_child(service)
 service.position=Vector3(-2.075,1.42,-4.64)
 service.rotation.y=PI*0.5
 wear(mesh(service,Vector3.ZERO,Vector3(0.29,0.47,0.16),trim),Color("#626760"),1,0.55)
 mesh(service,Vector3(0,0.062,0.093),Vector3(0.09,0.081,0.013),Color("#b09d64"))
 mesh(service,Vector3(0,-0.090,0.091),Vector3(0.07,0.026,0.012),FRAME)
 # Real return hardware, readable while crossing the corridor at an angle.
 for side in [-1,1]:
  var rail:=Node3D.new()
  rail.name="VestibuleReturn"+str(side)
  parent.add_child(rail)
  rail.position=Vector3(side*2.13,0,-4.91)
  rail.rotation.y=-PI*0.5*side
  var rail_tint:=Color("#4b534c")
  cut_panel(rail,Vector3(0,0.22,0.028),Vector3(1.37,0.29,0.043),0.032,rail_tint)
  for x in [-0.60,0.60]:
   mesh(rail,Vector3(x,0.225,0.053),Vector3(0.023,0.026,0.011),FRAME)
  cut_panel(rail,Vector3(-0.02,2.25,0.035),Vector3(1.14,0.13,0.034),0.016,rail_tint.darkened(0.22))
  if side>0:
   cut_panel(rail,Vector3(0.01,1.21,0.030),Vector3(0.38,0.48,0.045),0.024,rail_tint)
   vent(rail,Vector3(0.01,1.11,0.057),0.0,0.287,0.175,true)
   mesh(rail,Vector3(0.10,1.36,0.056),Vector3(0.044,0.054,0.012),FRAME)
 # A second, chamfered frame makes the door read as recessed into a vestibule.
 var edge:=Color("#3c4646")
 for side in [-1,1]:
  wear(mesh(parent,Vector3(side*2.013,1.13,-5.63),Vector3(0.16,2.25,0.38),edge),edge,1)
  var corner:=mesh(parent,Vector3(side*1.83,2.46,-5.63),Vector3(0.16,0.52,0.38),edge)
  corner.rotation.z=side*0.77
  wear(corner,edge,1)
 wear(mesh(parent,Vector3(0,2.67,-5.65),Vector3(3.38,0.15,0.35),edge),edge,1)

 signage(parent,Vector3(0.43,3.012,-3.884),caption,PAPER,0,0.0077,true)
 var badge:=Node3D.new()
 parent.add_child(badge)
 badge.position=Vector3(-1.28,3.012,-3.880)
 for i in [-1,1]:
  mesh(badge,Vector3(i*0.13,0,0),Vector3(0.013,0.27,0.014),PAPER)
  mesh(badge,Vector3(0,i*0.13,0),Vector3(0.27,0.013,0.014),PAPER)
 var stroke:=mesh(badge,Vector3(-0.049,-0.013,0.007),Vector3(0.133,0.014,0.013),PAPER)
 stroke.rotation.z=0.76
 stroke=mesh(badge,Vector3(0.041,-0.007,0.007),Vector3(0.122,0.014,0.013),PAPER)
 stroke.rotation.z=-0.69
 mesh(parent,Vector3(-0.99,3.012,-3.880),Vector3(0.012,0.26,0.012),PAPER)
 corridor_fixture(parent,Vector3(0,2.74,-4.81),Color("#eaf3fb"),0.89)

static func workshop_canopy(parent: Node3D, origin: Vector3, yaw: float, shadows: bool) -> void:
 var bay:=Node3D.new()
 bay.name="WorkshopCanopy"
 parent.add_child(bay)
 bay.position=origin
 bay.rotation.y=yaw
 var trim:=Color("#48443a")
 wear(mesh(bay,Vector3(0,2.82,-0.07),Vector3(3.13,0.15,0.98),trim),trim,1)
 wear(mesh(bay,Vector3(0,2.72,0.40),Vector3(3.13,0.065,0.085),trim),Color("#6a614f"),1)
 for x in [-1.46,1.46]:
  wear(mesh(bay,Vector3(x,1.37,-0.32),Vector3(0.065,2.74,0.08),trim),trim,1)
  mesh(bay,Vector3(x,2.55,-0.33),Vector3(0.16,0.21,0.078),FRAME)
 for y in [2.28,2.53]:
  var line:=Node3D.new()
  bay.add_child(line)
  line.position=Vector3(0,y,-0.301)
  line.rotation.z=PI*0.5
  pipe(line,Vector3.ZERO,2.76,0.026,Color("#6e5d43"),false)
  for x in [-1.11,0,1.11]:
   mesh(bay,Vector3(x,y,-0.273),Vector3(0.067,0.075,0.028),trim)
 for x in [-0.72,0.72]:
  var tint:=Color("#f2dbb9") if x<0.0 else Color("#e4e6d4")
  lamp(bay,Vector3(x,2.68,0.22),tint,0.38)
  var task:=spot(bay,Vector3(x,2.50,0.54),Vector3(x,1.34,0.12),tint,0.78,49,shadows)
  task.spot_range=4.2

static func workshop_queue(parent: Node3D, origin: Vector3, yaw: float) -> void:
 var floor_marks:=Node3D.new()
 floor_marks.name="WorkshopApproach"
 parent.add_child(floor_marks)
 floor_marks.position=origin
 floor_marks.rotation.y=yaw
 # A pair of shallow painted corners identifies the two standing positions.
 # No rail, obstacle or extra floor body in the approach.
 for index in range(2):
  var center: float=(index-0.5)*1.44
  var tint:=Color("#af966b") if index==0 else Color("#89a5a4")
  for side in [-1,1]:
   var x: float=center+side*0.49
   wear(mesh(floor_marks,Vector3(x,0.014,1.08),Vector3(0.046,0.012,0.46),tint),tint,2,0.72)
   wear(mesh(floor_marks,Vector3(x-side*0.13,0.014,1.29),Vector3(0.30,0.012,0.046),tint),tint,2,0.72)

static func bay_trim(parent: Node3D, x: float, z: float, depth: float, caption: String, text_size: float, archive_mark: bool=false) -> void:
 var side:=signf(x)
 var inset:=x-side*0.115
 var panel:=Color("#3a4039")
 mesh(parent,Vector3(x,2.89,z),Vector3(0.27,0.43,depth),panel)
 mesh(parent,Vector3(inset,2.66,z),Vector3(0.051,0.047,depth),FRAME)
 signage(parent,Vector3(inset-side*0.094,2.89,z+0.07),caption,PAPER,-side*PI*0.5,text_size)
 if archive_mark:
  var mark:=Node3D.new()
  parent.add_child(mark)
  mark.position=Vector3(inset-side*0.108,2.89,z+1.39)
  mark.rotation.y=PI*0.5
  var badge:=MeshInstance3D.new()
  var rim:=TorusMesh.new()
  rim.inner_radius=0.132
  rim.outer_radius=0.145
  rim.rings=24
  rim.ring_segments=6
  badge.mesh=rim
  badge.rotation.x=PI*0.5
  var finish:=StandardMaterial3D.new()
  finish.albedo_color=PAPER
  finish.roughness=0.8
  badge.material_override=finish
  mark.add_child(badge)
  for x_edge in [-0.053,0.053]:
   mesh(mark,Vector3(x_edge,0,0),Vector3(0.009,0.16,0.01),PAPER)
  for y_edge in [-0.077,0.077]:
   mesh(mark,Vector3(0,y_edge,0),Vector3(0.111,0.009,0.01),PAPER)
  for row in range(3):
   mesh(mark,Vector3(0,0.037-row*0.036,0.01),Vector3(0.066,0.009,0.01),PAPER)

# Shared construction language along the corridor; does not touch the garage
# facade, station collisions, or any progression-controlled side gate.
static func corridor_fittings(parent: Node3D, shadows: bool) -> void:
 var fittings:=Node3D.new()
 fittings.name="CorridorFittings"
 parent.add_child(fittings)
 var iron:=Color("#454b44")
 for z in [2.77,4.59]:
  var right:=Node3D.new()
  fittings.add_child(right)
  right.position=Vector3(2.708,0,z)
  right.rotation.y=-PI*0.5
  pipe(right,Vector3(0,1.817,0.017),3.49,0.022,Color("#555a50"),false)
  for y in [0.34,1.26,2.16,3.23]:
   bevel_panel(right,Vector3(0,y,0.017),Vector3(0.093,0.061,0.043),0.009,0.008,iron)
  if z<3.0:
   bevel_panel(right,Vector3(0,1.37,0.056),Vector3(0.245,0.374,0.075),0.029,0.010,Color("#5e6459"))
   bevel_panel(right,Vector3(0,1.40,0.098),Vector3(0.166,0.251,0.016),0.013,0.005,iron)
   mesh(right,Vector3(0,1.449,0.109),Vector3(0.066,0.016,0.009),Color("#b2ad79"))
 # Continuous floor rails stop before the two usable side stations.
 var curb:=Color("#474b41")
 for side in [-1,1]:
  var rail:=bevel_panel(fittings,Vector3(side*2.355,0.027,6.02),Vector3(0.10,0.053,0.85),0.017,0.010,curb)
  rail.name="ArrivalCurb"+str(side)
 # The visible exit-side light pools have short range: neighboring materials
 # and the warm workshop are not washed out by the cool arrival treatment.
 var pool:=spot(fittings,Vector3(0,3.31,4.17),Vector3(0,0.02,5.01),Color("#e4edf0"),0.47,39,shadows)
 pool.spot_range=4.7


# Twin luminous tubes sit inside a stamped reflecting tray and end sockets.
# The same practical light positions and energies are used by the game.
static func corridor_fixture(parent: Node3D, at: Vector3, color: Color, energy: float) -> void:
 var housing:=Node3D.new()
 housing.name="RecessedStrip_"+str(roundi(at.z*100.0))
 parent.add_child(housing)
 housing.position=at
 var shroud:=bevel_panel(housing,Vector3.ZERO,Vector3(1.48,0.30,0.096),0.028,0.017,Color("#383e3a"))
 shroud.rotation.x=PI*0.5
 var tray:=bevel_panel(housing,Vector3(0,-0.053,0),Vector3(1.32,0.245,0.024),0.019,0.008,Color("#93998d"))
 tray.rotation.x=PI*0.5
 for side in [-1,1]:
  var lip:=mesh(housing,Vector3(0,-0.068,side*0.124),Vector3(1.33,0.026,0.047),Color("#414840"))
  lip.rotation.x=-side*0.18
  var socket:=mesh(housing,Vector3(side*0.611,-0.067,0),Vector3(0.094,0.045,0.209),Color("#646c62"))
  wear(socket,Color("#646c62"),1,0.58)
  var screw:=bolt(housing,Vector3(side*0.704,-0.052,0),0.018,0.011,Color("#808279"))
  screw.rotation=Vector3(PI,0,0)
 var glass:=StandardMaterial3D.new()
 glass.albedo_color=color.lerp(Color.WHITE,0.34)
 glass.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
 for z in [-0.052,0.052]:
  var tube:=CylinderMesh.new()
  tube.radial_segments=12
  tube.height=1.168
  tube.top_radius=0.026
  tube.bottom_radius=0.026
  var part:=MeshInstance3D.new()
  part.name="TubeA" if z<0.0 else "TubeB"
  part.mesh=tube
  part.material_override=glass
  housing.add_child(part)
  part.position=Vector3(0,-0.071,z)
  part.rotation.z=PI*0.5
 var light:=OmniLight3D.new()
 light.light_color=color
 light.light_energy=energy
 light.omni_range=7.0
 light.omni_attenuation=1.3
 housing.add_child(light)
 light.position.y=-0.42


static func east_passage(parent: Node3D, caption: String, shadows: bool) -> void:
 var passage:=Node3D.new()
 passage.name="EastServicePassage"
 parent.add_child(passage)
 passage.position=Vector3(2.65,0,1.58)
 passage.rotation.y=-PI*0.5
 var steel:=Color("#48514a")
 bevel_panel(passage,Vector3(0,2.722,0.035),Vector3(1.30,0.24,0.085),0.018,0.016,steel)
 signage(passage,Vector3(0,2.729,0.084),caption,Color("#b9c9b9"),0,0.00275)
 for side in [-1,1]:
  bevel_panel(passage,Vector3(side*0.612,1.45,-0.008),Vector3(0.083,2.76,0.08),0.017,0.014,steel)
  mesh(passage,Vector3(side*0.613,0.263,0.039),Vector3(0.067,0.45,0.018),Color("#898463"))
 mesh(passage,Vector3(0,2.581,-0.132),Vector3(0.73,0.024,0.095),Color("#d0d5c2"),true)
 var pool:=spot(passage,Vector3(0,2.541,-0.29),Vector3(0,0.04,-0.87),Color("#d3dac5"),0.66,39,shadows)
 pool.spot_range=3.3
