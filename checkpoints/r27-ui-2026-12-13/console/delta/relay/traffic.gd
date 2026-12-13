extends Control
## The radar is a reader of ServiceSector, not an independent map of the level.
## Bounds come from live floor/support collisions. Actor radius/height are read
## from the loaded body. Doors stay blocked until both script AND collider agree.
const CELL:=.145
const CARD_W:=174.
const CARD_H:=266.
const CARDBASE:=Color("#151817f2")
const PATH:=Color("#cb8658")
const PLAYER:=Color("#e6e1d5")
const WRONG:=Color("#bd765f")
const CODE:=Color("#8caa97")
const GRID:=Color("#847a655c")
const FAINT:=Color("#c6beb0")
const NIL:=Vector2i(-128,-128)
var run
var actor:CharacterBody3D
var eye:Camera3D
var power
var reserve
var font:Font
var active:=true
var good:=false
var floor_y:=0.
var radius:=0.
var height:=0.
var bounds:=Rect2()
var floors:Array[Rect2]=[]
var solids:Array[Rect2]=[]
var leaves:Array[CollisionShape3D]=[]
var gates:Array[Rect2]=[]
var locked:=0
var network:=AStarGrid2D.new()
var tunnel:AStarGrid2D
var overhang:=Rect2()
var low_goal:=false
var under:=false
var field:=Rect2i()
var shape_tex:ImageTexture
var view:=Rect2()
var ratio:=1.
var anchor:=Vector2()
var pins:Array[Vector3]=[]
var source:=Vector2.ZERO
var heading:=Vector2.UP
var finish:=Vector2.ZERO
var route:=PackedVector2Array()
var shortcut:=PackedVector2Array()
var job:=""
var reply_path:=""
var label:=""
var optional:=false
var aside:=""
var marker:=Vector2.ZERO
var last:=NIL
var elapsed:=0.
var draw_in:=0.
var pwr_pos:=Vector2.ZERO
var air_pos:=Vector2.ZERO
var back_pos:=Vector2.ZERO
var path_cost_us:=0
var solves:=0

func xz(v:Vector3)->Vector2:
    return Vector2(v.x,v.z)
func box(part:CollisionShape3D)->AABB:
    var ext:Vector3=(part.shape as BoxShape3D).size
    return part.global_transform*AABB(-ext*.5,ext)
func footprint(b:AABB)->Rect2:
    return Rect2(xz(b.position),xz(b.size))
func screen(point:Vector2)->Vector2:
    return anchor+ratio*(point-bounds.position)
func cell(point:Vector2)->Vector2i:
    return Vector2i((point/CELL).round())
func cover(b:Rect2,pad:=0.)->Rect2i:
    # A cell touches the collider iff its centre is within half a cell.
    # Inflate by the player cylinder in route mode, never in image mode.
    var region:=b.grow(pad+CELL*.5)
    var s:=Vector2i((region.position/CELL).ceil())
    return Rect2i(s,Vector2i((region.end/CELL).floor())+Vector2i.ONE-s).intersection(field)

