extends SceneTree

const Enemy = preload("res://src/enemy.gd")

func _initialize() -> void:
 call_deferred("run_test")

func check(condition: bool, message: String) -> bool:
 if not condition:
  push_error(message)
  quit(1)
 return condition

func fire_once(scene: Node, pitch: float = -0.15) -> bool:
 scene.player.pitch=pitch
 scene.player.recoil_offset=0.0
 scene.player.camera.rotation.x=pitch
 await physics_frame
 await physics_frame
 var magazine: int=scene.weapon.magazine
 var fired: int=scene.shots_fired
 Input.action_press("fire")
 await physics_frame
 await process_frame
 Input.action_release("fire")
 await physics_frame
 return check(scene.weapon.magazine==magazine-1 and scene.shots_fired==fired+1,
  "One round and one shot counted for %s: ammo %d -> %d, shots %d -> %d, blocked %s"%[scene.weapon.id,magazine,scene.weapon.magazine,fired,scene.shots_fired,str(scene.fire_blocked)])

func target(scene: Node, z: float) -> Enemy:
 var foe:=Enemy.new()
 foe.hp=1000
 scene.world.add_child(foe)
 foe.position=Vector3(-2.5,0,z)
 return foe

func run_test() -> void:
 var scene = preload("res://main.tscn").instantiate()
 scene.settings_path="user://controls_ballistics_test.cfg"
 root.add_child(scene)
 await process_frame
 # This test must not persist any expedition or profile changes.
 scene.can_save=false
 scene.profile.unlocked.assign(["p9","dmr","sniper","heavy_machinegun"])
 var checkpoint: Dictionary=scene.profile.checkpoint.duplicate(true)
 scene.apply_language("ru")
 scene.open_practice()
 if not check(scene.practice_targets.size()==4,"Practice has a second target in the right lane"):
  return
 var localized_sign: bool=scene.world.get_children().any(
  func(node: Node) -> bool: return node is Label3D and node.text.begins_with("ПРАВАЯ ДОРОЖКА"))
 if not check(localized_sign,"The penetration lane sign follows the active locale"):
  return
 scene.player.position=Vector3(3,0.1,3)
 Input.action_press("aim")
 for entry in [["p9",24],["dmr",94],["sniper",198],["heavy_machinegun",51]]:
  if not check(scene.practice_reset(entry[0]),"Equip on the training range: "+entry[0]):
   return
  scene.weapon.tick(1.0)
  if not await fire_once(scene,-0.045):
   return
  if not check(scene.practice_damage==entry[1] and scene.shots_hit==1,
   "Training damage for %s: expected %d, got %d"%[entry[0],entry[1],scene.practice_damage]):
   return
 if not check(scene.heading.text.contains("Пробитие: 35%"),"Localized penetration value on the range HUD"):
  return
 if not check(scene.profile.checkpoint==checkpoint and not scene.in_run and scene.run_state==null,
  "Range leaves expedition progression untouched"):
  return

 Input.action_release("aim")
 scene.build_world(true,42)
 scene.player.position=Vector3(-2.5,0.1,3)
 scene.weapon.equip("sniper")
 scene.run_state.weapon="sniper"
 scene.weapon.tick(2.0)
 var front:=target(scene,1.5)
 var rear:=target(scene,0)
 var third:=target(scene,-1.5)
 var hit_events:=[]
 for foe in [front,rear,third]:
  foe.damaged.connect(func(event: Dictionary): hit_events.append(event))
  foe.damaged.connect(scene.on_enemy_damage)
 if not await fire_once(scene):
  return
 if not check(front.hp==880 and rear.hp==922 and third.hp==1000 and scene.shots_hit==1,
  "Sniper fixture HP front=%d rear=%d third=%d, hits=%d; player=%s"%[front.hp,rear.hp,third.hp,scene.shots_hit,str(scene.player.position)]):
  return
 if not check(hit_events.size()==2 and hit_events[0].chain>0 and hit_events[0].chain==hit_events[1].chain and not hit_events[1].critical,
  "The two damage events share the original shot identity"):
  return

 scene.weapon.tick(2.0)
 var wall: StaticBody3D=scene.box_at(Vector3(-2.5,1,0.7),Vector3(1,2,0.1),Color.GRAY)
 if not await fire_once(scene):
  return
 if not check(front.hp==760 and rear.hp==922 and scene.shots_hit==2,"Cover blocks the secondary ray"):
  return

 scene.weapon.tick(2.0)
 wall.position.z=2.3
 if not await fire_once(scene):
  return
 if not check(front.hp==760 and rear.hp==922 and scene.shots_hit==2,"Cover blocks the entire shot"):
  return
 wall.queue_free()
 scene.weapon.reload()
 scene.weapon.tick(3.0)
 await process_frame

 for barrier in ["armor","shield","boss","objective"]:
  scene.weapon.tick(2.0)
  front.hp=1000
  front.elite="armored" if barrier=="armor" else ""
  front.elite_shield=40 if barrier=="shield" else 0
  front.boss=barrier=="boss"
  front.objective_name="TEST OBJECTIVE" if barrier=="objective" else ""
  if not await fire_once(scene):
   return
  if not check(front.hp<1000 and rear.hp==922 and third.hp==1000,
   "%s absorbs the primary impact and blocks secondary damage"%barrier):
   return

 print("Ballistics scene: 4 range weapons, two-target hit, shot accounting, cover and protected targets PASS")
 quit()
