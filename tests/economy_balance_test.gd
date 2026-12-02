extends SceneTree
const Economy=preload("res://src/economy_rules.gd")
const Effects=preload("res://src/effects.gd")
const Run=preload("res://src/run_state.gd")
const Shop=preload("res://src/shop.gd")
const Services=preload("res://src/service_station.gd")
const Choice=preload("res://src/card_choice.gd")
const Fortune=preload("res://src/fortune.gd")
const Catalog=preload("res://src/card_catalog.gd")
const Classes=preload("res://src/classes.gd")
const Stats=preload("res://src/combat_stats.gd")
const Config=preload("res://src/run_config.gd")
const Encounters=preload("res://src/encounters.gd")
const Loot=preload("res://src/cache_loot.gd")
const Cache=preload("res://src/reward_cache.gd")
const Progression=preload("res://src/progression.gd")
const Challenges=preload("res://src/challenges.gd")
const WorldEvent=preload("res://src/world_event.gd")
const Exploration=preload("res://src/exploration.gd")
var failures:=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
# Claim a real cache domain object, then prove it cannot settle twice.
func claim_cache_once(state: Run,loot: Dictionary,id: String) -> Dictionary:
 var cache:=Cache.new()
 cache.configure(loot,id)
 var result: Dictionary=cache.claim(state)
 check(not result.is_empty(),"Cache claim resolves: "+id)
 var settled:=state.credits
 check(cache.claim(state).is_empty() and state.credits==settled,"Cache cannot be claimed twice: "+id)
 cache.free()
 return result

func cache_economy_tests() -> void:
 check(Economy.CACHE_REGULAR_CREDITS==40 and Economy.CACHE_BOSS_CREDITS==80,"Cache CR rewards are centralized")
 check(Economy.CACHE_CARD_FALLBACK_CREDITS==25 and Economy.CACHE_BLUEPRINT_FALLBACK_CREDITS==40,"Cache fallback CR is centralized")
 check(Economy.CACHE_REGULAR_HEAL==15 and Economy.CACHE_REGULAR_AMMO==24 and Economy.CACHE_BOSS_HEAL==30 and Economy.CACHE_BOSS_AMMO==48,"Cache supply rewards are centralized")
 check(Economy.CACHE_TRAP_DAMAGE==12 and Economy.CACHE_HIDDEN_CHANCE==0.45,"Cache risk and concealment rules are centralized")
 check(Economy.SUPPLY_CACHE_HEAL==30 and Economy.SUPPLY_CACHE_AMMO==36,"Free per-sector supply cache reward is centralized")
 check(Economy.CACHE_LOOT_BASE_WEIGHTS.size()==Loot.KINDS.size(),"Cache weights match supported reward kinds")
 for luck in [-75,0,100,200]:
  var weights:=Loot.weights(luck,true,false)
  var total:=0.0
  for weight in weights: total+=weight
  check(weights.size()==5 and total>0.0 and weights[0]>0.0 and weights[1]>0.0,"Regular cache weights remain valid")
  var boss_weights:=Loot.weights(luck,true,true)
  check(boss_weights[4]==0.0 and boss_weights[3]>0.0,"Boss cache cannot roll a trap")
  check(Loot.weights(luck,false,false)[3]==0.0,"No blueprint weight without a replacement weapon")
 check(Loot.weights(-75,true,false)[4]>Loot.weights(0,true,false)[4],"Negative luck increases trap weight")
 check(Loot.weights(200,true,false)[2]>Loot.weights(0,true,false)[2],"Positive luck increases card weight")
 var generator_state:=Run.new()
 generator_state.allowed=["p9","compact_smg"]
 generator_state.allowed_cards=Catalog.STARTER.duplicate()
 var regular_counts: Dictionary={}
 var boss_counts: Dictionary={}
 var hidden_count:=0
 for seed_value in range(2000):
  var regular:=Loot.generate(generator_state,seed_value,false)
  var regular_again:=Loot.generate(generator_state,seed_value,false)
  check(regular==regular_again,"Regular cache reward is fixed at spawn")
  check(regular.reward in Loot.KINDS,"Regular cache reward kind is supported")
  regular_counts[regular.reward]=int(regular_counts.get(regular.reward,0))+1
  if regular.hidden: hidden_count+=1
  var boss:=Loot.generate(generator_state,seed_value,true)
  check(boss.reward in Loot.KINDS and boss.reward!="trap" and not boss.hidden,"Boss cache excludes traps and hidden rolls")
  boss_counts[boss.reward]=int(boss_counts.get(boss.reward,0))+1
 check(regular_counts.size()==5 and boss_counts.size()==4,"Seed sweep reaches every supported cache reward")
 check(hidden_count>0 and hidden_count<2000,"Hidden cache probability is bounded")
 generator_state.cards["magnifier"]=1
 check(not Loot.generate(generator_state,42,false).hidden,"Magnifier reveals cache at generation")
 # Verify every actual claim branch and its exact CR delta / non-currency payload.
 var state:=Run.new()
 state.credits=0
 var result:=claim_cache_once(state,{"reward":"credits","card_id":"","blueprint_id":"","hidden":false,"boss":false},"unit:regular-credits")
 check(state.credits==Economy.CACHE_REGULAR_CREDITS and result.text=="+40 CR","Regular credit cache pays exact CR")
 result=claim_cache_once(state,{"reward":"credits","card_id":"","blueprint_id":"","hidden":false,"boss":true},"unit:boss-credits")
 check(state.credits==Economy.CACHE_REGULAR_CREDITS+Economy.CACHE_BOSS_CREDITS and result.text=="+80 CR","Boss credit cache pays exact CR")
 var card_state:=Run.new()
 card_state.allowed_cards=Catalog.DATA.keys()
 result=claim_cache_once(card_state,{"reward":"card","card_id":"damage","blueprint_id":"","hidden":false,"boss":false},"unit:card")
 check(card_state.cards.get("damage",0)==1 and card_state.credits==0 and result.text.begins_with("Card:"),"Card cache grants a card without CR inflation")
 var fallback_card:=Run.new()
 fallback_card.allowed_cards=Catalog.DATA.keys()
 fallback_card.cards["damage"]=int(Catalog.DATA["damage"][4])
 result=claim_cache_once(fallback_card,{"reward":"card","card_id":"damage","blueprint_id":"","hidden":false,"boss":false},"unit:card-fallback")
 check(fallback_card.credits==Economy.CACHE_CARD_FALLBACK_CREDITS and result.text.contains("25 CR"),"Unavailable card converts to bounded CR fallback")
 var blueprint_state:=Run.new()
 blueprint_state.allowed=["p9","compact_smg"]
 result=claim_cache_once(blueprint_state,{"reward":"blueprint","card_id":"","blueprint_id":"compact_smg","hidden":false,"boss":false},"unit:blueprint")
 check(blueprint_state.weapon=="compact_smg" and blueprint_state.credits==0 and result.weapon,"Blueprint cache replaces weapon once without paying CR")
 var fallback_blueprint:=Run.new()
 result=claim_cache_once(fallback_blueprint,{"reward":"blueprint","card_id":"","blueprint_id":"","hidden":false,"boss":false},"unit:blueprint-fallback")
 check(fallback_blueprint.credits==Economy.CACHE_BLUEPRINT_FALLBACK_CREDITS and result.text.contains("40 CR"),"Unavailable blueprint converts to bounded CR fallback")
 var supply_state:=Run.new()
 result=claim_cache_once(supply_state,{"reward":"ammo","card_id":"","blueprint_id":"","hidden":false,"boss":false},"unit:supply")
 check(result.heal==Economy.CACHE_REGULAR_HEAL and result.ammo==Economy.CACHE_REGULAR_AMMO and supply_state.credits==0,"Regular cache gives supplies, not CR")
 result=claim_cache_once(supply_state,{"reward":"ammo","card_id":"","blueprint_id":"","hidden":false,"boss":true},"unit:boss-supply")
 check(result.heal==Economy.CACHE_BOSS_HEAL and result.ammo==Economy.CACHE_BOSS_AMMO and supply_state.credits==0,"Boss cache gives larger supplies, not CR")
 result=claim_cache_once(supply_state,{"reward":"trap","card_id":"","blueprint_id":"","hidden":false,"boss":false},"unit:trap")
 check(result.damage==Economy.CACHE_TRAP_DAMAGE and supply_state.credits==0,"Trap cache is damage only, never CR")
 var declined:=Cache.new()
 declined.configure({"reward":"credits","card_id":"","blueprint_id":"","hidden":false,"boss":false},"unit:declined")
 check(declined.decline() and declined.claim(supply_state).is_empty() and supply_state.credits==0,"Declined cache cannot pay")
 declined.free()

