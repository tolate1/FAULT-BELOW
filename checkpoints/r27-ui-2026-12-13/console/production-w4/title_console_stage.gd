extends Control
## C2 Console production witness A: manufacturable enclosure, fixed native screen and camera.
## Fit memo: object bounds below are measured on the 1672×941 C2 reference.
const REF := Vector2(1672, 941)
# x/y are top-left; w/h are extents, all in fractions of the C2 reference.
const REF_BOUNDS := {
    "body": Rect2(.000,.096,.469,.786), "screen": Rect2(.139,.310,.256,.467),
    "button": Rect2(.392,.454,.042,.081), "shelf": Rect2(.104,.732,.562,.268),
    "keyboard": Rect2(.207,.778,.291,.183), "mouse": Rect2(.479,.759,.078,.063),
    "bench": Rect2(.455,.646,.203,.166), "door": Rect2(.790,.306,.200,.503),
    "fixture": Rect2(.669,.036,.088,.120)
}
const SCREEN_CENTRE := Vector3(-1.1182352,-.1049485,-3.3)
const SCREEN_SPAN := Vector2(1.33657988,1.18039234)
# Columns: right, up, viewer. C2 projected TL/TR/BR/BL ~ (237,291),
# (608,353), (663,667), (283,730); four-corner fit within 4 pixels.
const SCREEN_AXES := Basis(
    Vector3(.57857224,-.03398485,-.81492282),
    Vector3(-.20278399,.96176575,-.18407959),
    Vector3(.79002077,.27175664,.54955938)
)
const FOV := 48.0000
const CLOSE_COVER := .77
const CRT_BOW := .019
# Retain two sanitized stock meshes, never the imported donor scene.
static var _c2_models:Dictionary = {}
static var _shelf_carton: ArrayMesh
static var _shelf_coil: ArrayMesh
var _live := false
var _motion := false
var _screen_zoom := false
var _camera_motion:=true
var _screen_mix:=0.
var _zoom_from:=0.
var _zoom_started:=0
var _quality := 1
var _phase := 0.0
var _container: SubViewportContainer
var _view: SubViewport
var _world: Node3D
var _camera: Camera3D
var _screen: MeshInstance3D
var _glass: ShaderMaterial
var _image: Texture2D

func _ready() -> void:
    mouse_filter = MOUSE_FILTER_IGNORE
    focus_mode = FOCUS_NONE
    resized.connect(_fit)
    visibility_changed.connect(_sync)
    _sync()

func set_live(enabled: bool) -> void:
    _live = enabled
    if is_node_ready():
        _sync()

func set_motion(enabled: bool) -> void:
    _motion = enabled
    _phase = 0.0
    if is_node_ready():
        _pose()
        _sync()

func set_transition(enabled:bool)->void:
    _camera_motion=enabled
    if not enabled:
        _screen_mix=float(_screen_zoom)
        if is_node_ready():_pose()

func set_screen_zoom(enabled: bool) -> void:
    if _screen_zoom == enabled:
        return
    _screen_zoom = enabled
    _phase = 0.0
    if not _camera_motion or not is_instance_valid(_camera):
        _screen_mix=float(enabled)
    else:
        _zoom_from=_screen_mix
        _zoom_started=Time.get_ticks_msec()
    if is_node_ready():
        _pose()
        _sync()

func set_quality(level: Variant) -> void:
    if level is bool:
        _quality = 2 if level else 0
    elif level is String:
        _quality = 0 if str(level).to_lower() == "low" else (2 if str(level).to_lower() == "high" else 1)
    else:
        _quality = clampi(int(level),0,2)
    _fit()

func set_display(texture: Texture2D) -> void:
    _image = texture
    if not is_instance_valid(_glass):
        return
    _glass.set_shader_parameter("picture",_image)
    _glass.set_shader_parameter("live_face",_image!=null)
    # Live textures must be re-rendered even while the camera is static.
    _sync()

func _crt_depth(uv:Vector2)->float:
    var p:Vector2=uv*2.-Vector2.ONE
    return CRT_BOW*maxf(0.,1.-p.x*p.x)*maxf(0.,1.-p.y*p.y)

func _crt_vertex(tool:SurfaceTool, uv:Vector2)->void:
    var p:=uv*2.-Vector2.ONE
    var dzdx:=-4.*CRT_BOW*p.x*(1.-p.y*p.y)/SCREEN_SPAN.x
    var dzdy:=4.*CRT_BOW*p.y*(1.-p.x*p.x)/SCREEN_SPAN.y
    tool.set_normal(Vector3(-dzdx,-dzdy,1.).normalized())
    tool.set_uv(uv)
    tool.add_vertex(Vector3((uv.x-.5)*SCREEN_SPAN.x,(.5-uv.y)*SCREEN_SPAN.y,_crt_depth(uv)))

func _curved_monitor()->ArrayMesh:
    var surface:=SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    const GRID:=24
    for y in GRID:
        for x in GRID:
            var tl:=Vector2(x,y)/GRID
            var tr:=Vector2(x+1,y)/GRID
            var br:=Vector2(x+1,y+1)/GRID
            var bl:=Vector2(x,y+1)/GRID
            for point in [tl,tr,br,tl,br,bl]:
                _crt_vertex(surface,point)
    return surface.commit()

func screen_uv_at(pixel: Vector2) -> Vector2:
    if not is_instance_valid(_camera) or not is_instance_valid(_screen) or not _live or not is_visible_in_tree():
        return Vector2(-1.,-1.)
    if not Rect2(Vector2.ZERO,size).has_point(pixel):
        return Vector2(-1.,-1.)
    var p := pixel * Vector2(_view.size) / size
    var ray_from := _camera.project_ray_origin(p)
    var ray_direction := _camera.project_ray_normal(p)
    var trans := _screen.global_transform
    var plane := Plane(trans.basis.z.normalized(), trans.origin)
    var hit: Variant = plane.intersects_ray(ray_from,ray_direction)
    if hit == null:
        return Vector2(-1.,-1.)
    var inverse:=trans.affine_inverse()
    var point:Vector3=inverse*(hit as Vector3)
    var uv:=Vector2(.5+point.x/SCREEN_SPAN.x,.5-point.y/SCREEN_SPAN.y)
    var local_eye:Vector3=inverse*ray_from
    var local_ray:=inverse.basis*ray_direction
    # Same 19 mm CRT bow used by the visible mesh and native mouse hit.
    if absf(local_ray.z)>.0001:
        for step in 3:
            point=local_eye+local_ray*(_crt_depth(uv)-local_eye.z)/local_ray.z
            uv=Vector2(.5+point.x/SCREEN_SPAN.x,.5-point.y/SCREEN_SPAN.y)
    if uv.x < 0.0 or uv.x > 1.0 or uv.y < 0.0 or uv.y > 1.0:
        return Vector2(-1.,-1.)
    return uv

func _sync() -> void:
    var running := _live and is_visible_in_tree()
    if running and not is_instance_valid(_view):
        _build()
    if is_instance_valid(_view):
        _container.visible = running
        if not running:
            _view.render_target_update_mode = SubViewport.UPDATE_DISABLED
        elif (_motion and not _screen_zoom) or _image is ViewportTexture:
            _view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
        else:
            _view.render_target_update_mode = SubViewport.UPDATE_ONCE
    set_process(running and ((_motion and not _screen_zoom) or not is_equal_approx(_screen_mix,float(_screen_zoom))))

