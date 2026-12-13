extends Control
## R3 | read-only wayfinding in H03. Every coordinate below uses the source blueprint's own datum.
## Reject a different floor rather than silently displaying a plan of a different hub.
signal dismissed
const DATUM := Vector2(608,632)
const SCALE := 33.9
const FLOOR := [
    Vector2(517,322),Vector2(674,322),Vector2(765,413),Vector2(765,474),
    Vector2(791,474),Vector2(791,506),Vector2(800,506),Vector2(800,383),
    Vector2(1075,383),Vector2(1075,603),Vector2(1002,603),Vector2(1002,832),
    Vector2(789,832),Vector2(789,744),Vector2(756,744),Vector2(756,605),
    Vector2(701,605),Vector2(701,750),Vector2(517,750),Vector2(517,580),
    Vector2(438,580),Vector2(438,742),Vector2(131,742),Vector2(131,326),
    Vector2(438,326),Vector2(438,482),Vector2(517,482)]
const INTERIOR := [
    [Vector2(131,535),Vector2(346,535)], [Vector2(800,510),Vector2(834,510)],
    [Vector2(926,510),Vector2(1075,510)], [Vector2(933,510),Vector2(933,545)],
    [Vector2(933,637),Vector2(933,699)], [Vector2(789,699),Vector2(824,699)],
    [Vector2(921,699),Vector2(1002,699)]]
const OPENINGS := [
    [Vector2(392,535),true], [Vector2(875,510),true], [Vector2(933,576),false],
    [Vector2(870,699),true], [Vector2(517,539),false], [Vector2(701,580),false]]
const AMBER:=Color("#cb8658")
const INK:=Color("#1a1d1b")
const WALL:=Color("#e6e1d5")
const MINT:=Color("#8caa97")
const FADED:=Color("#b3aa9a")
const BLOCKED:=Color("#bd765f")
var title_face: Font
var text_face: Font
var close_button: Button
var player_px:=Vector2.ZERO
var heading:=Vector2.UP
var pos:=Vector2.ZERO
var factor:=1.
var zone:=""
var valid:=false
var markers:Array[Vector2]=[]
var service_marks:Dictionary={}
var signal_text:=""
const agent_text:="Агент"
const cash_text:="Награды"
var footprint:=PackedVector2Array(FLOOR)
var _zones:Array=[]

func setup(title:Font, regular:Font) -> void:
    title_face=title
    text_face=regular
    mouse_filter=Control.MOUSE_FILTER_STOP
    close_button=Button.new()
    close_button.name="ClosePlan"
    close_button.text="M  Закрыть"
    close_button.add_theme_font_override("font",text_face)
    close_button.add_theme_font_size_override("font_size",16)
    close_button.add_theme_color_override("font_color",WALL)
    close_button.add_theme_color_override("font_hover_color",Color.WHITE)
    close_button.add_theme_color_override("font_focus_color",Color.WHITE)
    for key in ["normal","pressed","hover","focus"]:
        var box:=StyleBoxFlat.new()
        box.bg_color=Color("#1b1e1b") if key=="normal" else Color("#33342d") if key!="focus" else Color.TRANSPARENT
        box.set_border_width_all(1)
        box.border_color=AMBER if key in ["focus","hover"] else Color("#655e51")
        close_button.add_theme_stylebox_override(key,box)
    close_button.focus_mode=Control.FOCUS_ALL
    close_button.mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    close_button.pressed.connect(func(): dismissed.emit())
    add_child(close_button)
    resized.connect(_layout)
    _layout()
    # Sector washes are clipped to the real slab; the unwalkable notches remain transparent.
    for pair in [[Rect2(131,326,307,209),Color("#3d382b")],[Rect2(131,535,307,207),Color("#313a32")],
            [Rect2(800,383,275,127),Color("#383833")],[Rect2(933,510,142,93),Color("#313b34")],
            [Rect2(789,699,213,133),Color("#39392f")]]:
        var r:Rect2=pair[0]
        var rect:=PackedVector2Array([r.position,Vector2(r.end.x,r.position.y),r.end,Vector2(r.position.x,r.end.y)])
        for clipped in Geometry2D.intersect_polygons(footprint,rect): _zones.append([clipped,pair[1]])

