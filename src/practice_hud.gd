extends Control
## View-only practice UI. Reads the existing course and tutorial state rather
## than maintaining a second scoreboard or changing progression.
const Style=preload("res://src/bunker_style.gd")

var summary: PanelContainer
var track: PanelContainer
var label_title: Label
var label_primary: Label
var label_secondary: Label
var label_status: Label
var label_course: Label
var label_next: Label
var label_time: Label
var pips: Array[ColorRect]=[]

func _ready() -> void:
 name="PracticeHud"
 mouse_filter=Control.MOUSE_FILTER_IGNORE
 summary=make_card(328.0)
 summary.name="PracticeSummaryCard"
 track=make_card(297.0)
 track.name="PracticeCourseCard"
 var overview:=make_rows(summary)
 var course:=make_rows(track)
 label_title=row(overview,"PracticeTitle",Color("#aecbc1"),16)
 label_primary=row(overview,"PracticeReadout",Color("#eaf1ea"),22)
 label_secondary=row(overview,"PracticeMetrics",Color("#c1ccc4"),15)
 label_status=row(overview,"PracticeStatus",Color("#deca9e"),14)
 label_course=row(course,"CourseTitle",Color("#dfc690"),16)
 label_next=row(course,"CourseNext",Color("#f4efe4"),21)
 label_time=row(course,"CourseTime",Color("#cabda3"),15)
 var bar:=HBoxContainer.new()
 bar.mouse_filter=Control.MOUSE_FILTER_IGNORE
 bar.add_theme_constant_override("separation",4)
 course.add_child(bar)
 for i in range(4):
  var pip:=ColorRect.new()
  pip.color=Color("#455049")
  pip.custom_minimum_size.y=4
  pip.size_flags_horizontal=Control.SIZE_EXPAND_FILL
  pip.mouse_filter=Control.MOUSE_FILTER_IGNORE
  bar.add_child(pip)
  pips.append(pip)
 label_status.hide()
 track.hide()

func make_card(width: float) -> PanelContainer:
 var card:=PanelContainer.new()
 card.custom_minimum_size.x=width
 card.size.x=width
 card.mouse_filter=Control.MOUSE_FILTER_IGNORE
 card.add_theme_stylebox_override("panel",Style.surface(Color(0.06,0.10,0.10,0.94),Color("#53645a"),12))
 add_child(card)
 card.minimum_size_changed.connect(fit_height.bind(card),CONNECT_DEFERRED)
 return card

func fit_height(card: PanelContainer) -> void:
 if not is_instance_valid(card): return
 var needed:=card.get_combined_minimum_size().y
 if absf(card.size.y-needed)>1.0:
  card.size.y=needed

func make_rows(card: PanelContainer) -> VBoxContainer:
 var rows:=VBoxContainer.new()
 rows.mouse_filter=Control.MOUSE_FILTER_IGNORE
 rows.add_theme_constant_override("separation",3)
 card.add_child(rows)
 return rows

func row(rows: VBoxContainer, id: String, color: Color, font: int) -> Label:
 var line:=Label.new()
 line.name=id
 line.mouse_filter=Control.MOUSE_FILTER_IGNORE
 line.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
 line.add_theme_color_override("font_color",color)
 line.add_theme_font_size_override("font_size",font)
 rows.add_child(line)
 return line

func layout(viewport: Vector2, factor: float) -> void:
 if not is_instance_valid(summary): return
 size=viewport
 var margin:=roundf(19.0*factor)
 var split: float=maxf(114.0,(viewport.x-margin*3.0)*0.5)
 var width: float=minf(roundf(328.0*factor),split)
 var track_width: float=minf(roundf(297.0*factor),split)
 summary.position=Vector2(margin,margin)
 track.position=Vector2(viewport.x-margin-track_width,margin)
 summary.custom_minimum_size.x=width
 track.custom_minimum_size.x=track_width
 var rows: Array[Label]=[label_title,label_primary,label_secondary,label_status,label_course,label_next,label_time]
 var fonts: Array[int]=[16,22,15,14,16,21,15]
 for i in range(rows.size()):
  rows[i].add_theme_font_size_override("font_size",maxi(11,roundi(fonts[i]*factor)))
 summary.size.x=width
 track.size.x=track_width
 fit_height.call_deferred(summary)
 fit_height.call_deferred(track)

func put(label: Label, caption: String) -> void:
 if label.text!=caption:
  label.text=caption

func update_snapshot(data: Dictionary) -> void:
 if not is_instance_valid(summary): return
 put(label_title,data.title)
 put(label_primary,data.primary)
 put(label_secondary,data.secondary)
 put(label_status,data.status)
 label_status.visible=not str(data.status).is_empty()
 label_secondary.visible=not str(data.secondary).is_empty()
 track.visible=data.course
 if not data.course: return
 put(label_course,data.course_title)
 put(label_next,data.next)
 put(label_time,data.time)
 for i in range(pips.size()):
  pips[i].color=Color("#d3b977") if i<int(data.completed) else Color("#405149")
