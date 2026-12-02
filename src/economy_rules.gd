extends RefCounted
# Single source of truth for temporary run currency and transaction prices.
# Values follow the economy targets in docs/GDD.md; kill/room rewards are
# exposed here for the gameplay integration pass that owns main.gd.
const STARTING_CREDITS: int=100
const STARTING_CREDITS_PER_ECONOMY_LEVEL: int=10
const REGULAR_KILL_CREDITS: int=6
const ELITE_KILL_CREDITS: int=25
const BOSS_AUXILIARY_KILL_CREDITS: int=10
const NORMAL_ROOM_CLEAR_CREDITS: int=15
const BOSS_ROOM_CLEAR_CREDITS: int=100
const SHOP_BLUEPRINT_CREDITS: int=80
const SHOP_SUPPLY_BUNDLE_CREDITS: int=45
const SHOP_MYSTERY_CREDITS: int=50
const SHOP_MEDICAL_CREDITS: int=30
const AMMO_RESTOCK_CREDITS: int=15
const AMMO_RESTOCK_AMOUNT: int=24
const HEAL_CREDITS: int=30
const HEAL_AMOUNT: int=25
const ARMOR_CREDITS: int=25
const ARMOR_AMOUNT: int=25
const GRENADE_CREDITS: int=30
const GRENADE_AMOUNT: int=1
const CLEANSE_CREDITS: int=50
const ANALYZER_CREDITS: int=15
const RECYCLER_CREDITS: int=0
const DUPLICATOR_CREDITS: int=65
const TRANSFORMER_CREDITS: int=35
const ARMORY_CREDITS: int=100
const ALTAR_CREDITS: int=40
const REROLL_BASE_CREDITS: int=20
const REROLL_STEP_CREDITS: int=15
const REROLL_DISCOUNT_PER_COPY: float=0.2
const REROLL_MIN_FACTOR: float=0.4
const FORTUNE_BASE_CREDITS: int=40
const FORTUNE_SMALL_CREDITS: int=80
const FORTUNE_JACKPOT_CREDITS: int=200
const FORTUNE_HEAL_AMOUNT: int=25
const FORTUNE_CLEANSE_FALLBACK_CREDITS: int=25
const CARD_VOUCHER_CREDITS: int=25
const BUNDLE_HEAL_AMOUNT: int=20
const BUNDLE_AMMO_AMOUNT: int=24
const FORTUNE_DURATION: float=3.5
const FORTUNE_WEIGHTS: Array[float]=[12.0,18.0,20.0,15.0,20.0,2.0,5.0,8.0]
const FORTUNE_SENSITIVITY: Array[float]=[1.0,-0.65,0.0,0.0,-0.65,1.5,0.5,0.0]
const ECONOMY_RESEARCH_COSTS: Array[int]=[50,100,150]
const LOCATION_RESEARCH_COSTS: Array[int]=[50,75,100,125,150,175]
const FORTUNE_STEP_CREDITS: int=20
const FORTUNE_MAX_SPINS: int=5
const MIN_PRICE_FACTOR: float=0.3
const CONTRACT_DISCOUNT_PER_COPY: float=0.1
const INFLATION_PER_COPY: float=0.3
const INVESTOR_BONUS_PER_COPY: float=0.2
const PURIFIER_REWARD_PER_COPY: int=15
const RECYCLER_DECLINE_CREDITS_PER_COPY: int=20
const RECYCLE_REFUND_FACTOR: float=0.5
const LEAKY_POCKET_LOSS_PER_MISS: int=2
# Physical cache economy. Keep the display, claim path and loot generator aligned.
const CACHE_REGULAR_CREDITS: int=40
const CACHE_BOSS_CREDITS: int=80
const CACHE_CARD_FALLBACK_CREDITS: int=25
const CACHE_BLUEPRINT_FALLBACK_CREDITS: int=40
const CACHE_REGULAR_HEAL: int=15
const CACHE_BOSS_HEAL: int=30
const CACHE_REGULAR_AMMO: int=24
const CACHE_BOSS_AMMO: int=48
const CACHE_TRAP_DAMAGE: int=12
const SUPPLY_CACHE_HEAL: int=30
const SUPPLY_CACHE_AMMO: int=36
const CACHE_LOOT_BASE_WEIGHTS: Array[float]=[38.0,28.0,20.0,9.0,5.0]
const CACHE_BLUEPRINT_BOSS_MULTIPLIER: float=1.5
const CACHE_HIDDEN_CHANCE: float=0.45
# Optional room / trial event rewards and their non-currency payloads.
const EVENT_REACTOR_CREDITS: int=80
const EVENT_POWER_CREDITS: int=70
const EVENT_TREASURE_CREDITS: int=65
const EVENT_SALVAGE_COST: int=25
const EVENT_HAZARD_CREDITS: int=100
const EVENT_DEFENSE_CREDITS: int=100
const EVENT_HUNT_CREDITS: int=110
const EVENT_ANOMALY_PATH_CREDITS: int=90
const EVENT_TIME_TRIAL_CREDITS: int=80
const EVENT_UNKNOWN_CACHE_CREDITS: int=75
const EVENT_TREASURE_AMMO: int=36
const EVENT_TREASURE_HEAL: int=20
const EVENT_SALVAGE_AMMO: int=48
const EVENT_SALVAGE_HEAL: int=15
const EVENT_UNKNOWN_CACHE_AMMO: int=30
const EVENT_UNKNOWN_CACHE_HEAL: int=20
const EVENT_HAZARD_DAMAGE: int=22
const EVENT_UNKNOWN_CACHE_DAMAGE: int=18
const EXPLORATION_VAULT_CREDITS: int=70
const EXPLORATION_VAULT_AMMO: int=24
const EXPLORATION_SECRET_CREDITS: int=45
const EXPLORATION_SECRET_AMMO: int=18
const SERVICE_BASE: Dictionary={
 "analyze":ANALYZER_CREDITS,
 "recycle":RECYCLER_CREDITS,
 "duplicate":DUPLICATOR_CREDITS,
 "transform":TRANSFORMER_CREDITS,
 "medical":HEAL_CREDITS,
 "armory":ARMORY_CREDITS,
 "altar":ALTAR_CREDITS,
 "ammo":AMMO_RESTOCK_CREDITS,
 "armor":ARMOR_CREDITS,
 "grenades":GRENADE_CREDITS
}
static func reroll_base_cost(revision: int,coupons: int) -> int:
 var factor:=maxf(REROLL_MIN_FACTOR,1.0-REROLL_DISCOUNT_PER_COPY*clampi(coupons,0,3))
 return ceili((REROLL_BASE_CREDITS+REROLL_STEP_CREDITS*maxi(0,revision))*factor-0.00001)
static func fortune_base_cost(spins: int) -> int:
 return FORTUNE_BASE_CREDITS+FORTUNE_STEP_CREDITS*maxi(0,spins)
static func service_base_cost(id: String) -> int:
 return int(SERVICE_BASE.get(id,0))
static func kill_reward(elite: bool=false,boss_auxiliary: bool=false) -> int:
 if boss_auxiliary:
  return BOSS_AUXILIARY_KILL_CREDITS
 return ELITE_KILL_CREDITS if elite else REGULAR_KILL_CREDITS
static func room_reward(boss: bool=false) -> int:
 return BOSS_ROOM_CLEAR_CREDITS if boss else NORMAL_ROOM_CLEAR_CREDITS
static func missed_shot_penalty(copies: int) -> int:
 return LEAKY_POCKET_LOSS_PER_MISS*clampi(copies,0,20)
