extends Control

const PrimaryButton = preload("res://scenes/menu/primary_button.gd")
const DISPLAY_FONT = preload("res://assets/menu/fonts/Oswald.ttf")
const BODY_FONT = preload("res://assets/menu/fonts/Roboto.ttf")
const DESIGN_SIZE := Vector2(1920, 1080)
const PAPER := Color("#c1bdb1")

var title: Label
var primary: Button
var hint: Label
var actions: Array[Button] = []
var quit: Button
var skip: Button
var notice: Label

func setup(primary_caption: String, primary_action: Callable, description: String,
		nav: Array, quit_caption: String, quit_action: Callable, skip_caption: String,
		skip_action: Callable, message: String, can_start: bool) -> void:
 var display := FontVariation.new()
 display.base_font = DISPLAY_FONT
 display.variation_opentype = {"weight": 700}
 display.variation_transform = Transform2D(Vector2(1.16, 0), Vector2(0, 1), Vector2.ZERO)
 title = make_label("FAULT BELOW", display)
 primary = PrimaryButton.new()
 primary.name = "MainPrimary"
 primary.text = primary_caption.to_upper()
 primary.alignment = HORIZONTAL_ALIGNMENT_LEFT
 var primary_font := display.duplicate() as FontVariation
 primary_font.variation_transform = Transform2D(Vector2(1.23, 0), Vector2(0, 1), Vector2.ZERO)
 primary.add_theme_font_override("font", primary_font)
 if primary.text == "НОВАЯ ЭКСПЕДИЦИЯ":
  primary_font.variation_transform = Transform2D(Vector2(1.05, 0), Vector2(0, 1), Vector2.ZERO)
  primary_font.spacing_glyph = 1
 primary.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
 primary.disabled = not can_start
 primary.pressed.connect(primary_action)
 add_child(primary)
 hint = make_label(description, BODY_FONT)
 hint.visible = not description.is_empty()
 hint.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 for item in nav:
  actions.append(make_action(item[0], item[1], item[2]))
 quit = make_action("MainQuit", quit_caption, quit_action)
 if not skip_caption.is_empty():
  skip = make_action("SkipTraining", skip_caption, skip_action)
  skip.modulate = Color("#d5c9b5")
 notice = make_label(message, BODY_FONT)
 notice.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
 notice.modulate = Color("#f0b970")
 resized.connect(layout_menu)
 layout_menu()
 # Pointer users see the resting design until they interact. Tab enters the menu.
 var focus_order: Array[Button] = []
 if can_start:
  focus_order.append(primary)
 focus_order.append_array(actions)
 if is_instance_valid(skip):
  focus_order.append(skip)
 focus_order.append(quit)
 for index in range(focus_order.size()):
  var item := focus_order[index]
  var before := item.get_path_to(focus_order[posmod(index - 1, focus_order.size())])
  var after := item.get_path_to(focus_order[(index + 1) % focus_order.size()])
  item.focus_previous = before
  item.focus_next = after
  item.focus_neighbor_top = before
  item.focus_neighbor_bottom = after

func make_label(caption: String, font: Font) -> Label:
 var label := Label.new()
 label.text = caption
 label.add_theme_font_override("font", font)
 label.add_theme_color_override("font_color", PAPER)
 label.mouse_filter = Control.MOUSE_FILTER_IGNORE
 add_child(label)
 return label

func make_action(id: String, caption: String, callback: Callable) -> Button:
 var item := Button.new()
 item.name = id
 item.text = caption
 item.alignment = HORIZONTAL_ALIGNMENT_LEFT
 item.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
 item.add_theme_font_override("font", BODY_FONT)
 item.add_theme_color_override("font_color", PAPER)
 item.add_theme_color_override("font_hover_color", Color("#ffe4bd"))
 item.add_theme_color_override("font_focus_color", Color("#ffe4bd"))
 var normal := StyleBoxEmpty.new()
 normal.content_margin_left = 16
 var hover := StyleBoxFlat.new()
 hover.bg_color = Color(0.82, 0.59, 0.29, 0.16)
 hover.content_margin_left = 16
 var focus := StyleBoxFlat.new()
 focus.draw_center = false
 focus.set_border_width_all(1)
 focus.border_color = Color("#f4b65d")
 for state in ["normal", "disabled"]:
  item.add_theme_stylebox_override(state, normal)
 for state in ["hover", "pressed"]:
  item.add_theme_stylebox_override(state, hover)
 item.add_theme_stylebox_override("focus", focus)
 item.pressed.connect(callback)
 add_child(item)
 return item

func place(item: Control, x: float, y: float, w: float, h: float, font_size: int) -> void:
 item.add_theme_font_size_override("font_size", font_size)
 item.position = Vector2(x, y)
 item.size = Vector2(w, h)

func layout_menu() -> void:
 var w := size.x
 var h := size.y
 var x := w * 0.086
 var column := w * 0.278
 var scale_factor := 1.5 * minf(w / DESIGN_SIZE.x, h / DESIGN_SIZE.y)
 var action_height := h * 0.0533
 place(title, x - 3 * scale_factor, h * 0.224, column, h * 0.117, maxi(18, roundi(62 * scale_factor)))
 var primary_font := maxi(13, roundi(36 * scale_factor))
 var font: Font = primary.get_theme_font("font")
 while font.get_string_size(primary.text, HORIZONTAL_ALIGNMENT_LEFT, -1, primary_font).x > column - 65 * scale_factor and primary_font > 12:
  primary_font -= 1
 for state in ["normal", "hover", "pressed", "disabled"]:
  primary.get_theme_stylebox(state).content_margin_left = 23 * scale_factor
  primary.get_theme_stylebox(state).content_margin_right = 39 * scale_factor
 place(primary, x, h * 0.365, column, h * 0.076, primary_font)
 place(hint, x, h * 0.446, column, h * 0.049, maxi(11, roundi(16 * scale_factor)))
 for i in range(actions.size()):
  place(actions[i], x, h * (0.505 if hint.visible else 0.461) + i * action_height, column, action_height, maxi(12, roundi(21 * scale_factor)))
 var quit_size := maxi(12, roundi(20 * scale_factor))
 var quit_width := BODY_FONT.get_string_size(quit.text, HORIZONTAL_ALIGNMENT_LEFT, -1, quit_size).x + 25
 place(quit, x - 16, h * 0.833, quit_width, h * 0.048, quit_size)
 if is_instance_valid(skip):
  place(skip, x - 16, h * 0.728, column, h * 0.038, maxi(11, roundi(15 * scale_factor)))
 place(notice, x, h * 0.762, column, h * 0.062, maxi(11, roundi(15 * scale_factor)))
 queue_redraw()

func _draw() -> void:
 if actions.is_empty():
  return
 var first := actions.front() as Button
 var left := first.position.x
 var top := first.position.y
 var right := left + first.size.x
 var bottom := top + first.size.y * actions.size()
 var line := Color(0.81, 0.78, 0.71, 0.46)
 for i in range(actions.size() + 1):
  var y := top + first.size.y * i
  draw_line(Vector2(left, y), Vector2(right, y), line, 1.0, true)
 draw_line(Vector2(left, top), Vector2(left, bottom), line, 1.0, true)
 var underline := quit.position.y + quit.size.y - 4.0
 draw_line(Vector2(left, underline), Vector2(left + quit.size.x - 25.0, underline), line, 1.0, true)
