class_name WatchMarkers
extends Control
## The Watch markers (owner-approved polish, 2026-12-10; newcomer round 2: "Battles were text only for me; I saw no fight", the battle
## playback's Watch was behind the report): every battle of the turn the reader saw gets a large "Watch" marker on the map where it was
## fought. Its hover says who fought, who won and the losses (BattleOfTheTurn.marker_text); a click plays that battle back
## (watch_requested). The battle of the turn's marker is the larger one. The markers come once the turn's playback on the board has
## ended (the game screen hides them while it plays, so they give nothing away, the last turn's ending least of all) and stay until the
## next turn starts.
##
## This layer sits in the Table under every plaque and card and ignores the mouse; only the markers take it (TableHud's piece source).
## It follows the camera: each frame it projects the province's centre through the 3D board (Board3D.project), or reads the 2D region's
## place, and stands each marker just under it, stepping down past the board's plates where it can (place_under). The Chronicle's
## numbered discs keep clear of the markers (ChronicleMarkers.taken_rects).
##
##   set_battles([{"event", "province", "title", "tooltip", "chosen", "why"}])   what to show ([] clears it); "why": "" or why it can't play
##   buttons() -> Array[Button]                                                   the markers on the map now (the Table's pieces)
##   marker(province_id) -> Button                                                for tests

signal watch_requested(event: Dictionary)
## A right-click on a marker (CodexLink): the battle of the turn's codex page.
signal codex_requested(key: String)

const OFFSCREEN := Vector2(-99999, -99999)
## How far under the province's point the marker stands (the Chronicle's numbered discs stand above it).
const DROP := 14.0
## How many times a marker steps down past a plate before it looks round for a clear spot.
const STEPS := 3
## How far round its first spot a marker looks for a clear one, in its half-widths and its heights.
const REACH := 3

var map: MapScreen = null
var _wanted: Array = []
var _buttons := {}  # province id -> Button


func _init() -> void:
	name = "WatchMarkers"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	visible = false
	set_process(false)


func set_battles(list: Array) -> void:
	var sig := list.map(func(m): return "%s|%s|%s|%s" % [m.province, m.title, m.chosen, m.get("why", "")])
	var had := _wanted.map(func(m): return "%s|%s|%s|%s" % [m.province, m.title, m.chosen, m.get("why", "")])
	if sig == had:
		return
	_wanted = list.duplicate()
	for pid in _buttons.keys():
		var gone: Node = _buttons[pid]
		remove_child(gone)
		gone.queue_free()
	_buttons.clear()
	for m in list:
		var pid := String(m.province)
		if _buttons.has(pid):
			continue  # two battles at one province (a border and a province battle): the first, the chosen one first
		var b := _make(m)
		add_child(b)
		_buttons[pid] = b
	visible = not _buttons.is_empty()
	set_process(visible)
	_place()


func _make(m: Dictionary) -> Button:
	var chosen := bool(m.get("chosen", false))
	var b := Button.new()
	b.name = "Watch_%s" % String(m.province).validate_node_name()
	b.text = "Watch"
	b.icon = UiIcons.icon("battle", 24 if chosen else 20)
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_filter = Control.MOUSE_FILTER_STOP
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.add_theme_font_size_override("font_size", 20 if chosen else 17)
	for c in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color"]:
		b.add_theme_color_override(c, UiPalette.KEYLINE_INK)
	for c in ["icon_normal_color", "icon_hover_color", "icon_pressed_color", "icon_focus_color"]:
		b.add_theme_color_override(c, UiPalette.KEYLINE_INK)
	b.add_theme_color_override("font_disabled_color", UiPalette.TEXT_SECONDARY)
	for st in ["normal", "hover", "pressed", "focus", "disabled"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": UiPalette.GILT, "hover": UiPalette.GILT.lightened(0.2), "pressed": UiPalette.GILT.darkened(0.15),
			"focus": UiPalette.GILT, "disabled": UiPalette.PANEL_RAISED}[st]
		sb.border_color = UiPalette.TEXT_PRIMARY if chosen else UiPalette.KEYLINE_INK
		sb.set_border_width_all(3 if chosen else 2)
		sb.set_corner_radius_all(16)
		sb.content_margin_left = 12
		sb.content_margin_right = 14
		sb.content_margin_top = 4
		sb.content_margin_bottom = 4
		sb.shadow_color = Color(0, 0, 0, 0.45)
		sb.shadow_size = 4
		b.add_theme_stylebox_override(st, sb)
	var why := String(m.get("why", ""))
	b.disabled = not why.is_empty()
	b.tooltip_text = TooltipText.plain(String(m.title), String(m.tooltip) if why.is_empty() else "%s\n\n%s" % [String(m.tooltip), why])
	CodexLink.attach(b, BattleOfTheTurn.CODEX, codex_requested.emit)  # the hover names the codex page; a right-click opens it
	b.set_meta("event", m.event)
	b.set_meta("chosen", chosen)
	var e: Dictionary = (m.event as Dictionary).duplicate(true)
	var place := String(m.province)
	b.pressed.connect(func():
		if map != null and map.move_armed():  # players, round 3 (Candlewake, t4): marching there, a click opened the battle instead
			map.select_province(place)
		else:
			watch_requested.emit(e.duplicate(true)))
	b.size = b.get_combined_minimum_size()
	return b


