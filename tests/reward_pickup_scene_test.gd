extends SceneTree

const Enemy=preload("res://src/enemy.gd")
const Profile=preload("res://src/progression.gd")
const Fortune=preload("res://src/fortune.gd")
const Run=preload("res://src/run_state.gd")
const Pickup=preload("res://src/reward_pickup.gd")
const CHECKPOINT="user://pickup_scene_profile.cfg"
var scene: Node

func _initialize() -> void:
 call_deferred("run_test")

func check(ok: bool,message: String) -> bool:
 if not ok:
  push_error(message)
  quit(1)
 return ok

func frames(count: int=4) -> void:
 for i in range(count):
  await physics_frame
  await process_frame

func position_player(target: Vector3) -> void:
 scene.player.position=target
 scene.player.velocity=Vector3.ZERO
 await frames()

func aim_at(body: Node3D,height: float) -> void:
 await position_player(Vector3(body.position.x,0.10,body.position.z+1.9))
 scene.player.rotation.y=0
 scene.player.pitch=atan2(height-scene.player.camera.global_position.y,1.9)
 scene.player.camera.rotation.x=scene.player.pitch
 await frames()

func press_e() -> void:
 Input.action_press("interact")
 await frames(2)
 Input.action_release("interact")
 await frames(2)

func capture(name: String) -> void:
 if OS.get_environment("FAULT_BELOW_CAPTURE")!="1":
  return
 var was_rendering:=RenderingServer.render_loop_enabled
 RenderingServer.render_loop_enabled=true
 await RenderingServer.frame_post_draw
 check(root.get_texture().get_image().save_png("res://captures/"+name+".png")==OK,"Capture "+name)
 RenderingServer.render_loop_enabled=was_rendering

func open_scene() -> void:
 scene=load("res://main.tscn").instantiate()
 scene.store.path=CHECKPOINT
 scene.settings_path="user://reward_pickup_scene_controls.cfg"
 root.add_child(scene)

func restart() -> void:
 scene.queue_free()
 await frames()
 open_scene()
 await frames()

func combat_orbs() -> Array[Pickup]:
 var drops: Array[Pickup]=[]
 for pickup in scene.reward_pickups:
  if pickup.kind=="xp":
   drops.append(pickup)
 return drops

