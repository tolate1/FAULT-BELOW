extends RefCounted
var room: int
var key_taken: bool=false
var claimed: bool=false
var has_secret: bool=false
var secret_open: bool=false
var secret_claimed: bool=false
func _init(id: int,secret_enabled: bool=false) -> void:
 room=id
 has_secret=secret_enabled
func take_key() -> bool:
 if key_taken: return false
 key_taken=true
 return true
func claim() -> bool:
 if not key_taken or claimed: return false
 claimed=true
 return true
func reveal_secret() -> bool:
 if not has_secret or secret_open: return false
 secret_open=true
 return true
func claim_secret() -> bool:
 if not has_secret or not secret_open or secret_claimed: return false
 secret_claimed=true
 return true
func snapshot() -> Dictionary:
 var data={"room":room,"key_taken":key_taken,"claimed":claimed}
 if has_secret:
  data["secret_open"]=secret_open
  data["secret_claimed"]=secret_claimed
 return data
static func valid(data: Variant,id: int,visited: Dictionary,secret_enabled: bool=false) -> bool:
 if not data is Dictionary: return false
 if id<0: return data.is_empty()
 if data.get("room")!=id or typeof(data.get("key_taken"))!=TYPE_BOOL or typeof(data.get("claimed"))!=TYPE_BOOL:
  return false
 if (data.claimed and not data.key_taken) or (data.key_taken and not visited.has(id)):
  return false
 if not secret_enabled:
  return not data.has("secret_open") and not data.has("secret_claimed")
 if typeof(data.get("secret_open"))!=TYPE_BOOL or typeof(data.get("secret_claimed"))!=TYPE_BOOL:
  return false
 return (not data.secret_claimed or data.secret_open) and (not data.secret_open or visited.has(id))
func restore(data: Dictionary) -> void:
 key_taken=data.key_taken
 claimed=data.claimed
 secret_open=data.get("secret_open",false) if has_secret else false
 secret_claimed=data.get("secret_claimed",false) if has_secret else false
