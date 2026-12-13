extends SceneTree
func _initialize() -> void:
    var a:=OS.get_cmdline_user_args()
    if a.size()!=3 or FileAccess.file_exists(a[2]):quit(1);return
    var files:=FileAccess.get_file_as_string(a[0]).strip_edges().split("\n",false)
    var p:=PCKPacker.new()
    if p.pck_start(a[2])!=OK:quit(2);return
    for tok in files:
        var key:String=tok.substr(1)
        var origin:String=a[1]+"/"+key if tok.begins_with("+") else ("res://"+key)
        if not FileAccess.file_exists(origin) or p.add_file("res://"+key,origin)!=OK:quit(3);return
    quit(0 if p.flush()==OK else 4)
