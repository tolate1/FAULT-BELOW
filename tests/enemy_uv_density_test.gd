extends SceneTree
# Expected density is measured per metre along the actual seam. Diagnostic
# box deliberately has thin returns so equal-index UVs fail by a wide margin.
const Model=preload("res://src/enemy_figure_model.gd")

func _initialize() -> void:
 call_deferred("run_test")

func require(ok: bool, message: String) -> bool:
 if not ok:
  push_error(message)
  quit(1)
 return ok

func sample(mesh: ArrayMesh, indices: Array[int], channel: int, step: int) -> Array[float]:
 var source:=mesh.surface_get_arrays(0)
 var v: PackedVector3Array=source[Mesh.ARRAY_VERTEX]
 var uv: PackedVector2Array=source[Mesh.ARRAY_TEX_UV]
 var result: Array[float]=[]
 for k in indices:
  var length: float=v[k].distance_to(v[k+step]) if channel==0 else absf(v[k].y-v[k+step].y)
  result.append(absf(uv[k][channel]-uv[k+step][channel])/maxf(.0001,length))
 return result

func worst_aspect(mesh: ArrayMesh, id: int, bend: float) -> float:
 var data:=mesh.surface_get_arrays(0)
 var pos: PackedVector3Array=data[Mesh.ARRAY_VERTEX]
 var uv: PackedVector2Array=data[Mesh.ARRAY_TEX_UV]
 var kind: PackedVector2Array=data[Mesh.ARRAY_TEX_UV2]
 var indices: PackedInt32Array=data[Mesh.ARRAY_INDEX]
 var max_aspect:=1.0
 var count:=0
 for i in range(0,indices.size(),3):
  var a:=indices[i]
  var b:=indices[i+1]
  var c:=indices[i+2]
  if int(kind[a].x)!=id: continue
  var e1:=bent(pos[b],bend)-bent(pos[a],bend)
  var e2:=bent(pos[c],bend)-bent(pos[a],bend)
  var t1:=uv[b]-uv[a]
  var t2:=uv[c]-uv[a]
  var x:=e1*t2.y-e2*t1.y
  var y:=e2*t1.x-e1*t2.x
  var trace:=x.length_squared()+y.length_squared()
  var cross_area:=x.cross(y).length()
  if cross_area<=0.0: return INF
  var aspect:=(trace+sqrt(maxf(0.0,trace*trace-4.0*cross_area*cross_area)))/(2.0*cross_area)
  max_aspect=maxf(max_aspect,aspect)
  count+=1
 return max_aspect if count>0 else INF

func bent(p: Vector3, amount: float) -> Vector3:
 p.z-=amount*(1.0-smoothstep(-0.370,0.105,p.y))
 return p

func run_test() -> void:
 var result_a: Array[int]=[]
 var result_b: Array[int]=[]
 for i in range(8): result_a.append(i*6)
 # Front-facing triangles have a matching second reverse-side layer.
 for i in range(4): result_b.append((i*8+3)*12)
 var box:=Model.new()
 box.start()
 box.rings([[0.0,0.280,0.025,0,0],[0.20,0.280,0.025,0,0]],8,Color.WHITE,true,Model.GLASS)
 var shell: ArrayMesh=box.tool.commit()
 var drape:=Model.new()
 drape.start()
 drape.apron(true,Color.WHITE)
 var apron: ArrayMesh=drape.tool.commit()
 var around:=sample(shell,result_a,0,1)
 # Use b→c (one vertical side) instead of a→d on triangulated panel.
 var vertical_edges: Array[int]=[]
 for idx in result_b: vertical_edges.append(idx+1)
 var hem:=sample(apron,vertical_edges,1,1)
 var box_ratio: float=around.max()/around.min()
 var hem_ratio: float=hem.max()/hem.min()
 print("UV_DENSITY shell=",snappedf(box_ratio,0.001)," apron=",snappedf(hem_ratio,0.001))
 if OS.get_environment("FAULT_BELOW_EXPECT_DENSITY")=="1":
  if not require(box_ratio<1.008,"Thin visor returns are stretched"): return
  if not require(hem_ratio<1.008,"Apron rows use uneven V density"): return
  var map: PackedVector2Array=apron.surface_get_arrays(0)[Mesh.ARRAY_TEX_UV2]
  for uv2 in map:
   if not require(uv2.y==1.0,"Planar apron side incorrectly wraps at U=1"): return
 var visor:=worst_aspect(Model.mesh("head",true),Model.GLASS,0.0)
 var front:=Model.mesh("apron_front",true)
 var back:=Model.mesh("apron_back",true)
 var draped:=maxf(worst_aspect(front,Model.APRON,0.018),worst_aspect(back,Model.CANVAS,0.018))
 var flexed:=maxf(worst_aspect(front,Model.APRON,0.052),worst_aspect(back,Model.CANVAS,0.052))
 print("REAL_MESH visor=",snappedf(visor,0.001)," apron_rest=",snappedf(draped,0.001)," apron_flex=",snappedf(flexed,0.001))
 if OS.get_environment("FAULT_BELOW_EXPECT_DENSITY")=="1":
  if not require(visor<1.005,"Visor pixels are not square on the actual glass"): return
  if not require(draped<1.60 and flexed<1.60,"Apron chart stretched beyond its authored drape allowance"): return
 print("PASS material density audit")
 quit()