func trial_event_economy_tests() -> void:
 check(Economy.EVENT_REACTOR_CREDITS==80 and Economy.EVENT_POWER_CREDITS==70 and Economy.EVENT_TREASURE_CREDITS==65,"Reactor, power and treasury payouts are centralized")
 check(Economy.EVENT_HAZARD_CREDITS==100 and Economy.EVENT_DEFENSE_CREDITS==100 and Economy.EVENT_HUNT_CREDITS==110,"Hazard, defense and hunt payouts are centralized")
 check(Economy.EVENT_ANOMALY_PATH_CREDITS==90 and Economy.EVENT_TIME_TRIAL_CREDITS==80 and Economy.EVENT_UNKNOWN_CACHE_CREDITS==75,"Route, timed and unknown-cache payouts are centralized")
 # Reactor and power events pay once only after their successful condition.
 var state:=Run.new()
 var reactor:=WorldEvent.new("reactor",state,1)
 reactor.interact(state)
 var result:=reactor.tick(state,5.1,true,true)
 check(result.get("credits",0)==Economy.EVENT_REACTOR_CREDITS and state.credits==Economy.EVENT_REACTOR_CREDITS,"Reactor completion pays exact CR")
 check(reactor.tick(state,5.1,true,true).is_empty() and state.credits==Economy.EVENT_REACTOR_CREDITS,"Reactor cannot pay twice")
 state=Run.new()
 var power:=WorldEvent.new("power",state,2)
 power.selection=power.target
 result=power.interact(state)
 check(result.get("credits",0)==Economy.EVENT_POWER_CREDITS and state.credits==Economy.EVENT_POWER_CREDITS,"Correct power route pays exact CR")
 check(power.interact(state).is_empty() and state.credits==Economy.EVENT_POWER_CREDITS,"Power route cannot pay twice")
 state=Run.new()
 var wrong_power:=WorldEvent.new("power",state,3)
 wrong_power.selection=(wrong_power.target+1)%3
 result=wrong_power.interact(state)
 check(result.get("credits",0)==0 and state.credits==0 and wrong_power.state=="failed","Wrong power route gives no CR")
 # Treasury's two choices are mutually exclusive: currency OR supplies.
 state=Run.new()
 var treasury:=WorldEvent.new("treasure",state,4)
 treasury.selection=0
 result=treasury.interact(state)
 check(result.get("credits",0)==Economy.EVENT_TREASURE_CREDITS and state.credits==Economy.EVENT_TREASURE_CREDITS,"Treasury credit choice pays once")
 state=Run.new()
 treasury=WorldEvent.new("treasure",state,5)
 treasury.selection=1
 result=treasury.interact(state)
 check(result.get("credits",0)==0 and result.get("ammo",0)==Economy.EVENT_TREASURE_AMMO and result.get("heal",0)==Economy.EVENT_TREASURE_HEAL and state.credits==0,"Treasury supply choice does not mint CR")
 state=Run.new()
 treasury=WorldEvent.new("treasure",state,6)
 treasury.selection=2
 result=treasury.interact(state)
 check(result.get("credits",0)==0 and state.credits==0 and treasury.state=="declined","Declined treasury gives no reward")
 # Salvage is a debit for supplies; hazard is a bounded risk-for-CR trade.
 state=Run.new()
 state.credits=100
 var salvage:=WorldEvent.new("salvage",state,7)
 var salvage_cost:=Effects.price(state,Economy.EVENT_SALVAGE_COST)
 result=salvage.interact(state)
 check(result.get("credits",0)==-salvage_cost and result.get("ammo",0)==Economy.EVENT_SALVAGE_AMMO and result.get("heal",0)==Economy.EVENT_SALVAGE_HEAL and state.credits==100-salvage_cost,"Salvage charges exact CR for supplies")
 check(salvage.interact(state).is_empty() and state.credits==100-salvage_cost,"Salvage cannot be repeated")
 state=Run.new()
 salvage=WorldEvent.new("salvage",state,8)
 check(salvage.interact(state).is_empty() and state.credits==0 and salvage.state=="idle","Unaffordable salvage has no side effects")
 state=Run.new()
 var hazard:=WorldEvent.new("hazard",state,9)
 result=hazard.interact(state)
 check(result.get("credits",0)==Economy.EVENT_HAZARD_CREDITS and result.get("damage",0)==Economy.EVENT_HAZARD_DAMAGE and state.credits==Economy.EVENT_HAZARD_CREDITS,"Hazard reward and damage are exact")
 check(hazard.interact(state).is_empty() and state.credits==Economy.EVENT_HAZARD_CREDITS,"Hazard cannot pay twice")
 # Timed trial events resolve only when their objective is actually complete.
 for kind in ["defense","hunt"]:
  state=Run.new()
  var trial:=WorldEvent.new(kind,state,10)
  trial.interact(state)
  result=trial.tick(state,0.01,true,true,-1,0,0)
  var expected:=Economy.EVENT_DEFENSE_CREDITS if kind=="defense" else Economy.EVENT_HUNT_CREDITS
  check(result.get("credits",0)==expected and state.credits==expected,"Successful %s trial pays exact CR"%kind)
  check(trial.tick(state,1.0,true,true,-1,0,0).is_empty() and state.credits==expected,"Successful %s trial cannot pay twice"%kind)
 state=Run.new()
 var failed_defense:=WorldEvent.new("defense",state,11)
 failed_defense.interact(state)
 failed_defense.integrity=1.0
 result=failed_defense.tick(state,1.0,true,true,-1,2,1)
 check(result.get("credits",0)==0 and state.credits==0 and failed_defense.state=="failed","Failed defense pays no CR")
 state=Run.new()
 var route:=WorldEvent.new("anomaly_path",state,12)
 route.interact(state)
 var markers:=route.route()
 route.tick(state,0.1,true,true,markers[0])
 route.tick(state,0.1,true,true,markers[1])
 result=route.tick(state,0.1,true,true,markers[2])
 check(result.get("credits",0)==Economy.EVENT_ANOMALY_PATH_CREDITS and state.credits==Economy.EVENT_ANOMALY_PATH_CREDITS,"Anomaly route completion pays exact CR")
 state=Run.new()
 var timed:=WorldEvent.new("time_trial",state,13)
 timed.interact(state)
 timed.tick(state,0.1,true,true,0)
 result=timed.tick(state,0.1,true,true,-1)
 check(result.get("credits",0)==Economy.EVENT_TIME_TRIAL_CREDITS and state.credits==Economy.EVENT_TIME_TRIAL_CREDITS,"Timed route completion pays exact CR")
 # Unknown cache has three deterministic outcomes, and only its currency outcome pays CR.
 for target in range(3):
  state=Run.new()
  var unknown:=WorldEvent.new("unknown_cache",state,20+target)
  unknown.target=target
  result=unknown.interact(state)
  if target==0:
   check(result.get("credits",0)==Economy.EVENT_UNKNOWN_CACHE_CREDITS and state.credits==Economy.EVENT_UNKNOWN_CACHE_CREDITS,"Unknown cache currency outcome")
  elif target==1:
   check(result.get("credits",0)==0 and result.get("ammo",0)==Economy.EVENT_UNKNOWN_CACHE_AMMO and result.get("heal",0)==Economy.EVENT_UNKNOWN_CACHE_HEAL and state.credits==0,"Unknown cache supply outcome")
  else:
   check(result.get("credits",0)==0 and result.get("damage",0)==Economy.EVENT_UNKNOWN_CACHE_DAMAGE and state.credits==0,"Unknown cache trap outcome")
  check(unknown.interact(state).is_empty(),"Unknown cache resolves once")

