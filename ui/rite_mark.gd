class_name RiteMark
extends Control
## 12-23 (RiteRules, docs/cloud-run-1223-ending.md): a Noonmark a ruler can ascend at, a sun on the horizon, and over a running rite the turns
## left. make() is the one seam: the 2D map's regions and the 3D board's plates both add it. null anywhere else, and in every game with
## another ending. Everything it shows is public.

var left := 0
var mine := false
var asleep := false
var done := false  # the game ended on this one: the count stands at 0


static func make(state: GameState, pid: String, viewer: String, open: Callable = Callable()) -> RiteMark:
	if state == null or not RiteRules.is_site(state, pid):
		return null
	var mark := RiteMark.new()
	mark.name = "RiteMark"
	var c := {}
	for fid in RiteRules.running(state):
		if String(RiteRules.rite_of(state, fid).province) == pid:
			c = RiteRules.countdown(state, viewer, fid)
	mark.left = int(c.get("left", 0))
	mark.mine = bool(c.get("mine", false))
	mark.done = not RiteRules.winner(state).is_empty() and String(RiteRules.rite_of(state, RiteRules.winner(state)).get("province", "")) == pid
	mark.asleep = RiteRules.wakes_on(state) > 0
	mark.custom_minimum_size = Vector2(46, 26) if mark.left > 0 or mark.done else Vector2(20, 15)
	mark.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	mark.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	mark.mouse_filter = Control.MOUSE_FILTER_PASS
	mark.tooltip_text = TooltipText.plain("Noonmark" if c.is_empty() else String(c.title), RiteRules.rule_text(state) if c.is_empty() else String(c.text))
	CodexLink.attach(mark, RiteRules.CODEX, open)
	return mark


func _draw() -> void:
	var c := Vector2(11, size.y * 0.5 + 3)
	var gilt := UiPalette.GILT.darkened(0.4) if asleep else UiPalette.GILT
	if left > 0 or done:
		var box := StyleBoxFlat.new()
		box.bg_color = UiPalette.KEYLINE_INK
		box.border_color = UiPalette.GILT if mine or done else UiPalette.NEGATIVE
		box.set_border_width_all(2)
		box.set_corner_radius_all(6)
		draw_style_box(box, Rect2(Vector2.ZERO, size))
		c = Vector2(14, size.y * 0.5 + 4)
	for i in 5:
		var d := Vector2.LEFT.rotated(PI * i / 4.0)
		draw_line(c + d * 6.0, c + d * 9.5, UiPalette.KEYLINE_INK, 3.2, true)
		draw_line(c + d * 6.0, c + d * 9.0, gilt, 1.7, true)
	var half := PackedVector2Array()
	for i in 13:
		half.append(c + Vector2.LEFT.rotated(PI * i / 12.0) * 5.0)
	draw_colored_polygon(half, gilt)
	draw_line(c + Vector2(-10, 1), c + Vector2(10, 1), UiPalette.KEYLINE_INK, 3.4)
	draw_line(c + Vector2(-9, 1), c + Vector2(9, 1), gilt, 1.6)
	if left > 0 or done:
		var font := get_theme_default_font()
		draw_string(font, Vector2(27, size.y * 0.5 + 7), str(left), HORIZONTAL_ALIGNMENT_LEFT, -1, 19, UiPalette.TEXT_PRIMARY)
