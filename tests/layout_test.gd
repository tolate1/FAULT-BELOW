extends SceneTree
const Layout=preload("res://src/floor_layout.gd")
const Modules=preload("res://src/room_modules.gd")
const Exploration=preload("res://src/exploration.gd")
func _initialize() -> void:
 var unique: Dictionary={}
 var topology: Dictionary={}
 var geometry: Dictionary={}
 var modules: Dictionary={}
 var decor: Dictionary={}
 for seed_value in range(10000):
  var layout := Layout.new(seed_value,2,2,2,10,1+seed_value%3)
  if not layout.valid():
   push_error("Invalid layout "+str(seed_value))
   quit(1)
   return
  var explore_id: int=-1
  for room_id in range(layout.rooms.size()):
   if layout.rooms[room_id].kind=="explore":
    explore_id=room_id
    break
  if explore_id<0:
   push_error("Missing exploration objective "+str(seed_value))
   quit(1)
   return
  var objective:=Exploration.new(explore_id,true)
  if objective.claim() or not objective.take_key() or not objective.claim() or objective.claim() or not Exploration.valid(objective.snapshot(),explore_id,{explore_id:true},true):
   push_error("Key-before-vault objective ordering failed "+str(seed_value))
   quit(1)
   return
  var signature := str(layout.rooms)+str(layout.links)
  unique[signature]=true
  var cells: Array=[]
  var envelopes: Array=[]
  var decoration: Array=[]
  for room_id in range(layout.rooms.size()):
   var room: Dictionary=layout.rooms[room_id]
   var module: Dictionary=layout.module(room_id)
   cells.append([room.cell,room.kind])
   envelopes.append([module.half,module.height])
   modules[module.id]=true
   decoration.append(Modules.architecture(room.kind,room.variant,layout.biome,10))
   if room.kind in ["combat","boss"]:
    decoration.append(Modules.cover(room.variant,layout.biome,10))
    decoration.append(Modules.vertical_route(room.variant,layout.biome))
  topology[str(cells)+str(layout.links)]=true
  geometry[str(envelopes)]=true
  decor[str(decoration)]=true
  if seed_value%100==0:
   var duplicate := Layout.new(seed_value,2,2,2,10,1+seed_value%3)
   if signature!=str(duplicate.rooms)+str(duplicate.links):
    push_error("Non deterministic layout")
    quit(1)
    return
 print("Layout failures: 0; geometry v10 seeds: 10000; unique: ",unique.size())
 print("Diversity: topology=",topology.size(),"; envelopes=",geometry.size(),"; decor=",decor.size(),"; module IDs=",modules.size())
 if modules.size()!=54 or topology.size()<2 or geometry.size()<2 or decor.size()<2:
  push_error("Missing module coverage or degenerate generation")
  quit(1)
  return
 quit(0)