func _layout() -> void:
    factor=minf((size.x-136.)/944.,(size.y-216.)/510.)
    pos=Vector2(size.x*.5,(size.y+22.)*.5)-Vector2(603.,577.)*factor
    if is_instance_valid(close_button):
        close_button.size=Vector2(161,42)
        close_button.position=Vector2(size.x-219,42)
    queue_redraw()

func _bp(v:Vector3) -> Vector2:
    return DATUM+Vector2(v.x,v.z-3.)*SCALE

func _check_collision(shell:Node3D) -> bool:
    var body:=shell.get_node_or_null("Continuous slab collision")
    if body==null or body.get_child_count()!=1: return false
    var col:=body.get_child(0) as CollisionShape3D
    if col==null or not col.shape is ConcavePolygonShape3D:return false
    var triangles:PackedVector3Array=col.shape.get_faces()
    if triangles.size()!=75:return false
    var edges:Dictionary={}
    for i in range(0,triangles.size(),3):
        for j in 3:
            var a:=_bp(shell.to_local(col.to_global(triangles[i+j]))).round()
            var b:=_bp(shell.to_local(col.to_global(triangles[i+(j+1)%3]))).round()
            var key:=Vector4i(int(a.x),int(a.y),int(b.x),int(b.y))
            if a>b:key=Vector4i(int(b.x),int(b.y),int(a.x),int(a.y))
            edges[key]=int(edges.get(key,0))+1
    for i in FLOOR.size():
        var a:Vector2=FLOOR[i]
        var b:Vector2=FLOOR[(i+1)%FLOOR.size()]
        var key:=Vector4i(int(a.x),int(a.y),int(b.x),int(b.y))
        if a>b:key=Vector4i(int(b.x),int(b.y),int(a.x),int(a.y))
        if edges.get(key,0)!=1:return false
        edges.erase(key)
    for n in edges.values():
        if n!=2:return false
    return true

func read_scene(hub:Node) -> void:
    valid=false
    markers.clear()
    service_marks.clear()
    signal_text=""
    close_button.grab_focus()
    queue_redraw()
    if not is_instance_valid(hub):return
    var shell:=hub.get_node_or_null("Shell") as Node3D
    var player:=hub.get_node_or_null("Player") as CharacterBody3D
    var cam:=hub.get_node_or_null("Player/Camera") as Camera3D
    if not shell or not player or not cam or not _check_collision(shell):return
    player_px=_bp(shell.to_local(player.global_position))
    var ahead:=shell.global_basis.inverse()*(-cam.global_basis.z)
    heading=Vector2(ahead.x,ahead.z).normalized()
    if heading.length_squared()<.1:heading=Vector2.UP
    zone=_sector(player_px)
    var pins:Dictionary=shell.get("markers")
    # Read marker transforms only. No object or showcase script is modified or traversed.
    for entry in [["blueprints_%02d",4],["cards_%02d",5]]:
        for i in entry[1]:
            var pin:=pins.get(entry[0]%(i+1)) as Marker3D
            if is_instance_valid(pin): markers.append(_bp(shell.to_local(pin.global_position)))
    _desks(hub,shell,pins)
    valid=true
    print("RELAY map active: shell=H03 boundary=27 marker_count=",markers.size()," zone=",zone)

func _desks(hub:Node,shell:Node3D,pins:Dictionary)->void:
    # Use only H03's verified service readers. Do not infer a working desk from scenery.
    for pair in [["agent","SignalOperator"],["rewards","ShiftRewards"]]:
        var reader:=hub.get_node_or_null(pair[1])
        var pin:=pins.get(pair[0]) as Marker3D
        if not is_instance_valid(pin) or not reader or not reader.get("ready_now"):continue
        if reader.get("marker")!=pin:continue
        service_marks[pair[0]]=_bp(shell.to_local(pin.global_position))
        if pair[0]=="agent":
            var earned=reader.get("earnings")
            if earned and earned.maxed() and not earned.blocked and earned.step<4:
                signal_text="Последний сигнал"

