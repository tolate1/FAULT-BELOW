extends SceneTree
# Confirm UV-only mesh revision, one texture atlas, and signal compatibility.
const Model=preload("res://src/enemy_figure_model.gd")
const Enemy=preload("res://src/enemy.gd")
const PARTS=["chest","head","hips","apron_front","apron_back","upper_leg","lower_leg","shoe","upper_arm","lower_arm","hand"]

func _initialize() -> void:
 call_deferred("run_test")

func require(ok: bool, message: String) -> bool:
 if not ok:
  push_error(message)
  quit(1)
 return ok

func run_test() -> void:
 var updated:=OS.get_environment("FAULT_BELOW_EXPECT_ATLAS")=="1"
 for heavy in [false,true]:
  for part in PARTS:
   if not heavy and part in ["apron_front","apron_back"]: continue
   var mesh:=Model.mesh(part,heavy)
   if not require(mesh!=null and mesh.get_surface_count()==1,"Part not batched: "+part): return
   var data:=mesh.surface_get_arrays(0)
   var positions: PackedVector3Array=data[Mesh.ARRAY_VERTEX]
   var indices: PackedInt32Array=data[Mesh.ARRAY_INDEX]
   var original_order:=PackedVector3Array()
   for idx in indices: original_order.append(positions[idx])
   print("SILHOUETTE ",heavy," ",part," ",JSON.stringify(original_order).sha256_text())
   if updated:
    if not require(data[Mesh.ARRAY_TEX_UV]!=null and data[Mesh.ARRAY_TEX_UV2]!=null,"Missing wardrobe UVs: "+part): return
    var uvs: PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
    var tile_uvs: PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
    if not require(uvs.size()==positions.size() and tile_uvs.size()==positions.size(),"UV/geometry count differs"): return
    for v in tile_uvs:
     if not require(v.x>=0 and v.x<=15 and v.x==floorf(v.x),"Tile ID out of authored atlas range"): return
 if updated:
  var tex: Texture2D=load("res://assets/enemy_materials/wardrobe_atlas.png")
  if not require(tex!=null and tex.get_size()==Vector2(1024,1024) and tex.get_image().has_mipmaps(),"Wardrobe atlas missing mip levels"): return
  var relief: Texture2D=load("res://assets/enemy_materials/wardrobe_relief.png")
  if not require(relief!=null and relief.get_size()==Vector2(1024,1024) and relief.get_image().has_mipmaps(),"Relief missing mip levels"): return
  var boots: PackedVector2Array=Model.mesh("shoe",true).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  var office: PackedVector2Array=Model.mesh("shoe",false).surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  if not require(boots[0].x==15.0 and office[0].x==5.0,"Sumpkeeper boot atlas slot must be isolated from the Archivist"): return
  # The Keeper's base colours must never jump at a shared vertex of one
  # cloth or shell surface. Previous quad-level tints printed a visible grid.
  for part in ["head","chest","upper_arm","lower_leg","apron_front","apron_back"]:
   var array:=Model.mesh(part,true).surface_get_arrays(0)
   var points: PackedVector3Array=array[Mesh.ARRAY_VERTEX]
   var ids: PackedVector2Array=array[Mesh.ARRAY_TEX_UV2]
   var colors: PackedColorArray=array[Mesh.ARRAY_COLOR]
   var tint_at:= {}
   for i in range(points.size()):
    # Test the helmet shell, not its deliberately different inset rim,
    # and the chest's wrapped jacket, not separate straps or folded collar.
    if part=="head" and (ids[i].y>0.5 or ids[i].x!=float(Model.ENAMEL)): continue
    if part=="chest" and (ids[i].y>0.5 or ids[i].x!=float(Model.TWILL)): continue
    var key:=Vector4(points[i].x,points[i].y,points[i].z,ids[i].x)
    if tint_at.has(key):
     if not require(colors[i].is_equal_approx(tint_at[key]),"Tint seam across a Keeper panel: "+part): return
    tint_at[key]=colors[i]
   if not require(tint_at.size()>0,"Panel dye check did not cover "+part): return
  var head:=Model.mesh("head",true).surface_get_arrays(0)
  var head_v: PackedVector3Array=head[Mesh.ARRAY_VERTEX]
  var head_uv: PackedVector2Array=head[Mesh.ARRAY_TEX_UV2]
  var rim:=0.0
  var pane:=0.0
  var panes:=0
  for i in range(head_v.size()):
   if head_uv[i].x==float(Model.GLASS):
    pane=minf(pane,head_v[i].z)
    panes+=1
   elif head_uv[i].x==float(Model.ENAMEL):
    rim=minf(rim,head_v[i].z)
  if not require(panes>0 and pane-rim>=0.024,"Visor plane is not recessed behind the rim"): return
  var sole: PackedVector3Array=Model.mesh("shoe",true).surface_get_arrays(0)[Mesh.ARRAY_VERTEX]
  var min_y:=INF
  for v in sole: min_y=minf(min_y,v.y)
  if not require(is_zero_approx(min_y),"Sumpkeeper sole is no longer grounded"): return
  var source_atlas: Texture2D=load("res://assets/enemy_materials/p07_reference_detail.png")
  if not require(source_atlas!=null and source_atlas.get_size()==Vector2(512,512) and source_atlas.get_image().has_mipmaps(),"Reference detail atlas is missing mip levels"): return
  var enemy:=Enemy.new()
  enemy.configure("brute",1)
  root.add_child(enemy)
  if not require(enemy.figure.shades.get_shader_parameter("wardrobe_atlas")==tex and enemy.figure.apron_surface.get_shader_parameter("wardrobe_atlas")==tex,"Apron and body are not sharing the atlas"): return
  if not require(enemy.figure.shades.get_shader_parameter("wardrobe_relief")==relief and enemy.figure.apron_surface.get_shader_parameter("wardrobe_relief")==relief,"Packed relief differs between animated apron and main body"): return
  if not require(enemy.figure.shades.get_shader_parameter("is_p07")==true and enemy.figure.apron_surface.get_shader_parameter("p07_detail")==source_atlas,"P-07 reference not active on body and flexing apron"): return
  var archive:=Enemy.new()
  archive.configure("infected",1)
  root.add_child(archive)
  if not require(archive.figure.shades.get_shader_parameter("is_p07")==false,"Reference detail unexpectedly enabled on Archivist"): return
  enemy.figure.update_pose(0.1,2.1,false)
  if not require(enemy.figure.apron_surface.get_shader_parameter("apron_bend")>0.0,"Apron flex was lost"): return
  enemy.figure.set_signal(Color(1.0,0.65,0.15),0.66)
  if not require(is_equal_approx(enemy.figure.apron_surface.get_shader_parameter("signal_amount"),0.66),"Wind-up colour no longer applies to textured apron"): return
 print("PASS deterministic triangle shapes and wardrobe material setup")
 quit()
