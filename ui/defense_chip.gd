class_name DefenseChip
extends PanelContainer
## 12-22 (province defense, DefenseRules): a province's levy on its plate, at a glance: a shield and the level ("2"), with
## "2 > 3" in the viewer's own land when it will be higher next turn (natural growth, or a raise the viewer queued), and "?"
## for a rival's levy out of sight. Its hover is the detail (DefenseRules.detail) and it links to the Codex's Province defense.
## make() is the one seam: the 2D map's regions and the 3D board's plates both add it, so they cannot disagree. null in a
## neutral province, in a game without the rule, and for a rival's province known to have none.

const FONT_SIZE := 16

var province_id := ""
var level := 0
var next := 0
var unknown := false
var label: Label
var den := false  # 12-30 (DenRules): the people who live in this stripped land, in a game without province defense: a den's mouth for the shield
var _viewer := ""


## `raised` is how many levels the viewer has queued for it this turn (0 or 1).
static func make(state: GameState, province_id_: String, viewer: String, raised: int = 0, open: Callable = Callable()) -> DefenseChip:
	var p: Province = state.find_province(province_id_) if state != null else null
	if p == null or p.owner.is_empty() or not (DefenseRules.in_play(state) or DenRules.count(state, p) > 0):
		return null
	if DefenseRules.in_play(state) and p.owner != viewer and not DefenseRules.is_unknown(state, p) and DefenseRules.level(state, p) <= 0 and DefenseRules.contester(state, p).is_empty():
		return null
	var chip := DefenseChip.new()
	chip._setup(state, p, viewer, raised, open)
	return chip


func _setup(state: GameState, p: Province, viewer: String, raised: int, open: Callable) -> void:
	province_id = p.id
	name = "DefenseChip"
	unknown = DefenseRules.is_unknown(state, p) or p.den_seen == DenRules.HIDDEN
	den = not DefenseRules.in_play(state)
	level = DenRules.count(state, p) if den else DefenseRules.level(state, p)
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color(UiPalette.KEYLINE_INK, 0.72)
	style.border_color = UiPalette.KEYLINE_INK
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 4
	style.content_margin_right = 5
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 3)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var shield := _Shield.new()
	shield.custom_minimum_size = Vector2(14, 16)
	shield.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	shield.mouse_filter = Control.MOUSE_FILTER_IGNORE
	shield.den = den
	shield.colour = UiPalette.TEXT_SECONDARY if level > 0 or unknown else Color(UiPalette.TEXT_SECONDARY, 0.45)
	row.add_child(shield)
	label = Label.new()
	label.name = "LevelLabel"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	row.add_child(label)
	_viewer = viewer
	set_raised(state, raised)
	CodexLink.attach(self, DenRules.CODEX if den else "province_defense", open if open.is_valid() else func(_k): pass)


## The viewer queued or cancelled a raise here: the number, the gilt edge and the hover follow. `raised` is 0 or 1.
func set_raised(state: GameState, raised: int) -> void:
	var p: Province = state.find_province(province_id) if state != null else null
	if p == null:
		return
	if den:
		_set_raiding(state, p, raised > 0)
		return
	next = DefenseRules.next_level(state, p, raised) if p.owner == _viewer else level
	label.text = "?" if unknown else (str(level) if next == level else "%d > %d" % [level, next])
	if not DefenseRules.contester(state, p).is_empty():
		label.text = "! 1 turn"  # the delay design: its levy is beaten; it falls when this turn ends unless the army is driven out
	var contested := not DefenseRules.contester(state, p).is_empty()
	label.add_theme_color_override("font_color", UiPalette.GILT if next > level or contested else UiPalette.TEXT_PRIMARY)
	var style := get_theme_stylebox("panel") as StyleBoxFlat
	if style != null:
		style.border_color = UiPalette.GILT if raised > 0 or contested else UiPalette.KEYLINE_INK
	tooltip_text = TooltipText.plain(DefenseRules.line(state, p, raised), DefenseRules.detail(state, p))


## A den's number is who is home; "3 out" on a gilt edge while they are ordered to raid.
func _set_raiding(state: GameState, p: Province, out: bool) -> void:
	next = level
	label.text = "%d out" % level if out else DenRules.count_text(state, p)  # "3", "3-4" at a glimpse, "?" out of sight
	label.add_theme_color_override("font_color", UiPalette.GILT if out else UiPalette.TEXT_PRIMARY)
	var style := get_theme_stylebox("panel") as StyleBoxFlat
	if style != null:
		style.border_color = UiPalette.GILT if out else UiPalette.KEYLINE_INK
	tooltip_text = TooltipText.plain(DenRules.card_text(state, p), ("They are ordered to raid this turn: the den is empty while they are out. " if out else "") + DenRules.card_tip(state, p))


## A heater shield: flat top, sides curving in to a point.
class _Shield extends Control:
	var colour := Color.WHITE
	var den := false

	func _draw() -> void:
		if den:  # a mound with a dark mouth
			var mound := PackedVector2Array([Vector2(0, size.y)])
			var mouth := PackedVector2Array([Vector2(size.x * 0.28, size.y)])
			for i in 13:
				var t := PI - PI * i / 12.0
				mound.append(Vector2(size.x * (0.5 + 0.5 * cos(t)), size.y * (1.0 - 0.85 * sin(t))))
				mouth.append(Vector2(size.x * (0.5 + 0.22 * cos(t)), size.y * (1.0 - 0.5 * sin(t))))
			mound.append(size)
			mouth.append(Vector2(size.x * 0.72, size.y))
			draw_colored_polygon(mound, colour)
			draw_colored_polygon(mouth, UiPalette.KEYLINE_INK)
			return
		var pts := PackedVector2Array()
		for v in SeatEmblem._outline("shield"):
			pts.append(size * 0.5 + v * Vector2(size.x * 0.5, size.y * 0.5))
		draw_colored_polygon(pts, colour)
