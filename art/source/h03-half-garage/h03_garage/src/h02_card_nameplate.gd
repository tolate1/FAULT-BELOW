extends RefCounted
## Physical engraved and cast sign specifically for the first cards cassette.
const ArtPath := "res://h03_garage/assets/h02/nameplate/H02_Cards_01_Nameplate_R2_verified.glb"
const R3Path := "res://h03_garage/assets/h02/nameplate/H02_Cards_01_Nameplate_R3.glb"
const R4Path := "res://h03_garage/assets/h02/nameplate/H02_Cards_01_Nameplate_R4.glb"
const RogueR2Path := "res://h03_garage/assets/h02/nameplate/H02_Cards_01_Nameplate_RogueR2.glb"
const RoguePath := "res://h03_garage/assets/h02/nameplate/H02_Cards_01_Nameplate_Rogue.glb"

static func ring_lamps(housing: Node3D, sign: Node3D) -> void:
 var parts:=sign.find_children("*flat machined gauge segment*","MeshInstance3D",true,false)
 if parts.size()!=24:return
 parts.sort_custom(func(a,b):return String(a.name)<String(b.name))
 var groups: Array=[]
 for i in range(4):groups.append([])
 for i in range(parts.size()):
  var m:=parts[i] as MeshInstance3D
  var original:=m.get_active_material(0) as StandardMaterial3D
  if original==null:return
  var lit:=original.duplicate() as StandardMaterial3D
  lit.emission_enabled=true
  lit.emission=Color("#efb843")
  lit.emission_energy_multiplier=0.0
  m.set_surface_override_material(0,lit)
  # From twelve o'clock around the actual fitted ring, not an overlay arc.
  groups[int(posmod(5-i,24)/6)].append(lit)
 housing.set_meta("badge_lamps",groups)

static func fit(housing: Node3D, ru: bool, stage: int=0, blueprint:bool=false) -> void:
 var path:=RogueR2Path if ResourceLoader.exists(RogueR2Path) else (RoguePath if ResourceLoader.exists(RoguePath) else (R4Path if ResourceLoader.exists(R4Path) else (R3Path if ResourceLoader.exists(R3Path) else ArtPath)))
 if not ResourceLoader.exists(path):
  return
 var rogue_r2:=path==RogueR2Path
 var art := load(path) as PackedScene
 if art == null:
  return
 var sign := art.instantiate() as Node3D
 if sign == null:
  return
 sign.name = "H02Cards01PhysicalSign"
 housing.add_child(sign)
 sign.position = Vector3(0, 2.7763, .40)
 if stage>0 and not blueprint:
  var number:=sign.find_child("Number",true,false) as Node3D
  if number!=null:number.hide()
  var replacement:=Label3D.new()
  replacement.name="PhysicalSectionNumber"
  replacement.text="%02d"%(stage+1)
  replacement.position=Vector3(.450,.018,.084)
  replacement.font_size=42
  replacement.pixel_size=.00230
  replacement.outline_size=0
  replacement.shaded=true
  replacement.modulate=Color("#b0a387")
  sign.add_child(replacement)
 ring_lamps(housing,sign)
 # A tight warm return from the cabinet light reveals the high relief,
 # without making the emblem glow or brightening the whole garage.
 var fill:=SpotLight3D.new()
 fill.name="MedallionSoftReturn"
 sign.add_child(fill)
 fill.position=Vector3(-.79,.72,.69) if rogue_r2 else Vector3(-.51,.35,.47)
 fill.look_at(sign.to_global(Vector3((-.519 if rogue_r2 else (-.559 if path==RoguePath else -.65)),.101 if rogue_r2 else .015,.082)),Vector3.UP)
 fill.light_color=Color("#efddc1")
 fill.light_energy=.30 if rogue_r2 else (.16 if path==RoguePath else .33)
 fill.light_specular=0.0
 fill.spot_range=1.47 if rogue_r2 else .85
 fill.spot_angle=46.0 if rogue_r2 else 29.0
 fill.spot_attenuation=1.65
 fill.spot_angle_attenuation=1.35
 fill.shadow_enabled=false
 if rogue_r2 or path==R4Path or path==RoguePath:
  # Small reflected neutral key across the nickel and replaceable tile.
  # Keeps the dark graphite face matte, but the section number readable.
  var plaque_return:=SpotLight3D.new()
  plaque_return.name="R4PlaqueReturn"
  sign.add_child(plaque_return)
  plaque_return.position=Vector3(.53,.73,.60) if rogue_r2 else Vector3(.34,.34,.51)
  plaque_return.look_at(sign.to_global(Vector3(.26,.118,.082) if rogue_r2 else Vector3(.43,.012,.082)),Vector3.UP)
  plaque_return.light_color=Color("#eee9d9")
  plaque_return.light_energy=.35 if rogue_r2 else (.25 if path==RoguePath else .34)
  plaque_return.light_specular=0.0
  plaque_return.spot_range=1.59 if rogue_r2 else 1.07
  plaque_return.spot_angle=55.0 if (rogue_r2 or path==RoguePath) else 43.0
  plaque_return.spot_attenuation=1.48
  plaque_return.spot_angle_attenuation=1.34
  plaque_return.shadow_enabled=false


 for tag in ["TitleRu", "SectionRu", "TitleEn", "SectionEn"]:
  var lettering := sign.find_child(tag, true, false) as Node3D
  if lettering != null:
   lettering.visible = tag.ends_with("Ru") == ru
 if blueprint:
  fit_gold_scroll(sign,ru,stage)
 var old_badge := housing.get_node_or_null("CategoryBadge") as Node3D
 var old_label := housing.get_node_or_null("Category") as Label3D
 if old_badge != null:
  old_badge.hide()
 if old_label != null:
  old_label.hide()
 # Position the unchanged acquisition markers over the machined groove.
 for arc in housing.get_meta("badge_charge", []):
  if housing.has_meta("badge_lamps"):
   arc.hide()
   continue
  if rogue_r2:
   arc.scale=Vector3(1.30,1.30,1.0)
   arc.position=Vector3(-.519+.6592*1.30,2.8773-2.7763*1.30,.027)
  elif path==RoguePath:
   arc.scale=Vector3(.84,.84,1.0)
   arc.position=Vector3(-.559+.6592*.84,2.7803-2.7763*.84,.027)
  else:
   arc.position.z += .089