func _fit() -> void:
    if not is_instance_valid(_view):
        return
    var target := [Vector2(960.,540.),Vector2(1760.,990.),Vector2(2560.,1440.)]
    var cap: Vector2 = target[_quality]
    _container.stretch_shrink = maxi(1, ceili(maxf(size.x/cap.x,size.y/cap.y)))
    var aa := Viewport.MSAA_DISABLED
    if _quality == 1:
        aa = Viewport.MSAA_2X
    elif _quality == 2:
        aa = Viewport.MSAA_4X
    _view.msaa_3d = aa
    _view.positional_shadow_atlas_size = 512 if _quality == 0 else 1024
    _pose()
    if _live and is_visible_in_tree() and (not _motion or _screen_zoom) and not _image is ViewportTexture:
        _view.render_target_update_mode = SubViewport.UPDATE_ONCE

func _process(delta: float) -> void:
    _phase = fmod(_phase + minf(delta,.05)*.14, TAU)
    var moving:=not is_equal_approx(_screen_mix,float(_screen_zoom))
    if moving:
        var elapsed:=clampf(float(Time.get_ticks_msec()-_zoom_started)/230.,0.,1.)
        _screen_mix=lerpf(_zoom_from,float(_screen_zoom),elapsed)
    _pose()
    if moving and is_equal_approx(_screen_mix,float(_screen_zoom)):_sync()

func _pose() -> void:
    if not is_instance_valid(_camera):
        return
    var t := sin(_phase) if _motion and not _screen_zoom else 0.0
    var ratio := maxf(.60,size.x/maxf(size.y,1.0))
    var eye:=Vector3(.018*t,0.,0.)
    var yaw:=.0028*t+clampf((1.70-ratio)*.08,0.,.13)
    var base:=Basis(Vector3.UP,yaw)
    var fov0:=rad_to_deg(2.0*atan(tan(deg_to_rad(FOV)*.5)*maxf(1.,1.62/ratio)))
    var cover := minf(CLOSE_COVER, .87 * ratio * SCREEN_SPAN.y / SCREEN_SPAN.x)
    var distance := SCREEN_SPAN.y / (2.0 * tan(deg_to_rad(FOV)*.5) * cover)
    var close:=SCREEN_CENTRE+SCREEN_AXES.z*distance
    var u:=smoothstep(0.,1.,_screen_mix)
    _camera.position=eye.lerp(close,u)
    _camera.basis=base.slerp(SCREEN_AXES.orthonormalized(),u)
    _camera.fov=lerpf(fov0,FOV,u)

func _mat(gray: float, lit := false) -> StandardMaterial3D:
    var mat := StandardMaterial3D.new()
    mat.albedo_color = Color(gray,gray,gray)
    mat.roughness = .96
    mat.metallic_specular = .08
    if lit:
        mat.emission_enabled = true
        mat.emission = Color(gray,gray,gray)
        mat.emission_energy_multiplier = .82
    return mat

func _paint(ink: String, rough := .89) -> StandardMaterial3D:
    var p := StandardMaterial3D.new()
    p.albedo_color = Color(ink)
    p.roughness = rough
    p.metallic_specular = .14
    return p

func _concrete(ink: String, root: String, scale_by: float) -> StandardMaterial3D:
    var mat := _paint(ink,.93)
    var d := root + "_d.jpg"
    var n := root + "_n.jpg"
    var r := root + "_r.jpg"
    if ResourceLoader.exists(d,"Texture2D"):
        mat.albedo_texture = load(d) as Texture2D
        mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
        mat.uv1_triplanar = true
        mat.uv1_world_triplanar = true
        mat.uv1_scale = Vector3.ONE*scale_by
    if ResourceLoader.exists(n,"Texture2D"):
        mat.normal_texture = load(n) as Texture2D
        mat.normal_enabled = true
        mat.normal_scale = .40
    if ResourceLoader.exists(r,"Texture2D"):
        mat.roughness_texture = load(r) as Texture2D
    return mat

func _work_surface() -> ShaderMaterial:
    # The existing untextured stock. Local patina only: no tiling/no wood atlas.
    var surface := ShaderMaterial.new()
    surface.shader = Shader.new()
    surface.shader.code = """shader_type spatial;
render_mode diffuse_burley;
varying vec3 world;
varying vec3 work_p;
vec3 rotate_between(vec3 p,vec3 origin,float yaw){
    vec3 v=p-origin;
    return vec3(cos(yaw)*v.x-sin(yaw)*v.z,v.y,sin(yaw)*v.x+cos(yaw)*v.z);
}
float oval(vec2 p,vec2 c,vec2 r){
    vec2 v=(p-c)/r;
    return exp(-dot(v,v)*1.8);
}
float bench_hash(vec2 p){
    return fract(sin(dot(p,vec2(117.395,41.581)))*43758.5453);
}
float board_fiber(vec2 p){
    vec2 i=floor(p);
    vec2 f=fract(p);
    f=f*f*(3.-2.*f);
    return mix(mix(bench_hash(i),bench_hash(i+vec2(1.,0.)),f.x),
        mix(bench_hash(i+vec2(0.,1.)),bench_hash(i+vec2(1.,1.)),f.x),f.y);
}
float contact(vec2 p,vec2 size){
    vec2 v=max(abs(p)-size,vec2(0.0));
    return exp(-dot(v,v)/.008);
}
void vertex(){
    work_p=VERTEX;
    world=(MODEL_MATRIX*vec4(VERTEX,1.0)).xyz;
}
void fragment(){
    vec3 tone=vec3(.395,.326,.286);
    if (work_p.y>.045) {
        bool front=world.z>-5.1;
        vec2 p=work_p.xz;
        if(front){
            vec3 key=rotate_between(world,vec3(-.7656,-1.066,-3.306),.91722);
            vec3 pad=rotate_between(world,vec3(.121,-1.055,-4.124),.40);
            float touch=max(contact(key.xz,vec2(.62,.408)),contact(pad.xz,vec2(.285,.29)));
            float hand=oval(p,vec2(.57,.40),vec2(.67,.38))*.18
                +oval(p,vec2(-.38,.73),vec2(.39,.13))*.105;
            float scrape=oval(p,vec2(.93,.74),vec2(.132,.032))*.11
                +oval(p,vec2(.775,.672),vec2(.05,.018))*.055;
            tone*=1.0-touch*.34+hand+scrape;
        } else {
            vec3 vise=rotate_between(world,vec3(.18,-1.079,-6.78),-.19);
            float pinch=contact(vise.xz,vec2(.277,.175));
            float stain=oval(p,vec2(-.12,.12),vec2(.341,.448))*.23
                +oval(p,vec2(.31,-.58),vec2(.247,.299))*.095;
            float worn=oval(p,vec2(-.22,.92),vec2(.39,.27))*.21;
            // Elongated, irregular planer marks on this one old timber slab.
            // No tiled clouds; the material remains matte even in this key.
            vec2 fibers=vec2(p.x*52.+sin(p.y*2.1)*.64,p.y*5.3);
            float grain=(board_fiber(fibers)-.5)*.043;
            grain+=(board_fiber(fibers*vec2(.43,1.32)+vec2(11.1,21.3))-.5)*.021;
            float hand=oval(p,vec2(.18,.56),vec2(.65,.94));
            float alias_safe=1.-clamp(fwidth(p.x)*28.,0.,1.);
            float scar=oval(p,vec2(-.21,.56),vec2(.10,.024))*.065
                +oval(p,vec2(.28,.91),vec2(.105,.025))*.044;
            tone*=1.0-.35*pinch-stain+worn+grain*alias_safe*(.70+.30*hand)+scar;
        }
    } else {
        tone*=.91;
    }
    ALBEDO=tone;
    ROUGHNESS=.91;
    SPECULAR=.18;
}"""
    return surface

func _emit(ink: String, glow: String, strength: float) -> StandardMaterial3D:
    var p := _paint(ink)
    p.emission_enabled = true
    p.emission = Color(glow)
    p.emission_energy_multiplier = strength
    return p