func room_drop() -> bool:
 scene.build_world(true,42,false,{},"high")
 await position_player(scene.layout.center(1)+Vector3(0,0.1,4.5))
 var opening: int=scene.run_state.credits
 var xp: int=scene.profile.xp
 var expected:=27
 for foe in scene.world.get_children():
  if foe is Enemy and foe.room_center==scene.layout.center(1):
   foe.hurt(10000)
 var orbs:=combat_orbs()
 if not check(scene.cleared.has(1) and scene.run_state.credits==opening and scene.profile.xp==xp and orbs.size()==2 and orbs[0].amount==1,"Ordinary kills leave unpaid CR and XP at death"):
  return false
 var home:=orbs[0].home
 await position_player(home+Vector3(0,-0.42,2.85))
 scene.player.rotation.y=0
 scene.player.pitch=-0.26
 scene.player.camera.rotation.x=-0.26
 await capture("59-combat-xp-drop")
 scene.store.path="user://missing-pickup-directory/profile.cfg"
 await position_player(home+Vector3(0,-0.42,1.65))
 if not check(is_instance_valid(orbs[0]) and orbs[0].position.distance_to(home)>0.05 and scene.profile.xp==xp,"XP pulls toward the player before credit"):
  return false
 await frames(40)
 if not check(scene.profile.xp==xp and combat_orbs().size()==2,"Failed combat XP write rolls back balance and retains the orb"):
  return false
 scene.store.path=CHECKPOINT
 await frames(90)
 if not check(scene.profile.xp==xp+1 and combat_orbs().size()==1,"A combat orb credits permanent XP exactly once"):
  return false
 var uncollected_home:=combat_orbs()[0].home
 # Continue from the older entrance snapshot replays combat, but its XP
 # journal must retain both the settled marker and the unpaid drop.
 await restart()
 scene.resume_checkpoint()
 await frames()
 orbs=combat_orbs()
 if not check(scene.in_run and scene.profile.xp==xp+1 and orbs.size()==1 and orbs[0].home.is_equal_approx(uncollected_home),"Entrance Continue restores exactly the unpaid XP"):
  return false
 await position_player(scene.layout.center(1)+Vector3(0,0.1,4.5))
 for foe in scene.world.get_children():
  if foe is Enemy and foe.room_center==scene.layout.center(1):
   foe.hurt(10000)
 if not check(combat_orbs().size()==1 and scene.profile.xp==xp+1,"Replayed kills cannot issue either orb again"):
  return false
 await position_player(scene.layout.center(0)+Vector3(0,0.1,3))
 await frames(35)
 var pending: Array=scene.reward_snapshot()
 if not check(scene.run_state.credits==opening and pending.size()==3 and scene.save_safe_checkpoint(),"Outside radius: CR balance stable and pending loot saved"):
  return false
 await restart()
 scene.resume_checkpoint()
 await frames()
 var restored: Array=scene.reward_snapshot()
 if not check(scene.in_run and scene.run_state.credits==opening and restored.size()==pending.size() and combat_orbs().size()==1,"Safe Continue restores pending CR and XP"):
  return false
 for i in range(pending.size()):
  if not check(restored[i].amount==pending[i].amount and restored[i].kind==pending[i].kind and restored[i].position.is_equal_approx(pending[i].position),"Continue restores each CR payload and position"):
   return false
 var first: Pickup=scene.reward_pickups[0]
 home=first.home
 var barrier: Node3D=scene.box_at(home+Vector3(0,0.35,0.8),Vector3(0.95,1.25,0.18),Color.GRAY)
 await position_player(home+Vector3(0,-0.28,1.65))
 await frames(20)
 if not check(first.position.is_equal_approx(home) and scene.run_state.credits==opening,"An obstacle blocks collection inside radius"):
  return false
 barrier.queue_free()
 await frames(4)
 if not check(is_instance_valid(first) and first.position.distance_to(home)>0.05 and scene.run_state.credits==opening,"Magnet moves the parcel before CR is credited"):
  return false
 for pickup in scene.reward_pickups.duplicate():
  if is_instance_valid(pickup):
   await position_player(pickup.home+Vector3(0,-0.28,0.65))
   await frames(35)
 if not check(scene.run_state.credits==opening+expected and scene.profile.xp==xp+2 and scene.reward_pickups.is_empty(),"Kill and clear rewards credit exactly once"):
  return false
 await position_player(scene.layout.center(0)+Vector3(0,0.1,3))
 if not check(scene.save_safe_checkpoint(),"Save settled currency"):
  return false
 await restart()
 scene.resume_checkpoint()
 await frames()
 return check(scene.run_state.credits==opening+expected and scene.profile.xp==xp+2 and scene.reward_pickups.is_empty(),"Continue cannot restore collected drops")

func cache_drop() -> bool:
 var cache: Node3D=scene.caches[1]
 cache.reward="credits"
 cache.hidden=false
 await aim_at(cache,0.55)
 var before: int=scene.run_state.credits
 await press_e()
 if not check(cache.claimed and scene.reward_pickups.size()==1 and scene.run_state.credits==before,"Physical cache interaction releases CR first"):
  return false
 await frames(35)
 await press_e()
 return check(scene.run_state.credits==before+40 and scene.reward_pickups.is_empty(),"Cache CR collected once")

func event_and_fortune() -> bool:
 # Seed 42 event room uses the production event model. Select a positive
 # payout fixture to exercise the world bridge independently of trial timing.
 var id: int=scene.world_events.keys()[0]
 var event=scene.world_events[id]
 event.kind="treasure"
 var terminal: Node3D=scene.event_bodies[id]
 var label:=terminal.get_child(terminal.get_child_count()-1) as Label3D
 if not check(label!=null and terminal.get_child(1) is CollisionShape3D,"Event GLB preserves station child indices"):
  return false
 await aim_at(terminal,0.7)
 var before: int=scene.run_state.credits
 await press_e()
 if not check(event.state=="success" and label.text.ends_with("SUCCESS") and scene.run_state.credits==before and scene.reward_pickups.size()==1,"Event refreshes its original label and places cash in the world"):
  return false
 await frames(35)
 await press_e()
 if not check(scene.run_state.credits==before+65,"One event payout"):
  return false
 # Pick a seed whose ordinary first paid spin lands on a credit segment.
 var probe:=Run.new()
 for seed_value in range(100):
  probe.credits=100
  var wheel:=Fortune.new(probe,seed_value)
  wheel.start()
  if wheel.pending==2:
   scene.fortune=Fortune.new(scene.run_state,seed_value)
   break
 await aim_at(scene.wheel,0.65)
 var paid: int=scene.run_state.credits-scene.fortune.cost()
 if not check(scene.start_spin() and scene.fortune.pending==2,"Paid roulette uses a naturally sampled credit sector"):
  return false
 await position_player(scene.layout.center(0)+Vector3(0,0.1,3))
 await frames(235)
 if not check(scene.fortune.pending<0 and scene.run_state.credits==paid and scene.reward_pickups.size()==1,"Roulette settles to an unpaid parcel while absent"):
  return false
 var packet: Pickup=scene.reward_pickups[0]
 await position_player(packet.home+Vector3(0,-0.28,0.8))
 await frames(40)
 return check(scene.run_state.credits==paid+80 and scene.reward_pickups.is_empty(),"Roulette credits on physical collection")