func _desk(key:String,caption:String,extra:String,tint:Color)->void:
    if not service_marks.has(key):return
    var upper:=key=="agent"
    var at:=_p(service_marks[key])
    var font_size:=clampi(roundi(21.*factor),17,22)
    var sub_size:=clampi(roundi(16.*factor),14,17)
    var title:=caption.to_upper()
    var span:=title_face.get_string_size(title,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size)
    var sub:=Vector2.ZERO if extra.is_empty() else text_face.get_string_size(extra,HORIZONTAL_ALIGNMENT_LEFT,-1,sub_size)
    var w:=maxf(span.x,sub.x)
    var h:=span.y+sub.y
    var edge:=_p(Vector2(672,518))
    if upper:
        # In the dark space above the archive. Leave the approach and the expedition door clear.
        edge=Vector2(_p(Vector2(785,0)).x,(107.+_p(Vector2(0,383)).y)*.5)
    else:
        var label:=Rect2(edge-Vector2(w,h*.5),Vector2(w,h))
        if label.grow(20.).has_point(_p(player_px)):edge.y+=h+42.
    var origin:=edge-Vector2(0. if upper else w,h*.5)
    var stop:=edge+Vector2(-10. if upper else 10.,0.)
    var bend:=Vector2(at.x+17.,edge.y) if upper else Vector2(stop.x+20.,at.y)
    draw_polyline(PackedVector2Array([at,bend,stop]),Color(tint,.73),1.6,true)
    draw_circle(at,8.,INK,true,-1,true)
    draw_circle(at,5.5,tint,true,-1,true)
    draw_circle(at,2.,INK,true,-1,true)
    _text(title_face,origin+Vector2(0,title_face.get_ascent(font_size)),title,font_size,tint)
    if not extra.is_empty():
        _text(text_face,origin+Vector2(0,span.y+text_face.get_ascent(sub_size)-2.),extra,sub_size,WALL)

func _sector(v:Vector2)->String:
    if v.x<438.: return "Чертежи" if v.y<535. else "Карты"
    if v.x<517.: return "Переход в гараж"
    if v.x<701. or (v.x<791. and v.y<506.): return "Центральный зал"
    if v.x>=800. and v.y<510.: return "Полевой архив"
    if v.x>933. and v.y<603.: return "Подготовка"
    if v.y>699.:return "Полигон"
    return "Служебный проход"

func _p(v:Vector2) -> Vector2:
    return pos+v*factor

func _poly(a:PackedVector2Array) -> PackedVector2Array:
    var out:=PackedVector2Array()
    for v in a: out.append(_p(v))
    return out

func _text(font:Font, at:Vector2, strng:String, sz:int, col:Color) -> void:
    draw_string(font,at.round(),strng,HORIZONTAL_ALIGNMENT_LEFT,-1,sz,col)

func _room(v:Vector2,label:String,sz:int=23,col:Color=WALL) -> void:
    var anchor:=_p(v)
    var line:=title_face.get_string_size(label,HORIZONTAL_ALIGNMENT_LEFT,-1,sz)
    var ext:=Vector2(line.x*.5+18,22)
    var diff:=(_p(player_px)-anchor).abs()
    if diff.x<ext.x and diff.y<ext.y:
        anchor.y+=(-1 if _p(player_px).y>anchor.y else 1)*26.
    _text(title_face,anchor+Vector2(-line.x*.5,(title_face.get_ascent(sz)-title_face.get_descent(sz))*.5),label,sz,col)

func _passage(point:Vector2,horizontal:bool) -> void:
    var d:=Vector2.RIGHT if horizontal else Vector2.DOWN
    var n:=d.orthogonal()
    var p:=_p(point)
    for signum in [-1.,1.]:
        var t:Vector2=p+n*float(signum)*8.
        draw_polyline(PackedVector2Array([t-6.*d-4.*signum*n,t,t+6.*d-4.*signum*n]),MINT,2.,true)

func _locked(y:float,span:float)->void:
    var location:=_p(Vector2(608,y))
    var half:=Vector2.RIGHT*span*factor
    draw_line(location-half,location+half,BLOCKED,5,true)
    var p:=location+Vector2(0,-17 if y<500 else 17)
    draw_arc(p+Vector2(0,-2),4,PI,TAU,12,BLOCKED,2.,true)
    draw_rect(Rect2(p-Vector2(6,2),Vector2(12,9)),BLOCKED)

