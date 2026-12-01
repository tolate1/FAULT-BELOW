extends RefCounted
var room: int
var key_taken: bool=false
var claimed: bool=false
func _init(id: int) -> void:
 room=id
func take_key() -> bool:
 if key_taken: return false
 key_taken=true
 return true
func claim() -> bool:
 if not key_taken or claimed: return false
 claimed=true
 return true
func snapshot() -> Dictionary:
 return {"room":room,"key_taken":key_taken,"claimed":claimed}
static func valid(data: Variant,id: int,visited: Dictionary) -> bool:
 if not data is Dictionary: return false
 if id<0: return data.is_empty()
 return data.get("room")==id and typeof(data.get("key_taken"))==TYPE_BOOL and typeof(data.get("claimed"))==TYPE_BOOL and (not data.claimed or data.key_taken) and (not data.key_taken or visited.has(id))
func restore(data: Dictionary) -> void:
 key_taken=data.key_taken
 claimed=data.claimed
