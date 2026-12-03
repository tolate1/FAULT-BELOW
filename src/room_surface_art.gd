extends RefCounted

const MANIFEST="res://assets/room_placeholders/room_placeholders.json"
static var profiles: Dictionary
static var materials: Dictionary

static func room_profile(sector: int,kind: String,index: int,open: bool) -> String:
 match kind:
  "start","exit": return "transit"
  "shop","wheel","cleanser","supply": return "trade"
  "event": return "event"
  "boss": return "boss"
 if sector==1:
  return "yard" if open and index==1 else "sorting"
 if sector==2:
  return "tunnels" if index==1 else "utility"
 return "sector3"

static func wall_profile(profile: String,sector: int,index: int,seed: int,variant: int) -> String:
 # Only vary matching envelopes, once per room. No gameplay RNG or saved material state.
 var alternate:=posmod(posmod(seed,97)+variant+index,3)==0
 if profile=="utility" and index!=2 and alternate:
  return "tunnels"
 if profile=="event" and alternate:
  return ["sorting","utility","sector3"][sector-1]
 if profile=="boss" and sector>1:
  return ["boss","utility","sector3"][sector-1]
 return profile

static func paint(body: StaticBody3D,profile: String,role: String) -> void:
 assign(body.get_child(0) as MeshInstance3D,body.position,profile,role)

static func assign(surface: MeshInstance3D,origin: Vector3,profile: String,role: String) -> void:
 if profiles.is_empty():
  profiles=JSON.parse_string(FileAccess.get_file_as_string(MANIFEST))
 var spec: Variant=profiles[profile][role]
 if spec==null:
  return
 var key:=profile+"/"+role
 if not materials.has(key):
  var material:=StandardMaterial3D.new()
  material.albedo_texture=load("res://"+str(spec.texture))
  material.roughness=spec.roughness
  material.texture_repeat=true
  material.texture_filter=BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
  materials[key]=material
 # The original BoxMesh atlas uses unequal strips. Project by face in world metres instead.
 var tile:=Vector2(spec.tile_m[0],spec.tile_m[1])
 var arrays: Array=surface.mesh.get_mesh_arrays()
 var vertices: PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
 var normals: PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
 var uv:=PackedVector2Array()
 uv.resize(vertices.size())
 for i in range(vertices.size()):
  var point:=origin+vertices[i]
  var normal:=normals[i]
  if absf(normal.y)>0.5:
   uv[i]=Vector2(point.x,point.z)/tile
  elif absf(normal.x)>0.5:
   uv[i]=Vector2(point.z,-point.y)/tile
  else:
   uv[i]=Vector2(point.x,-point.y)/tile
 arrays[Mesh.ARRAY_TEX_UV]=uv
 arrays[Mesh.ARRAY_TANGENT]=null
 var mesh:=ArrayMesh.new()
 mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays)
 surface.mesh=mesh
 surface.material_override=materials[key]
 surface.set_meta("room_surface",key)

static func archive_corner(body: StaticBody3D,role: String) -> void:
 # One collision box remains. Split its visual across the archive work bay only.
 var original:=body.get_child(0) as MeshInstance3D
 var size: Vector3=original.mesh.size
 var start:=body.position-size*0.5
 var finish:=body.position+size*0.5
 var xs: Array[float]=[start.x]
 var zs: Array[float]=[start.z]
 if start.x<4.0 and finish.x>4.0: xs.append(4.0)
 if start.z<-4.0 and finish.z>-4.0: zs.append(-4.0)
 xs.append(finish.x)
 zs.append(finish.z)
 original.hide()
 for x in range(xs.size()-1):
  for z in range(zs.size()-1):
   var center:=Vector3((xs[x]+xs[x+1])*0.5,body.position.y,(zs[z]+zs[z+1])*0.5)
   var part:=BoxMesh.new()
   part.size=Vector3(xs[x+1]-xs[x],size.y,zs[z+1]-zs[z])
   var mesh:=MeshInstance3D.new()
   mesh.mesh=part
   body.add_child(mesh,false,Node.INTERNAL_MODE_BACK)
   mesh.position=center-body.position
   assign(mesh,center,"archive" if center.x>=4.0 and center.z<=-4.0 else "garage",role)