func boss_and_supplies() -> bool:
 await position_player(scene.layout.center(2)+Vector3(0,0.1,4))
 for foe in scene.world.get_children():
  if foe is Enemy and foe.room_center==scene.layout.center(2):
   foe.hurt(10000)
 var elite_drops:=combat_orbs().filter(func(drop: Pickup) -> bool: return drop.amount==2)
 if not check(elite_drops.size()==1,"Elite death releases a distinct two-XP orb"):
  return false
 await frames()
 var cache: Node3D=scene.caches[2]
 cache.reward="card"
 cache.card_id="damage"
 cache.hidden=false
 await aim_at(cache,0.55)
 await press_e()
 if not check(cache.claimed and not scene.run_state.cards.has("damage"),"A cache card is loose loot before arrival"):
  return false
 await frames(35)
 if not check(scene.run_state.cards.get("damage",0)==1,"Cache card arrives once"):
  return false
 await position_player(scene.layout.center(3)+Vector3(0,0.1,4.8))
 var boss: Enemy=scene.boss_encounter.boss
 var before: int=scene.run_state.credits
 var drops_before: int=scene.reward_pickups.size()
 boss.hurt(10000)
 for helper in scene.boss_encounter.minions:
  helper.hurt(10000)
 boss.hurt(10000)
 boss.hurt(10000)
 if not check(boss.dead and scene.cleared.has(3) and scene.run_state.credits==before and scene.reward_pickups.size()==drops_before+5,"Guardian and combat helper drop CR and XP; the room drops CR"):
  return false
 var boss_total:=0
 for drop in scene.reward_pickups.slice(drops_before):
  if drop.kind=="cr":
   boss_total+=drop.amount
 if not check(boss_total==116 and combat_orbs().any(func(drop: Pickup) -> bool: return drop.amount==7),"Boss drops seven XP and preserves the CR budget"):
  return false
 var supply: Node3D
 for body in scene.stations:
  if body.get_meta("stage",0)==-6:
   supply=body
 await aim_at(supply,0.7)
 var reserve: int=scene.weapon.reserve
 var count: int=scene.reward_pickups.size()
 await press_e()
 if not check(scene.supply_used and scene.weapon.reserve==reserve and scene.reward_pickups.size()==count+1,"Free supplies are packed and unpaid on opening"):
  return false
 var health_packet: Pickup=scene.reward_pickups.back()
 if not check(health_packet.heal>0 and health_packet.get_children().any(func(child): return child.get_meta("physical_pickup_visual","")=="supplies"),"Healing uses the supplied Health visual inside the same pickup"):
  return false
 await frames(35)
 await press_e()
 if not check(scene.weapon.reserve==reserve+36 and scene.reward_pickups.size()==count,"Free supplies pull and refill once"):
  return false
 var exit: Node3D
 for body in scene.stations:
  if body.get_meta("stage",0)==-2:
   exit=body
 await aim_at(exit,0.7)
 var waiting:=0
 for packet in scene.reward_pickups:
  if packet.kind=="cr":
   waiting+=packet.amount
 var credited: int=scene.run_state.credits
 await press_e()
 await frames()
 if not check(scene.sector==2 and scene.completed_sectors==1 and waiting>0 and scene.run_state.credits==credited,"Exit moves unpaid loot without cashing it"):
  return false
 var remaining:=0
 for packet in scene.reward_pickups:
  if packet.kind=="cr":
   remaining+=packet.amount
 return check(remaining==waiting and scene.profile.checkpoint.get("pickups",[]).size()>0 and combat_orbs().size()>0,"Entrance and its checkpoint preserve unpaid CR and XP")