func exploration_reward_tests() -> void:
 check(Economy.EXPLORATION_VAULT_CREDITS==70 and Economy.EXPLORATION_VAULT_AMMO==24,"Vault reserve reward is centralized")
 check(Economy.EXPLORATION_SECRET_CREDITS==45 and Economy.EXPLORATION_SECRET_AMMO==18,"Secret reserve reward is centralized")
 var vault:=Exploration.new(4,true)
 check(not vault.claim(),"Vault cannot pay before key")
 vault.key_taken=true
 check(vault.claim() and not vault.claim(),"Vault reward state is one-time")
 var secret:=Exploration.new(4,true)
 check(not secret.claim_secret(),"Secret cannot pay before discovery")
 check(secret.reveal_secret() and secret.claim_secret() and not secret.claim_secret(),"Secret reserve state is one-time")

func secondary_cr_source_tests() -> void:
 check(Economy.RECYCLER_DECLINE_CREDITS_PER_COPY==20 and Economy.RECYCLE_REFUND_FACTOR==0.5,"Recycler and recycle refund values are centralized")
 check(Catalog.describe("recycler").contains("+20 CR"),"Recycler card text uses centralized CR value")
 check(Catalog.describe("purifier").contains("+15 CR"),"Purifier card text uses centralized CR value")
 check(Catalog.describe("investor").contains("+20%") and Catalog.describe("contract").contains("-10%"),"Investor and Contract labels use shared modifiers")
 check(Effects.curse_description("inflation").contains("+30%"),"Inflation text uses centralized price modifier")
 check(Effects.curse_description("leaky_pocket").contains("2 CR"),"Leaky Pocket text uses centralized penalty")
 check(Fortune.outcome_name(2)=="80 CR" and Fortune.outcome_name(5)=="200 CR","Fortune CR labels use centralized rewards")
 check(Economy.LEAKY_POCKET_LOSS_PER_MISS==2,"Missed-shot CR penalty is centralized")
 for copies in range(21):
  check(Economy.missed_shot_penalty(copies)==2*copies,"Leaky pocket penalty scales per copy")
 check(Economy.missed_shot_penalty(99)==40,"Leaky pocket penalty respects curse cap")
 var recycler_state:=Run.new()
 recycler_state.cards={"recycler":3}
 var group:=Choice.new(recycler_state,9001)
 var declined:=group.decline()
 check(recycler_state.credits==3*Economy.RECYCLER_DECLINE_CREDITS_PER_COPY and declined.text.contains("60 CR"),"Declining card group pays Recycler copies exactly")
 check(group.decline().is_empty() and recycler_state.credits==60,"Recycler decline reward cannot repeat")
 var recycle_state:=Run.new()
 recycle_state.allowed_cards=Catalog.DATA.keys()
 recycle_state.cards={"damage":1}
 var recycle_group:=Choice.new(recycle_state,9002)
 var station:=Services.new(recycle_state,recycle_group,9003)
 var expected_refund:=floori(float(Catalog.DATA["damage"][2])*Economy.RECYCLE_REFUND_FACTOR)
 var recycled:=station.transact("recycle",50,100,0,25,0,2)
 check(not recycled.is_empty() and recycle_state.credits==expected_refund and not recycle_state.cards.has("damage"),"Recycler station refunds the centralized fraction once")
 check(station.transact("recycle",50,100,0,25,0,2).is_empty() and recycle_state.credits==expected_refund,"Recycling cannot be repeated in one sector")
 check(expected_refund<=int(Catalog.DATA["damage"][2]),"Recycling cannot refund more than the card's base price")

