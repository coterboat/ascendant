class_name ChronicleMarkers
extends Control
## UX-6 (design/UX_WAR_TABLE.md §5.2, "Markers"): each card on view in the open Chronicle puts a numbered marker at its province on the
## board, the same number as the card. They go when the card is dismissed or the column closes. This layer sits in the Table under every
## plaque and card, and ignores the mouse (the board keeps its picking). It follows the camera: each frame it projects the province's centre
## through the 3D board (Board3D.project), or reads the 2D region's place, so a marker stays on its province as the board is panned and zoomed.
## The markers show nothing but a number and a province the viewer's own report named.
## UI-CLUTTER (#238): a province's markers stand side by side (they fanned 15 px apart at 24 px wide, "1 4 8" unreadable), lift clear
## of the board's plates (the 3D overlay's taken_rects, the 2D names), and each says what it is: hover names its card and the others
## at that province, and a click opens its card in the Chronicle (marker_pressed). Only the discs take the mouse; the layer does not.
## #278: the 3D board's playback bar, its caption and its close-up chip hang in the Table but draw with the board, under this layer, so
## a marker on a province under them covered their words. Now the markers of a province under them hide while they show, as if drawn
## under them, and a marker that would only touch them goes below them (top_rects, row_at).
## Newcomer round 5 (1 to 19 gilt discs over Stonegate and Westwatch on turns 18-22, lifted over each other into a column): a province with
## FOLD or more cards shows one group, as the board's army plates do (BoardOverlay.STACK_FOLD): the first card's disc and a "+N" chip. The
## chip's hover lists every card there by number; a click on it opens the next of them in the Chronicle (and goes round them all).
##
##   set_markers([{"number", "province", "id", "headline"}])   what to show now ([] clears it)
##   pulse(id)                                     swell one marker (its card's place chip was pressed)
##   marker(id) -> NumberBadge                     for tests
##   point_of(province_id) -> Vector2              where a province is, in this layer's pixels (Vector2(-99999, -99999) when off screen or unknown)
##   row_at(row, taken, tops) -> Rect2             where a row of markers stands, clear of the board's text and the pieces at its top
##                                                 (an empty Rect2: it hides under one of those pieces)

const OFFSCREEN := Vector2(-99999, -99999)
## The gap between the markers that stand side by side on one province.
const GAP := 3.0
## How many times a province's markers lift to clear a plate under them before they stay put (the map framed small at 125% with the
## Chronicle open packs the plates: three was not enough there).
const LIFTS := 8
## From this many cards on one province, its markers fold into the first card's disc and a "+N" chip (the board's army plates fold at the same
## count).
const FOLD := 3

## A marker was clicked: its card's id (ChronicleHud opens the column at it).
signal marker_pressed(id: String)

var map: MapScreen = null
var _markers := {}  # id -> NumberBadge
var _wanted: Array = []
var _chips := {}  # province id -> MoreChip, for a province with FOLD or more cards
var _chip_next := {}  # province id -> how many times its chip was clicked (it goes round the folded cards)


## A province's "+N": a gilt pill the size of a disc's height, "+N" in it, for the cards folded behind its first disc.
class MoreChip extends Control:
	var count := 0

	func _init(n: int) -> void:
		set_count(n)
		mouse_filter = Control.MOUSE_FILTER_STOP
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND

	func set_count(n: int) -> void:
		count = n
		var font := UiFonts.number()
		var w := font.get_string_size(text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15).x
		custom_minimum_size = Vector2(maxf(NumberBadge.SIZE, ceilf(w) + 12.0), NumberBadge.SIZE)
		size = custom_minimum_size
		queue_redraw()

	func text() -> String:
		return "+%d" % count

	func _draw() -> void:
		var r := Rect2(Vector2(1, 1), size - Vector2(2, 2))
		var sb := StyleBoxFlat.new()
		sb.bg_color = UiPalette.GILT
		sb.border_color = UiPalette.KEYLINE_INK
		sb.set_border_width_all(2)
		sb.set_corner_radius_all(int(r.size.y * 0.5))
		draw_style_box(sb, r)
		var font := UiFonts.number()
		var w := font.get_string_size(text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15)
		draw_string(font, Vector2((size.x - w.x) * 0.5, size.y * 0.5 + 15 * 0.36), text(), HORIZONTAL_ALIGNMENT_LEFT, -1, 15, UiPalette.KEYLINE_INK)


