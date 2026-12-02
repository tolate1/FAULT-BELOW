extends Button

var face: Node2D

func _ready() -> void:
 mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
 face = Node2D.new()
 face.show_behind_parent = true
 face.draw.connect(draw_face)
 add_child(face)
 resized.connect(face.queue_redraw)
 for state in ["normal", "hover", "pressed", "disabled", "focus"]:
  add_theme_stylebox_override(state, StyleBoxEmpty.new())
 for state in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
  add_theme_color_override(state, Color("#241b11"))
 add_theme_color_override("font_disabled_color", Color("#372d21"))
 mouse_entered.connect(face.queue_redraw)
 mouse_exited.connect(face.queue_redraw)
 focus_entered.connect(face.queue_redraw)
 focus_exited.connect(face.queue_redraw)
 button_down.connect(face.queue_redraw)
 button_up.connect(face.queue_redraw)

func draw_face() -> void:
 var w := size.x - 1.0
 var h := size.y - 1.0
 var cut := h * 0.42
 var outline := PackedVector2Array([Vector2(1, 1), Vector2(w - cut, 1),
  Vector2(w, cut), Vector2(w, h), Vector2(1, h)])
 var fill := Color("#a87531")
 if disabled:
  fill = Color("#675339")
 elif button_pressed:
  fill = Color("#9e6424")
 elif is_hovered() or has_focus():
  fill = Color("#cc9142")
 face.draw_colored_polygon(outline, fill)
 outline.append(outline[0])
 face.draw_polyline(outline, Color("#fff0b8") if has_focus() else Color("#eea94c"), 2.0 if has_focus() else 1.3, true)
