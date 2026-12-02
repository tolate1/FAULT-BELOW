extends RefCounted
const Run=preload("res://src/run_state.gd")
const Catalog=preload("res://src/card_catalog.gd")
const Weapon=preload("res://src/weapon.gd")
const Effects=preload("res://src/effects.gd")
const Layout=preload("res://src/floor_layout.gd")
const WorldEvent=preload("res://src/world_event.gd")
const Exploration=preload("res://src/exploration.gd")
const Shop=preload("res://src/shop.gd")
const Fortune=preload("res://src/fortune.gd")
const Wheel=preload("res://src/wheel.gd")
const Services=preload("res://src/service_station.gd")
const Cache=preload("res://src/reward_cache.gd")
const Devices=preload("res://src/device_catalog.gd")
const Config=preload("res://src/run_config.gd")
static func integer(d: Dictionary,key: String,lo: int,hi: int) -> bool:
 var v: Variant=d.get(key)
 return typeof(v)==TYPE_INT and v>=lo and v<=hi
static func number(d: Dictionary,key: String,lo: float,hi: float) -> bool:
 var v: Variant=d.get(key)
 return typeof(v) in [TYPE_INT,TYPE_FLOAT] and is_finite(float(v)) and v>=lo and v<=hi
static func flag_map(value: Variant,keys: Array) -> bool:
 if not value is Dictionary:
  return false
 for id in value:
  if not id in keys or typeof(value[id])!=TYPE_BOOL or not value[id]:
   return false
 return true
static func stock(model: Shop) -> Dictionary:
 return {"offers":model.offers.duplicate(true),"revision":model.revision,"category":model.category,"rng":model.rng.state}
static func valid_stock(d: Variant,r: Run,shop_namespace: int) -> bool:
 if not d is Dictionary or not integer(d,"revision",0,1000000) or not integer(d,"category",0,2) or typeof(d.get("rng"))!=TYPE_INT or not d.get("offers") is Array:
  return false
 if d.offers.size()!=(8 if r.location_level>=1 else 7):
  return false
 for i in range(d.offers.size()):
  var o: Variant=d.offers[i]
  if not o is Dictionary or typeof(o.get("id"))!=TYPE_STRING or typeof(o.get("sold"))!=TYPE_BOOL or not integer(o,"price",0,10000):
   return false
  match o.get("kind"):
   "weapon":
    if i>=4 or not o.id in r.allowed or o.price!=80 or o.sold!=r.sold.has("%d:%d:%d"%[shop_namespace,d.revision,i]):
     return false
   "card","mystery":
    if not o.id in r.allowed_cards or (o.kind=="card" and (i>=4 or o.price!=int(Catalog.DATA[o.id][2]))) or (o.kind=="mystery" and (i!=d.offers.size()-3 or o.price!=50 or typeof(o.get("revealed"))!=TYPE_BOOL)):
     return false
   "bundle":
    if r.location_level<1 or i!=4 or o.id!="supply_bundle" or o.price!=45:
     return false
   "device":
    if not r.portable_unlocked or i!=d.offers.size()-2 or o.id!=Devices.offer_id(r.portable_tier,shop_namespace,d.revision) or o.price!=int(Devices.spec(o.id)[1]):
     return false
   "medical":
    if i!=d.offers.size()-1 or o.id!="medical_kit" or o.price!=30:
     return false
   "empty":
    if o.sold or not o.id in ["","portable_turret"] or not o.price in [0,50,70]:
     return false
   _: return false
 return true
static func restore_stock(model: Shop,d: Dictionary) -> void:
 model.offers.assign(d.offers)
 model.revision=d.revision
 model.category=d.category
 model.rng.state=d.rng
static func wheel_state(model: Fortune,visual: Wheel) -> Dictionary:
 return {"rng":model.rng.state,"hidden":model.hidden,"spins":model.spins,"pending":model.pending,"pending_id":model.pending_id,"remaining":model.remaining,"weights":model.weights.duplicate(),"last":model.last,"angle":visual.rotor.rotation.z,"from_angle":visual.from_angle,"to_angle":visual.to_angle}
