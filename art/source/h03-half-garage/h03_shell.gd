extends Node3D
## H03/V14 layout. Marker contract uses local +Z as prop front; manifests are optional.
const CEIL_HEIGHT := 4.45
const WALL_WIDTH := .22
const SCALE := 33.9
const BLUEPRINT_ORIGIN := Vector2(608,632)
const ORIGINAL_SPAWN := Vector3(0,.1,3)
const ORIGINAL_EXPEDITION := Vector3(0,1.36,-6.14)
const ORIGINAL_SERVICE := Vector3(2.926,0,1.58)
const MAT_SHADER := preload("res://h03_shell.gdshader")
const PACK_MAP := "res://h03_assets/placements.json"

var markers: Dictionary = {}
var shell_assets: Dictionary = {}
var slab_mat: Material
var wall_mat: Material
var ceiling_mat: Material
var trim_mat: Material
var stripe_mat: Material
var zone_mats: Dictionary = {}
var ceiling: Node3D
var populated:=false

func _ready() -> void:
    build()

func point(p: Vector2) -> Vector2:
    var q := (p-BLUEPRINT_ORIGIN)/SCALE
    q.y+=3.
    return q

func at(p: Vector2,y: float=0.) -> Vector3:
    var a:=point(p)
    return Vector3(a.x,y,a.y)

func mat(col: Color,lower: Color,is_wall:=false,floor_plane:=false) -> ShaderMaterial:
    var m:=ShaderMaterial.new()
    m.shader=MAT_SHADER
    m.set_shader_parameter("concrete",VisualServerColor(col))
    m.set_shader_parameter("lower",VisualServerColor(lower))
    m.set_shader_parameter("wainscot",is_wall)
    m.set_shader_parameter("slab",floor_plane)
    return m

func VisualServerColor(c: Color) -> Vector3:
    return Vector3(c.r,c.g,c.b)

func basic(col: Color, emissive: bool=false) -> StandardMaterial3D:
    var m:=StandardMaterial3D.new()
    m.albedo_color=col
    m.roughness=.84
    if emissive:
        m.emission_enabled=true
        m.emission=col
        m.emission_energy_multiplier=.45
    return m

func build() -> void:
    if populated:return
    populated=true
    slab_mat=mat(Color("#67645b"),Color("#545852"),false,true)
    wall_mat=mat(Color("#73746a"),Color("#465247"),true)
    ceiling_mat=mat(Color("#5a5a51"),Color("#5a5a51"),false,true)
    trim_mat=basic(Color("#444b43"))
    stripe_mat=basic(Color("#aa8651"))
    var plan := PackedVector2Array([
        Vector2(517,322),Vector2(674,322),Vector2(765,413),Vector2(765,474),
        Vector2(791,474),Vector2(791,506),Vector2(800,506),Vector2(800,383),
        Vector2(1075,383),Vector2(1075,603),Vector2(1002,603),Vector2(1002,832),
        Vector2(789,832),Vector2(789,744),Vector2(756,744),Vector2(756,605),
        Vector2(701,605),Vector2(701,750),Vector2(517,750),Vector2(517,580),
        Vector2(438,580),Vector2(438,742),Vector2(131,742),Vector2(131,326),
        Vector2(438,326),Vector2(438,482),Vector2(517,482)
    ])
    var poly := PackedVector2Array()
    for p in plan:poly.append(point(p))
    surface("Continuous slab",poly,0.,slab_mat,self,false,true)
    ceiling=Node3D.new()
    ceiling.name="Ceiling"
    add_child(ceiling)
    surface("Ceiling plane",poly,CEIL_HEIGHT,ceiling_mat,ceiling,true,false)
    for i in range(plan.size()):
        var j:=(i+1)%plan.size()
        # The polygon closes the center arrival and expedition. Doors use the original anchors.
        wall(plan[i],plan[j])
    # Connectors remain open: five-card room and four-blueprint room split here.
    wall(Vector2(131,535),Vector2(346,535))
    header(Vector2(346,535),Vector2(438,535))
    # Archive joins the open service heading and a correctly separated preparation area.
    wall(Vector2(800,510),Vector2(834,510))
    header(Vector2(834,510),Vector2(926,510))
    wall(Vector2(926,510),Vector2(1075,510))
    wall(Vector2(933,510),Vector2(933,545))
    header(Vector2(933,545),Vector2(933,637))
    wall(Vector2(933,637),Vector2(933,699))
    wall(Vector2(789,699),Vector2(824,699))
    header(Vector2(824,699),Vector2(921,699))
    wall(Vector2(921,699),Vector2(1002,699))
    header(Vector2(517,482),Vector2(517,580))
    # Keep the z=1.58 service sightline clear; the bevel is not a prop board.
    var start_px:=632.+(ORIGINAL_SERVICE.z-3.)*SCALE
    header(Vector2(701,start_px-24),Vector2(701,start_px+25))
    build_portal_surround()
    build_markers()
    build_lighting()
    build_signage()
    mount_assets()