func setup(game:Node)->void:
    run=game
    actor=run.actor
    eye=run.eye
    reserve=run.guard
    power=run.power
    font=run.relay.get("bold")
    floor_y=run.room.BASE
    var capsule:CapsuleShape3D=actor.get_node("Capsule").shape
    height=capsule.height
    radius=capsule.radius
    pins=run.room.relays
    var constants:Dictionary=power.get_script().get_script_constant_map()
    pwr_pos=xz(constants["CONTROL_POINT"])
    air_pos=xz(constants["AIRLOCK_POINT"])
    back_pos=Vector2(constants["DOOR_CENTER"].x,constants["EXIT_Z"]-.38)
    mouse_filter=Control.MOUSE_FILTER_IGNORE
    name="Traffic"
    process_mode=PROCESS_MODE_PAUSABLE
    set_anchors_preset(Control.PRESET_TOP_RIGHT)
    size=Vector2(CARD_W,CARD_H)
    position=Vector2(get_viewport_rect().size.x-CARD_W-19.,65. if reserve!=null else 18.)
    if reserve:
        for part in reserve.racks:
            for shape in part.get_children():
                if shape is CollisionShape3D:leaves.append(shape)
    if run.channel!=null:
        for rail in run.channel.rails:leaves.append(rail.get_child(0) as CollisionShape3D)
    leaves.append(power.barrier)
    for shape in leaves:
        if not shape.shape is BoxShape3D:return
        gates.append(footprint(box(shape)))
    for part in run.room.find_children("*","CollisionShape3D",true,false):
        if part in leaves or part.disabled:continue
        var parent:Node=part.get_parent()
        if not parent is StaticBody3D or (parent.collision_layer&actor.collision_mask)==0:continue
        # If new geometry isn't understood, do not offer a false route.
        if not part.shape is BoxShape3D:
            print("TRAFFIC unsupported collision ",part.get_path())
            return
        var hull:=box(part)
        if absf(hull.end.y-floor_y)<.015:
            var patch:=footprint(hull)
            if floors.is_empty():bounds=patch
            else:bounds=bounds.merge(patch)
            floors.append(patch)
        elif hull.end.y>floor_y+.02 and hull.position.y<floor_y+height+.012:
            if part==run.room.beam and hull.position.y-floor_y>=run.STRIDE.LOW_HEIGHT+.02:
                overhang=footprint(hull)
                tunnel=AStarGrid2D.new()
            else:
                solids.append(footprint(hull))
    if floors.is_empty() or gates.size()!=(5 if run.channel!=null else (3 if reserve else 1)):return
    var lo:=cell(bounds.position)-Vector2i(2,2)
    field=Rect2i(lo,cell(bounds.end)+Vector2i(3,3)-lo)
    ratio=minf(154./(field.size.x*CELL),195./(field.size.y*CELL))
    var canvas:=Vector2(field.size)*CELL*ratio
    view=Rect2(Vector2(CARD_W*.5,122.5)-canvas*.5,canvas)
    anchor=view.position+ratio*(bounds.position-CELL*(Vector2(field.position)-Vector2(.5,.5)))
    _imprint()
    _prepare_graph(network)
    if tunnel!=null:_prepare_graph(tunnel)
    good=true
    _refresh(true)
    print("TRAFFIC hulls=",floors.size()," fixed=",solids.size()," gates=",gates.size()," area=",bounds," cells=",field.size," block=",locked)

func _prepare_graph(graph:AStarGrid2D)->void:
    graph.region=field
    graph.cell_size=Vector2.ONE*CELL
    graph.diagonal_mode=AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
    graph.default_compute_heuristic=AStarGrid2D.HEURISTIC_OCTILE
    graph.default_estimate_heuristic=AStarGrid2D.HEURISTIC_OCTILE
    graph.update()

func _imprint()->void:
    # The image shows actual free floor, not the navigation radius.
    var img:=Image.create(field.size.x,field.size.y,false,Image.FORMAT_RGBA8)
    var shade:=Color("#42433d")
    for patch in floors:
        var tile:=cover(patch)
        tile.position-=field.position
        img.fill_rect(tile,shade)
    for hull in solids:
        var tile:=cover(hull)
        tile.position-=field.position
        img.fill_rect(tile,Color.TRANSPARENT)
    # Produce a continuous, one-cell inside contour on the union of slabs.
    for z in range(1,field.size.y-1):
        for x in range(1,field.size.x-1):
            if img.get_pixel(x,z).a>0. and (img.get_pixel(x-1,z).a==0. or img.get_pixel(x+1,z).a==0. or img.get_pixel(x,z-1).a==0. or img.get_pixel(x,z+1).a==0.):
                img.set_pixel(x,z,Color("#b0ab9d"))
    shape_tex=ImageTexture.create_from_image(img)
    texture_filter=CanvasItem.TEXTURE_FILTER_NEAREST

func _blocks()->int:
    var mask:=0
    for i in leaves.size():
        var gate:=leaves[i]
        if gate==power.barrier:
            if not power.opened or not gate.disabled:mask|=1<<i
        elif i>=2:
            # Earliest full passage is the physical underside of each lift.
            if not gate.disabled and box(gate).position.y<floor_y+height+.02:mask|=1<<i
        elif not reserve.open or (not gate.disabled and box(gate).position.y<floor_y+height+.02):
            mask|=1<<i
    return mask

func _build(mask:int)->void:
    locked=mask
    _bake(network,mask)
    if tunnel!=null:
        _bake(tunnel,mask)
        # Navigation for an upright actor never ignores the real cross-member.
        network.fill_solid_region(cover(overhang,radius+.018))

func _bake(graph:AStarGrid2D,mask:int)->void:
    graph.fill_solid_region(field,true)
    for patch in floors:graph.fill_solid_region(cover(patch),false)
    for hull in solids:graph.fill_solid_region(cover(hull,radius+.018))
    for i in gates.size():
        if mask&(1<<i):graph.fill_solid_region(cover(gates[i],radius+.018))

