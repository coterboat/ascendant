class_name PillarChip
extends PanelContainer
## 12-31 (WaxRules): a pillar of wax on a province's plate: "Pillar" where one stands, "Pillar in 2" with an outlined flame while one rises. Always
## shown and to everyone, as the pillar is: it is what the Candlewake build toward and what everyone else goes to break. Its tooltip is WaxRules'
## words. make() is the one seam for the 2D map's regions and the 3D board's plates. null where there is none.

const FONT_SIZE := 18  # DeadChip's
const WAX := Color("#EBD9B4")

var left := 0
var label: Label


static func make(state: GameState, province_id: String, viewer: String, open: Callable = Callable()) -> PillarChip:
	var p := state.find_province(province_id) if state != null else null
	if p == null or p.pillar.is_empty() or not WaxRules.on(state):
		return null
	var chip := PillarChip.new()
	chip._setup(state, p, viewer, open)
	return chip


func _setup(state: GameState, p: Province, viewer: String, open: Callable) -> void:
	name = "PillarChip"
	left = int(p.pillar.left)
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color(UiPalette.KEYLINE_INK, 0.78)
	style.border_color = DeadChip.KEPT
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 4
	style.content_margin_right = 5
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var mark := _Pillar.new()
	mark.rising = left > 0
	mark.custom_minimum_size = Vector2(14, 22)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mark)
	label = Label.new()
	label.name = "PillarLabel"
	label.text = "Pillar in %d" % left if left > 0 else "Pillar"
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
	row.add_child(label)
	tooltip_text = TooltipText.plain("A pillar of wax", WaxRules.pillar_text(state, p, viewer))
	CodexLink.attach(self, WaxRules.CODEX, open if open.is_valid() else func(_k): pass)


## A thick candle with its flame; while it rises, half as tall and unlit.
class _Pillar extends Control:
	var rising := false

	func _draw() -> void:
		var top := 13.0 if rising else 8.0
		draw_colored_polygon(PackedVector2Array([Vector2(3, top), Vector2(11, top), Vector2(11, 18), Vector2(13, 21), Vector2(1, 21), Vector2(3, 18)]), WAX)
		draw_line(Vector2(7, top), Vector2(7, top - 2.5), FactionSkin.ink_here(self, UiPalette.TEXT_PRIMARY), 1.5, true)
		if not rising:
			draw_colored_polygon(PackedVector2Array([Vector2(7, 0), Vector2(9.5, 3.5), Vector2(7, 7), Vector2(4.5, 3.5)]), DeadChip.KEPT)
