extends Control
## Menu-only physical diorama: original TR-02 props, no course scene, scripts, or bodies.
## Attach full rect behind the controls, then set_live(true). Set false outside the title.
const DECK := 11.0 * .15625
const STAGE_LIMIT := Vector2(1440, 900)
const RUBBLE := "res://assets/debris.glb"
const FIXTURE := "res://assets/lamp.glb"
const EYE := Vector3(-1.03, 2.91, -5.98)
const AIM := Vector3(-.98, 2.83, -9.76)

var _live := false
var _motion := true
var _phase := 0.0
var _quality:=1
var _container: SubViewportContainer
var _view: SubViewport
var _world: Node3D
var _camera: Camera3D

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    focus_mode = Control.FOCUS_NONE
    resized.connect(_fit)
    visibility_changed.connect(_sync)
    _sync()

func set_live(enabled: bool) -> void:
    _live = enabled
    if is_node_ready():
        _sync()

func set_quality(setting:int)->void:
    _quality=clampi(setting,0,2)
    if is_instance_valid(_view):_view.msaa_3d=_quality

func set_motion(enabled: bool) -> void:
    _motion = enabled
    _phase = 0.0
    if is_node_ready():
        _pose()
        _sync()

func _sync() -> void:
    var running := _live and is_visible_in_tree()
    if running and not is_instance_valid(_view):
        _build()
    if is_instance_valid(_view):
        _container.visible = running
        if not running:
            _view.render_target_update_mode = SubViewport.UPDATE_DISABLED
        elif _motion:
            _view.render_target_update_mode = SubViewport.UPDATE_WHEN_VISIBLE
        else:
            _view.render_target_update_mode = SubViewport.UPDATE_ONCE
    set_process(running and _motion)

func _fit() -> void:
    if not is_instance_valid(_view):
        return
    var actual := Vector2(maxf(size.x, 2.0), maxf(size.y, 2.0))
    var ratio := minf(1.0, minf(STAGE_LIMIT.x / actual.x, STAGE_LIMIT.y / actual.y))
    # Integer shrink caps fill-rate without irregular aspect scaling. The control
    # still fills the parent, but the independent 3D buffer need not be 4K.
    _container.stretch_shrink = maxi(1, ceili(1.0 / ratio))
    _pose()
    if _live and is_visible_in_tree() and not _motion:
        _view.render_target_update_mode = SubViewport.UPDATE_ONCE

func _process(delta: float) -> void:
    _phase = fmod(_phase + minf(delta, .05) * .14, TAU)
    _pose()

func _pose() -> void:
    if not is_instance_valid(_camera):
        return
    var sway := sin(_phase) if _motion else 0.0
    _camera.position = EYE + Vector3(.045 * sway, 0., 0.)
    # 4:3/near-square windows gently recenter the door; wide layouts leave
    # it further right to protect the quiet area behind the title.
    var ratio := maxf(1.0, size.x / maxf(1.0, size.y))
    var recenter := clampf((1.65 - ratio) * .82, 0.0, .52)
    _camera.look_at(AIM + Vector3(.028 * sway + recenter, 0., 0.))
    _camera.rotation_degrees.y += .43 * sway

func _mat(ink: String, texture_root := "") -> StandardMaterial3D:
    var material := StandardMaterial3D.new()
    material.albedo_color = Color(ink)
    material.roughness = .93
    material.metallic_specular = .12
    if not texture_root.is_empty():
        var color_path := texture_root + "_d.jpg"
        var normal_path := texture_root + "_n.jpg"
        if ResourceLoader.exists(color_path, "Texture2D"):
            material.albedo_texture = load(color_path) as Texture2D
            material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
            material.uv1_triplanar = true
            material.uv1_world_triplanar = true
            material.uv1_scale = Vector3(.60, .60, .60)
        if ResourceLoader.exists(normal_path, "Texture2D"):
            material.normal_texture = load(normal_path) as Texture2D
            material.normal_enabled = true
            material.normal_scale = .44
    return material