func _near(world:Vector2,mesh:AStarGrid2D=null)->Vector2i:
    if mesh==null:mesh=network
    var entry:=cell(world)
    if field.has_point(entry) and not mesh.is_point_solid(entry):return entry
    var best:=.45*.45
    var result:=NIL
    for i in range(-3,4):
        for j in range(-3,4):
            var pt:=entry+Vector2i(i,j)
            if not field.has_point(pt) or mesh.is_point_solid(pt):continue
            var cost:=world.distance_squared_to(Vector2(pt)*CELL)
            if cost<best:
                best=cost
                result=pt
    return result

func _job()->String:
    reply_path=run.contract.reply_goal() if run.contract!=null else ""
    optional=false
    aside=""
    var side:float=-1. if run.required==0 else 1.
    if run.contract!=null and run.contract.need_relay():
        finish=xz(pins[run.required])-Vector2(.79*side,0.)
        label="Сигнал "+("А" if side<0. else "Б")
        return "signal"
    if not run.connected:
        finish=xz(pins[run.required])-Vector2(.79*side,0.)
        label="Линия "+("А" if side<0. else "Б")
        return "line"
    var reserve_closed:bool=reserve!=null and (locked&3)!=0
    if reserve_closed and reserve.started:
        label="Подъём решёток"
        return "lifting"
    var retrieve:bool=run.bank.due and not run.bank.picked and (source.y> -15.2 or reply_path=="locker")
    if retrieve and (not reserve_closed or reserve.stock==0 or side*source.x>5.04 or (run.contract!=null and run.contract.phase==2)):
        optional=true
        marker=xz(run.bank.target)-Vector2(0.,.947)
        aside="Тайник +2"
    if run.contract!=null and run.contract.phase==1 and not run.cache_active and not retrieve:
        optional=true
        marker=xz(pins[1-run.required])+Vector2(.79*side,0.)
        aside="Запись %d с"%run.record_limit
    if reserve_closed:
        finish=xz(reserve.control)-Vector2(.805*side,0.)
        label="Резерв "+("А" if side<0. else "Б")
        if reserve.stock>0 and not optional:
            aside="За один код"
            marker=xz(reserve.direct)+Vector2(0.,.915)
            optional=true
        return "switch"
    if run.contract!=null and run.contract.need_decode():
        var answer:=xz(reserve.control)-Vector2(.805*side,0.)
        if run.contract.guide_decode():
            finish=answer
            label="Ответ"
            return "decode"
        optional=true
        marker=answer
        aside="Ответ"
    if not power.powered:
        finish=pwr_pos-Vector2(.80,0.)
        label="Питание" if not power.starting else "Запуск"
        return "power"
    if run.contract!=null and run.contract.phase==3 and not run.contract.live and not run.bank.can_bank():
        optional=true
        marker=pwr_pos-Vector2(.80,0.)
        aside="Повтор" if run.contract.expired else "Сеанс 22 с"
    if reply_path.is_empty() and run.bank.can_bank() and not run.bank.sealed:
        optional=true
        marker=xz(run.bank.receiver)+Vector2(.873,0.)
        aside="В тайник"
    if locked&(1<<(leaves.size()-1)):
        finish=air_pos+Vector2(-.28,.82)
        label="Шлюз" if not (power.opened or power.opening) else "Открытие шлюза"
        return "lever"
    finish=back_pos
    label="В хаб"
    return "exit"

func _choose()->String:
    var primary:=_job()
    low_goal=false
    var lane=run.channel
    if lane!=null and lane.active[1] and source.x*lane.dir>5.42 and source.y> -4.85 and primary!="lifting":
        optional=true
        aside="Подъём" if locked&8 else "Из рукава"
        marker=Vector2((6.03 if locked&8 else 4.15)*lane.dir,lane.NEAR)
    elif lane!=null and lane.seeking() and primary!="lifting":
        var wing:float=lane.dir
        # Never replace the regular exit. Show the alternative only when
        # approaching this independent gallery or already committed to it.
        optional=true
        aside="Прыжки +1"
        if locked&4:
            marker=Vector2(4.17*wing,lane.REAR)
            aside="Подъём"
        elif lane.failed:
            marker=Vector2(lane.CENTRE*wing,lane.NEAR)
            aside="К выходу"
        elif not lane.engaged or source.x*wing<7.61:
            marker=Vector2(lane.CENTRE*wing,lane.REAR)
        else:
            marker=Vector2(lane.CENTRE*wing,-7.60 if lane.next_band==0 else lane.NEAR)
            aside="Прыжок 1" if lane.next_band==0 else "Прыжок 2"
    if tunnel!=null and primary!="lifting" and run.connected and not run.cache_active and not power.powered:
        var dir:float=-1. if run.required==0 else 1.
        var u:=source.x*dir
        # Approach the crossover from the active side. The second route is
        # opt-in. Never replace the objective or remove an active story task.
        if u> -1.99 and u<4.70 and absf(source.y-overhang.get_center().y)<.84 and (u<2.09 or heading.x*dir<-.63):
            optional=true
            low_goal=true
            marker=xz(pins[1-run.required])+Vector2(.79*dir,0.)
            aside="Ctrl • Запись"
    return primary