func _type(label: String, at: Vector3, font_size: int, pixels: float,
        ink: String, parent: Node3D, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
    var sign_text := Label3D.new()
    sign_text.text = label
    sign_text.pixel_size = pixels
    sign_text.font_size = font_size
    sign_text.outline_size = 0
    sign_text.modulate = Color(ink)
    sign_text.horizontal_alignment = align
    sign_text.alpha_cut = Label3D.ALPHA_CUT_DISCARD
    sign_text.position = at
    if ResourceLoader.exists("res://relay/OpenSans-CondBold.ttf", "Font"):
        sign_text.font = load("res://relay/OpenSans-CondBold.ttf") as Font
    parent.add_child(sign_text)

func _box(at: Vector3, extent: Vector3, mat: Material, axes := Basis.IDENTITY, parent: Node3D = null) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = extent
    item.mesh = mesh
    item.material_override = mat
    item.transform = Transform3D(axes,at)
    if parent == null:
        _world.add_child(item)
    else:
        parent.add_child(item)
    return item

func _facet(surface: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
    var normal := (b-a).cross(c-a).normalized()
    for point in [a,c,b,a,d,c]:
        surface.set_normal(normal)
        surface.add_vertex(point)

func _chamfer(at: Vector3, size_by: Vector3, mat: Material, parent: Node3D, bevel := .005) -> void:
    # Front machined facet only. Overall bounds are those of the accepted grey.
    var h := size_by*.5
    var mid: Array[Vector3] = [
        Vector3(-h.x,-h.y,h.z-bevel), Vector3(h.x,-h.y,h.z-bevel),
        Vector3(h.x,h.y,h.z-bevel), Vector3(-h.x,h.y,h.z-bevel)]
    var cap: Array[Vector3] = [
        Vector3(-h.x+bevel,-h.y+bevel,h.z), Vector3(h.x-bevel,-h.y+bevel,h.z),
        Vector3(h.x-bevel,h.y-bevel,h.z), Vector3(-h.x+bevel,h.y-bevel,h.z)]
    var back: Array[Vector3] = [
        Vector3(-h.x,-h.y,-h.z), Vector3(h.x,-h.y,-h.z),
        Vector3(h.x,h.y,-h.z), Vector3(-h.x,h.y,-h.z)]
    var builder := SurfaceTool.new()
    builder.begin(Mesh.PRIMITIVE_TRIANGLES)
    _facet(builder,cap[0],cap[1],cap[2],cap[3])
    _facet(builder,back[3],back[2],back[1],back[0])
    for i in range(4):
        var j := (i+1)%4
        _facet(builder,back[i],back[j],mid[j],mid[i])
        _facet(builder,mid[i],mid[j],cap[j],cap[i])
    var item := MeshInstance3D.new()
    item.mesh = builder.commit()
    item.position = at
    item.material_override = mat
    parent.add_child(item)

func _tube(at: Vector3, radius: float, length: float, mat: Material, parent: Node3D,
        axes := Basis.IDENTITY) -> void:
    var item := MeshInstance3D.new()
    var stem := CylinderMesh.new()
    stem.top_radius = radius
    stem.bottom_radius = radius
    stem.height = length
    stem.radial_segments = 16
    stem.rings = 0
    item.mesh = stem
    item.material_override = mat
    item.transform = Transform3D(axes,at)
    parent.add_child(item)

func _knob(at: Vector3, radius: float, depth: float, mat: Material, parent: Node3D) -> void:
    var knob := MeshInstance3D.new()
    var mesh := CylinderMesh.new()
    mesh.top_radius = radius
    mesh.bottom_radius = radius
    mesh.height = depth
    mesh.radial_segments = 12
    mesh.rings = 0
    knob.mesh = mesh
    knob.material_override = mat
    knob.position = at
    knob.rotation.x = PI*.5
    parent.add_child(knob)

func _turned(at:Vector3, profile:PackedVector2Array, mat:Material, parent:Node3D, segments:=36) -> MeshInstance3D:
    # Ordered profile (radius, height) from rear shoulder to front cap.
    # Actual sloping normals across adjoining rings; no fake brush or glow texture.
    var surface:=SurfaceTool.new()
    surface.begin(Mesh.PRIMITIVE_TRIANGLES)
    for ring_id in range(profile.size()-1):
        for face_id in range(segments):
            for corner in [Vector2i(0,0),Vector2i(0,1),Vector2i(1,1),Vector2i(0,0),Vector2i(1,1),Vector2i(1,0)]:
                var index: int = ring_id+int(corner.y)
                var a:=float(face_id+corner.x)*TAU/float(segments)
                var radial:=Vector2(cos(a),sin(a))
                var slope:=profile[mini(index+1,profile.size()-1)]-profile[maxi(index-1,0)]
                var normal:Vector3=Vector3(slope.y*radial.x,slope.y*radial.y,-slope.x).normalized()
                surface.set_normal(normal)
                surface.add_vertex(Vector3(radial.x*profile[index].x,radial.y*profile[index].x,profile[index].y))
    var item:=MeshInstance3D.new()
    item.mesh=surface.commit()
    item.position=at
    item.material_override=mat
    parent.add_child(item)
    return item

func _copy_stock_mesh(stock:MeshInstance3D, prefix:String) -> ArrayMesh:
    var selected:=ArrayMesh.new()
    for index in range(stock.mesh.get_surface_count()):
        var mat:=stock.get_active_material(index)
        if mat==null or not mat.resource_name.begins_with(prefix):
            continue
        if mat.resource_name=="TR16 Torn uncoated stock label worn stamp":
            continue
        selected.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,stock.mesh.surface_get_arrays(index))
        selected.surface_set_material(selected.get_surface_count()-1,mat)
    return selected

func _place_stock_item(mesh:ArrayMesh, floor_centre:Vector3, scale_by:float, yaw:float) -> void:
    var m:=MeshInstance3D.new()
    var bounds:=mesh.get_aabb()
    var origin:=Vector3(bounds.get_center().x,bounds.position.y,bounds.get_center().z)
    var basis:=Basis(Vector3.UP,yaw).scaled(Vector3.ONE*scale_by)
    m.mesh=mesh
    m.transform=Transform3D(basis,floor_centre-basis*origin)
    _world.add_child(m)

func _try_original_shelf_stock() -> bool:
    const WORKSHOP="res://assets/service_workshop_r1.glb"
    var reused:=_shelf_carton!=null and _shelf_coil!=null
    if not reused:
        if not ResourceLoader.exists(WORKSHOP,"PackedScene"):return false
        var model:=load(WORKSHOP) as PackedScene
        if model==null:return false
        var donor:=model.instantiate()
        var stock:=donor.find_child("06_Stock_Consumables",true,false) as MeshInstance3D
        if stock==null or stock.mesh==null:
            donor.free()
            return false
        var case_item:=_copy_stock_mesh(stock,"TR16 ")
        var roll_item:=_copy_stock_mesh(stock,"TR17 ")
        donor.free()
        if case_item.get_surface_count()==0 or roll_item.get_surface_count()==0:return false
        _shelf_carton=case_item
        _shelf_coil=roll_item
    _place_stock_item(_shelf_carton,Vector3(2.28,-.679,-9.48),1.65,-.13)
    _place_stock_item(_shelf_coil,Vector3(3.21,-.679,-9.62),1.71,.31)
    print("C2 shelf uses R25 workshop stock: ",_shelf_carton.get_surface_count(),"+",_shelf_coil.get_surface_count()," native surfaces; reused=",reused)
    return true

func _add_c2_model(path:String, parent:Node3D, at:Vector3=Vector3.ZERO) -> bool:
    # Raw authored GLB is permitted only from the title-only manifest. Load
    # once; fresh main-menu returns never recreate the donor from disk.
    if not _c2_models.has(path):
        var bytes:=FileAccess.get_file_as_bytes(path)
        if bytes.is_empty():
            push_error("C2 production asset missing: "+path)
            return false
        var doc:=GLTFDocument.new()
        var state:=GLTFState.new()
        if doc.append_from_buffer(bytes,"res://relay/c2-art",state)!=OK:
            push_error("C2 production asset failed parsing: "+path)
            return false
        var actual:=doc.generate_scene(state,30.)
        if not actual is Node3D:
            push_error("C2 production asset has no 3D root: "+path)
            return false
        for n in actual.find_children("*","",true,false):
            n.owner=actual
        var packed:=PackedScene.new()
        if packed.pack(actual)!=OK:
            actual.free()
            return false
        actual.free()
        _c2_models[path]=packed
    var production := _c2_models[path].instantiate() as Node3D
    if production==null:return false
    production.position=at
    parent.add_child(production)
    var visible_meshes:=production.find_children("*","MeshInstance3D",true,false).size()
    if production is MeshInstance3D:visible_meshes+=1
    print("C2 production model ",path.get_file()," meshes=",visible_meshes)
    return visible_meshes>0

func _build_perforated_panel(at:Vector3, transform_basis:Basis, enamel:Material, lip:Material) -> void:
    # Each opening is real topology, with the original painted backing .032
    # m behind it and a dark cavity edge. One mesh for all 72 holes.
    var face:=SurfaceTool.new()
    var throat:=SurfaceTool.new()
    face.begin(Mesh.PRIMITIVE_TRIANGLES)
    throat.begin(Mesh.PRIMITIVE_TRIANGLES)
    var step:=Vector2(.228,.230)
    var outside:=PackedVector2Array([Vector2(.5,0.),Vector2(.5,.5),Vector2(0.,.5),Vector2(-.5,.5),Vector2(-.5,0.),Vector2(-.5,-.5),Vector2(0.,-.5),Vector2(.5,-.5)])
    for row in 6:
        for col in 12:
            var ctr:=Vector2((float(col)-5.5)*step.x,(float(row)-2.5)*step.y)
            var outer:=PackedVector3Array()
            var inner:=PackedVector3Array()
            var sink:=PackedVector3Array()
            for i in 8:
                var theta:=float(i)*TAU/8.
                var offset:=Vector2(cos(theta)*.0126,sin(theta)*.0180)
                var o:=ctr+outside[i]*step
                var h:=ctr+offset
                var v:=ctr+offset*.82
                outer.append(Vector3(o.x,o.y,.077))
                inner.append(Vector3(h.x,h.y,.077))
                sink.append(Vector3(v.x,v.y,.059))
            for i in 8:
                var j:=(i+1)%8
                _facet(face,outer[i],outer[j],inner[j],inner[i])
                _facet(throat,inner[i],inner[j],sink[j],sink[i])
    var plate:=MeshInstance3D.new()
    plate.name="Workshop perforated steel"
    var skin:=face.commit()
    throat.commit(skin)
    plate.mesh=skin
    plate.set_surface_override_material(0,enamel)
    plate.set_surface_override_material(1,lip)
    plate.transform=Transform3D(transform_basis,at)
    _world.add_child(plate)
    for x in [-1.40,1.40]:
        _box(at+transform_basis*Vector3(float(x),0.,.064),Vector3(.064,1.53,.022),enamel,transform_basis)
    for y in [-.727,.727]:
        _box(at+transform_basis*Vector3(0.,float(y),.064),Vector3(2.742,.074,.022),enamel,transform_basis)

func _build() -> void:
    _container = SubViewportContainer.new()
    _container.texture_filter=CanvasItem.TEXTURE_FILTER_LINEAR
    _container.mouse_filter = MOUSE_FILTER_IGNORE
    _container.focus_mode = FOCUS_NONE
    _container.stretch = true
    add_child(_container)
    _container.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
    _view = SubViewport.new()
    _view.world_3d = World3D.new()
    _view.render_target_update_mode = SubViewport.UPDATE_DISABLED
    _view.gui_disable_input = true
    _view.handle_input_locally = false
    _view.audio_listener_enable_3d = false
    _container.add_child(_view)
    _world = Node3D.new()
    _view.add_child(_world)
    var env := Environment.new()
    env.background_mode = Environment.BG_COLOR
    env.background_color = Color("100f0c")
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color("b0b4ab")
    env.ambient_light_energy = .275
    var room := WorldEnvironment.new()
    room.environment = env
    _world.add_child(room)

    var pale := _paint("999080",.86)
    var wall := _concrete("b3a297","res://materials/wall_b",.61)
    var rear_base := _concrete("9e9f95","res://materials/wall_b",.61)
    var floor := _concrete("a19b88","res://materials/floor_a",.55)
    var work := _paint("655349",.87)
    var work_surface := _work_surface()
    var steel := _paint("535348",.88)
    var dark := _paint("30332b",.92)
    var recess := _paint("22241e",.96)
    var edge := _paint("79725d",.85)
    var unpainted := _paint("4a463d",.90)
    var panel_paint := _paint("535644",.85)
    var floor_paint := _paint("887149",.97)
    var light := _emit("a59070","f1d9b1",.62)
    var amber_plunger:=_emit("a15e27","f48b27",.62)
    amber_plunger.roughness=.54
    amber_plunger.metallic_specular=.29
    # Independent electrical cabinet finishes: baked enamel cover, darker
    # powder-coated screen surround, matte folded side and worn contact steel.
    var face_enamel:=_paint("595549",.83)
    var frame_powder:=_paint("484539",.91)
    var side_primer:=_paint("3e4036",.92)
    var graphite_seal:=_paint("202219",.99)
    var rub_primer:=_paint("6b6251",.95)
    var rub_metal:=_paint("898271",.85)
    var socket_steel:=_paint("65594c",.79)
    var dial_paint:=_paint("474239",.91)
    var dial_rib:=_paint("51483c",.91)
    var seal:=_paint("24231e",.97)
    var cage_lens := _emit("433626","bd7e3e",.55)
    var bolts := _paint("4f4a3d",.83)

    _box(Vector3(0.,-2.82,-7.5),Vector3(17.,.2,13.),floor)
    _box(Vector3(0.,2.72,-7.5),Vector3(17.,.24,13.),dark)
    # Keep the original finish and wall plane. Interrupt the wall at D-14.
    # The old rear wall stops at x=7.50, inside the surrounding outer jamb.
    var rear_main:=_box(Vector3(-1.39,-.03,-10.9),Vector3(12.22,5.76,.24),rear_base)
    var rear_head:=_box(Vector3(6.11,2.3075,-10.9),Vector3(2.78,1.085,.24),rear_base)
    rear_main.layers=3
    rear_head.layers=3
    _box(Vector3(-3.35,-.03,-6.7),Vector3(.16,5.76,8.),wall)
    _box(Vector3(-3.24,.24,-6.45),Vector3(.15,4.95,.20),dark)
    _box(Vector3(-3.10,2.16,-6.67),Vector3(.23,.25,7.8),steel)
    for z in [-4.9,-10.6]:
        _box(Vector3(.31,2.35,z),Vector3(7.72,.20,.17),dark)
    # Upper concrete return between the terminal alcove and the shelf.
    # This formerly empty gap had no surface capable of catching the
    # practical in the approved C2 composition. Stop above the work surface.
    var lintel_basis:=Basis(Vector3.UP,.813)
    var lintel_position:=Vector3(-.72,1.766,-7.94)
    var lintel_material:=_concrete("a59a89","res://materials/wall_b",.71)
    lintel_material.normal_scale=.51
    var upper_return:=_box(lintel_position,Vector3(3.86,1.95,.162),lintel_material,lintel_basis)
    upper_return.name="Real concrete return catching the visible fixture"
    upper_return.layers=5
    var return_edge:=_box(lintel_position+lintel_basis*Vector3(1.90,0.,.022),
        Vector3(.082,1.95,.203),side_primer,lintel_basis)
    return_edge.layers=5
    var lower_band:=_box(lintel_position+lintel_basis*Vector3(-.005,-.926,.093),
        Vector3(3.80,.100,.014),dark,lintel_basis)
    lower_band.layers=5
    # A continuous angle runs into the ceiling across the new return, and
    # the concealed left jamb meets the old transverse beam.
    var lintel_cap:=_box(lintel_position+lintel_basis*Vector3(0.,.835,.042),
        Vector3(3.985,.157,.234),dark,lintel_basis)
    lintel_cap.layers=5
    var upper_jamb:=_box(lintel_position+lintel_basis*Vector3(-1.888,.031,.011),
        Vector3(.128,1.840,.210),side_primer,lintel_basis)
    upper_jamb.layers=5
    # Front and far unlit spans remain untouched. Only the two crossings
    # at the newly lit concrete get real beam flanges and bearing plates.
    var steel_soffit:=_paint("45473b",.92)
    for coords in [Vector3(-1.05,-6.9,5.0),Vector3(.31,-8.9,7.72)]:
        var cx:float=coords.x
        var zz:float=coords.y
        var length:float=coords.z
        _box(Vector3(cx,2.350,zz),Vector3(length,.176,.088),dark)
        var upper_flange:=_box(Vector3(cx,2.435,zz),Vector3(length,.031,.194),dark)
        var lower_flange:=_box(Vector3(cx,2.250,zz),Vector3(length,.032,.205),steel_soffit)
        upper_flange.layers=5
        lower_flange.layers=5
        var meet:=(zz-lintel_position.z)/lintel_basis.x.z
        var at:=lintel_position+lintel_basis*Vector3(meet,2.338-lintel_position.y,.099)
        var heel:=_box(at,Vector3(.361,.352,.053),steel_soffit,lintel_basis)
        heel.layers=5
        for anchor in [Vector2(-.128,-.113),Vector2(.128,-.113),Vector2(-.128,.111),Vector2(.128,.111)]:
            var bolt_at:=at+lintel_basis*Vector3(anchor.x,anchor.y,.036)
            var rivet:=_box(bolt_at,Vector3(.040,.042,.024),unpainted,lintel_basis)
            rivet.layers=5
    # Fit visible diffuser corners, C2 pixels (1146,51) (1209,46)
    # (1252,136) (1199,141). Housing wraps the prism above that face.
    var fixture_c := Vector3(2.451398,2.48563,-7.05)
    var fixture_b := Basis(Vector3(.858003,-.095948,.504603),
        Vector3(-.499984,.06905,.863278), Vector3(-.117673,-.992988,.011273))
    _box(fixture_c-fixture_b.z*.116,Vector3(.475,1.75,.232),dark,fixture_b)
    _box(fixture_c+fixture_b.z*.015,Vector3(.37136,1.591708,.028),light,fixture_b)
    # Matte rails project slightly in front of the inset diffuser.
    for side in [-1.,1.]:
        _box(fixture_c + fixture_b*Vector3(float(side)*.214,0.,.037),
            Vector3(.055,1.738,.058),steel,fixture_b)
        _box(fixture_c + fixture_b*Vector3(0.,float(side)*.830,.037),
            Vector3(.401,.069,.058),dark,fixture_b)
    var spread := SpotLight3D.new()
    spread.position = fixture_c + fixture_b.z*.26
    spread.light_energy = 3.88
    spread.light_color = Color("f5d1a9")
    spread.light_specular = .08
    spread.spot_range = 8.4
    spread.spot_angle = 42.
    spread.spot_attenuation = .89
    spread.spot_angle_attenuation = 1.22
    spread.shadow_enabled = true
    spread.shadow_bias = .16
    spread.shadow_normal_bias = .53
    _world.add_child(spread)
    spread.look_at(Vector3(-.38,-1.05,-3.28))
    # Short, broad return of the SAME visible practical. On this physical
    # surface incidence and distance roll off naturally. No hard cone edge
    # across the concrete, and no global fill on the camera or other walls.
    var return_lobe:=OmniLight3D.new()
    return_lobe.name="WorkshopConcreteReturn"
    return_lobe.position=fixture_c+fixture_b.z*.40-fixture_b.y*.225
    return_lobe.light_energy=3.10
    return_lobe.light_color=Color("f0dec9")
    return_lobe.light_specular=.06
    return_lobe.light_cull_mask=4
    return_lobe.omni_range=5.40
    return_lobe.omni_attenuation=1.66
    return_lobe.shadow_enabled=true
    return_lobe.shadow_bias=.065
    return_lobe.shadow_normal_bias=.22
    return_lobe.shadow_blur=1.8
    _world.add_child(return_lobe)
    # Far lobe from the actual fluorescent fixture. It lights the shelf,
    # jamb and floor rather than using the earlier unshadowed wall-only layer.
    # Aim behind the desk; this cannot affect the live CRT or the outer ceiling.
    var rear_lobe:=SpotLight3D.new()
    rear_lobe.name="WorkshopKey"
    rear_lobe.position=fixture_c+fixture_b.z*.28+fixture_b.y*.24
    rear_lobe.light_energy=2.90
    rear_lobe.light_color=Color("dfd4ba")
    rear_lobe.light_specular=.04
    rear_lobe.spot_range=7.1
    rear_lobe.spot_angle=39.
    rear_lobe.spot_attenuation=1.20
    rear_lobe.spot_angle_attenuation=1.82
    rear_lobe.shadow_enabled=true
    rear_lobe.shadow_bias=.11
    rear_lobe.shadow_normal_bias=.38
    rear_lobe.shadow_blur=1.65
    _world.add_child(rear_lobe)
    rear_lobe.look_at(Vector3(3.38,-.34,-10.51))
    # Restrained reflected falloff onto the joists above the existing lamp,
    # not ambient light. The protected foreground/CRT stays outside the cone.
    var upward_bounce:=SpotLight3D.new()
    upward_bounce.name="WorkshopCeilingBounce"
    upward_bounce.position=Vector3(1.90,.73,-7.41)
    upward_bounce.light_energy=.45
    upward_bounce.light_color=Color("b1aca0")
    upward_bounce.light_specular=0.
    upward_bounce.spot_range=4.2
    upward_bounce.spot_angle=37.
    upward_bounce.spot_attenuation=1.68
    upward_bounce.spot_angle_attenuation=2.40
    _world.add_child(upward_bounce)
    upward_bounce.look_at(Vector3(2.41,2.52,-8.12))
    # The existing frontal fill becomes a soft, narrow graze across the
    # upper steel and CRT bezel only. No new broad lamp or ambient increase.
    var front := SpotLight3D.new()
    front.position = Vector3(-.34,1.30,-2.04)
    front.light_energy = .82
    front.light_color = Color("cbd0c2")
    front.light_specular = 0.
    front.spot_range = 3.63
    front.spot_angle = 36.0
    front.spot_attenuation = 1.25
    front.spot_angle_attenuation = 1.51
    _world.add_child(front)
    front.look_at(Vector3(-1.13,.35,-3.29))
    var door_bounce := OmniLight3D.new()
    door_bounce.position = Vector3(5.04,1.31,-9.39)
    door_bounce.light_energy = .81
    door_bounce.light_color = Color("bac4ba")
    door_bounce.light_specular = 0.
    door_bounce.omni_attenuation = 2.25
    door_bounce.omni_range = 3.28
    _world.add_child(door_bounce)
    # The long practical has another part over the actual work surface.
    # Only the bench and its vise receive it, so chair-side shadows and the
    # original room palette are preserved.
    var work_lobe:=SpotLight3D.new()
    work_lobe.name="WorkshopBenchLobe"
    work_lobe.position=fixture_c+fixture_b.z*.32-fixture_b.y*.68
    work_lobe.light_energy=1.52
    work_lobe.light_color=Color("ddc7ac")
    work_lobe.light_specular=.21
    work_lobe.light_cull_mask=8
    work_lobe.spot_range=5.75
    work_lobe.spot_angle=27.
    work_lobe.spot_attenuation=1.08
    work_lobe.spot_angle_attenuation=1.25
    work_lobe.shadow_enabled=true
    work_lobe.shadow_bias=.095
    work_lobe.shadow_normal_bias=.34
    work_lobe.shadow_blur=1.7
    _world.add_child(work_lobe)
    work_lobe.look_at(Vector3(.39,-.91,-6.79))
    # Small neutral bounce around the steel rack edge, not a room light.
    var rack_edge_glance := OmniLight3D.new()
    rack_edge_glance.position = Vector3(2.58,-.36,-8.91)
    rack_edge_glance.light_energy = .30
    rack_edge_glance.light_color = Color("b9b6a8")
    rack_edge_glance.light_specular = 0.0
    rack_edge_glance.omni_range = 1.50
    rack_edge_glance.omni_attenuation = 1.90
    _world.add_child(rack_edge_glance)

    # D-14, shelf and bench: scenery only, nothing can receive gameplay input.
    var door := Vector3(6.34,-.51,-10.64) # Lower floor reveals its true sill; header remains fixed.
    # Keep a closed, light-tight door. The opaque stop sits behind the leaf.
    # The jamb returns replace a flat backing panel, not the door hardware.
    _box(door+Vector3(0.,0.,-.012),Vector3(3.08,4.39,.074),dark)
    # Closer rim z +.378 versus the leaf z +.185: a .193 m recess.
    # Returns extend into the existing wall (-.14), without widening its frame.
    for j in [-1.,1.]:
        _box(door+Vector3(float(j)*1.534,.050,.119),Vector3(.172,4.45,.518),dark)
    _box(door+Vector3(0.,2.208,.119),Vector3(3.24,.134,.518),dark)
    # Recessed seal behind the heavier leaf. Front plane of the leaf is unchanged.
    _box(door+Vector3(0.,0.,.093),Vector3(3.05,4.35,.095),recess)
    var door_leaf:=_box(door+Vector3(0.,0.,.072),Vector3(2.88,4.18,.226),panel_paint)
    door_leaf.layers=3
    var raised_skin:=_box(door+Vector3(-.025,.005,.188),Vector3(2.62,3.90,.016),_paint("515245",.91))
    raised_skin.layers=3
    var kick_plate:=_box(door+Vector3(-.025,-1.751,.203),Vector3(2.56,.245,.030),side_primer)
    kick_plate.layers=3
    for d in [-1.,1.]:
        _box(door+Vector3(float(d)*1.306,-1.750,.206),Vector3(.021,.233,.009),graphite_seal)
    for side in [-1.,1.]:
        _chamfer(door+Vector3(float(side)*1.535,.027,.369),Vector3(.108,4.384,.032),steel,_world,.005)
    _chamfer(door+Vector3(0.,2.200,.369),Vector3(3.062,.110,.032),steel,_world,.005)
    var eyelet := door+Vector3(.24,.62,.206)
    # Old full-depth backplate stood in front of the glass. Recess it and
    # keep the two pairs of frame bars at the old contour.
    _chamfer(eyelet-Vector3(0.,0.,.025),Vector3(1.26,.77,.073),dark,_world,.005)
    var wire_glass := _emit("685746","c39a64",.29)
    _box(eyelet+Vector3(0.,0.,.028),Vector3(1.08,.608,.027),wire_glass)
    # Small reflection of the same overhead diffuser inside the dark wired
    # pane. No light node is placed behind the closed leaf.
    var specular_patch:=MeshInstance3D.new()
    var specular_quad:=QuadMesh.new()
    specular_quad.size=Vector2(.345,.117)
    specular_patch.mesh=specular_quad
    specular_patch.position=eyelet+Vector3(.228,.178,.043)
    specular_patch.rotation.z=.16
    specular_patch.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var specular_material:=ShaderMaterial.new()
    specular_material.shader=Shader.new()
    specular_material.shader.code="""shader_type spatial;
    render_mode unshaded, cull_back, depth_draw_never;
    void fragment(){
        vec2 d=abs(UV-vec2(.50,.50))*2.;
        float strip=(1.-smoothstep(.72,1.,d.x))*(1.-smoothstep(.31,1.,d.y));
        ALBEDO=vec3(.59,.43,.239);
        ALPHA=strip*.43;
    }"""
    specular_patch.material_override=specular_material
    _world.add_child(specular_patch)

    # Optically isolated practical; only the recess reveals the warm pane.
    # No light node or changed illumination elsewhere on the door or room.
    for y in [-.330,.330]:
        _box(eyelet+Vector3(0.,y,.055),Vector3(1.195,.049,.046),recess)
    for x in [-.564,.564]:
        _box(eyelet+Vector3(x,0.,.055),Vector3(.052,.655,.046),recess)
    # Physical muted wires, clipped to the .54 x .30 inner opening on both diagonals.
    var wire_mat := _paint("5d5547",.95)
    for slope in [-1.0,1.0]:
        for i in range(-7,8):
            var h := float(i)*.118
            var lx := maxf(-.53,-.295-h) if slope>0.0 else maxf(-.53,h-.295)
            var rx := minf(.53,.295-h) if slope>0.0 else minf(.53,h+.295)
            if rx-lx < .004:continue
            var x := (lx+rx)*.5
            var mesh_wire := _box(eyelet+Vector3(x,float(slope)*x+h,.044),
                Vector3((rx-lx)*sqrt(2.),.0042,.005),wire_mat,
                Basis(Vector3.BACK,float(slope)*PI*.25))
            mesh_wire.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for y in [-1.37,1.35]:
        var hinge := door+Vector3(-1.421,y,.208)
        _chamfer(hinge+Vector3(.065,0.,0.),Vector3(.153,.267,.047),steel,_world,.005)
        _chamfer(hinge+Vector3(-.058,0.,-.011),Vector3(.123,.233,.039),dark,_world,.004)
        _tube(hinge+Vector3(0.,0.,.053),.047,.282,unpainted,_world)
        _tube(hinge+Vector3(0.,.126,.053),.051,.022,steel,_world)
    var handle := door+Vector3(.99,-.60,.237)
    _chamfer(handle,Vector3(.166,.351,.075),dark,_world,.006)
    _tube(handle+Vector3(-.007,.057,.071),.048,.126,unpainted,_world,Basis(Vector3.RIGHT,PI*.5))
    _chamfer(handle+Vector3(-.156,.057,.128),Vector3(.309,.070,.078),unpainted,_world,.005)
    _chamfer(handle+Vector3(-.303,.055,.098),Vector3(.067,.070,.105),unpainted,_world,.005)
    _knob(handle+Vector3(.018,-.068,.056),.024,.036,bolts,_world)
    # The sill starts inside the jamb, crosses the whole opening, and
    # meets the floor at y=-2.72. No floating trim or illuminated gap.
    _box(Vector3(door.x,-2.7075,door.z+.228),Vector3(3.17,.025,.34),steel)
    _box(Vector3(3.24,1.91,-10.74),Vector3(2.25,.65,.044),dark)
    _box(Vector3(3.24,1.91,-10.707),Vector3(2.17,.566,.009),edge)
    _box(Vector3(3.24,1.91,-10.700),Vector3(2.14,.534,.009),dark)
    _type("D-14",door+Vector3(-.61,1.25,.208),56,.0042,"b0a088",_world)
    _type("04  ГЕНЕРАТОРНАЯ",Vector3(3.24,1.919,-10.692),52,.00401,"c4b698",_world,HORIZONTAL_ALIGNMENT_CENTER)
    # Thin painted path, fixed to this floor rather than the camera.
    var path_a := Vector3(4.645,-2.710,-10.145)
    var path_b := Vector3(2.06,-2.714,-6.02)
    var path_direction := (path_b-path_a).normalized()
    var path_side := Vector3.UP.cross(path_direction)
    var stripe := _box((path_a+path_b)*.5,Vector3(.29,.006,path_a.distance_to(path_b)),floor_paint,
        Basis(path_side,Vector3.UP,path_direction))
    stripe.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var threshold_paint := _box(Vector3(door.x-.080,-2.710,-10.145),Vector3(3.23,.006,.18),floor_paint)
    threshold_paint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Real folded-angle rack. The stable, separately imported cartridge
    # and cable coil continue to sit on the exact surveyed shelf heights.
    if not _add_c2_model("res://relay/c2-art/rack.glb",_world,Vector3(2.24,-2.72,-9.72)):
        push_error("C2 Workshop rack model missing")
    var native_stock:=_try_original_shelf_stock()
    if not native_stock:
        var brown_case:=_paint("70563d",.96)
        var case_lid:=_paint("87704d",.92)
        _chamfer(Vector3(2.37,-.545,-9.59),Vector3(.72,.276,.48),brown_case,_world,.011)
        _chamfer(Vector3(2.37,-.393,-9.59),Vector3(.744,.050,.50),case_lid,_world,.008)
        _box(Vector3(2.37,-.557,-9.342),Vector3(.26,.070,.007),rub_primer)
    _chamfer(Vector3(3.18,-1.246,-9.51),Vector3(.78,.352,.59),side_primer,_world,.011)
    _chamfer(Vector3(3.18,-1.053,-9.51),Vector3(.805,.055,.61),frame_powder,_world,.009)
    for x in [2.94,3.40]:
        _box(Vector3(x,-1.121,-9.205),Vector3(.042,.078,.026),socket_steel)
    var bench_top:=_box(Vector3(.54,-1.16,-6.77),Vector3(1.73,.16,3.30),work_surface,Basis(Vector3.UP,.10))
    # The solid base still casts; remove the thin tabletop's own shadow map
    # triangles to avoid concentric self-shadow bands at very shallow angles.
    bench_top.layers=9
    bench_top.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    # Inset thicker shadow proxy, below the visible tabletop by .09 m.
    # Casts contact onto the case and floor without thin-surface bands.
    var tabletop_shadow:=_box(Vector3(.54,-1.219,-6.77),Vector3(1.61,.086,3.15),dark,Basis(Vector3.UP,.10))
    tabletop_shadow.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
    # Workshop case has bearing legs and an inset toe. The raised table
    # had a .07 m air gap and its single cuboid looked like a floating wall.
    var bench_body:=Node3D.new()
    bench_body.transform=Transform3D(Basis(Vector3.UP,.10),Vector3(.54,-1.93,-6.77))
    _world.add_child(bench_body)
    _box(Vector3(0.,-.645,0.),Vector3(1.40,.27,2.88),dark,Basis.IDENTITY,bench_body)
    _box(Vector3(0.,.065,0.),Vector3(1.48,1.18,2.99),side_primer,Basis.IDENTITY,bench_body)
    for x in [-.748,.748]:
        for z in [-1.457,1.457]:
            _box(Vector3(float(x),-.076,float(z)),Vector3(.072,1.424,.112),steel,Basis.IDENTITY,bench_body)
            _box(Vector3(float(x),-.765,float(z)),Vector3(.124,.049,.156),dark,Basis.IDENTITY,bench_body)
    var drawer_frame:=_box(Vector3(0.,.229,1.505),Vector3(1.42,.714,.024),recess,Basis.IDENTITY,bench_body)
    drawer_frame.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    for y in [.035,.274,.509]:
        _chamfer(Vector3(0.,float(y),1.526),Vector3(1.29,.213,.043),panel_paint,bench_body,.008)
        for x in [-.106,.106]:
            _box(Vector3(float(x),float(y),1.572),Vector3(.028,.044,.061),recess,Basis.IDENTITY,bench_body)
        _chamfer(Vector3(0.,float(y),1.607),Vector3(.227,.035,.025),socket_steel,bench_body,.004)
    # Bench vise with a real gap, paired jaws and a small screw crossbar.
    var vise := Node3D.new()
    vise.position = Vector3(.18,-1.079,-6.78)
    vise.rotation.y = -.19
    _world.add_child(vise)
    _box(Vector3(0.,.025,0.),Vector3(.54,.050,.37),recess,Basis.IDENTITY,vise)
    _box(Vector3(0.,.095,0.),Vector3(.46,.084,.17),steel,Basis.IDENTITY,vise)
    for x in [-.16,.15]:
        _chamfer(Vector3(x,.187,0.),Vector3(.171,.182,.22),steel,vise,.006)
        _box(Vector3(x,.275,0.),Vector3(.177,.036,.25),edge,Basis.IDENTITY,vise)
    _tube(Vector3(.235,.119,0.),.027,.23,unpainted,vise,Basis(Vector3.FORWARD,PI*.5))
    _tube(Vector3(.341,.122,0.),.012,.185,bolts,vise)
    for metal_part in vise.get_children():
        if metal_part is GeometryInstance3D:
            metal_part.layers=9
    if not native_stock:
        # One coil on the middle shelf, low segments and no specular rim.
        var cable := MeshInstance3D.new()
        var coil := TorusMesh.new()
        coil.inner_radius = .182
        coil.outer_radius = .263
        coil.rings = 16
        coil.ring_segments = 8
        cable.mesh = coil
        cable.material_override = recess
        cable.position = Vector3(3.10,-.38,-9.49)
        cable.rotation.x = PI*.5
        cable.rotation.z = .16
        cable.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        _world.add_child(cable)

    # Real workshop panel, using the same fitted plane and extents.
    var peg_c := Vector3(-.043671,.193115,-7.25)
    var peg_b := Basis(Vector3(.418212,-.037062,-.907593),
        Vector3(-.040941,.997383,-.059594),Vector3(.907427,.062081,.4156))
    _box(peg_c,Vector3(2.9912,1.6845,.09),dark,peg_b)
    _build_perforated_panel(peg_c,peg_b,panel_paint,side_primer)
    var tool_anchors:=Node3D.new()
    tool_anchors.name="Workshop tools on real hooks"
    tool_anchors.transform=Transform3D(peg_b,peg_c+peg_b*Vector3(.23,0.,.077))
    _world.add_child(tool_anchors)
    if not _add_c2_model("res://relay/c2-art/peg-tools.glb",tool_anchors):
        push_error("Workshop tools are missing from the proof manifest")

    # Housing geometry is in the screen's basis, not painted into its surface.
    var face := Node3D.new()
    face.transform = Transform3D(SCREEN_AXES,SCREEN_CENTRE)
    _world.add_child(face)
    if not _add_c2_model("res://relay/c2-art/cabinet.glb",_world):
        push_error("C2 Cabinet identity witness cannot run without its verified model")
    _chamfer(Vector3(.856,.135,.101),Vector3(.258,.230,.045),recess,face,.005)
    # Two folded sheet returns and seated screws. They remain outside the CRT.
    _box(Vector3(-.135,.720,.091),Vector3(1.95,.009,.005),recess,Basis.IDENTITY,face)
    _box(Vector3(.203,-.733,.078),Vector3(1.98,.008,.005),recess,Basis.IDENTITY,face)
    for x in [-.956,.735]:
        _knob(Vector3(x,.918,.091),.019,.009,recess,face)
        _knob(Vector3(x,.918,.101),.011,.012,bolts,face)
        _box(Vector3(x,.918,.108),Vector3(.014,.004,.003),recess,Basis(Vector3.BACK,-.42),face)
    for y in [-.480,.544]:
        _knob(Vector3(1.160,y,.097),.019,.009,recess,face)
        _knob(Vector3(1.160,y,.107),.011,.012,bolts,face)
        _box(Vector3(1.160,y,.114),Vector3(.014,.003,.003),recess,Basis(Vector3.BACK,.72),face)
    var lamp_switch:=Vector3(.854,.135,.137)
    _turned(lamp_switch,PackedVector2Array([Vector2(.104,0.),Vector2(.103,.022),Vector2(.097,.034),Vector2(.081,.036),Vector2(.075,.028),Vector2(.074,.014)]),socket_steel,face)
    _turned(lamp_switch,PackedVector2Array([Vector2(.082,.018),Vector2(.081,.036),Vector2(.071,.046),Vector2(.066,.037)]),seal,face)
    _turned(lamp_switch,PackedVector2Array([Vector2(.067,.022),Vector2(.069,.041),Vector2(.060,.056),Vector2(.044,.065),Vector2(.023,.070),Vector2(.0001,.071)]),amber_plunger,face)
    var dial:=Vector3(1.035,-.210,.133)
    _chamfer(Vector3(1.035,-.210,.106),Vector3(.269,.231,.051),recess,face,.007)
    _turned(dial,PackedVector2Array([Vector2(.105,0.),Vector2(.103,.015),Vector2(.095,.024),Vector2(.081,.024),Vector2(.079,.013)]),socket_steel,face)
    _turned(dial,PackedVector2Array([Vector2(.077,.016),Vector2(.080,.029),Vector2(.081,.070),Vector2(.069,.087),Vector2(.061,.091),Vector2(.001,.091)]),dial_paint,face)
    for notch_id in range(24):
        var ang:=float(notch_id)*TAU/24.
        var strip:=dial+Vector3(.080*cos(ang),.080*sin(ang),.051)
        _box(strip,Vector3(.007,.011,.047),dial_rib,Basis(Vector3.BACK,ang),face)
    var marker:=dial+Vector3(-.021,.037,.092)
    _box(marker,Vector3(.004,.023,.003),edge,Basis(Vector3.BACK,.48),face)
    _box(Vector3(-.705,1.00,-.057),Vector3(.29,.053,.275),recess,Basis.IDENTITY,face)
    _tube(Vector3(-.705,1.035,-.055),.128,.055,bolts,face)
    _tube(Vector3(-.705,1.134,-.055),.053,.153,cage_lens,face)
    var dome_lens := _paint("a06e32",.82)
    dome_lens.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
    dome_lens.albedo_color.a = .66
    var window_shell := MeshInstance3D.new()
    var dome := SphereMesh.new()
    dome.radius = .109
    dome.height = .174
    dome.radial_segments = 20
    dome.rings = 7
    dome.is_hemisphere = true
    window_shell.mesh = dome
    window_shell.position = Vector3(-.705,1.201,-.055)
    window_shell.material_override = dome_lens
    window_shell.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    face.add_child(window_shell)
    _tube(Vector3(-.705,1.098,-.055),.104,.112,dome_lens,face)
    for step in range(3):
        var rad := float(step)*TAU/3.
        _tube(Vector3(-.705+cos(rad)*.111,1.116,-.055+sin(rad)*.111),.008,.121,bolts,face)
    for y in [1.053,1.164]:
        var ring := MeshInstance3D.new()
        var wrap := TorusMesh.new()
        wrap.inner_radius = .107
        wrap.outer_radius = .122
        wrap.rings = 12
        wrap.ring_segments = 8
        ring.mesh = wrap
        ring.material_override = bolts
        ring.position = Vector3(-.705,y,-.065)
        face.add_child(ring)
    for y in [.043,.230,-.304,-.118]:
        for x in [.749,.943]:
            _knob(Vector3(x,y,.128),.0105,.013,bolts,face)
    # The front of the metal fascia follows z=.086-(y-.731)*.31.
    # Lift the graphic by .008 m ALONG THE SAME PLANE; a flat Label3D here
    # cut through the lower half of its letters at the actual hero angle.
    var badge_origin:=Node3D.new()
    badge_origin.name="Printed badge on angled fascia"
    badge_origin.transform=Transform3D(Basis(Vector3.RIGHT,-atan(.31)),Vector3(-.208,.856,.05525))
    face.add_child(badge_origin)
    _type("FAULT BELOW",Vector3.ZERO,90,.0016533,"b5a98e",badge_origin,HORIZONTAL_ALIGNMENT_CENTER)
    var small_glow := OmniLight3D.new()
    small_glow.position = face.transform * Vector3(-.715,1.163,.05)
    small_glow.light_color = Color("ce995c")
    small_glow.light_energy = .38
    small_glow.light_specular = .03
    small_glow.omni_range = .73
    small_glow.omni_attenuation = 1.55
    _world.add_child(small_glow)

    _screen = MeshInstance3D.new()
    _screen.name = "MonitorGlass"
    _screen.mesh = _curved_monitor()
    _screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _glass=ShaderMaterial.new()
    _glass.shader=Shader.new()
    # Area sampling follows the projected pixel footprint on the oblique
    # monitor. At the frontal inspection angle filtering remains very light.
    _glass.shader.code="""shader_type spatial;
    render_mode unshaded, cull_back, fog_disabled;
    uniform sampler2D picture : source_color, filter_linear, repeat_disable;
    uniform bool live_face = false;
    void fragment() {
        vec2 step_x=dFdx(UV)*.275;
        vec2 step_y=dFdy(UV)*.275;
        vec3 value=(texture(picture,UV+step_x+step_y).rgb+
            texture(picture,UV+step_x-step_y).rgb+
            texture(picture,UV-step_x+step_y).rgb+
            texture(picture,UV-step_x-step_y).rgb)*.25;
        // Low intensity off-axis satin response in the outer shoulder.
        // The active rows and all text are still the native viewport image.
        vec2 lob=(UV-vec2(.857,.128))/vec2(.16,.18);
        float edge=exp(-dot(lob,lob)*2.1)*smoothstep(.72,.93,UV.x);
        float grazing=pow(max(0.,1.-abs(dot(normalize(VIEW),normalize(NORMAL)))),1.5);
        vec3 image_rgb=live_face ? value : vec3(.053,.056,.048);
        ALBEDO=image_rgb+vec3(.31,.259,.188)*(edge*(.055+.24*grazing));
    }"""
    _screen.material_override = _glass
    face.add_child(_screen)

    # The operator furniture, including floor support, is in the authored
    # cabinet mesh. Do not mount it over the old rotated desk box.
    var mouse := Vector3(.105,-.892,-3.56)
    var pad_axes := Basis(Vector3.UP,.40)
    _box(mouse,Vector3(.565,.013,.56),recess,pad_axes)
    var mouse_shell := MeshInstance3D.new()
    var mouse_shape := SphereMesh.new()
    mouse_shape.radius = .5
    mouse_shape.height = .86
    mouse_shape.radial_segments = 10
    mouse_shape.rings = 4
    mouse_shape.is_hemisphere = true
    mouse_shell.mesh = mouse_shape
    mouse_shell.material_override = dark
    mouse_shell.transform = Transform3D(pad_axes.scaled(Vector3(.285,.128,.378)),mouse+Vector3(0.,.009,0.))
    _world.add_child(mouse_shell)

    _camera = Camera3D.new()
    _camera.fov = FOV
    _camera.keep_aspect = Camera3D.KEEP_HEIGHT
    _camera.near = .1
    _camera.far = 24.
    _world.add_child(_camera)
    _camera.make_current()
    _fit()
    # Apply an already supplied texture without calling _sync recursively.
    _glass.set_shader_parameter("picture",_image)
    _glass.set_shader_parameter("live_face",_image!=null)