func _init() -> void:
	name = "ChronicleMarkers"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	set_process(false)


func set_markers(list: Array) -> void:
	_wanted = list.duplicate()
	var keep := {}
	for m in list:
		keep[String(m.id)] = true
	for id in _markers.keys():
		if not keep.has(id):
			var gone: Node = _markers[id]
			remove_child(gone)  # out of the tree at once, so a new marker of the same id takes its name
			gone.queue_free()
			_markers.erase(id)
	for m in list:
		var id := String(m.id)
		if not _markers.has(id):
			var b := NumberBadge.new(int(m.number), 24.0)
			b.name = "Marker_%s" % id.validate_node_name()
			b.mouse_filter = Control.MOUSE_FILTER_STOP  # the disc takes the mouse: its hover names the card, a click opens it
			b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
			b.gui_input.connect(func(e: InputEvent):
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
					b.accept_event()
					marker_pressed.emit(id))
			add_child(b)
			_markers[id] = b
		(_markers[id] as NumberBadge).set_number(int(m.number))
	for m in list:
		(_markers[String(m.id)] as Control).tooltip_text = tooltip_for(String(m.id))
	# a province with FOLD or more cards: its "+N" chip
	var by_place := _by_province()
	for pid in _chips.keys():
		if not by_place.has(pid) or (by_place[pid] as Array).size() < FOLD:
			var gone: Node = _chips[pid]
			remove_child(gone)
			gone.queue_free()
			_chips.erase(pid)
			_chip_next.erase(pid)
	for pid in by_place:
		var entries: Array = by_place[pid]
		if entries.size() < FOLD:
			continue
		if not _chips.has(pid):
			var c := MoreChip.new(entries.size() - 1)
			c.name = "More_%s" % String(pid).validate_node_name()
			var place := String(pid)
			c.gui_input.connect(func(e: InputEvent):
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
					c.accept_event()
					var id := chip_opens(place)
					if not id.is_empty():
						_chip_next[place] = int(_chip_next.get(place, 0)) + 1
						marker_pressed.emit(id))
			add_child(c)
			_chips[pid] = c
		(_chips[pid] as MoreChip).set_count(entries.size() - 1)
		(_chips[pid] as Control).tooltip_text = chip_tooltip(String(pid))
	set_process(not _wanted.is_empty())
	visible = not _wanted.is_empty()
	_place()


func marker(id: String) -> NumberBadge:
	return _markers.get(id, null)


func marker_ids() -> Array:
	return _markers.keys()


## The "+N" chip of `province_id` (null while it has fewer than FOLD cards), for tests.
func chip(province_id: String) -> MoreChip:
	return _chips.get(province_id, null)


## The marker discs and "+N" chips on the board now: the Table's pieces (TableHud.register_piece_source), each taking the mouse where it draws.
func discs() -> Array:
	return (_markers.values() + _chips.values()).filter(func(b): return is_instance_valid(b) and not (b as Node).is_queued_for_deletion())


## Swells a card's marker; a card folded behind its province's first disc swells that province's "+N" chip.
func pulse(id: String) -> void:
	var b: NumberBadge = _markers.get(id, null)
	if b == null:
		return
	if b.visible or not is_inside_tree():
		b.pulse()
		return
	for m in _wanted:
		if String(m.id) == id and _chips.has(String(m.province)):
			var c: Control = _chips[String(m.province)]
			c.pivot_offset = c.size * 0.5
			var t := create_tween()
			t.tween_property(c, "scale", Vector2(1.5, 1.5), 0.16).set_trans(Tween.TRANS_SINE)
			t.tween_property(c, "scale", Vector2.ONE, 0.45).set_trans(Tween.TRANS_BOUNCE)
			return