func _walk(start:Vector2i,end:Vector2,mesh:AStarGrid2D=null)->PackedVector2Array:
    if mesh==null:mesh=network
    var dest:=_near(end,mesh)
    if start==NIL or dest==NIL:return PackedVector2Array()
    return mesh.get_point_path(start,dest)

func _refresh(force:=false)->void:
    source=xz(actor.global_position)
    heading=xz(-eye.global_basis.z).normalized()
    var mask:=_blocks()
    if locked!=mask or force:
        _build(mask)
        force=true
    var crossing:=tunnel!=null and cover(overhang,radius+.018).has_point(cell(source)) and eye.position.y<1.2
    if crossing!=under:
        under=crossing
        force=true
    var previous:=aside
    var state:=_choose()
    if state!=job or force or previous!=aside:
        job=state
        force=true
    var start:=cell(source)
    if force or (last!=start and elapsed>=.115):
        last=start
        elapsed=0.
        var t0:=Time.get_ticks_usec()
        var primary:AStarGrid2D=tunnel if under else network
        var other:AStarGrid2D=tunnel if under or low_goal else network
        route=_walk(_near(source,primary),finish,primary) if job!="lifting" else PackedVector2Array()
        shortcut=_walk(_near(source,other),marker,other) if optional else PackedVector2Array()
        solves+=1
        path_cost_us+=Time.get_ticks_usec()-t0
        force=true
    if force or draw_in<=0.:
        draw_in=.033
        queue_redraw()

func flip()->void:
    active=not active
    visible=active and good
    if visible:_refresh(true)

func _process(delta:float)->void:
    if not active or not good or run.escaped or run.relay.changing:return
    elapsed+=delta
    draw_in-=delta
    _refresh()

func _text(at:Vector2,s:String,tint:Color,align:=HORIZONTAL_ALIGNMENT_LEFT,w:=172.,px:=15)->void:
    draw_string(font,at,s,align,w,px,tint)
func _trail(points:PackedVector2Array,tint:Color,dotted:=false)->float:
    if points.is_empty():return -1.
    var poly:=PackedVector2Array()
    var total:=0.
    var gap:=0.
    for i in points.size():
        if i!=0:
            var d:=points[i].distance_to(points[i-1])
            gap+=d
            total+=d
        var p:=screen(points[i])
        if dotted:
            if gap>.717:
                gap=0.
                draw_circle(p,1.34,tint,true,-1.,true)
        else:poly.append(p)
    if not dotted and poly.size()>1:
        draw_polyline(poly,Color("#101211ce"),3.8,true)
        draw_polyline(poly,tint,1.74,true)
    var end:=screen(points[-1])
    var mark:=PackedVector2Array([end+Vector2.UP*4.55,end+Vector2.RIGHT*4.55,end+Vector2.DOWN*4.55,end+Vector2.LEFT*4.55,end+Vector2.UP*4.55])
    draw_colored_polygon(mark.slice(0,4),CARDBASE)
    draw_polyline(mark,tint,1.72,true)
    return total

# Keep the ordinary extraction and the accepted call on different paths.
# The solid route is the active goal. The dotted route is always optional.
# Routes use the two live collision-checked chains, never straight-line guesses.
func follows_reply()->bool:
    return not reply_path.is_empty() and ((job=="decode" and not route.is_empty()) or (optional and not shortcut.is_empty()))

func lead_chain()->PackedVector2Array:
    return shortcut if follows_reply() and job!="decode" else route

func lead_title()->String:
    if not follows_reply():return label
    return "Тайник" if reply_path=="locker" else "Ответ"