func _box(at: Vector3, extent: Vector3, mat: Material, roll := 0.0, shadows := true) -> MeshInstance3D:
    var item := MeshInstance3D.new()
    var mesh := BoxMesh.new()
    mesh.size = extent
    item.mesh = mesh
    item.material_override = mat
    item.position = at
    item.rotation.z = roll
    if not shadows:
        item.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    _world.add_child(item)
    return item

func _copy_meshes(source: Node, destination: Node3D, local := Transform3D.IDENTITY) -> void:
    # Copy only meshes (and their imported materials). Do not attach the imported
    # tree: even if an asset later adds a body/animation, the title stays visual.
    var relative := local
    if source is Node3D:
        relative = local * (source as Node3D).transform
    if source is MeshInstance3D:
        var original := source as MeshInstance3D
        if original.mesh != null and original.visible:
            var copy := MeshInstance3D.new()
            copy.mesh = original.mesh
            copy.material_override = original.material_override
            for surface in range(copy.mesh.get_surface_count()):
                copy.set_surface_override_material(surface, original.get_surface_override_material(surface))
            copy.transform = relative
            destination.add_child(copy)
    for child in source.get_children():
        _copy_meshes(child, destination, relative)

func _prop(path: String, at: Vector3, scale_by: Vector3, yaw := 0.0) -> bool:
    if not ResourceLoader.exists(path, "PackedScene"):
        return false
    var packed := load(path) as PackedScene
    if packed == null:
        return false
    var instance := packed.instantiate()
    var group := Node3D.new()
    group.position = at
    group.scale = scale_by
    group.rotation.y = yaw
    _world.add_child(group)
    _copy_meshes(instance, group)
    instance.free()
    return group.get_child_count() > 0

