extends Control
## C2 Console, first grey pass. Meter units relative to the actual menu camera.
## Artwork bounds below are measured on the 1672×941 C2 reference; no textures or art.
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
var _live := false
var _motion := false
var _screen_zoom := false
var _quality := 1
var _phase := 0.0
var _container: SubViewportContainer
var _view: SubViewport
var _world: Node3D
var _camera: Camera3D
var _screen: MeshInstance3D
var _glass: StandardMaterial3D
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

func set_screen_zoom(enabled: bool) -> void:
    if _screen_zoom == enabled:
        return
    _screen_zoom = enabled
    _phase = 0.0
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
    _glass.albedo_texture = _image
    _glass.albedo_color = Color.WHITE if _image != null else Color(.08,.08,.08)
    _glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
    # Live textures must be re-rendered even while the camera is static.
    _sync()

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
    var point: Vector3 = trans.affine_inverse() * (hit as Vector3)
    var uv := Vector2(.5 + point.x / SCREEN_SPAN.x, .5 - point.y / SCREEN_SPAN.y)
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
    set_process(running and _motion and not _screen_zoom)

func _fit() -> void:
    if not is_instance_valid(_view):
        return
    var target := [Vector2(768.,432.),Vector2(1280.,720.),Vector2(1920.,1080.)]
    var cap: Vector2 = target[_quality]
    _container.stretch_shrink = maxi(1, ceili(maxf(size.x/cap.x,size.y/cap.y)))
    _view.positional_shadow_atlas_size = 512 if _quality == 0 else 1024
    _pose()
    if _live and is_visible_in_tree() and (not _motion or _screen_zoom) and not _image is ViewportTexture:
        _view.render_target_update_mode = SubViewport.UPDATE_ONCE

func _process(delta: float) -> void:
    _phase = fmod(_phase + minf(delta,.05)*.14, TAU)
    _pose()

func _pose() -> void:
    if not is_instance_valid(_camera):
        return
    var t := sin(_phase) if _motion else 0.0
    var ratio := maxf(.60,size.x/maxf(size.y,1.0))
    if _screen_zoom:
        # Frontal, without camera drift. At normal aspect the display reaches
        # 77% of the full frame height; on very narrow layouts back up to fit it.
        var cover := minf(CLOSE_COVER, .87 * ratio * SCREEN_SPAN.y / SCREEN_SPAN.x)
        var distance := SCREEN_SPAN.y / (2.0 * tan(deg_to_rad(FOV)*.5) * cover)
        _camera.position = SCREEN_CENTRE + SCREEN_AXES.z * distance
        _camera.look_at(SCREEN_CENTRE, SCREEN_AXES.y)
        _camera.fov = FOV
        return
    _camera.position = Vector3(.018*t,0.,0.)
    _camera.rotation = Vector3(0.,.0028*t + clampf((1.70-ratio)*.08,0.,.13),0.)
    _camera.fov = rad_to_deg(2.0*atan(tan(deg_to_rad(FOV)*.5)*maxf(1.,1.62/ratio)))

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

