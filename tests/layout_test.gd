extends SceneTree
const Layout=preload("res://src/floor_layout.gd")
func _initialize() -> void:
 var unique: Dictionary={}
 for seed_value in range(10000):
  var layout := Layout.new(seed_value)
  if not layout.valid():
   push_error("Invalid layout "+str(seed_value))
   quit(1)
   return
  var signature := str(layout.rooms)+str(layout.links)
  unique[signature]=true
  if seed_value%100==0:
   var duplicate := Layout.new(seed_value)
   if signature!=str(duplicate.rooms)+str(duplicate.links):
    push_error("Non deterministic layout")
    quit(1)
    return
 print("Layout failures: 0; seeds: 10000; unique: ",unique.size())
 quit(0)