static func valid_wheel(d: Variant,r: Run) -> bool:
 if not d is Dictionary or typeof(d.get("rng"))!=TYPE_INT or typeof(d.get("hidden"))!=TYPE_BOOL or not integer(d,"spins",0,Fortune.MAX_SPINS) or not integer(d,"pending",-1,7) or not number(d,"remaining",0,Fortune.DURATION):
  return false
 if typeof(d.get("pending_id"))!=TYPE_STRING or typeof(d.get("last"))!=TYPE_STRING or d.last.length()>256:
  return false
 if (d.pending<0 and (d.remaining!=0 or not d.pending_id.is_empty())) or (d.pending>=0 and (d.spins==0 or d.remaining<=0)):
  return false
 if d.pending in [0,7] and not d.pending_id.is_empty() and not d.pending_id in r.allowed_cards:
  return false
 if d.pending in [1,6] and not d.pending_id.is_empty() and not d.pending_id in Effects.CURSE_IDS:
  return false
 if d.pending not in [0,1,6,7] and not d.pending_id.is_empty():
  return false
 if not d.get("weights") is Array or d.weights.size()!=8:
  return false
 for weight in d.weights:
  if typeof(weight) not in [TYPE_FLOAT,TYPE_INT] or not is_finite(float(weight)) or weight<=0 or weight>1000:
   return false
 for key in ["angle","from_angle","to_angle"]:
  if not number(d,key,-1000,1000):
   return false
 return true
static func restore_wheel(model: Fortune,visual: Wheel,d: Dictionary) -> void:
 model.rng.state=d.rng
 model.hidden=d.hidden
 model.spins=d.spins
 model.pending=d.pending
 model.pending_id=d.pending_id
 model.remaining=d.remaining
 model.weights.assign(d.weights)
 model.last=d.last
 visual.rebuild(model)
 visual.from_angle=d.from_angle
 visual.to_angle=d.to_angle
 visual.rotor.rotation.z=d.angle
 visual.update(model)
static func cache_state(cache: Cache) -> Dictionary:
 return {"reward":cache.reward,"card":cache.card_id,"blueprint":cache.blueprint_id,"hidden":cache.hidden,"boss":cache.boss,"claimed":cache.claimed,"declined":cache.declined,"id":cache.cache_id}
static func valid_cache(d: Variant,r: Run,boss: bool,id: String) -> bool:
 if not d is Dictionary or d.get("id")!=id or not d.get("reward") in ["ammo","credits","card","blueprint","trap"]:
  return false
 if not d.get("card") in r.allowed_cards+[""] or not d.get("blueprint") in r.allowed+[""]:
  return false
 for field in ["hidden","boss","claimed","declined"]:
  if typeof(d.get(field))!=TYPE_BOOL:
   return false
 return d.boss==boss and not (d.claimed and d.declined) and not (boss and (d.hidden or d.reward=="trap"))
static func restore_cache(cache: Cache,d: Dictionary) -> void:
 cache.reward=d.reward
 cache.card_id=d.card
 cache.blueprint_id=d.blueprint
 cache.hidden=d.hidden
 cache.boss=d.boss
 cache.claimed=d.claimed
 cache.declined=d.declined
 cache.cache_id=d.id
 if cache.claimed:
  cache.lid.rotation.x=-0.7
  cache.lid.position.y=0.95
 cache.refresh_visual()
static func capture(scene: Node) -> Dictionary:
 var shops: Dictionary={5:stock(scene.shop)}
 var wheels: Dictionary={6:wheel_state(scene.fortune,scene.wheel)}
 var caches: Dictionary={}
 var bonuses: Dictionary={}
 var rule_caches: Dictionary={}
 for id in scene.bonus_shops:
  shops[id]=stock(scene.bonus_shops[id])
 for id in scene.bonus_fortunes:
  wheels[id]=wheel_state(scene.bonus_fortunes[id],scene.bonus_wheels[id])
 for id in scene.caches:
  caches[id]=cache_state(scene.caches[id])
 for id in scene.bonus_caches:
  bonuses[id]=cache_state(scene.bonus_caches[id])
 for id in scene.rule_caches:
  rule_caches[id]=cache_state(scene.rule_caches[id])
 var events: Dictionary={}
 for id in scene.world_events:
  events[id]=scene.world_events[id].snapshot()
 return {"exploration":scene.exploration.snapshot() if scene.exploration!=null else {},"events":events,"extra_shops":scene.layout.extra_shops,"extra_wheels":scene.layout.extra_wheels,
 "visited":scene.visited.duplicate(true),"cleared":scene.cleared.duplicate(true),"room":scene.layout.room_at(scene.player.global_position),"position":scene.player.global_position,"yaw":scene.player.rotation.y,"pitch":scene.player.pitch,
 "shops":shops,"wheels":wheels,"caches":caches,"bonus_caches":bonuses,"rule_caches":rule_caches,"extra_cache":cache_state(scene.extra_cache) if is_instance_valid(scene.extra_cache) else {},
 "choice":{"offers":scene.card_choice.offers.duplicate(true),"resolved":scene.card_choice.resolved,"selected":scene.card_choice.selected},
 "services":{"used":scene.services.used.duplicate(true),"selected":scene.services.selected.duplicate(true),"blueprint":scene.services.blueprint,"altar_card":scene.services.altar_card,"altar_curse":scene.services.altar_curse,"transform_seed":scene.services.transform_seed},
 "supply_used":scene.supply_used,"cleanse_index":scene.cleanse_index,"shot_rng":scene.shot_rng.state,"proc_rng":scene.card_events.rng.state,"proc_serial":scene.card_events.serial,"proc_budget":scene.card_events.budget,
 "regen_delay":scene.regen_delay,"regen_clock":scene.regen_clock}