func surface(n: String, poly: PackedVector2Array, h: float, m: Material, parent: Node3D, underside: bool, collision: bool) -> void:
    var indices:=Geometry2D.triangulate_polygon(poly)
    assert(indices.size()>0)
    var st:=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var faces:=PackedVector3Array()
    for i in range(0,indices.size(),3):
        var a:=poly[indices[i]]
        var b:=poly[indices[i+1]]
        var c:=poly[indices[i+2]]
        var up:=(Vector3(b.x-a.x,0,b.y-a.y).cross(Vector3(c.x-a.x,0,c.y-a.y))).y>0
        var cycle:=[a,b,c] if up==underside else [a,c,b]
        # Godot mesh front faces are clockwise. Explicit normals stabilize material normals.
        for q:Vector2 in cycle:
            var v:=Vector3(q.x,h,q.y)
            faces.append(v)
            st.set_normal(Vector3.DOWN if underside else Vector3.UP)
            st.set_uv(q*.25)
            st.add_vertex(v)
    var mesh:=MeshInstance3D.new()
    mesh.name=n
    mesh.mesh=st.commit()
    mesh.material_override=m
    parent.add_child(mesh)
    if collision:
        var body:=StaticBody3D.new()
        body.name=n+" collision"
        var shape:=ConcavePolygonShape3D.new()
        shape.backface_collision=true
        shape.set_faces(faces)
        var col:=CollisionShape3D.new()
        col.shape=shape
        body.add_child(col)
        parent.add_child(body)

func block(center: Vector3,size: Vector3,m: Material,is_solid: bool,yaw:float=0.) -> Node3D:
    var obj:Node3D=StaticBody3D.new() if is_solid else Node3D.new()
    obj.position=center
    obj.rotation.y=yaw
    add_child(obj)
    var mesh:=MeshInstance3D.new()
    var b:=BoxMesh.new()
    b.size=size
    mesh.mesh=b
    mesh.material_override=m
    obj.add_child(mesh)
    if is_solid:
        var shape:=BoxShape3D.new()
        shape.size=size
        var col:=CollisionShape3D.new()
        col.shape=shape
        obj.add_child(col)
    return obj

func wall(a: Vector2,b: Vector2,from_y:float=0.,to_y:float=CEIL_HEIGHT) -> void:
    var A:=point(a)
    var B:=point(b)
    var d:=B-A
    var m:=(A+B)*.5
    block(Vector3(m.x,(from_y+to_y)*.5,m.y),Vector3(d.length()+WALL_WIDTH*.70,to_y-from_y,WALL_WIDTH),wall_mat,true,-atan2(d.y,d.x))

func header(a:Vector2,b:Vector2) -> void:
    wall(a,b,3.01)
    var A:=point(a)
    var B:=point(b)
    var d:=B-A
    var m:=(A+B)*.5
    block(Vector3(m.x,3.02,m.y),Vector3(d.length()+.07,.15,.35),trim_mat,false,-atan2(d.y,d.x))

func build_portal_surround() -> void:
    # Architectural frame only; an installed game-airlock scene owns the door and interaction.
    for pz in [ORIGINAL_EXPEDITION.z+.13,at(Vector2(608,750)).z-.13]:
        block(Vector3(-1.22,1.55,pz),Vector3(.19,3.10,.24),trim_mat,false)
        block(Vector3(1.22,1.55,pz),Vector3(.19,3.10,.24),trim_mat,false)
        block(Vector3(0,3.11,pz),Vector3(2.62,.21,.24),trim_mat,false)
        block(Vector3(0,3.24,pz),Vector3(1.32,.035,.16),basic(Color("#dabe81"),true),false)