## The wanted markers by province, each list in card order.
func _by_province() -> Dictionary:
	var groups := {}
	for m in _wanted:
		var pid := String(m.province)
		if not groups.has(pid):
			groups[pid] = []
		(groups[pid] as Array).append(m)
	return groups


## The card a click on `province_id`'s "+N" chip opens now: the folded cards (all but the first) in turn, round and round.
func chip_opens(province_id: String) -> String:
	var entries: Array = _by_province().get(province_id, [])
	if entries.size() < FOLD:
		return ""
	var folded := entries.slice(1)
	return String(folded[int(_chip_next.get(province_id, 0)) % folded.size()].id)


## The "+N" chip's hover: every card at the province, by number, and what a click does.
func chip_tooltip(province_id: String) -> String:
	var entries: Array = _by_province().get(province_id, [])
	var p: Province = map.state.find_province(province_id) if map != null and map.state != null else null
	var lines := []
	for m in entries:
		lines.append("%d. %s" % [int(m.number), String(m.get("headline", ""))])
	return TooltipText.plain("%d more cards here" % (entries.size() - 1), "The Chronicle has %d cards at %s, by their numbers:\n%s\n\nClick to open the next of them in the Chronicle (each click goes on to the next)." % [
		entries.size(), p.name if p != null else province_id, "\n".join(lines)])


func _process(_delta: float) -> void:
	# 12-24: a loaded game showed the numbers alone on the blank sea while the board still said "Raising the land..."
	modulate.a = 0.0 if map != null and map.board != null and map.board.has_method("land_shown") and not map.board.land_shown() else 1.0
	_place()


## What a marker's hover says: its card, and every card on view at the same province, by number.
func tooltip_for(id: String) -> String:
	var mine := {}
	for m in _wanted:
		if String(m.id) == id:
			mine = m
	if mine.is_empty():
		return ""
	var place := String(mine.province)
	var p: Province = map.state.find_province(place) if map != null and map.state != null else null
	var lines := []
	for m in _wanted:
		if String(m.province) == place:
			lines.append("%d. %s" % [int(m.number), String(m.get("headline", ""))])
	return TooltipText.plain("Chronicle card %d" % int(mine.number), "%s\n\nThe Chronicle's cards at %s, by their numbers:\n%s\n\nClick to open this card in the Chronicle." % [
		String(mine.get("headline", "")), p.name if p != null else place, "\n".join(lines)])


## Each province's markers in a row on its point, in the order the cards are listed, clear of the board's text and of the pieces at
## the board's top (row_at).
func _place() -> void:
	var groups := _by_province()  # province -> its markers' entries, in card order
	var taken := taken_rects()
	var tops := top_rects()
	for pid in groups:
		var entries: Array = groups[pid]
		var p := point_of(String(pid))
		var shown := p.x > -99990.0
		var folds := _chips.has(pid)
		var row_items := []  # what stands in the row: every disc, or the first disc and the "+N" chip
		for i in entries.size():
			var b: NumberBadge = _markers.get(String(entries[i].id), null)
			if b == null:
				continue
			b.visible = shown and (not folds or row_items.is_empty())
			if b.visible:
				row_items.append(b)
		if folds:
			(_chips[pid] as Control).visible = shown and not row_items.is_empty()
			if (_chips[pid] as Control).visible:
				row_items.append(_chips[pid])
		if not shown or row_items.is_empty():
			continue
		var h: float = (row_items[0] as Control).size.y
		var total := 0.0
		for c in row_items:
			total += (c as Control).size.x
		total += (row_items.size() - 1) * GAP
		var row := row_at(Rect2(p - Vector2(total * 0.5, h * 0.5), Vector2(total, h)), taken, tops)
		if not row.has_area():  # under the playback bar, its caption or the close-up chip, with its province
			for c in row_items:
				(c as Control).visible = false
			continue
		var x := 0.0
		for c in row_items:
			(c as Control).position = (row.position + Vector2(x, 0.0)).round()
			x += (c as Control).size.x + GAP
		taken.append(row)