static func valid(d: Variant,root: Dictionary,r: Run) -> bool:
 if not d is Dictionary or not integer(d,"extra_shops",0,2) or not integer(d,"extra_wheels",0,2):
  return false
 var depth: int=root.get("depth",root.sector)
 var layout:=Layout.new(Config.floor_seed(root.seed,depth),d.extra_shops,d.extra_wheels,int(root.get("event_count",0)),int(root.get("geometry_version",1)),root.sector)
 var ids: Array=range(layout.rooms.size())
 if not flag_map(d.get("visited"),ids) or not flag_map(d.get("cleared"),[1,2,3]) or not d.visited.has(0):
  return false
 for id in [1,2,3]:
  if d.visited.has(id)!=d.cleared.has(id):
   return false
 if d.cleared.has(3) and not (d.cleared.has(1) and d.cleared.has(2)):
  return false
 if not integer(d,"room",0,layout.rooms.size()-1) or not d.visited.has(d.room) or d.room in [1,2,3] or (d.room==4 and not d.cleared.has(3)):
  return false
 if typeof(d.get("position"))!=TYPE_VECTOR3 or not d.position.is_finite() or d.position.y< -0.02 or d.position.y>0.25 or layout.room_at(d.position)!=d.room or not number(d,"yaw",-TAU,TAU) or not number(d,"pitch",-1.5,1.5):
  return false
 for field in ["shops","wheels","caches","bonus_caches","extra_cache","choice","services"]:
  if not d.get(field) is Dictionary:
   return false
 var expected_shops: Array=[5]
 var expected_wheels: Array=[6]
 var expected_events: Array=[]
 var explore_id: int=-1
 for id in range(9,layout.rooms.size()):
  if layout.rooms[id].kind=="shop":
   expected_shops.append(id)
  elif layout.rooms[id].kind=="wheel":
   expected_wheels.append(id)
  elif layout.rooms[id].kind=="event":
   expected_events.append(id)
  elif layout.rooms[id].kind=="explore":
   explore_id=id
 if not Exploration.valid(d.get("exploration",{}),explore_id,d.visited,layout.geometry_version>=5):
  return false
 var events: Variant=d.get("events",{})
 if not events is Dictionary or events.size()!=expected_events.size():
  return false
 for i in range(expected_events.size()):
  if not WorldEvent.valid(events.get(expected_events[i]),r,WorldEvent.kind_for(root.seed,depth,i,int(root.get("event_catalog",1)))):
   return false
 if d.shops.size()!=expected_shops.size() or d.wheels.size()!=expected_wheels.size():
  return false
 var pending_count:=0
 for id in expected_shops:
  if not valid_stock(d.shops.get(id),r,depth if id==5 else depth*100+id):
   return false
 for id in expected_wheels:
  if not valid_wheel(d.wheels.get(id),r):
   return false
  if d.wheels[id].pending>=0:
   pending_count+=1
 if pending_count>1 or d.caches.size()!=d.cleared.size():
  return false
 var expected_bonus:=0
 for id in d.cleared:
  if not valid_cache(d.caches.get(id),r,id==3,"%d:%d:main"%[root.sector,id]):
   return false
  if r.location_level>=2 and id!=3:
   expected_bonus+=1
   if not valid_cache(d.bonus_caches.get(id),r,false,"%d:%d:bonus"%[root.sector,id]):
    return false
 if d.bonus_caches.size()!=expected_bonus:
  return false
 var rule_caches: Variant=d.get("rule_caches",{})
 if not rule_caches is Dictionary:
  return false
 var expected_rule:=0
 if root.get("rule_cache_enabled",false):
  for id in d.cleared:
   if id!=3:
    expected_rule+=1
    if not valid_cache(rule_caches.get(id),r,false,"%d:%d:hoarder"%[root.sector,id]):
     return false
 if rule_caches.size()!=expected_rule:
  return false
 if r.location_level>=4:
  if not valid_cache(d.extra_cache,r,false,"%d:8:extra"%root.sector):
   return false
 elif not d.extra_cache.is_empty():
  return false
 var choice: Dictionary=d.choice
 if typeof(choice.get("resolved"))!=TYPE_BOOL or not integer(choice,"selected",-1,2) or (not choice.resolved and choice.selected!=-1) or not choice.get("offers") is Array or choice.offers.size()!=3:
  return false
 for o in choice.offers:
  if not o is Dictionary or not o.get("id") in r.allowed_cards+[""] or not o.get("curse") in Effects.CURSE_IDS+[""] or typeof(o.get("hidden"))!=TYPE_BOOL:
   return false
 var svc: Dictionary=d.services
 if not flag_map(svc.get("used"),Services.IDS) or not svc.get("selected") is Dictionary or not svc.get("blueprint") in r.allowed+[""] or not svc.get("altar_card") in r.allowed_cards+[""] or not svc.get("altar_curse") in Effects.CURSE_IDS+[""] or typeof(svc.get("transform_seed"))!=TYPE_INT:
  return false
 for id in svc.selected:
  if not id in Services.IDS or not integer(svc.selected,id,0,1000000):
   return false
 return typeof(d.get("supply_used"))==TYPE_BOOL and integer(d,"cleanse_index",0,1000000) and typeof(d.get("shot_rng"))==TYPE_INT and typeof(d.get("proc_rng"))==TYPE_INT and integer(d,"proc_serial",0,1000000000) and integer(d,"proc_budget",0,8) and number(d,"regen_delay",0,5) and number(d,"regen_clock",0,1)