func _player(at:Vector2,d:Vector2) -> void:
    var t:=d.orthogonal()
    draw_circle(at,17,Color("#151817ed"),true,-1,true)
    draw_arc(at,15,0,TAU,40,Color("#e6e1d5"),1.8,true)
    draw_colored_polygon(PackedVector2Array([at+d*12,at+t*8.-d*8,at-d*4.,at-t*8.-d*8]),AMBER)

func _draw() -> void:
    if not title_face: return
    var plot:=Rect2(Vector2(43,107),size-Vector2(86,191))
    draw_rect(Rect2(Vector2.ZERO,size),Color("#101210f0"))
    draw_rect(Rect2(26,20,size.x-52,size.y-40),Color("#151817"))
    draw_rect(Rect2(26,20,size.x-52,size.y-40),Color("#544f44"),false,1)
    draw_rect(Rect2(26,20,92,4),AMBER)
    _text(title_face,Vector2(57,77),"КАРТА ХАБА",41,Color("#e6e1d5"))
    draw_line(Vector2(289,45),Vector2(289,83),Color("#605a50"),1)
    _text(text_face,Vector2(311,56),"ЗОНА",13,FADED)
    _text(text_face,Vector2(310,81),zone if valid else "Не определена",20,AMBER)
    draw_rect(plot,INK)
    draw_rect(plot,Color("#555144"),false,1.)
    if not valid:
        _text(text_face,plot.position+Vector2(22,42),"Карта недоступна",20,WALL)
        return
    draw_colored_polygon(_poly(footprint),Color("#2d3029"))
    for part in _zones:draw_colored_polygon(_poly(part[0]),part[1])
    var grid:=SCALE*factor
    for ix in range(0,ceili(plot.size.x/grid)):
        var x:=roundf(plot.position.x+grid*(ix+.5))
        draw_line(Vector2(x,plot.position.y),Vector2(x,plot.end.y),Color("#e6e1d508"))
    for iy in range(0,ceili(plot.size.y/grid)):
        var y:=roundf(plot.position.y+grid*(iy+.5))
        draw_line(Vector2(plot.position.x,y),Vector2(plot.end.x,y),Color("#e6e1d508"))
    var frame:=_poly(footprint)
    frame.append(frame[0])
    draw_polyline(frame,WALL,3.,true)
    for pair in INTERIOR:draw_line(_p(pair[0]),_p(pair[1]),WALL,3.2,true)
    for pair in OPENINGS:_passage(pair[0],pair[1])
    for pin in markers:
        draw_rect(Rect2(_p(pin)-Vector2(12,4),Vector2(24,8)),AMBER if pin.y<535 else MINT)
    _locked(322.,65.)
    _locked(750.,42.)
    _room(Vector2(277,430),"ЧЕРТЕЖИ",25,Color("#e6e1d5"))
    _room(Vector2(277,628),"КАРТЫ",25,MINT)
    _room(Vector2(608,455),"ХАБ",28)
    _room(Vector2(938,444),"ПОЛЕВОЙ АРХИВ",22,Color("#e6e1d5"))
    _room(Vector2(1004,556),"ПОДГОТОВКА",16,MINT)
    _room(Vector2(898,762),"ПОЛИГОН",21,Color("#e6e1d5"))
    _desk("agent",agent_text,signal_text,AMBER)
    _desk("rewards",cash_text,"",MINT)
    _player(_p(player_px),heading)
    var footer:=size.y-50.
    _player(Vector2(72,footer),Vector2(.54,-.84))
    _text(text_face,Vector2(102,footer+6),"Ты здесь",16,WALL)
    _passage((Vector2(394,footer)-pos)/factor,true)
    _text(text_face,Vector2(417,footer+6),"Проход",16,WALL)
    draw_line(Vector2(546,footer),Vector2(566,footer),BLOCKED,5)
    _text(text_face,Vector2(579,footer+6),"Закрыто",16,WALL)
    var ruler:=Vector2(size.x-66.,footer)
    draw_line(ruler-Vector2(2.*grid,0),ruler,FADED,2.)
    for i in 3:draw_line(ruler-Vector2(i*grid,-4),ruler-Vector2(i*grid,4),FADED,2.)
    _text(text_face,ruler-Vector2(2.*grid+44.,-5.),"2 м",15,FADED)
