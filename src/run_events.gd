extends RefCounted
signal delivered(event: Dictionary)
const MAX_DEPTH=6
const MAX_BATCH=64
const HISTORY_LIMIT=128
const TYPES=["weapon_equipped","enemy_seen","shot","hit","critical","kill","reload","damage_received","ability","room_cleared","room_entered","card_added","curse_added","curse_removed","purchase","reroll","spin","sector_generated","cache","world_event","run_finished"]
var serial: int=0
var queue: Array[Dictionary]=[]
var history: Array[Dictionary]=[]
var current: Dictionary={}
var dispatching: bool=false
var admitted: int=0
var dropped: int=0
func publish(kind: String,data: Dictionary={},parent_chain: int=0) -> int:
 if not kind in TYPES:
  return 0
 if not dispatching:
  admitted=0
 var depth: int=int(current.get("depth",-1))+1
 if depth>MAX_DEPTH or admitted>=MAX_BATCH:
  dropped+=1
  return 0
 serial+=1
 var event_id:=serial
 var chain: int=int(current.get("chain",event_id)) if parent_chain<=0 else parent_chain
 queue.append({"id":event_id,"chain":chain,"depth":depth,"kind":kind,"data":data.duplicate(true)})
 admitted+=1
 if dispatching:
  return event_id
 dispatching=true
 while not queue.is_empty():
  current=queue.pop_front()
  history.append(current.duplicate(true))
  if history.size()>HISTORY_LIMIT:
   history.pop_front()
  delivered.emit(current.duplicate(true))
 current={}
 dispatching=false
 return event_id