static func restore(scene: Node,d: Dictionary) -> void:
 for id in scene.world_events:
  scene.world_events[id].restore(d.events[id])
  scene.refresh_event(id)
 if scene.exploration!=null:
  scene.exploration.restore(d.exploration)
  scene.refresh_exploration()
 scene.visited=d.visited.duplicate(true)
 scene.cleared=d.cleared.duplicate(true)
 scene.current_room=d.room
 for id in scene.cleared:
  scene.remaining-=int(scene.room_enemies[id])
  scene.room_enemies[id]=0
  scene.spawn_cache(id,scene.floor_depth())
  restore_cache(scene.caches[id],d.caches[id])
  if scene.bonus_caches.has(id):
   restore_cache(scene.bonus_caches[id],d.bonus_caches[id])
  if scene.rule_caches.has(id):
   restore_cache(scene.rule_caches[id],d.rule_caches[id])
 if scene.cleared.has(1) and scene.cleared.has(2):
  scene.boss_gate.position+=Vector3.UP*4.0
 if scene.cleared.has(3) and is_instance_valid(scene.exit_gate):
  scene.exit_gate.position+=Vector3.UP*4.0
 restore_stock(scene.shop,d.shops[5])
 for id in scene.bonus_shops:
  restore_stock(scene.bonus_shops[id],d.shops[id])
 restore_wheel(scene.fortune,scene.wheel,d.wheels[6])
 for id in scene.bonus_fortunes:
  restore_wheel(scene.bonus_fortunes[id],scene.bonus_wheels[id],d.wheels[id])
 if is_instance_valid(scene.extra_cache):
  restore_cache(scene.extra_cache,d.extra_cache)
 scene.card_choice.offers.assign(d.choice.offers)
 scene.card_choice.resolved=d.choice.resolved
 scene.card_choice.selected=d.choice.selected
 scene.services.used=d.services.used.duplicate(true)
 scene.services.selected=d.services.selected.duplicate(true)
 scene.services.blueprint=d.services.blueprint
 scene.services.altar_card=d.services.altar_card
 scene.services.altar_curse=d.services.altar_curse
 scene.services.transform_seed=d.services.transform_seed
 for id in scene.services.used:
  scene.mark_service_used(id)
 scene.supply_used=d.supply_used
 scene.cleanse_index=d.cleanse_index
 scene.shot_rng.state=d.shot_rng
 scene.card_events.rng.state=d.proc_rng
 scene.card_events.serial=d.proc_serial
 scene.card_events.budget=d.proc_budget
 scene.regen_delay=d.regen_delay
 scene.regen_clock=d.regen_clock
 scene.player.position=d.position
 scene.player.rotation.y=d.yaw
 scene.player.pitch=d.pitch
 scene.player.camera.rotation.x=d.pitch
 scene.player.velocity=Vector3.ZERO
