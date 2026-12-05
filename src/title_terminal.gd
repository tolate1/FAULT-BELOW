extends RefCounted
## Title-screen layout. The projected bunker is supplied by the game scene.
const Style=preload("res://src/bunker_style.gd")
const Muted=Color("#b6c3ba")
const Edge=Color("#586759")

static func panel(layer: CanvasLayer) -> VBoxContainer:
 var overlay:=ColorRect.new()
 overlay.color=Color(0.035,0.055,0.052,0.10)
 overlay.mouse_filter=Control.MOUSE_FILTER_IGNORE
 layer.add_child(overlay)
 overlay.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
 var scroll:=ScrollContainer.new()
 scroll.name="TitleScroll"
 overlay.add_child(scroll)
 scroll.anchor_right=1.0
 scroll.anchor_bottom=1.0
 scroll.offset_left=22
 scroll.offset_right=-32
 scroll.offset_top=24
 scroll.offset_bottom=-18
 scroll.horizontal_scroll_mode=ScrollContainer.SCROLL_MODE_DISABLED
 scroll.mouse_filter=Control.MOUSE_FILTER_PASS
 scroll.follow_focus=true
 var center:=VBoxContainer.new()
 center.alignment=BoxContainer.ALIGNMENT_END
 center.size_flags_vertical=Control.SIZE_EXPAND_FILL
 center.mouse_filter=Control.MOUSE_FILTER_IGNORE
 scroll.add_child(center)
 var plate:=PanelContainer.new()
 plate.name="MainMenuTerminal"
 plate.theme=Style.theme()
 var surround:=Style.surface(Color(0.075,0.103,0.103,0.93),Edge,12)
 surround.content_margin_top=9
 surround.content_margin_bottom=9
 surround.border_width_top=2
 plate.add_theme_stylebox_override("panel",surround)
 center.add_child(plate)
 var column:=VBoxContainer.new()
 column.custom_minimum_size.x=304
 column.add_theme_constant_override("separation",4)
 plate.add_child(column)
 return column

static func label(parent: Control, value: String, font_size: int, tint: Color=Style.PAPER, wrap: bool=false) -> Label:
 var out:=Label.new()
 out.text=value
 out.add_theme_font_size_override("font_size",font_size)
 out.add_theme_color_override("font_color",tint)
 if wrap:
  out.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 parent.add_child(out)
 return out

static func section(parent: Control, title: String) -> void:
 var ribbon:=HBoxContainer.new()
 ribbon.add_theme_constant_override("separation",7)
 parent.add_child(ribbon)
 var tick:=ColorRect.new()
 tick.color=Style.GREEN.darkened(0.14)
 tick.custom_minimum_size=Vector2(3,10)
 tick.size_flags_vertical=Control.SIZE_SHRINK_CENTER
 tick.mouse_filter=Control.MOUSE_FILTER_IGNORE
 ribbon.add_child(tick)
 label(ribbon,title,12,Muted)

static func rule(parent: Control) -> void:
 var line:=ColorRect.new()
 line.color=Edge
 line.custom_minimum_size.y=1
 line.mouse_filter=Control.MOUSE_FILTER_IGNORE
 parent.add_child(line)

static func grid(parent: Control) -> GridContainer:
 var out:=GridContainer.new()
 out.columns=2
 out.add_theme_constant_override("h_separation",6)
 out.add_theme_constant_override("v_separation",6)
 parent.add_child(out)
 return out

static func action(parent: Control, id: String, text: String, callback: Callable, primary: bool=false) -> Button:
 var out:=Button.new()
 out.name=id
 out.text=text
 out.alignment=HORIZONTAL_ALIGNMENT_LEFT
 out.custom_minimum_size.y=34 if primary else 29
 out.size_flags_horizontal=Control.SIZE_EXPAND_FILL
 out.add_theme_font_size_override("font_size",16 if primary else 14)
 if primary:
  out.theme_type_variation="BunkerPrimary"
 out.pressed.connect(callback)
 parent.add_child(out)
 return out