# Refit the exact archived Relay Array 3D scroll to the original ROGUE plaque,
# as in the saved gold emblem shots. Nothing here changes the paper in the tray.
static func fit_gold_scroll(sign:Node3D, ru:bool, stage:int) -> void:
 for part in sign.find_children("H02_Badge_Inlay*","Node3D",true,false): part.hide()
 for named in ["TitleRu","TitleEn","SectionRu","SectionEn","Number"]:
  var item:=sign.find_child(named,true,false) as Node3D
  if item!=null: item.hide()
 var packed:=load("res://h03_garage/assets/h02/blueprint_emblem/H02-Blueprint.glb") as PackedScene
 assert(packed!=null)
 var art:=packed.instantiate() as Node3D
 art.name="OriginalRelayArrayGoldEmblem"
 sign.add_child(art)
 art.position=Vector3(-.519,.101,.102)
 art.rotation.z=-.194
 art.scale=Vector3.ONE*.92
 for obj in art.find_children("*","MeshInstance3D",true,false):
  var mesh:=obj as MeshInstance3D
  if mesh.mesh==null: continue
  for i in range(mesh.mesh.get_surface_count()):
   var source:=mesh.get_active_material(i) as StandardMaterial3D
   if source==null: continue
   var gold:=source.duplicate() as StandardMaterial3D
   gold.albedo_color=Color("#d49c45") if i==0 else Color("#bc873a")
   gold.roughness=.85
   gold.metallic=.07
   gold.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
   mesh.set_surface_override_material(i,gold)
 add_cast_letters(sign,"BlueprintTitle","ЧЕРТЕЖИ" if ru else "BLUEPRINTS",Vector3(-.095,.185,.080),.00250)
 add_cast_letters(sign,"BlueprintSection",("СЕКЦИЯ" if ru else "SECTION")+" %02d"%(stage+1),Vector3(-.095,.018,.080),.00195)

static func add_cast_letters(sign:Node3D, id:String, value:String, at:Vector3, scale_px:float) -> void:
 var glyphs:=TextMesh.new()
 glyphs.text=value
 glyphs.font_size=42
 glyphs.pixel_size=scale_px
 glyphs.depth=.003
 glyphs.horizontal_alignment=HORIZONTAL_ALIGNMENT_LEFT
 var finish:=StandardMaterial3D.new()
 finish.albedo_color=Color("#b7aa80")
 finish.roughness=.93
 finish.specular_mode=BaseMaterial3D.SPECULAR_DISABLED
 var raised:=MeshInstance3D.new()
 raised.name=id
 raised.mesh=glyphs
 raised.material_override=finish
 sign.add_child(raised)
 raised.position=at