func profile_pickup() -> bool:
 # Settle the expedition after the real sector transition.
 var xp: int=scene.profile.xp
 var pending:=31-(xp-7)
 scene.finish_run(false,"abandoned")
 scene.finish_run(false,"abandoned")
 if not check(scene.profile.xp==xp and scene.profile.pending_xp==pending and scene.profile.checkpoint.is_empty(),"One expedition settlement queues exactly its original XP; screen awards nothing"):
  return false
 await restart()
 if not check(scene.profile.xp==xp and scene.profile.pending_xp==pending,"Pending expedition XP survives restart"):
  return false
 scene.profile.challenge_progress["victory"]=1
 if not check(scene.claim_challenge("victory") and not scene.claim_challenge("victory") and scene.profile.xp==xp and scene.profile.pending_xp==pending+100,"One challenge claim queues its existing XP"):
  return false
 await restart()
 scene.build_world(false)
 await frames(35)
 if not check(scene.profile.xp==xp and scene.reward_pickups.size()==1,"Hub XP remains physical outside collection radius"):
  return false
 var orb: Pickup=scene.reward_pickups[0]
 var where:=orb.home
 await position_player(where+Vector3(0,-0.35,2.65))
 scene.player.rotation.y=0
 scene.player.pitch=-0.22
 scene.player.camera.rotation.x=-0.22
 await capture("58-hub-xp")
 scene.store.path="user://missing-pickup-directory/profile.cfg"
 await position_player(where+Vector3(0,-0.35,0.9))
 await frames(40)
 if not check(scene.profile.xp==xp and scene.profile.pending_xp==pending+100 and scene.reward_pickups.size()==1,"Atomic save failure retains parcel and XP budget"):
  return false
 scene.store.path=CHECKPOINT
 await frames(90)
 if not check(scene.profile.xp==xp+pending+100 and scene.profile.pending_xp==0 and scene.reward_pickups.is_empty(),"Successful arrival persists XP and consumes parcel"):
  return false
 await restart()
 scene.build_world(false)
 await frames()
 return check(scene.profile.xp==xp+pending+100 and scene.reward_pickups.is_empty(),"No XP duplication after restart")

func partial_and_reentry() -> bool:
 var xp: int=scene.profile.xp
 scene.build_world(true,42)
 await position_player(scene.layout.center(1)+Vector3(0,0.1,4.5))
 for foe in scene.world.get_children():
  if foe is Enemy and foe.room_center==scene.layout.center(1):
   foe.hurt(10000)
   break
 scene.finish_run(false,"abandoned")
 await restart()
 if not check(scene.profile.xp==xp and scene.profile.pending_xp==1 and scene.profile.history[0].xp==1,"Early abandonment banks only the earned orb for hub pickup"):
  return false
 scene.build_world(true,42)
 await position_player(scene.layout.center(1)+Vector3(0,0.1,4.5))
 for foe in scene.world.get_children():
  if foe is Enemy and foe.room_center==scene.layout.center(1):
   foe.hurt(10000)
   break
 scene.show_menu()
 if not check(scene.discard_checkpoint() and scene.profile.pending_xp==2 and scene.profile.xp==xp,"Discard redirects unpaid combat XP without crediting it"):
  return false
 await restart()
 scene.build_world(false)
 return check(scene.reward_pickups.size()==1 and scene.reward_pickups[0].amount==2 and scene.profile.xp==xp,"Hub re-entry restores a single parcel with both unpaid XP")

func run_test() -> void:
 RenderingServer.render_loop_enabled=false
 for suffix in ["",".bak",".tmp"]:
  var file:=ProjectSettings.globalize_path(CHECKPOINT+suffix)
  if FileAccess.file_exists(file):
   DirAccess.remove_absolute(file)
 open_scene()
 var old:=ConfigFile.new()
 old.set_value("profile","version",1)
 old.set_value("profile","xp",7)
 old.set_value("profile","unlocked",["p9"])
 if not check(old.save(CHECKPOINT)==OK,"Legacy profile fixture"):
  return
 await restart()
 if not check(scene.profile.xp==7 and scene.profile.pending_xp==0,"Legacy XP stays credited and spawns no duplicate"):
  return
 if not await room_drop() or not await cache_drop() or not await event_and_fortune() or not await boss_and_supplies() or not await profile_pickup() or not await partial_and_reentry():
  return
 print("Physical pickup smoke passed: normal, elite and boss XP, magnet and rollback, entrance replay and safe Continue, physical CR and loot, sector carry and unchanged completed-sector XP budget")
 quit()
