extends SceneTree
# Confirm active actors and the model-only boundary without changing combat.
const Enemy=preload("res://src/enemy.gd")
var level: Node
func _initialize() -> void:
 call_deferred("run_test")
func check(ok: bool, detail: String) -> bool:
 if not ok:
  push_error(detail)
  quit(1)
 return ok
func frames(n: int) -> void:
 for i in range(n):
  await physics_frame
 await process_frame
func check_parts(e: Enemy, type: String, height: float, radius: float) -> bool:
 var ss: Array[Node]=e.find_children("*","CollisionShape3D",true,false)
 if ss.size()!=1 or not ss[0].shape is CapsuleShape3D: return false
 var shape: CapsuleShape3D=ss[0].shape
 return e.figure!=null and e.figure.name==type and not e.mesh.visible and is_equal_approx(shape.height,height) and is_equal_approx(shape.radius,radius) and is_equal_approx(ss[0].position.y,height/2.0)
func run_test() -> void:
 level=preload("res://main.tscn").instantiate()
 level.settings_path="user://enemy_figure_test_controls.cfg"
 level.store.path="user://enemy_figure_test_profile.cfg"
 root.add_child(level)
 await process_frame
 level.build_world(true,121)
 await frames(3)
 var hall: Vector3=level.layout.center(1)
 level.player.position=hall+Vector3(0,0.12,3.8)
 level.player.active=false
 level.discover_room()
 await frames(5)
 var archival: Enemy
 for node in level.world.get_children():
  if node is Enemy and node.archetype=="infected": archival=node
 if not check(archival!=null and archival.hp==70 and check_parts(archival,"ArchivistRig",1.7,0.4),"First hall did not use correct Archivist model and original capsule"): return
 var hall2: Vector3=level.layout.center(2)
 level.player.position=hall2+Vector3(0,0.12,2.4)
 level.discover_room()
 await frames(6)
 var sump: Enemy
 for node in level.world.get_children():
  if node is Enemy and node.archetype=="brute": sump=node
 if not check(sump!=null and sump.hp==280 and check_parts(sump,"SumpkeeperRig",2.1,0.65),"Second hall did not use Sumpkeeper with original capsule"): return
 var e:=Enemy.new()
 e.objective_name="TRAINING TARGET"
 level.world.add_child(e)
 if not check(e.figure==null and e.mesh.visible,"Training target unintentionally received an enemy rig"): return
 e.queue_free()
 var boss:=Enemy.new()
 boss.boss=true
 level.world.add_child(boss)
 if not check(boss.figure==null and boss.mesh.visible,"Boss inadvertently replaced"): return
 boss.queue_free()
 # Isolated placement in a real unobstructed corridor. Idle then actual AI
 # starts moving when the real player is moved into sight; no keyed motion.
 var e2:=Enemy.new()
 e2.configure("infected",1)
 e2.target=level.player
 level.world.add_child(e2)
 e2.position=Vector3(0,0.09,0)
 level.player.position=hall2+Vector3(0,0.09,3)
 await frames(22)
 if not check(e2.is_on_floor() and absf(e2.global_position.y)<0.02 and e2.figure.gait<0.035,"Idle model not stationary on floor"): return
 level.player.position=Vector3(0,0.09,4.6)
 var lifted:=false
 var grounded:=false
 var faced_motion:=false
 var start_z: float=e2.position.z
 for i in range(41):
  await physics_frame
  var f1: float=e2.figure.shoes[0].position.y
  var f2: float=e2.figure.shoes[1].position.y
  var go:=e2.get_real_velocity()*Vector3(1,0,1)
  var forward: Vector3=-e2.figure.global_basis.z.normalized()
  if go.length()>1.0 and forward.dot(go.normalized())>0.88: faced_motion=true
  if maxf(f1,f2)>0.015: lifted=true
  if minf(f1,f2)<0.002: grounded=true
  if not check(minf(f1,f2)>=0.0,"Rig penetrated ground"): return
 if not check(e2.position.z>start_z+0.6 and faced_motion and lifted and grounded,"AI did not drive a facing gait with floor contact"): return
 e2.set_physics_process(false)
 # Explicit pose-unit check for transitions independent of elapsed rendered FPS.
 for i in range(36): e2.figure.update_pose(1.0/60.0,0.0,false)
 if not check(e2.figure.gait<0.03 and maxf(e2.figure.shoes[0].position.y,e2.figure.shoes[1].position.y)<0.005,"Return to planted idle did not blend"): return
 print("PASS original encounter roster and capsules, animated AI locomotion, ground contact, and stationary blend")
 quit()