func mark(id:String,p:Vector3,yaw:float,details:Dictionary={}) -> Marker3D:
    var n:=Marker3D.new()
    n.name=id
    n.position=p
    n.rotation.y=yaw
    for k: String in details:n.set_meta(k,details[k])
    add_child(n)
    markers[id]=n
    return n

func build_markers() -> void:
    mark("spawn",ORIGINAL_SPAWN,0.)
    mark("arrival",at(Vector2(608,746)),PI)
    mark("expedition",ORIGINAL_EXPEDITION,0.,{"interaction":"expedition"})
    mark("service_entry",ORIGINAL_SERVICE,-PI*.5)
    mark("garage_entry",at(Vector2(517,550)),PI*.5)
    mark("agent",at(Vector2(729,378)), -PI*.25,{"interaction":"agent","mount":"flush_wall"})
    mark("rewards",at(Vector2(760,525)),-PI*.5,{"interaction":"rewards"})
    for i in range(5):
        var id:="cards_%02d"%(i+1)
        var n:=mark(id,at(Vector2(167+51*i,730)),PI,{"slot":i+1,"case_height":3.108,"opening_clearance":2.4,"interaction":"cards"})
        button_mount(n)
    for i in range(4):
        var id:="blueprints_%02d"%(i+1)
        var n:=mark(id,at(Vector2(189+60*i,339)),0.,{"slot":i+1,"case_height":3.108,"opening_clearance":2.4,"interaction":"blueprints"})
        button_mount(n)
    mark("garage_bench",at(Vector2(151,471)),PI*.5)
    mark("garage_rack",at(Vector2(162,549)),0.)
    for i in range(3):
        mark("archive_case_%02d"%(i+1),at(Vector2(825+34*i,398)),0.,{"interaction":"archive"})
    mark("archive_pc",at(Vector2(1016,402)),0.)
    mark("archive_chair",at(Vector2(1018,431)),PI)
    mark("prep_bench",at(Vector2(1045,523)),0.)
    mark("prep_terminal",at(Vector2(949,523)),0.,{"interaction":"preparation"})
    mark("service_cabinet",at(Vector2(920,660)),-PI*.5,{"interaction":"service"})
    mark("range_entry",at(Vector2(869,701)),0.,{"interaction":"training_range"})
    for i in range(3):
        mark("range_target_%02d"%(i+1),at(Vector2(882+35*i,820)),PI)

func button_mount(parent: Marker3D) -> void:
    var button:=Marker3D.new()
    button.name="button_socket"
    button.position=Vector3(.36244,2.474,.1026) # parked cross, top row; interaction follows the moving mesh
    parent.add_child(button)

func mount_assets() -> void:
    if not FileAccess.file_exists(PACK_MAP):
        print("H03_ASSETS manifest absent; sockets only")
        return
    var data=JSON.parse_string(FileAccess.get_file_as_string(PACK_MAP))
    if not data is Dictionary:return
    for id in data:
        if not markers.has(id):continue
        var spec=data[id]
        if not spec is Dictionary:continue
        var path:=str(spec.get("path",""))
        if not path.begins_with("res://") or not ResourceLoader.exists(path):
            printerr("H03_ASSET_MISSING ",id," ",path)
            continue
        var sc:=load(path) as PackedScene
        if sc==null:continue
        var prop:=sc.instantiate() as Node3D
        if prop==null:continue
        var marker:Marker3D=markers[id]
        marker.add_child(prop)
        var scale_spec:Variant=spec.get("scale",1.0)
        if scale_spec is Array and scale_spec.size()==3:
            prop.scale=Vector3(scale_spec[0],scale_spec[1],scale_spec[2])
        else:prop.scale=Vector3.ONE*float(scale_spec)
        var off:Variant=spec.get("offset",[0,0,0])
        prop.position=Vector3(off[0],off[1],off[2])
        prop.rotation.y=deg_to_rad(float(spec.get("yaw_deg",0.)))
        if spec.has("collision"):
            var q:Variant=spec.collision
            if q is Array and q.size()==3:
                var c:=StaticBody3D.new()
                marker.add_child(c)
                var inst:=CollisionShape3D.new()
                var vol:=BoxShape3D.new()
                vol.size=Vector3(q[0],q[1],q[2])
                inst.shape=vol
                inst.position.y=vol.size.y*.5
                c.add_child(inst)
        shell_assets[id]=prop
    print("H03_ASSETS mounted ",shell_assets.size()," / ",data.size())