func challenge_reward_tests() -> void:
 var profile:=Progression.new()
 var run:=Run.new()
 run.credits=321
 profile.merge_challenges({"airborne":10000})
 check(profile.challenge_progress["airborne"]==int(Challenges.DATA["airborne"][1]),"Challenge progress is capped at target")
 var xp_before:=profile.xp
 check(profile.claim_challenge("airborne"),"Completed challenge can be claimed")
 check(profile.xp==xp_before+int(Challenges.DATA["airborne"][2]) and run.credits==321,"Challenge claim awards permanent XP, not run CR")
 check(not profile.claim_challenge("airborne") and profile.xp==xp_before+int(Challenges.DATA["airborne"][2]) and run.credits==321,"Challenge reward cannot be claimed twice")
 profile.merge_challenges({"secret_phantom":3})
 check(profile.claim_challenge("secret_phantom"),"Secret challenge can be claimed")
 check("phantom" in Challenges.effective_classes([],profile.challenge_claims) and run.credits==321,"Secret challenge unlocks class without injecting run CR")
 check(not profile.claim_challenge("unknown_challenge"),"Unknown challenge cannot mint progression rewards")

# Paired three-sector budgets. Baseline uses only ordinary room/boss loot;
# expanded additionally models Location bonus caches and a Hoarder acquired
# after sector one, plus one successful optional trial per sector.
func cashflow_matrix() -> void:
 var cases:=0
 for seed_value in [0,1,2,3,42,123,314159,4294967295]:
  for class_id in Classes.IDS:
   for difficulty in Config.IDS:
    for profile_id in ["baseline","expanded"]:
     var location_level: int=0 if profile_id=="baseline" else 3
     var pair: Dictionary={}
     for investor_enabled in [false,true]:
      var state:=Run.new()
      state.credits=Economy.STARTING_CREDITS
      state.location_level=location_level
      state.allowed=["p9","compact_smg","basic_shotgun","light_carbine","heavy_pistol","stable_smg","pump_shotgun","light_rifle","rapid_smg","auto_shotgun","machinegun","dmr","assault_rifle","sniper","heavy_machinegun","pulse"]
      state.allowed_cards=Catalog.STARTER.duplicate()
      state.cards={}
      if investor_enabled: state.cards["investor"]=1
      if difficulty=="anomaly": Effects.add_curse(state,Config.starting_curse(seed_value))
      var income:=0
      var expenses:=0
      var skipped_purchases:=0
      var expected_investor_bonus:=0
      var fortune_wheel:=Fortune.new(state,seed_value+55000)
      for sector in range(1,4):
       var sector_seed: int=seed_value+(sector-1)*100003
       # Hoarder is acquired after the first sector and only affects later layouts.
       if profile_id=="expanded" and sector==2:
        state.cards["hoarder"]=1
       for room in [1,2]:
        var roster:=Encounters.roster(sector,room,difficulty)
        for index in range(roster.size()):
         var elite:=not Encounters.elite(sector,room,index,sector_seed,difficulty).is_empty()
         var base_reward:=Economy.kill_reward(elite)
         var payout:=Effects.kill_credits(state,base_reward)
         if investor_enabled: expected_investor_bonus+=payout-base_reward
         income+=payout
         state.credits+=payout
        income+=Economy.room_reward()
        state.credits+=Economy.room_reward()
        var main_cache_delta:=state.credits
        claim_cache_once(state,Loot.generate(state,sector_seed+room*9109,false),"%s:%d:%d:main"%[profile_id,sector,room])
        income+=state.credits-main_cache_delta
        if location_level>=2:
         var bonus_delta:=state.credits
         claim_cache_once(state,{"reward":"credits","card_id":"","blueprint_id":"","hidden":false,"boss":false},"%s:%d:%d:location"%[profile_id,sector,room])
         income+=state.credits-bonus_delta
        if profile_id=="expanded" and sector>=2:
         var hoarder_delta:=state.credits
         claim_cache_once(state,Loot.generate(state,sector_seed+room*9109+19937,false),"%s:%d:%d:hoarder"%[profile_id,sector,room])
         income+=state.credits-hoarder_delta
       var boss_base:=Economy.kill_reward()
       var boss_kill:=Effects.kill_credits(state,boss_base)
       if investor_enabled: expected_investor_bonus+=boss_kill-boss_base
       var boss_income:=boss_kill+Economy.room_reward(true)
       var helper_count: int=[1,2,0][sector-1]
       for helper in range(helper_count):
        var helper_base:=Economy.kill_reward(false,true)
        var helper_payout:=Effects.kill_credits(state,helper_base)
        if investor_enabled: expected_investor_bonus+=helper_payout-helper_base
        boss_income+=helper_payout
       income+=boss_income
       state.credits+=boss_income
       var boss_cache_delta:=state.credits
       claim_cache_once(state,Loot.generate(state,sector_seed+3*9109,true),"%s:%d:3:boss"%[profile_id,sector])
       income+=state.credits-boss_cache_delta
       if profile_id=="expanded":
        var trial_event:=WorldEvent.new("defense",state,sector_seed+7001)
        trial_event.interact(state)
        var trial_result:=trial_event.tick(state,0.01,true,true,-1,0,0)
        check(trial_result.get("credits",0)==Economy.EVENT_DEFENSE_CREDITS,"Expanded profile trial reward is real CR")
        income+=int(trial_result.get("credits",0))
        var after_trial:=state.credits
        check(trial_event.tick(state,1.0,true,true,-1,0,0).is_empty() and state.credits==after_trial,"Expanded profile trial reward cannot repeat")
        # One Fortune spin per sector is included as an optional CR sink/reward.
        var fortune_cost:=fortune_wheel.cost()
        var fortune_before:=state.credits
        if fortune_wheel.start():
         expenses+=fortune_cost
         var fortune_after_debit:=state.credits
         var fortune_result:=fortune_wheel.tick(Fortune.DURATION+0.01)
         check(not fortune_result.is_empty() and fortune_wheel.pending==-1,"Expanded Fortune spin settles once")
         var fortune_reward_delta:=state.credits-fortune_after_debit
         income+=maxi(0,fortune_reward_delta)
        else:
         skipped_purchases+=1
         check(state.credits<fortune_cost and fortune_wheel.pending==-1 and state.credits==fortune_before,"Unaffordable Fortune spin has no side effects")
       var stats:=Stats.snapshot(class_id,state)
       var station:=Services.new(state,Choice.new(state,sector_seed),sector_seed+809)
       var settled:=state.credits
       var ammo_cost:=station.cost("ammo")
       var ammo_result:=station.transact("ammo",1,int(stats.max_hp),0,int(stats.max_armor),0,2)
       if ammo_result.get("ammo",0)==Economy.AMMO_RESTOCK_AMOUNT:
        expenses+=ammo_cost
        settled=state.credits
        check(station.transact("ammo",1,int(stats.max_hp),0,int(stats.max_armor),0,2).is_empty() and state.credits==settled,"No repeated ammo refill")
       else:
        skipped_purchases+=1
        check(state.credits<ammo_cost and not station.used.has("ammo") and state.credits==settled,"Unaffordable ammo refill has no side effects")
       var grenade_cost:=station.cost("grenades")
       var grenade_before:=state.credits
       var grenade_result:=station.transact("grenades",1,int(stats.max_hp),0,int(stats.max_armor),0,2)
       if grenade_result.get("grenades",0)==Economy.GRENADE_AMOUNT:
        expenses+=grenade_cost
        settled=state.credits
        check(station.transact("grenades",1,int(stats.max_hp),0,int(stats.max_armor),0,2).is_empty() and state.credits==settled,"No repeated grenade refill")
       else:
        skipped_purchases+=1
        check(state.credits<grenade_cost and not station.used.has("grenades") and state.credits==grenade_before,"Unaffordable grenade refill has no side effects")
       if int(stats.max_armor)>0:
        var armor_cost:=station.cost("armor")
        var armor_before:=state.credits
        var armor_result:=station.transact("armor",1,int(stats.max_hp),0,int(stats.max_armor),0,2)
        if armor_result.get("armor",0)==Economy.ARMOR_AMOUNT:
         expenses+=armor_cost
         settled=state.credits
         check(station.transact("armor",1,int(stats.max_hp),0,int(stats.max_armor),0,2).is_empty() and state.credits==settled,"No repeated armor refill")
        else:
         skipped_purchases+=1
         check(state.credits<armor_cost and not station.used.has("armor") and state.credits==armor_before,"Unaffordable armor refill has no side effects")
       var shop:=Shop.new(state,sector_seed,sector)
       if profile_id=="expanded":
        var reroll_cost:=shop.reroll_cost()
        var reroll_before:=state.credits
        if shop.reroll():
         expenses+=reroll_cost
        else:
         skipped_purchases+=1
         check(state.credits<reroll_cost and shop.revision==0 and state.credits==reroll_before,"Unaffordable shop reroll has no side effects")
       # Attempt one researched blueprint and one card per sector; expanded also attempts the second pair.
       check(shop.offers[0].kind=="weapon" and shop.offers[2].kind=="card","Active shop policy has a weapon and card offer")
       var weapon_cost:=Effects.price(state,int(shop.offers[0].price))
       var weapon_before:=state.credits
       if shop.buy(0,shop.revision):
        expenses+=weapon_cost
        settled=state.credits
        check(not shop.buy(0,shop.revision) and state.credits==settled,"No repeated weapon purchase")
       else:
        skipped_purchases+=1
        check(state.credits<weapon_cost and not shop.offers[0].sold and state.credits==weapon_before,"Unaffordable weapon offer has no side effects")
       var card_cost:=Effects.price(state,int(shop.offers[2].price))
       var card_before:=state.credits
       if shop.buy(2,shop.revision):
        expenses+=card_cost
        settled=state.credits
        check(not shop.buy(2,shop.revision) and state.credits==settled,"No repeated card purchase")
       else:
        skipped_purchases+=1
        check(state.credits<card_cost and not shop.offers[2].sold and state.credits==card_before,"Unaffordable card offer has no side effects")
       # Stress the expanded economy by attempting the second weapon and card offers too.
       if profile_id=="expanded":
        check(shop.offers[1].kind=="weapon" and shop.offers[3].kind=="card","Expanded shop has second weapon and card offers")
        var second_weapon_cost:=Effects.price(state,int(shop.offers[1].price))
        var second_weapon_before:=state.credits
        if shop.buy(1,shop.revision):
         expenses+=second_weapon_cost
         settled=state.credits
         check(not shop.buy(1,shop.revision) and state.credits==settled,"No repeated second weapon purchase")
        else:
         skipped_purchases+=1
         check(state.credits<second_weapon_cost and not shop.offers[1].sold and state.credits==second_weapon_before,"Unaffordable second weapon has no side effects")
        var second_card_cost:=Effects.price(state,int(shop.offers[3].price))
        var second_card_before:=state.credits
        if shop.buy(3,shop.revision):
         expenses+=second_card_cost
         settled=state.credits
         check(not shop.buy(3,shop.revision) and state.credits==settled,"No repeated second card purchase")
        else:
         skipped_purchases+=1
         check(state.credits<second_card_cost and not shop.offers[3].sold and state.credits==second_card_before,"Unaffordable second card has no side effects")
       if location_level>=1:
        var bundle_cost:=Effects.price(state,Economy.SHOP_SUPPLY_BUNDLE_CREDITS)
        var bundle_before:=state.credits
        check(shop.offers[4].kind=="bundle","Expanded shop exposes the supply bundle")
        if shop.buy(4,shop.revision):
         expenses+=bundle_cost
         settled=state.credits
         check(not shop.buy(4,shop.revision) and state.credits==settled,"No repeated bundle refill")
        else:
         skipped_purchases+=1
         check(state.credits<bundle_cost and not shop.offers[4].sold and state.credits==bundle_before,"Unaffordable bundle has no side effects")
       var medical_index:=shop.offers.size()-1
       var medical_cost:=Effects.price(state,Economy.SHOP_MEDICAL_CREDITS)
       var medical_before:=state.credits
       if shop.buy(medical_index,shop.revision,{"hp":1,"max_hp":int(stats.max_hp)}):
        expenses+=medical_cost
        settled=state.credits
        check(not shop.buy(medical_index,shop.revision,{"hp":1,"max_hp":int(stats.max_hp)}) and state.credits==settled,"No repeated medical refill")
       else:
        skipped_purchases+=1
        check(state.credits<medical_cost and not shop.offers[medical_index].sold and state.credits==medical_before,"Unaffordable medical purchase has no side effects")
       check(state.credits==Economy.STARTING_CREDITS+income-expenses and state.credits>=0,"Cashflow reconciles seed=%d class=%s difficulty=%s profile=%s investor=%s sector=%d"%[seed_value,class_id,difficulty,profile_id,str(investor_enabled),sector])
      pair[investor_enabled]={
       "income":income,
       "expenses":expenses,
       "closing":state.credits,
       "skipped":skipped_purchases,
       "investor_bonus":expected_investor_bonus
      }
     var plain: Dictionary=pair[false]
     var investor: Dictionary=pair[true]
     check(investor.income-plain.income==investor.investor_bonus,"Investor affects only eligible kill payouts")
     check(investor.expenses>=plain.expenses and investor.skipped<=plain.skipped,"Investor can only unlock equal or more purchases")
     check(investor.closing-plain.closing==investor.investor_bonus-(investor.expenses-plain.expenses),"Paired balance delta reconciles Investor income and additional purchases")
     cases+=1
     print("Economy pair: seed=",seed_value," class=",class_id," difficulty=",difficulty," profile=",profile_id," plain=",plain.closing," investor=",investor.closing," kill bonus=",investor.investor_bonus," skipped=",plain.skipped," income=",plain.income," spend=",plain.expenses)
 check(cases==288,"All 288 seed/class/difficulty/profile pairs include Investor and no-Investor builds")
