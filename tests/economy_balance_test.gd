extends SceneTree
const Economy=preload("res://src/economy_rules.gd")
const Effects=preload("res://src/effects.gd")
const Run=preload("res://src/run_state.gd")
const Shop=preload("res://src/shop.gd")
const Services=preload("res://src/service_station.gd")
const Choice=preload("res://src/card_choice.gd")
const Fortune=preload("res://src/fortune.gd")
const Catalog=preload("res://src/card_catalog.gd")
var failures:=0
func check(ok: bool,msg: String) -> void:
 if not ok:
  failures+=1
  push_error(msg)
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
 print("Economy balance failures: ",failures,"; price cases: ",price_cases,"; reroll/fortune seeds: 500; service seeds: 100")
 quit(1 if failures>0 else 0)
