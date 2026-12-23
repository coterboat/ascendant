class_name DeadChip
extends PanelContainer
## 12-22 (docs/cloud-run-1222-harvest.md): the dead that lie in a province, on its plate: crows over the field and how many ("12 dead"),
## with one pip for every turn they still lie there, or a lilac edge and no pips where the Candlewake's own Wake keeps them. It is a mark
## that warns, so it is always on, whatever is hovered. Its tooltip says who can raise them, how many a turn, and who can bury them, in
## DeadRules' words. make() is the one seam: the 2D map's regions and the 3D board's plates both add it, so they cannot disagree. null
## where none lie, and in every game whose rules leave none on the land. The dead are public, so it shows nothing private.

const FONT_SIZE := 18  # read from the whole map
const KEPT := Color("#B79BE0")  # the lilac of a Candlewake wick (design/CANDLEWAKE.md §10)

var province_id := ""
var count := 0
var turns_left := 0  # 0 where they keep
var label: Label


static func make(state: GameState, province_id_: String, viewer: String, open: Callable = Callable()) -> DeadChip:
	if state == null or DeadRules.count_at(state, province_id_) <= 0:
		return null
	var chip := DeadChip.new()
	chip._setup(state, province_id_, viewer, open)
	return chip


func _setup(state: GameState, pid: String, viewer: String, open: Callable) -> void:
	province_id = pid
	name = "DeadChip"
	count = DeadRules.count_at(state, pid)
	turns_left = DeadRules.turns_left(state, pid)
	mouse_filter = Control.MOUSE_FILTER_PASS
	size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color(UiPalette.KEYLINE_INK, 0.78)
	style.border_color = KEPT if turns_left == 0 else UiPalette.TEXT_SECONDARY
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 4
	style.content_margin_right = 5
	style.content_margin_top = 1
	style.content_margin_bottom = 1
	add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.name = "Row"
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(row)
	var crows := _Crows.new()
	crows.custom_minimum_size = Vector2(24, 17)
	crows.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	crows.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(crows)
	label = Label.new()
	label.name = "CountLabel"
	label.text = "%d dead" % count
	label.mouse_filter = Control.MOUSE_FILTER_IGNORE
	label.add_theme_font_size_override("font_size", FONT_SIZE)
	label.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
	row.add_child(label)
	if turns_left > 0:
		var pips := _Pips.new()
		pips.name = "Pips"
		pips.n = turns_left
		pips.custom_minimum_size = Vector2(5 * turns_left, 12)
		pips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		pips.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(pips)
	tooltip_text = TooltipText.plain("The unburied", DeadRules.province_text(state, pid, viewer))
	CodexLink.attach(self, DeadRules.CODEX, open if open.is_valid() else func(_k): pass)


## The mark of what happened to the dead last turn: "4 rose" by a lilac flame, or "9 buried" by a grave mound. `item` is DeadRules.news' entry.
static func make_news(item: Dictionary, open: Callable = Callable()) -> PanelContainer:
	var rose := item.has("rose")
	var n := int(item.get("rose", item.get("buried", 0)))
	var chip := PanelContainer.new()
	chip.name = "DeadNews"
	chip.mouse_filter = Control.MOUSE_FILTER_PASS
	chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var style := StyleBoxFlat.new()
	style.bg_color = Color(UiPalette.KEYLINE_INK, 0.78)
	style.border_color = KEPT if rose else UiPalette.TEXT_SECONDARY
	style.set_border_width_all(1)
	style.set_corner_radius_all(5)
	style.content_margin_left = 4
	style.content_margin_right = 5
	chip.add_theme_stylebox_override("panel", style)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	chip.add_child(row)
	var mark := _News.new()
	mark.rose = rose
	mark.custom_minimum_size = Vector2(16, 20)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(mark)
	var words := Label.new()
	words.name = "NewsLabel"
	words.text = "%d %s" % [n, "rose" if rose else "buried"]
	words.mouse_filter = Control.MOUSE_FILTER_IGNORE
	words.add_theme_font_size_override("font_size", FONT_SIZE)
	words.add_theme_color_override("font_color", KEPT.lightened(0.35) if rose else UiPalette.TEXT_SECONDARY)
	row.add_child(words)
	chip.tooltip_text = TooltipText.plain("Last turn", "%d of the dead rose here and joined the Candlewake." % n if rose \
		else "The %d dead who lay here were buried: an army stood here a turn without a battle." % n)
	CodexLink.attach(chip, DeadRules.CODEX, open if open.is_valid() else func(_k): pass)
	return chip


## A candle's flame over its wick (a raise), or a mound of earth with a marker (a burial).
class _News extends Control:
	var rose := true

	func _draw() -> void:
		if rose:
			draw_line(Vector2(8, 19), Vector2(8, 13), FactionSkin.ink_here(self, UiPalette.TEXT_PRIMARY), 2.0, true)
			draw_colored_polygon(PackedVector2Array([Vector2(8, 0), Vector2(12, 6), Vector2(12.5, 10), Vector2(8, 14), Vector2(3.5, 10), Vector2(4, 6)]), KEPT)
			draw_circle(Vector2(8, 10), 2.0, FactionSkin.ink_here(self, Color.WHITE))
		else:
			draw_line(Vector2(8, 12), Vector2(8, 1), FactionSkin.ink_here(self, UiPalette.TEXT_SECONDARY), 2.0, true)
			draw_line(Vector2(4.5, 4.5), Vector2(11.5, 4.5), FactionSkin.ink_here(self, UiPalette.TEXT_SECONDARY), 2.0, true)
			draw_colored_polygon(PackedVector2Array([Vector2(0, 19), Vector2(2.5, 14), Vector2(6, 11.5), Vector2(10, 11.5), Vector2(13.5, 14), Vector2(16, 19)]), Color("#8A7355"))


## Three crows on the wing.
class _Crows extends Control:
	func _draw() -> void:
		for c in [[Vector2(5, 9), 4.5], [Vector2(12, 5), 5.5], [Vector2(16, 11), 3.5]]:
			var at: Vector2 = c[0] * 1.2
			var w: float = c[1] * 1.2
			draw_polyline(PackedVector2Array([at + Vector2(-w, -w * 0.55), at + Vector2(-w * 0.45, -w * 0.75), at, at + Vector2(w * 0.45, -w * 0.75),
				at + Vector2(w, -w * 0.55)]), UiPalette.TEXT_PRIMARY, 1.6, true)


## One small upright stroke for each turn they still lie there.
class _Pips extends Control:
	var n := 0

	func _draw() -> void:
		for i in n:
			draw_line(Vector2(1.5 + 5 * i, 2), Vector2(1.5 + 5 * i, size.y - 2), FactionSkin.ink_here(self, UiPalette.GILT), 2.0)
