extends Button
## A mouse target and a native focusable keyboard control. All state stays in StationRelay.
var heading: String
var value: String
var face: Font
var detail: Font
var active := false
var locked := false
var dock := 0
var step := 1
const ACCENT := Color("#cb8658")
const PAPER := Color("#e6e1d5")
const SECONDARY := Color("#bfc2b5")

func configure(key: String, label: String, right: String, title_font: Font, text_font: Font) -> void:
    name=key
    heading=label
    value=right
    face=title_font
    detail=text_font
    mouse_default_cursor_shape=Control.CURSOR_POINTING_HAND
    focus_mode=Control.FOCUS_ALL
    flat=true
    for style in ["normal","hover","pressed","focus","hover_pressed"]:
        add_theme_stylebox_override(style,StyleBoxEmpty.new())
    mouse_entered.connect(func(): if is_visible_in_tree(): grab_focus())
    focus_entered.connect(set_active.bind(true))
    focus_exited.connect(set_active.bind(false))

func set_active(is_on: bool) -> void:
    active=is_on
    queue_redraw()

func _gui_input(event: InputEvent) -> void:
    if event is InputEventKey and event.pressed:
        step=1
    if event is InputEventMouseButton and event.pressed:
        step=1
        if name=="volume" and event.position.x > size.x-128.0 and event.position.x < size.x-56.0:
            step=-1

func _dock_button()->void:
    var h:=size.y
    var w:=size.x
    var large:=28 if dock==1 else (23 if dock==2 else 18)
    var facing:=Color("#e7dfca")
    if dock==1:
        draw_colored_polygon(PackedVector2Array([Vector2(0.,0.),Vector2(w,0.),Vector2(w,h-12.),Vector2(w-12.,h),Vector2(0.,h)]),Color("#d39b51") if active else Color("#332a1fef"))
        if active:facing=Color("#151610")
        else:draw_line(Vector2(0.,h-.5),Vector2(w-12.,h-.5),Color("#bb8a4b"),1.5)
    elif active:
        draw_rect(Rect2(0.,3.,w,h-6.),Color("#383227ee"))
        draw_line(Vector2(0.,h-3.),Vector2(w,h-3.),Color("#c79155"),2.)
    elif dock==2:
        draw_line(Vector2(0.,h*.25),Vector2(0.,h*.75),Color("#b58a5676"),1.)
    if button_pressed:facing=Color("#f8e0a3") if dock!=1 else Color("#101009")
    var baseline:=h*.5+(face.get_ascent(large)-face.get_descent(large))*.5
    var shift0:=1. if button_pressed else 0.
    draw_string(face,Vector2(shift0,baseline+shift0),heading.to_upper(),HORIZONTAL_ALIGNMENT_CENTER,w-10.,large,facing)

func _draw() -> void:
    if face==null: return
    if dock>0:
        _dock_button()
        return
    var h:=size.y
    var w:=size.x
    var baseline:=roundf(h*.5+(face.get_ascent(25)-face.get_descent(25))*.5)
    if active:
        draw_rect(Rect2(0,4,w,h-8),Color("#1a1e1ce8") if not button_pressed else Color("#262620"))
        draw_rect(Rect2(0,8,3,h-16),Color("#876354") if locked else ACCENT)
    else:
        draw_line(Vector2(13,h-.5),Vector2(w-16,h-.5),Color("#c0c5b627"),1)
    var detail_span:=0.0
    if not value.is_empty():
        detail_span=minf(w*.47,detail.get_string_size(value,HORIZONTAL_ALIGNMENT_LEFT,-1,16).x)
    else:
        detail_span=22. if active else 0.
    draw_string(face,Vector2(16,baseline),heading,HORIZONTAL_ALIGNMENT_LEFT,w-detail_span-37.,25,SECONDARY if locked else PAPER)
    if not value.is_empty():
        var value_y:=roundf(h*.5+(detail.get_ascent(16)-detail.get_descent(16))*.5)
        draw_string(detail,Vector2(0,value_y),value,HORIZONTAL_ALIGNMENT_RIGHT,w-16,16,SECONDARY)
    elif active:
        var j:=Vector2(w-23,h*.5)
        draw_polyline(PackedVector2Array([j+Vector2(-4,-4),j,j+Vector2(-4,4)]),ACCENT,1.5,true)

