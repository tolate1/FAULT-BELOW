extends SceneTree

const Style=preload("res://src/bunker_style.gd")

func _initialize() -> void:
 call_deferred("run")

func require(ok: bool, message: String) -> bool:
 if not ok:
  push_error(message)
  quit(1)
 return ok

func run() -> void:
 var textured:=Node3D.new()
 root.add_child(textured)
 var expected: Array[Texture2D]=[Style.CAST_DETAIL,Style.FLOOR_DETAIL,Style.STEEL_DETAIL]
 for tex in expected:
  var img:=tex.get_image()
  if not require(tex.get_width()==768 and tex.get_height()==768 and img!=null and img.has_mipmaps(),"Bunker material map lacks its full detail/mip chain: "+tex.resource_path): return
 for finish in [0,1,2,3,4,5,6,7,8,9]:
  var piece:=Style.bevel_panel(textured,Vector3.ZERO,Vector3.ONE,0.02,0.02,Color.GRAY,finish)
  var mat:=piece.material_override as ShaderMaterial
  var map_index:=1 if finish in [2,4,5,7] else (2 if finish in [1,6,8,9] else 0)
  if not require(mat.get_shader_parameter("detail_map")==expected[map_index],"Wrong map for bunker finish %d"%finish): return
  var uses_edges: bool=finish in [1,6,7,8]
  if not require((mat.get_shader_parameter("edge_profile")!=Vector3.ZERO)==uses_edges,"Wrong edge profile for bunker finish %d"%finish): return
 print("PASS 3 mipmapped material maps and 10 finish bindings")
 quit()