func _build() -> void:
    _container = SubViewportContainer.new()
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
    env.background_color = Color(.12,.12,.12)
    env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    env.ambient_light_color = Color(.76,.76,.76)
    env.ambient_light_energy = .55
    var room := WorldEnvironment.new()
    room.environment = env
    _world.add_child(room)

    var pale := _mat(.64)
    var wall := _mat(.45)
    var work := _mat(.44)
    var steel := _mat(.36)
    var dark := _mat(.215)
    var recess := _mat(.12)
    var light := _mat(.91,true)

    _box(Vector3(0.,-2.82,-7.5),Vector3(17.,.2,13.),wall)
    _box(Vector3(0.,2.72,-7.5),Vector3(17.,.24,13.),dark)
    _box(Vector3(0.,-.03,-10.9),Vector3(15.,5.76,.24),wall)
    _box(Vector3(-3.35,-.03,-6.7),Vector3(.16,5.76,8.),wall)
    _box(Vector3(-3.24,.24,-6.45),Vector3(.15,4.95,.20),dark)
    _box(Vector3(-3.10,2.16,-6.67),Vector3(.23,.25,7.8),steel)
    for z in [-4.9,-6.9,-8.9,-10.6]:
        _box(Vector3(.31,2.35,z),Vector3(7.72,.20,.17),dark)
    # Fit visible diffuser corners, C2 pixels (1146,51) (1209,46)
    # (1252,136) (1199,141). Housing wraps the prism above that face.
    var fixture_c := Vector3(2.451398,2.48563,-7.05)
    var fixture_b := Basis(Vector3(.858003,-.095948,.504603),
        Vector3(-.499984,.06905,.863278), Vector3(-.117673,-.992988,.011273))
    _box(fixture_c-fixture_b.z*.116,Vector3(.475,1.75,.232),dark,fixture_b)
    _box(fixture_c+fixture_b.z*.015,Vector3(.37136,1.591708,.028),light,fixture_b)
    var spread := OmniLight3D.new()
    spread.position = fixture_c + fixture_b.z*.32
    spread.light_energy = 2.6
    spread.light_specular = .09
    spread.omni_range = 6.0
    _world.add_child(spread)
    var front := OmniLight3D.new()
    front.position = Vector3(-.45,1.50,-2.60)
    front.light_energy = .95
    front.light_specular = 0.
    front.omni_range = 6.2
    _world.add_child(front)

    # D-14, shelf and bench: scenery only, nothing can receive gameplay input.
    var door := Vector3(6.34,-.51,-10.64) # Lower floor reveals its true sill; header remains fixed.
    _box(door,Vector3(3.24,4.55,.18),dark)
    _box(door+Vector3(0.,0.,.11),Vector3(2.88,4.18,.15),steel)
    _box(door+Vector3(.24,.62,.206),Vector3(1.26,.77,.08),recess)
    _box(door+Vector3(.24,.62,.256),Vector3(1.12,.65,.044),work)
    _box(door+Vector3(.93,-.60,.24),Vector3(.12,.31,.08),dark)
    _box(door+Vector3(.80,-.57,.30),Vector3(.26,.05,.115),recess)
    _box(Vector3(door.x,-2.70,door.z+.145),Vector3(3.17,.045,.28),steel)
    _box(Vector3(3.24,1.36,-10.74),Vector3(2.25,.65,.044),dark)
    for x in [.71,3.77]:
        _box(Vector3(x,-.59,-9.49),Vector3(.092,4.22,.106),steel)
    for y in [-1.46,-.73,.22,.84]:
        _box(Vector3(2.22,y,-9.72),Vector3(3.12,.098,.79),work)
    _box(Vector3(2.37,-.52,-9.59),Vector3(.72,.32,.48),pale)
    _box(Vector3(3.18,-1.22,-9.51),Vector3(.78,.40,.59),steel)
    _box(Vector3(.54,-1.16,-6.77),Vector3(1.73,.16,3.30),work,Basis(Vector3.UP,.10))
    _box(Vector3(.54,-1.93,-6.77),Vector3(1.65,1.44,3.17),dark,Basis(Vector3.UP,.10))
    _box(Vector3(.07,-.96,-7.00),Vector3(.39,.27,.31),steel)

    # Native blocking for the narrow workshop pegboard, behind the case.
    # The little dark recesses are a cheap board-only silhouette, not a texture.
    var peg_c := Vector3(-.043671,.193115,-7.25)
    var peg_b := Basis(Vector3(.418212,-.037062,-.907593),
        Vector3(-.040941,.997383,-.059594),Vector3(.907427,.062081,.4156))
    _box(peg_c,Vector3(2.9912,1.6845,.09),dark,peg_b)
    _box(peg_c+peg_b.z*.060,Vector3(2.835,1.53,.031),work,peg_b)
    var holes_mesh := BoxMesh.new()
    holes_mesh.size = Vector3(.025,.039,.006)
    var holes := MultiMesh.new()
    holes.transform_format = MultiMesh.TRANSFORM_3D
    holes.mesh = holes_mesh
    holes.instance_count = 72
    for row in range(6):
        for col in range(12):
            var p := Vector3((float(col)-5.5)*.228,(float(row)-2.5)*.23,.079)
            holes.set_instance_transform(row*12+col,Transform3D(peg_b,peg_c+peg_b*p))
    var marks := MultiMeshInstance3D.new()
    marks.multimesh = holes
    marks.material_override = recess
    marks.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _world.add_child(marks)

    # Housing geometry is in the screen's basis, not painted into its surface.
    var face := Node3D.new()
    face.transform = Transform3D(SCREEN_AXES,SCREEN_CENTRE)
    _world.add_child(face)
    _box(Vector3(.105,.100,-.255),Vector3(2.32,1.79,.43),dark,Basis.IDENTITY,face)
    _box(Vector3(.105,.852,.017),Vector3(2.27,.266,.14),steel,Basis.IDENTITY,face)
    _box(Vector3(.108,-.673,.005),Vector3(2.26,.162,.138),steel,Basis.IDENTITY,face)
    _box(Vector3(-.853,.008,.022),Vector3(.241,1.276,.145),steel,Basis.IDENTITY,face)
    _box(Vector3(.972,.014,.018),Vector3(.587,1.274,.143),steel,Basis.IDENTITY,face)
    _box(Vector3(0.,.634,.055),Vector3(1.481,.11,.115),work,Basis.IDENTITY,face)
    _box(Vector3(0.,-.656,.055),Vector3(1.481,.11,.115),work,Basis.IDENTITY,face)
    for x in [-.782,.718]:
        _box(Vector3(x,0.,.055),Vector3(.106,1.30,.115),work,Basis.IDENTITY,face)
    _box(Vector3(.856,.135,.101),Vector3(.258,.230,.045),recess,Basis.IDENTITY,face)
    _knob(Vector3(.854,.135,.143),.090,.063,light,face)
    _box(Vector3(1.035,-.210,.104),Vector3(.269,.231,.050),dark,Basis.IDENTITY,face)
    _knob(Vector3(1.035,-.210,.150),.083,.064,recess,face)
    for y in [-.48,.51]:
        _box(Vector3(-.927,y,.048),Vector3(.098,.216,.118),work,Basis.IDENTITY,face)
    _box(Vector3(-.705,1.00,-.057),Vector3(.29,.053,.275),recess,Basis.IDENTITY,face)
    _knob(Vector3(-.705,1.11,-.055),.115,.16,light,face)

    _screen = MeshInstance3D.new()
    _screen.name = "MonitorGlass"
    var glass_quad := QuadMesh.new()
    glass_quad.size = SCREEN_SPAN
    _screen.mesh = glass_quad
    _screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _glass = _mat(.075)
    _screen.material_override = _glass
    face.add_child(_screen)

    var axis := Basis(Vector3.UP, .69)
    _box(Vector3(-.50,-1.15,-3.42),Vector3(2.56,.16,1.78),work,axis)
    _box(Vector3(-.50,-1.93,-3.42),Vector3(2.46,1.48,1.68),dark,axis)
    # Front keyboard edge unprojected at y=-1.03 from (.298,.963)→(.501,.826).
    var key_axes := Basis(Vector3.UP,.917220)
    var keys := Vector3(-.7656,-1.066,-3.306)
    _box(keys,Vector3(1.32243,.072,.93),dark,key_axes)
    for row in range(5):
        for col in range(12):
            var offset := Vector3((float(col)-5.5)*.099,.050,(float(row)-2.)*.144+.026)
            _box(keys + key_axes*offset,Vector3(.085,.032,.106),pale,key_axes)
    var mouse := Vector3(.121,-1.055,-4.124)
    var pad_axes := Basis(Vector3.UP,.40)
    _box(mouse,Vector3(.65,.017,.65),recess,pad_axes)
    var mouse_shell := MeshInstance3D.new()
    var mouse_shape := SphereMesh.new()
    mouse_shape.radius = .5
    mouse_shape.height = .86
    mouse_shape.radial_segments = 10
    mouse_shape.rings = 4
    mouse_shape.is_hemisphere = true
    mouse_shell.mesh = mouse_shape
    mouse_shell.material_override = dark
    mouse_shell.transform = Transform3D(pad_axes.scaled(Vector3(.315,.138,.42)),mouse+Vector3(0.,.01,0.))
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
    _glass.albedo_color = Color.WHITE if _image != null else Color(.08,.08,.08)
    _glass.albedo_texture = _image
    _glass.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