func build_lighting() -> void:
    var warm:=Color("#f1cc93");var neutral:=Color("#e4dbc2");var cool:=Color("#a8d1c8")
    var points:=[
        [Vector2(605,420),neutral,1.25],[Vector2(606,605),neutral,1.20],[Vector2(460,548),neutral,.94],
        [Vector2(220,418),warm,1.1],[Vector2(365,412),warm,1.1],
        [Vector2(215,649),cool,1.22],[Vector2(360,642),cool,1.07],
        [Vector2(870,439),cool,1.21],[Vector2(1003,438),cool,1.10],
        [Vector2(842,595),neutral,.99],[Vector2(1008,557),neutral,1.20],
        [Vector2(881,763),warm,1.03]
    ]
    for row in points:
        var p:=at(row[0],4.21)
        block(p,Vector3(.32,.11,1.02),trim_mat,false)
        block(p+Vector3(0,-.071,0),Vector3(.22,.017,.84),basic(row[1],true),false)
        var lamp:=OmniLight3D.new()
        lamp.position=p+Vector3(0,-.16,0)
        lamp.light_color=row[1]
        lamp.light_energy=row[2]
        lamp.omni_range=6.7
        lamp.omni_attenuation=1.7
        add_child(lamp)

func signboard(text:String,p:Vector3,yaw:float,accent:Color,width:float) -> void:
    var body:=block(p,Vector3(width,.29,.032),trim_mat,false,yaw)
    var text3:=Label3D.new()
    text3.text=text
    text3.modulate=accent
    text3.outline_size=0
    text3.font_size=42
    text3.pixel_size=.0033
    text3.shaded=true
    text3.alpha_cut=Label3D.ALPHA_CUT_DISCARD
    text3.position.z=.018
    body.add_child(text3)

func paint(a:Vector2,b:Vector2,col:Color,width=.055) -> void:
    var A:=point(a)
    var B:=point(b)
    var c:=(A+B)*.5
    var d:=B-A
    block(Vector3(c.x,.004,c.y),Vector3(d.length(),.004,width),basic(col),false,-atan2(d.y,d.x))

func build_signage() -> void:
    var amber:=Color("#dab276");var teal:=Color("#a2c3b9");var purple:=Color("#c1abc9")
    signboard("ЭКСПЕДИЦИЯ",ORIGINAL_EXPEDITION+Vector3(0,1.63,.19),0.,amber,1.62)
    signboard("ГАРАЖ",at(Vector2(521,550),3.03),PI*.5,teal,1.18)
    signboard("01 КАРТЫ",at(Vector2(396,551),3.04),0.,teal,1.30)
    signboard("02 ЧЕРТЕЖИ",at(Vector2(395,519),3.04),PI,amber,1.48)
    signboard("ПОЛЕВОЙ АРХИВ",at(Vector2(872,514),3.02),0.,purple,1.79)
    signboard("ПОЛИГОН  SH-04",at(Vector2(874,703),3.02),PI,amber,1.62)
    signboard("ПОДГОТОВКА",at(Vector2(930,592),3.03),-PI*.5,teal,1.49)
    paint(Vector2(608,611),Vector2(608,368),amber)
    paint(Vector2(585,552),Vector2(430,552),teal)
    paint(Vector2(430,552),Vector2(359,595),teal)
    paint(Vector2(430,552),Vector2(349,485),amber)
    paint(Vector2(672,590),Vector2(756,590),purple)
    paint(Vector2(756,590),Vector2(870,623),purple)
    paint(Vector2(870,623),Vector2(870,733),amber)