func _draw()->void:
    if not good or not active:return
    draw_rect(Rect2(Vector2.ZERO,size),CARDBASE)
    draw_rect(Rect2(Vector2.ZERO,size),GRID,false,1.)
    var follow:=follows_reply()
    var swap:=follow and job!="decode"
    var lead:=CODE if follow else PATH
    var other:=PATH if follow else CODE
    draw_rect(Rect2(0.,0.,41.,2.),lead)
    _text(Vector2(11,19),"СИГНАЛ" if follow else "КАРТА",lead if follow else FAINT,HORIZONTAL_ALIGNMENT_LEFT,120.,14)
    _text(Vector2(104,19),"M",FAINT,HORIZONTAL_ALIGNMENT_RIGHT,57.,14)
    draw_texture_rect(shape_tex,view,false)
    if run.channel!=null:
        for i in 2:
            var a:=screen(xz(run.channel.pads[i].global_position))
            var colour:=WRONG if run.channel.failed else (CODE if run.channel.next_band>i else Color("#bc9b63"))
            draw_line(a-Vector2(4.,0.),a+Vector2(4.,0.),colour,1.51,true)
    var second:float
    var distance:float
    if follow:
        second=_trail(route if swap else shortcut,other,true)
        distance=_trail(lead_chain(),lead)
    else:
        distance=_trail(route,PATH)
        second=_trail(shortcut,CODE,true)
    # Any unresolved gate is solid red even after an interaction. A raised
    # shutter has two small green posts at the edges, never a bar across it.
    for i in gates.size():
        var gate:=gates[i]
        var center:=screen(gate.get_center())
        var axis:=Vector2.RIGHT if gate.size.x>gate.size.y else Vector2.DOWN
        var off:=axis*maxf(5.3,maxf(gate.size.x,gate.size.y)*ratio*.5)
        if locked&(1<<i):
            draw_line(center-off,center+off,CARDBASE,5.,true)
            draw_line(center-off,center+off,WRONG,2.62,true)
            draw_line(center-Vector2(2.66,2.66),center+Vector2(2.66,2.66),WRONG,1.64,true)
            draw_line(center+Vector2(-2.66,2.66),center+Vector2(2.66,-2.66),WRONG,1.64,true)
        else:
            draw_circle(center-off,1.96,CODE,true,-1.,true)
            draw_circle(center+off,1.96,CODE,true,-1.,true)
    if tunnel!=null:
        # A yellow low lintel, not a closed shutter. Edges read from the
        # actual collision rather than painted-in wall coordinates.
        var head:=screen(overhang.get_center())
        var h:=overhang.size.y*ratio*.5
        for end in [-1.,1.]:
            var lip:=head+Vector2(0.,end*h)
            draw_line(lip-Vector2(2.27,0.),lip+Vector2(2.27,0.),PATH,1.44,true)
        draw_circle(head,1.55,CODE if under else PATH,true,-1.,true)
    var p:=screen(source)
    var v:=heading.orthogonal()
    var arrow:=PackedVector2Array([p+heading*7.54,p+v*4.97-heading*4.87,p-heading*2.32,p-v*4.97-heading*4.87])
    var shadow:=PackedVector2Array()
    for q in arrow:shadow.append(p+(q-p)*1.35)
    draw_colored_polygon(shadow,Color("#101211"))
    draw_colored_polygon(arrow,PLAYER)
    draw_line(Vector2(11,225),Vector2(163,225),GRID,1.)
    _text(Vector2(11,242),lead_title(),lead,HORIZONTAL_ALIGNMENT_LEFT,137.,16)
    if distance>=0.:_text(Vector2(100,242),"%.1f м"%distance,lead,HORIZONTAL_ALIGNMENT_RIGHT,62.)
    if second>=0.:
        _text(Vector2(11,259),label if swap else aside,other,HORIZONTAL_ALIGNMENT_LEFT,121.,14)
        _text(Vector2(100,259),"%.1f м"%second,other,HORIZONTAL_ALIGNMENT_RIGHT,62.,14)
    elif job=="lifting" or power.opening:
        _text(Vector2(11,259),"Открывается",FAINT,HORIZONTAL_ALIGNMENT_LEFT,181.,14)
    elif not run.cache_active and run.connected and not power.powered:
        var extra:=screen(xz(pins[1-run.required])-Vector2(.79 if run.required==0 else -.79,0.))
        draw_rect(Rect2(extra-Vector2(3.25,3.25),Vector2(6.5,6.5)),CODE,false,1.72)
        draw_rect(Rect2(12,250,7,7),CODE,false,1.55)
        _text(Vector2(28,259),"Архив · %d с"%run.record_limit,CODE,HORIZONTAL_ALIGNMENT_LEFT,134.,14)
    elif locked>0:
        draw_line(Vector2(12,254),Vector2(21,254),WRONG,2.62)
        _text(Vector2(28,259),"Проход закрыт",FAINT,HORIZONTAL_ALIGNMENT_LEFT,154.,14)
    else:_text(Vector2(11,259),"Путь открыт",CODE,HORIZONTAL_ALIGNMENT_LEFT,171.,14)
