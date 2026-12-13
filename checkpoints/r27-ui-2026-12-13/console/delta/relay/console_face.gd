extends Control
## A visual surface only. The relay owns actions, selection, and input.

const SURFACE_SIZE := Vector2(704, 656)
const GLASS := Color("#181c16")
const INSET := Color("#131710")
const RULE := Color("#6d6b55")
const TYPE := Color("#f5ecd3")
const QUIET := Color("#cdc6a9")
const ACTIVE := Color("#975019")
const LIT := Color("#dda369")
const HEADER := Vector2(60, 78)
const META_LEFT := Rect2(62, 115, 300, 42)
const META_RIGHT := Rect2(382, 115, 264, 42)
const ROWS: Array[Rect2] = [
    Rect2(54, 180, 596, 92),
    Rect2(54, 284, 596, 66),
    Rect2(54, 356, 596, 66),
    Rect2(54, 428, 596, 66),
    Rect2(480, 546, 170, 58),
]

var _hand_title: Font
var _book: Font
var _captions: Array[String] = ["", "", "", "", ""]
var _note := ""
var _status := ""
var _active := -1

func _ready() -> void:
    mouse_filter = Control.MOUSE_FILTER_IGNORE
    focus_mode = Control.FOCUS_NONE
    clip_contents = true
    custom_minimum_size = SURFACE_SIZE
    size = SURFACE_SIZE

func configure(hand_title: Font, book: Font, captions: Array[String], note: String, status: String) -> void:
    assert(captions.size() == ROWS.size(), "ConsoleFace requires four actions and a language label")
    if captions.size() != ROWS.size():
        return
    _hand_title = hand_title
    _book = book
    _captions.assign(captions)
    _note = _one_line(note)
    _status = _one_line(status)
    queue_redraw()

func set_active(index: int) -> void:
    var next := index if index >= 0 and index < ROWS.size() else -1
    if next == _active:
        return
    _active = next
    queue_redraw()

## UV origin is the top left of the visible screen, not the 3D mesh.
func focus_at(top_left_uv: Vector2) -> int:
    if not top_left_uv.is_finite():
        return -1
    var p := top_left_uv * SURFACE_SIZE
    for i in ROWS.size():
        if not _captions[i].is_empty() and ROWS[i].has_point(p):
            return i
    return -1

func _one_line(value: String) -> String:
    return value.replace("\n", " ").replace("\r", " ").replace("\t", " ").strip_edges()

func _ink(value: String, bounds: Rect2, face: Font, base_px: int, color: Color, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> void:
    if value.is_empty():
        return
    var px := base_px
    var line_h := face.get_height(px)
    var line_w := face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
    while line_w > bounds.size.x and px > 18:
        px -= 1
        line_h = face.get_height(px)
        line_w = face.get_string_size(value, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
    var y := bounds.position.y + (bounds.size.y - line_h) * 0.5 + face.get_ascent(px)
    draw_string(face, Vector2(bounds.position.x, y), value, align, bounds.size.x, px, color)

func _draw() -> void:
    var hand := _hand_title if _hand_title != null else ThemeDB.fallback_font
    var book := _book if _book != null else ThemeDB.fallback_font
    draw_rect(Rect2(Vector2.ZERO, SURFACE_SIZE), INSET)
    draw_rect(Rect2(11, 11, 682, 634), GLASS)
    draw_line(Vector2(60, 97), Vector2(646, 97), RULE, 2)
    draw_string(hand, HEADER, "FAULT BELOW", HORIZONTAL_ALIGNMENT_LEFT, -1, 46, TYPE)
    _ink(_note.to_upper(), META_LEFT, hand, 32, TYPE)
    _ink(_status.to_upper(), META_RIGHT, hand, 30, QUIET, HORIZONTAL_ALIGNMENT_RIGHT)
    for i in ROWS.size():
        if _captions[i].is_empty():
            continue
        var box: Rect2 = ROWS[i]
        var selected := i == _active
        if selected:
            draw_rect(box, ACTIVE)
            draw_rect(Rect2(box.position, Vector2(5, box.size.y)), LIT)
        if i == 4:
            _ink(_captions[i].to_upper(), box.grow(-12), book, 28, TYPE if selected else QUIET, HORIZONTAL_ALIGNMENT_RIGHT)
        else:
            var px := 53 if i == 0 else 40
            var ink_box := Rect2(box.position + Vector2(24, 0), box.size - Vector2(48, 0))
            _ink(_captions[i].to_upper(), ink_box, hand, px, TYPE if i == 0 or selected else QUIET)