## Where a row of markers stands, from where it starts on its province, or an empty Rect2 when it hides. It lifts over the board's
## text that it meets (`taken`: the plates, the order marks, the rows placed before it), up to LIFTS times (#238).
## The pieces at the board's top (`tops`, top_rects) are never lifted over (#278): above them is the Table's top row, which this layer
## draws under. A row whose middle is under one of them hides, as if drawn under it with its province. A row that would only meet one
## goes down instead, from where it started, past everything it meets.
static func row_at(row: Rect2, taken: Array, tops: Array) -> Rect2:
	for o: Rect2 in tops:
		if o.has_point(row.get_center()):
			return Rect2()
	var up := row
	for k in LIFTS:
		var top := INF
		for o: Rect2 in taken:
			if o.intersects(up):
				top = minf(top, o.position.y)
		if top == INF:
			break
		up.position.y = top - up.size.y - 2.0
	if not _meets(up, tops):
		return up
	var down := row
	var clear: Array = tops + taken
	for k in LIFTS:
		var bottom := -INF
		for o: Rect2 in clear:
			if o.intersects(down):
				bottom = maxf(bottom, o.end.y)
		if bottom == -INF:
			break
		down.position.y = bottom + 2.0
	return down


static func _meets(r: Rect2, list: Array) -> bool:
	for o: Rect2 in list:
		if o.intersects(r):
			return true
	return false


## The board's own text this layer keeps clear of, in its pixels: the 3D board's plates and order marks (BoardOverlay.taken_rects),
## or the 2D map's province names.
func taken_rects() -> Array:
	var out := []
	if map == null or not is_inside_tree():
		return out
	var origin := get_global_rect().position
	## the battle of the turn's Watch markers (WatchMarkers, a sibling layer): the discs keep clear of them too
	var watch: Node = get_parent().get_node_or_null("WatchMarkers") if get_parent() != null else null
	if watch != null and watch.has_method("buttons") and (watch as CanvasItem).visible:
		for wb: Control in watch.buttons():
			if wb.visible:
				out.append(Rect2(wb.get_global_rect().position - origin, wb.size))
	var board = map.board
	if board != null and is_instance_valid(board) and board.get("overlay") != null and board.overlay.has_method("taken_rects"):
		var shift: Vector2 = (board.overlay as Control).get_global_rect().position - origin
		for r: Rect2 in board.overlay.taken_rects():
			out.append(Rect2(r.position + shift, r.size))
		return out
	if map.map_canvas == null or not map.map_canvas.is_visible_in_tree():
		return out
	for id in map.regions:
		var label: Control = (map.regions[id] as ProvinceRegion).name_label
		if label != null and label.is_visible_in_tree():
			var r: Rect2 = label.get_global_transform() * Rect2(Vector2.ZERO, label.size)
			out.append(Rect2(r.position - origin, r.size))
	return out


## The pieces at the 3D board's top that this layer keeps clear of, in its pixels (#278): the playback bar, its caption and the
## close-up chip, while they show. The Table places them (MapScreen._hang_board_pieces), but they draw with the board, under this layer.
func top_rects() -> Array:
	var out := []
	if map == null or not is_inside_tree():
		return out
	var board = map.board
	if board == null or not is_instance_valid(board) or board.get("overlay") == null or not board.overlay.has_method("play_bar"):
		return out
	var origin := get_global_rect().position
	for piece in [board.overlay.play_bar(), board.overlay.caption_panel(), board.overlay.closeup_chip()]:
		if piece is Control and (piece as Control).is_visible_in_tree():
			var r := (piece as Control).get_global_rect()
			out.append(Rect2(r.position - origin, r.size))
	return out


## Where a province's marker belongs, in this layer's pixels: above its centre on the 3D board, over its region on the 2D map.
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
		var s: Vector2 = board.project(terrain.centres[i], 12.0)
		if s.x < -99990.0:
			return OFFSCREEN
		return s + Vector2(0, -26) + board.get_global_rect().position - origin  # above the province's stage, clear of its figures
	var region: Control = map.regions.get(province_id, null)
	if region == null or not region.is_inside_tree() or not map.map_canvas.is_visible_in_tree():
		return OFFSCREEN
	return region.get_global_transform() * Vector2(region.size.x * 0.5, region.size.y * 0.02) - origin  # on the region's top rim, clear of its name