func _build() -> void:
    _container = SubViewportContainer.new()
    _container.mouse_filter = Control.MOUSE_FILTER_IGNORE
    _container.focus_mode = Control.FOCUS_NONE
    _container.stretch = true
    add_child(_container)
    _container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    _view = SubViewport.new()
    _view.world_3d = World3D.new()
    _view.render_target_update_mode = SubViewport.UPDATE_DISABLED
    _view.handle_input_locally = false
    _view.gui_disable_input = true
    _view.audio_listener_enable_3d = false
    _view.positional_shadow_atlas_size = 1024
    _view.msaa_3d=_quality
    _container.add_child(_view)

    _world = Node3D.new()
    _view.add_child(_world)
    var atmosphere := Environment.new()
    atmosphere.background_mode = Environment.BG_COLOR
    atmosphere.background_color = Color("111510")
    atmosphere.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
    atmosphere.ambient_light_color = Color("a6aaa0")
    atmosphere.ambient_light_energy = .23
    var room := WorldEnvironment.new()
    room.environment = atmosphere
    _world.add_child(room)

    var wall := _mat("a8aaa0", "res://materials/wall_b")
    var floor := _mat("85847a", "res://materials/floor_a")
    var soot := _mat("30352d", "res://materials/wall_b")
    var steel := _mat("414d43")
    var green := _mat("384d40")
    var flange := _mat("53745c")
    var recess := _mat("252b25")
    var panel := _mat("596358")
    var ochre := _mat("a3844e")

    _box(Vector3(-.67, DECK - .11, -7.78), Vector3(6.08,.22,5.16), floor)
    _box(Vector3(-.67, 3.90, -7.78), Vector3(6.08,.24,5.16), soot)
    _box(Vector3(-.67, 2.77, -10.00), Vector3(6.08,2.26,.18), wall)
    _box(Vector3(-3.30, 2.76, -7.78), Vector3(.20,2.27,5.16), wall)
    _box(Vector3(1.76, 2.76, -7.78), Vector3(.20,2.27,5.16), wall)
    _box(Vector3(-.67, DECK+.20, -9.894), Vector3(6.00,.40,.024), soot, 0., false)
    for y in [2.25, 2.87, 3.45]:
        _box(Vector3(-1.98,y,-9.884), Vector3(3.33,.011,.010), recess, 0., false)
    _box(Vector3(-2.15,2.76,-9.79), Vector3(.17,2.15,.21), wall)

    # TR-02 workshop door, pile placements, I-beam center/roll from _collapsed.
    _box(Vector3(.45,2.26,-9.881), Vector3(1.56,2.13,.165), green)
    for side in [-1.0, 1.0]:
        var x: float = .45 + .37 * side
        _box(Vector3(x,2.275,-9.785), Vector3(.704,1.98,.038), recess)
        _box(Vector3(x,2.275,-9.754), Vector3(.632,1.825,.026), panel)
        _box(Vector3(x,2.832,-9.732), Vector3(.63,.047,.021), ochre)
        _box(Vector3(.45+.093*side,2.291,-9.711), Vector3(.028,.35,.052), steel)
    _box(Vector3(.45,3.46,-9.82), Vector3(.84,.18,.043), recess, 0., false)
    var placard:=Label3D.new()
    var typeface:=FontFile.new()
    typeface.data=FileAccess.get_file_as_bytes("res://relay/OpenSans-CondBold.ttf")
    placard.text="03  МАСТЕРСКАЯ"
    placard.position=Vector3(.31,3.457,-9.794)
    placard.font=typeface
    placard.font_size=31
    placard.outline_size=0
    placard.pixel_size=.0030
    placard.modulate=Color("#bdac7e")
    _world.add_child(placard)
    for side in [-1.0, 1.0]:
        _box(Vector3(.75,3.46+float(side)*.039,-9.78), Vector3(.131,.026,.018), ochre, -float(side)*.673)
    _prop(RUBBLE, Vector3(.245,DECK,-9.45), Vector3(1.71,1.51,.88))
    _prop(RUBBLE, Vector3(-.711,DECK,-9.33), Vector3(.94,.74,.91), .31)
    var beam := Vector3(.04,DECK+.89,-9.473)
    _box(beam, Vector3(2.32,.17,.213), green, -.54)
    for lip in [-1.0, 1.0]:
        var offset := Vector3(.047,.086,0.) * float(lip)
        _box(beam + offset, Vector3(2.38,.038,.284), flange, -.54)

    var fixture_at := Vector3(.40,3.54,-9.46)
    var had_lamp := _prop(FIXTURE, fixture_at, Vector3(.82,.82,.82), PI)
    var lens := _mat("8e7959")
    lens.emission_enabled = true
    lens.emission = Color("bda277")
    lens.emission_energy_multiplier = .62
    if not had_lamp:
        _box(fixture_at + Vector3(0.,.05,0.), Vector3(.36,.10,.17), steel)
    _box(fixture_at + Vector3(0.,-.04,.106), Vector3(.24,.03,.10), lens, 0., false)
    var key := SpotLight3D.new()
    key.position = fixture_at + Vector3(0.,-.09,.23)
    key.light_color = Color("efd4a0")
    key.light_energy = 2.82
    key.light_specular = .14
    key.spot_range = 4.25
    key.spot_angle = 62.0
    key.spot_attenuation = .81
    key.spot_angle_attenuation = 1.43
    key.shadow_enabled = true
    key.shadow_bias = .083
    key.shadow_normal_bias = .65
    _world.add_child(key)
    key.look_at(Vector3(.00,2.15,-9.04))

    # Thin bounced edge on the left; keep the title's text on unlit concrete.
    var falloff := OmniLight3D.new()
    falloff.position = Vector3(-1.85,3.04,-9.51)
    falloff.light_color = Color("a0a995")
    falloff.light_energy = .41
    falloff.light_specular = .0
    falloff.omni_range = 2.86
    falloff.omni_attenuation = 1.53
    _world.add_child(falloff)

    _camera = Camera3D.new()
    _camera.fov = 44.0
    _camera.keep_aspect = Camera3D.KEEP_HEIGHT
    _camera.near = .1
    _camera.far = 16.0
    _world.add_child(_camera)
    _camera.make_current()
    _pose()
    _fit()
