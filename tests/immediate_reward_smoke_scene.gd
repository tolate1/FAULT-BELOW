extends "res://src/main.gd"
## The broad pre-pickup smoke asserts settled economic transactions. Its
## fixture settles the same reward payload immediately; the pickup smoke
## exercises the production scene, travel, proximity and persistence.
func spawn_reward_pickup(kind: String,amount: int,_origin: Vector3,healing: int=0,item: String="",token: String="") -> void:
 if amount<=0 and healing<=0 and item.is_empty():
  return
 var parcel:=RewardPickup.new({"kind":kind,"amount":amount,"heal":healing,"position":Vector3.ZERO,"item":item,"token":token})
 settle_reward_pickup(parcel)
 parcel.free()

func grant_profile_xp_reward(amount: int) -> void:
 profile.xp+=amount

# The production pickup scene covers the combat XP split and its persistence.
func drop_combat_xp(_foe: Enemy,_room: int,_slot: int) -> void:
 pass