func _initialize() -> void:
 check(Economy.REGULAR_KILL_CREDITS>=4 and Economy.REGULAR_KILL_CREDITS<=8,"GDD ordinary kill target")
 check(Economy.ELITE_KILL_CREDITS>=20 and Economy.ELITE_KILL_CREDITS<=35,"GDD elite kill target")
 check(Economy.NORMAL_ROOM_CLEAR_CREDITS>=10 and Economy.NORMAL_ROOM_CLEAR_CREDITS<=20,"GDD normal room target")
 check(Economy.BOSS_ROOM_CLEAR_CREDITS==100,"GDD boss reward target")
 check(Economy.AMMO_RESTOCK_CREDITS==15 and Economy.HEAL_CREDITS==30 and Economy.HEAL_AMOUNT==25,"GDD supply prices")
 check(Economy.SHOP_BLUEPRINT_CREDITS==80 and Economy.SHOP_SUPPLY_BUNDLE_CREDITS==45 and Economy.SHOP_MEDICAL_CREDITS==30,"Shop price catalog")
 check(Economy.SERVICE_BASE.size()==Services.IDS.size(),"One price per service")
 check(Economy.ECONOMY_RESEARCH_COSTS==[50,100,150] and Economy.LOCATION_RESEARCH_COSTS==[50,75,100,125,150,175],"Meta progression prices are centralized")
 check(Economy.FORTUNE_SMALL_CREDITS==80 and Economy.FORTUNE_JACKPOT_CREDITS==200 and Economy.FORTUNE_HEAL_AMOUNT==25 and Economy.CARD_VOUCHER_CREDITS==25,"Fortune and card-voucher rewards are centralized")
 check(Economy.BUNDLE_HEAL_AMOUNT==20 and Economy.BUNDLE_AMMO_AMOUNT==24 and Economy.FORTUNE_DURATION==3.5,"Bundle and roulette timing values are centralized")
 check(Economy.FORTUNE_WEIGHTS==[12.0,18.0,20.0,15.0,20.0,2.0,5.0,8.0] and Economy.FORTUNE_SENSITIVITY.size()==8,"Fortune odds are centralized")
 for id in Services.IDS:
  check(Economy.service_base_cost(id)==Services.BASE[Services.IDS.find(id)],"Shared service price: "+id)
 var price_cases:=0
 for contracts in range(8):
  for inflation in [0,1,2,5,10,20]:
   for base in [1,15,20,30,40,45,50,65,75,80,100,150,200,300]:
    var state:=Run.new()
    state.cards["contract"]=contracts
    state.curses["inflation"]=inflation
    var expected:=ceili(base*(1.0+Economy.INFLATION_PER_COPY*inflation)*maxf(Economy.MIN_PRICE_FACTOR,1.0-Economy.CONTRACT_DISCOUNT_PER_COPY*contracts)-0.00001)
    var actual:=Effects.price(state,base)
    check(actual==expected and actual>=1,"Bounded transaction price c=%d i=%d base=%d"%[contracts,inflation,base])
    price_cases+=1
 check(price_cases==672,"Full discount/inflation price matrix")
 for coupons in range(4):
  var previous:=0
  for revision in range(10):
   var cost:=Economy.reroll_base_cost(revision,coupons)
   check(cost>=1 and cost>=previous,"Reroll price rises with revision")
   previous=cost
  check(Economy.reroll_base_cost(0,coupons)>0,"Reroll never free")
 check(Economy.reroll_base_cost(0,3)>=1 and Economy.reroll_base_cost(0,3)<Economy.reroll_base_cost(0,0),"Coupon discount has a floor")
 for spins in range(Economy.FORTUNE_MAX_SPINS):
  check(Economy.fortune_base_cost(spins)==Economy.FORTUNE_BASE_CREDITS+Economy.FORTUNE_STEP_CREDITS*spins,"Fortune cost escalates")
 check(Economy.fortune_base_cost(Economy.FORTUNE_MAX_SPINS)>Economy.fortune_base_cost(Economy.FORTUNE_MAX_SPINS-1),"Fortune final spin price")
 check(Economy.kill_reward()==6 and Economy.kill_reward(true)==25 and Economy.kill_reward(false,true)==10,"Explicit GDD kill reward classes")
 check(Economy.room_reward()==15 and Economy.room_reward(true)==100,"Explicit GDD room reward classes")
 # Deterministic stock and reroll transaction invariants across varied seeds.
 for seed_value in range(250):
  var state:=Run.new()
  state.credits=10000
  state.location_level=3
  state.allowed_cards=Catalog.STARTER.duplicate()
  var shop:=Shop.new(state,seed_value)
  var before:=state.credits
  var revision:=shop.revision
  var reroll_cost:=shop.reroll_cost()
  check(shop.reroll() and shop.revision==revision+1 and state.credits==before-reroll_cost,"Atomic reroll "+str(seed_value))
  var stale_credits:=state.credits
  check(not shop.buy(0,revision) and state.credits==stale_credits,"Stale stock cannot debit "+str(seed_value))
  for index in range(shop.offers.size()):
   var offer: Dictionary=shop.offers[index]
   var expected_price:=Effects.price(state,int(offer.price))
   check(expected_price>=0,"Nonnegative offer price")
   if offer.kind=="empty":
    check(not shop.buy(index,shop.revision),"Empty stock cannot sell")
 # Fortune can only charge/resolve once, cannot overlap, and has a hard spin cap.
 for seed_value in range(250):
  var state:=Run.new()
  state.credits=10000
  state.allowed_cards=Catalog.STARTER.duplicate()
  var wheel:=Fortune.new(state,seed_value)
  for spin_index in range(Economy.FORTUNE_MAX_SPINS):
   var cost:=wheel.cost()
   var before:=state.credits
   check(wheel.start() and state.credits==before-cost,"Fortune debit once")
   check(not wheel.start(),"Pending spin blocks overlap")
   var result:=wheel.tick(Fortune.DURATION+0.01)
   check(not result.is_empty() and wheel.pending==-1,"Fortune settles")
   var settled:=state.credits
   check(wheel.tick(Fortune.DURATION+0.01).is_empty() and state.credits==settled,"Fortune cannot double-pay")
   check(state.credits>=0,"Fortune never overdraws")
  check(not wheel.start(),"Fortune hard cap")
 # A cleanse reward is bounded by the number of real curse removals.
 for copies in range(4):
  var state:=Run.new()
  state.credits=500
  state.cards={"purifier":copies,"contract":7}
  state.curses={"rust":3}
  var cleanse_cost:=Effects.price(state,Economy.CLEANSE_CREDITS)
  for removal in range(3):
   var before:=state.credits
   check(Effects.cleanse(state,"rust"),"Existing curse can be removed once")
   check(state.credits-before==-cleanse_cost+copies*Economy.PURIFIER_REWARD_PER_COPY,"Purifier payout is exact and bounded")
  var final_credits:=state.credits
  check(not Effects.cleanse(state,"rust") and state.credits==final_credits,"No repeat payout without a curse")
 # Every service is idempotent for a station and rejected actions do not debit.
 for seed_value in range(100):
  var state:=Run.new()
  state.credits=5000
  state.allowed=["p9","compact_smg"]
  state.allowed_cards=Catalog.DATA.keys()
  state.cards={"damage":1,"investor":1}
  var group:=Choice.new(state,seed_value+10)
  var station:=Services.new(state,group,seed_value+20)
  for id in Services.IDS:
   var before:=state.credits
   var result:=station.transact(id,50,100,0,25,0,2)
   if result.is_empty():
    check(state.credits==before and not station.used.has(id),"Rejected service has no side effects: "+id)
   else:
    check(state.credits>=0 and station.used.has(id),"Successful service is charged once: "+id)
    var after:=state.credits
    check(station.transact(id,50,100,0,25,0,2).is_empty() and state.credits==after,"Service cannot be repeated: "+id)
 cache_economy_tests()
 trial_event_economy_tests()
 exploration_reward_tests()
 secondary_cr_source_tests()
 challenge_reward_tests()
 cashflow_matrix()
 print("Economy balance failures: ",failures,"; price cases: ",price_cases,"; reroll/fortune seeds: 500; service seeds: 100")
 quit(1 if failures>0 else 0)