func marker(province_id: String) -> Button:
	return _buttons.get(province_id, null)


## The markers on the map now: the Table's pieces (TableHud.register_piece_source), each taking the mouse where it draws.
func buttons() -> Array:
	return _buttons.values().filter(func(b): return is_instance_valid(b) and not (b as Node).is_queued_for_deletion())


func battles() -> Array:
	return _wanted.duplicate()


func _process(_delta: float) -> void:
	_place()


func _place() -> void:
	var taken := _taken_rects()
	var board = map.board if map != null else null
	var playing: bool = board != null and is_instance_valid(board) and board.has_method("is_playing") and board.is_playing()  # a replay of the turn
	var plates := _plate_rects()
	for pid in _buttons:
		var b: Button = _buttons[pid]
		var p := point_of(String(pid))
		if p.x < -99990.0 or playing:
			b.visible = false
			continue
		b.size = b.get_combined_minimum_size()
		var r := place_under(Rect2(p + Vector2(-b.size.x * 0.5, DROP), b.size), taken, plates)
		## newcomer round 14 (ticket 17, t20): a marker never stands on an army plate (a click there is the army's); with no spot clear
		## of them near its province it doesn't show (the turn report's Watch plays the battle)
		b.visible = not plates.any(func(o: Rect2): return o.intersects(r))
		b.position = r.position.round()
		taken.append(r)


## Where a marker stands, from `r` (just under its province's point): it steps down past the board's plates it meets (`taken`), a few
## times at most, so it stays by its province. Newcomer round 14 (ticket 17, t20): when that didn't clear them it went back to where it
## started, on the army plates there, and a click on the player's plate played the battle back. It now takes the nearest spot round `r`
## (a third step down stood under the next province's name: Midfold's marker under Ashgate's)
## (REACH half-widths and heights, below before above) clear of `taken`; else the nearest clear of `plates` (the army plates and "+N"
## chips, which it gives way to first); else `r`.
static func place_under(r: Rect2, taken: Array, plates: Array = []) -> Rect2:
	var at := r
	for k in STEPS:
		var bottom := -INF
		for o: Rect2 in taken:
			if o.intersects(at):
				bottom = maxf(bottom, o.end.y)
		if bottom == -INF:
			return at
		at.position.y = bottom + 2.0
	var dx := r.size.x * 0.5 + 4.0
	var dy := r.size.y + 2.0
	var tries: Array = []
	for i in range(-REACH, REACH + 1):
		for j in range(-REACH, REACH + 1):
			var off := Vector2(i * dx, j * dy)
			tries.append([off.length() + (dy * 0.5 if j < 0 else 0.0), r.position + off])
	tries.sort_custom(func(a, b): return float(a[0]) < float(b[0]))
	for want in [taken + plates, plates]:
		for t in tries:
			var spot := Rect2(t[1], r.size)
			if not (want as Array).any(func(o: Rect2): return o.intersects(spot)):
				return spot
	return r


## The 3D board's army plates and "+N" chips, in this layer's pixels: a marker never stands on one.
func _plate_rects() -> Array:
	var out := []
	if map == null or not is_inside_tree():
		return out
	var board = map.board
	if board != null and is_instance_valid(board) and board.get("overlay") != null and board.overlay.has_method("army_plate_rects"):
		var shift: Vector2 = (board.overlay as Control).get_global_rect().position - get_global_rect().position
		for r: Rect2 in board.overlay.army_plate_rects():
			out.append(Rect2(r.position + shift, r.size))
	return out


## The 3D board's plates and order marks, in this layer's pixels, to stand clear of.
func _taken_rects() -> Array:
	var out := []
	if map == null or not is_inside_tree():
		return out
	var board = map.board
	if board != null and is_instance_valid(board) and board.get("overlay") != null and board.overlay.has_method("taken_rects"):
		var origin := get_global_rect().position
		var shift: Vector2 = (board.overlay as Control).get_global_rect().position - origin
		for r: Rect2 in board.overlay.taken_rects():
			out.append(Rect2(r.position + shift, r.size))
	return out


## Where a province's marker belongs, in this layer's pixels: its centre on the 3D board, its region's middle on the 2D map.
func point_of(province_id: String) -> Vector2:
	if map == null or not is_inside_tree():
		return OFFSCREEN
	var origin := get_global_rect().position
	var board = map.board
	if board != null and is_instance_valid(board) and board.get("prepared") == true and board.get("wv") != null:
		var terrain = board.wv.terrain
		var i: int = terrain.index_of(province_id)
		if i < 0:
			return OFFSCREEN
		var s: Vector2 = board.project(terrain.centres[i], 6.0)
		if s.x < -99990.0:
			return OFFSCREEN
		return s + board.get_global_rect().position - origin
	var region: Control = map.regions.get(province_id, null)
	if region == null or not region.is_inside_tree() or not map.map_canvas.is_visible_in_tree():
		return OFFSCREEN
	return region.get_global_transform() * (region.size * 0.5) - origin
