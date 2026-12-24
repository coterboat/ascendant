class_name ArmyPanel
extends PanelContainer
## Playtest note 1 (12-22): the Armies panel, a piece of the Table (TableLayout's "armies", top right of the board's safe area). One row
## for each of the viewer's armies (ArmyRoster.rows): a pip for its orders (a ring: none yet; a tick: it has them), its name and who
## leads it, where it stands, its fighters and rough strength, and its orders in words. A click on a row selects that army exactly as
## a click on its plate does (ArmyView.choose: the map goes there and the army's card opens with every order control it has). The
## selected army's row opens a line of its own: a button for each province it can march to (hover one for the march forecast, in the
## army's card) and a cross for each order it has. "Next without orders" steps through the armies that still need you.
## A second section, off until asked for, lists the rivals' armies this seat sees, in the words their plates use.
## It only draws what it is given and says what was pressed: ArmyView reads the game and gives the orders through the map screen.

signal army_chosen(army_id: String)
signal rival_chosen(army_id: String)
signal next_idle_pressed
signal march_chosen(army_id: String, province_id: String)
signal cancel_chosen(order_index: int)
signal merge_chosen(army_id: String, into_id: String)
signal split_chosen(army_id: String, unit_indices: Array)

## The commanders lane's agreed words (12-23) for a merge with an army that is still on the march this turn.
const MERGE_LATER := "next turn, once it is there"

## The split picker's state, kept across rebuilds of the list: {"army", "open", "counts" (kind id -> how many go)}.
var _split := {"army": "", "open": false, "counts": {}}
signal destination_hovered(army_id: String, province_id: String)
signal destination_left
signal rivals_toggled(on: bool)
signal close_pressed

const W := TableLayout.ARMIES_W
const PIP := 16.0
const TITLE := "Armies"

var rows: Array = []
var rivals: Array = []
var selected := ""
var show_rivals := false
var title_label: Label
var summary_label: Label
var next_button: Button
var rivals_check: CheckBox
var scroll: ScrollContainer
var list: VBoxContainer
var _seat := 0
var _rival_seats := {}
var _actions := {}


func _init() -> void:
	name = "ArmyPanel"
	mouse_filter = Control.MOUSE_FILTER_STOP  # a piece of the Table: it takes its own clicks and wheel
	visible = false
	add_theme_stylebox_override("panel", TableHud.plaque_style(10, 8))
	custom_minimum_size = Vector2(W, 0)
	var body := VBoxContainer.new()
	body.name = "Body"
	body.add_theme_constant_override("separation", 6)
	add_child(body)
	var head := HBoxContainer.new()
	head.name = "Head"
	head.add_theme_constant_override("separation", 6)
	body.add_child(head)
	title_label = _label("Title", TITLE, UiPalette.TYPE_NAME, UiPalette.GILT)
	title_label.add_theme_font_override("font", UiFonts.name())
	title_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	head.add_child(title_label)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	gap.mouse_filter = Control.MOUSE_FILTER_IGNORE
	head.add_child(gap)
	var close := Button.new()
	close.name = "Close"
	close.text = "×"
	close.focus_mode = Control.FOCUS_NONE
	close.tooltip_text = TooltipText.plain("Close", "Close the Armies panel (R or Esc).")
	close.pressed.connect(func(): close_pressed.emit())
	head.add_child(close)
	summary_label = _label("Summary", "", UiPalette.TYPE_SMALL, UiPalette.TEXT_SECONDARY)
	body.add_child(summary_label)
	next_button = Button.new()
	next_button.name = "NextIdle"
	next_button.text = "Next without orders (N)"
	next_button.focus_mode = Control.FOCUS_NONE
	next_button.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
	next_button.tooltip_text = TooltipText.plain("Next army without orders", "Selects your next army that has no orders this turn and brings the map to it: N, or Shift+N for the one before. It works with this panel closed too.")
	next_button.pressed.connect(func(): next_idle_pressed.emit())
	body.add_child(next_button)
	scroll = ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	body.add_child(scroll)
	list = VBoxContainer.new()
	list.name = "List"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 4)
	scroll.add_child(list)
	rivals_check = CheckBox.new()
	rivals_check.name = "Rivals"
	rivals_check.text = "Rival armies in sight"
	rivals_check.focus_mode = Control.FOCUS_NONE
	rivals_check.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
	rivals_check.tooltip_text = TooltipText.plain("Rival armies in sight", "Also list the other factions' armies you can see now or remember, in the words their plates on the map use. Nothing here that the map doesn't show you.")
	rivals_check.toggled.connect(func(on: bool):
		show_rivals = on
		rivals_toggled.emit(on))
	body.add_child(rivals_check)


## Shows the list. `p_rows` and `p_rivals` are ArmyRoster's; `seat` the viewer's seat index and `rival_seats` {faction id: seat index}
## (for the emblems); `actions` {"army": id, "marches": [{"id", "name", "note"}], "orders": [{"index", "text"}]} for the selected army
## of the viewer's ({} when it has none to offer).
func show_rows(p_rows: Array, p_rivals: Array, p_selected: String, seat: int, rival_seats: Dictionary = {}, actions: Dictionary = {}) -> void:
	rows = p_rows
	rivals = p_rivals
	selected = p_selected
	_seat = seat
	_rival_seats = rival_seats
	_actions = actions
	var keep := scroll.scroll_vertical
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	summary_label.text = ArmyRoster.summary(rows)
	next_button.disabled = ArmyRoster.idle_ids(rows).is_empty()
	for r in rows:
		list.add_child(_row(r))
		if String(r.id) == selected and String(actions.get("army", "")) == selected:
			list.add_child(_action_box(actions))
	rivals_check.set_pressed_no_signal(show_rivals)
	if show_rivals:
		list.add_child(_label("RivalsHead", "Rival armies in sight" if not rivals.is_empty() else "No rival army in sight", UiPalette.TYPE_SMALL, UiPalette.TEXT_SECONDARY))
		for r in rivals:
			list.add_child(_rival_row(r))
	scroll.set_deferred("scroll_vertical", keep)
	update_minimum_size()


## The tallest the panel may be (TableHud gives it the safe area's height): the list scrolls inside it.
var _fit_max := 0.0


func fit(max_height: float) -> void:
	_fit_max = max_height
	var chrome := 0.0
	for c in [title_label.get_parent(), summary_label, next_button, rivals_check]:
		chrome += (c as Control).get_combined_minimum_size().y + 6.0
	var style := get_theme_stylebox("panel")
	chrome += style.get_margin(SIDE_TOP) + style.get_margin(SIDE_BOTTOM)
	var want := list.get_combined_minimum_size().y
	scroll.custom_minimum_size.y = clampf(want, 0.0, maxf(max_height - chrome, 60.0))


## The height the whole list would take, unscrolled.
func desired_height() -> float:
	return get_combined_minimum_size().y - scroll.custom_minimum_size.y + list.get_combined_minimum_size().y


## The row button of army `id` (null when it is not listed): tests, and the pictures.
func row_of(id: String) -> Button:
	return list.get_node_or_null(NodePath("Row_%s/Hit" % id.validate_node_name())) as Button


func march_button(province_id: String) -> Button:
	return list.find_child("March_%s" % province_id.validate_node_name(), true, false) as Button


## Every line the panel shows (tests, the fog-leak check).
func text() -> String:
	var out := PackedStringArray([title_label.text, summary_label.text])
	for c in list.find_children("*", "Label", true, false):
		out.append((c as Label).text)
	for c in list.find_children("*", "Button", true, false):
		if not (c as Button).text.is_empty():
			out.append((c as Button).text)
		out.append((c as Button).tooltip_text)
	return "\n".join(out)


func _row(r: Dictionary) -> Control:
	var row := MarginContainer.new()  # the button fills it, the words lie over the button: the row is as tall as its words
	row.name = "Row_%s" % String(r.id).validate_node_name()
	var b := Button.new()
	b.name = "Hit"
	row.add_child(b)
	b.focus_mode = Control.FOCUS_NONE
	b.toggle_mode = true
	b.set_pressed_no_signal(String(r.id) == selected)
	b.clip_contents = true
	var words := "%s, %s. At %s: %s%s. %s%s." % [String(r.name), String(r.leader), String(r.province),
		TooltipText.count(int(r.fighters), "fighter"), ", rough strength %d" % int(r.strength) if int(r.strength) > 0 else "",  # a ruler alone read "rough strength 0" (players, round 5)
		"It has no orders this turn" if bool(r.idle) else "This turn: %s" % String(r.order_text),
		"" if String(r.note).is_empty() else " (%s)" % String(r.note)]
	b.tooltip_text = TooltipText.plain(String(r.name), words + " Click to select it: the map goes there and its card opens, as a click on its plate does.")
	var id := String(r.id)
	b.pressed.connect(func(): army_chosen.emit(id))
	var pad := MarginContainer.new()
	pad.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pad.set_meta(&"skin_over", b)  # 12-23: the words lie over the button, not in it: a faction look inks them for the button's face (FactionSkin)
	for side in ["left", "right"]:
		pad.add_theme_constant_override("margin_" + side, 8)
	for side in ["top", "bottom"]:
		pad.add_theme_constant_override("margin_" + side, 5)
	row.add_child(pad)
	var box := HBoxContainer.new()
	box.name = "Box"
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	box.add_theme_constant_override("separation", 8)
	pad.add_child(box)
	var pip := OrderPip.new()
	pip.idle = bool(r.idle)
	pip.custom_minimum_size = Vector2(PIP, PIP)
	pip.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(pip)
	var em := SeatEmblem.new(_seat, SeatEmblem.Look.TOKEN, 15.0)
	em.mouse_filter = Control.MOUSE_FILTER_IGNORE
	em.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	box.add_child(em)
	var lines := VBoxContainer.new()
	lines.mouse_filter = Control.MOUSE_FILTER_IGNORE
	lines.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	lines.add_theme_constant_override("separation", 0)
	box.add_child(lines)
	var lead := "" if bool(r.ruler) or String(r.leader) == ArmyRoster.NO_COMMANDER else " · %s" % String(r.leader)
	var top := _line(lines, "Name", String(r.name) + lead, UiPalette.TYPE_BODY, UiPalette.GILT if bool(r.ruler) else UiPalette.TEXT_PRIMARY,
		"Fighters", TooltipText.count(int(r.fighters), "fighter"), UiPalette.TEXT_PRIMARY)
	top.name = "Top"
	var status := String(r.order_text) + ("" if String(r.note).is_empty() else " (%s)" % String(r.note))
	var under := _line(lines, "Where", "%s · %s" % [String(r.province), status], UiPalette.TYPE_SMALL, UiPalette.GILT if bool(r.idle) else UiPalette.POSITIVE,
		"Strength", str(int(r.strength)) if int(r.strength) > 0 else "", UiPalette.TEXT_SECONDARY)  # a ruler alone read "0" (players, round 2)
	under.name = "Under"
	var icon := TextureRect.new()  # the strength icon before its number: the words left no room for the orders at Large text
	icon.name = "StrengthIcon"
	icon.visible = int(r.strength) > 0
	icon.texture = UiIcons.icon("strength", UiIcons.SIZE_SMALL)
	icon.modulate = UiPalette.TEXT_SECONDARY
	icon.stretch_mode = TextureRect.STRETCH_KEEP_CENTERED
	icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	under.add_child(icon)
	under.move_child(icon, 1)
	under.add_theme_constant_override("separation", 4)
	var mend: Dictionary = r.get("mend", {})
	if not String(mend.get("text", "")).is_empty():  # playtest note 7: what the army's wounded get back by next turn, or that they get nothing
		var heal := _label("Mend", String(mend.text), UiPalette.TYPE_SMALL, UiPalette.POSITIVE if int(mend.get("total", 0)) > 0 else
			(UiPalette.NEGATIVE.lightened(0.25) if int(mend.get("total", 0)) < 0 else UiPalette.TEXT_SECONDARY))
		heal.autowrap_mode = TextServer.AUTOWRAP_OFF
		lines.add_child(heal)
		if not String(mend.get("why", "")).is_empty():
			b.tooltip_text += "\n\n" + TooltipText.wrap_text(String(mend.why))
	return row


## One line of a row: words on the left (cut with an ellipsis when the row is too narrow), a short fact on the right.
func _line(parent: Control, left_name: String, left: String, font_size: int, colour: Color, right_name: String, right: String, right_colour: Color) -> HBoxContainer:
	var line := HBoxContainer.new()
	line.mouse_filter = Control.MOUSE_FILTER_IGNORE
	line.add_theme_constant_override("separation", 8)
	parent.add_child(line)
	var l := _label(left_name, left, font_size, colour)
	l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	l.clip_text = true
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	l.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.add_child(l)
	var rl := _label(right_name, right, UiPalette.TYPE_SMALL, right_colour)
	rl.autowrap_mode = TextServer.AUTOWRAP_OFF
	line.add_child(rl)
	return line


## Under the selected army's row: where it can march (a button each) and its orders (a cross each).
## Split from the list (the director, 12-23): "Split…" opens a picker, a line a kind of fighter with − and +, and one button that says
## what a press does: "Split off 3 as a new army". At least one fighter goes and at least one stays. The new army stands at once.
func _add_split(box: VBoxContainer, army: String, kinds: Array) -> void:
	if kinds.is_empty():
		return
	if String(_split.army) != army:
		_split = {"army": army, "open": false, "counts": {}}
	var total := 0
	for k in kinds:
		total += (k.indices as Array).size()
	var open := Button.new()
	open.name = "Split"
	open.text = "Split…"
	open.toggle_mode = true
	open.button_pressed = bool(_split.open)
	open.focus_mode = Control.FOCUS_NONE
	open.alignment = HORIZONTAL_ALIGNMENT_LEFT
	open.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
	open.tooltip_text = TooltipText.plain("Split", "Pick fighters to stand as a new army here. At once: it gets its own plate and its own row, and can march this turn. It costs no turn; its token in the tray takes it back.")
	box.add_child(open)
	var picker := VBoxContainer.new()
	picker.name = "SplitPicker"
	picker.add_theme_constant_override("separation", 2)
	picker.visible = bool(_split.open)
	box.add_child(picker)
	open.toggled.connect(func(on: bool):
		_split["open"] = on
		picker.visible = on
		if _fit_max > 0.0:
			fit(_fit_max))  # the list grows by the picker, as far as the window lets it
	var go := Button.new()
	go.name = "SplitGo"
	go.focus_mode = Control.FOCUS_NONE
	go.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
	var counts: Dictionary = _split.counts
	var refresh := func():
		var n := 0
		for k in kinds:
			n += int(counts.get(String(k.id), 0))
		go.disabled = n <= 0 or n >= total
		go.text = "Pick who goes" if n <= 0 else ("Someone must stay" if n >= total else "Split off %d as a new army · %d %s" % [n, total - n, "stays" if total - n == 1 else "stay"])
	for k in kinds:
		var id := String(k.id)
		var have := (k.indices as Array).size()
		counts[id] = clampi(int(counts.get(id, 0)), 0, have)
		var line := HBoxContainer.new()
		line.name = "Kind_%s" % id.validate_node_name()
		line.add_theme_constant_override("separation", 4)
		picker.add_child(line)
		var name_label := _label("Name", String(k.name), UiPalette.TYPE_SMALL, UiPalette.TEXT_PRIMARY)
		name_label.autowrap_mode = TextServer.AUTOWRAP_OFF
		name_label.clip_text = true
		name_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		line.add_child(name_label)
		var count := _label("Count", "", UiPalette.TYPE_SMALL, UiPalette.GILT)
		count.autowrap_mode = TextServer.AUTOWRAP_OFF
		count.custom_minimum_size.x = 44
		count.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		var show := func(): count.text = "%d of %d" % [int(counts[id]), have]
		show.call()
		for step in [-1, 1]:
			var sb := Button.new()
			sb.name = "Less" if step < 0 else "More"
			sb.text = "−" if step < 0 else "+"
			sb.focus_mode = Control.FOCUS_NONE
			sb.custom_minimum_size = Vector2(28, 0)
			sb.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
			sb.tooltip_text = "One %s %s." % ["fewer" if step < 0 else "more", "goes"]
			sb.pressed.connect(func():
				counts[id] = clampi(int(counts[id]) + step, 0, have)
				show.call()
				refresh.call())
			if step > 0:
				line.add_child(count)
			line.add_child(sb)
	refresh.call()
	go.pressed.connect(func():
		var idx := []
		for k in kinds:
			var all: Array = k.indices
			var n := int(counts.get(String(k.id), 0))
			idx.append_array(all.slice(all.size() - n))  # from the back of each kind, as the card's untouched Split takes the back half
		idx.sort()
		_split = {"army": "", "open": false, "counts": {}}
		split_chosen.emit(army, idx))
	picker.add_child(go)


func _action_box(actions: Dictionary) -> Control:
	var box := VBoxContainer.new()
	box.name = "Actions"
	box.add_theme_constant_override("separation", 4)
	var army := String(actions.get("army", ""))
	var marches: Array = actions.get("marches", [])
	if not marches.is_empty():
		var flow := HFlowContainer.new()
		flow.name = "Marches"
		flow.add_theme_constant_override("h_separation", 4)
		flow.add_theme_constant_override("v_separation", 4)
		box.add_child(flow)
		var lead := _label("MarchLead", "March to", UiPalette.TYPE_SMALL, UiPalette.TEXT_SECONDARY)
		lead.autowrap_mode = TextServer.AUTOWRAP_OFF
		lead.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		flow.add_child(lead)
		for m in marches:
			var pid := String(m.id)
			var mb := Button.new()
			mb.name = "March_%s" % pid.validate_node_name()
			mb.text = String(m.name)
			mb.focus_mode = Control.FOCUS_NONE
			mb.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
			mb.tooltip_text = "March to %s%s. The forecast is in the army's card while the pointer is here." % [String(m.name), String(m.get("note", ""))]
			mb.pressed.connect(func(): march_chosen.emit(army, pid))
			mb.mouse_entered.connect(func(): destination_hovered.emit(army, pid))
			mb.mouse_exited.connect(func(): destination_left.emit())
			flow.add_child(mb)
	for mg in actions.get("merges", []):
		var into := String(mg.id)
		var gb := Button.new()
		gb.name = "Merge_%s" % into.validate_node_name()
		gb.text = "Merge into %s · %d together" % [short_name(String(mg.name)), int(mg.fighters)]
		gb.focus_mode = Control.FOCUS_NONE
		gb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		gb.clip_text = true
		gb.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
		gb.tooltip_text = TooltipText.wrap_text("At once: one army of %d fighters, on the board and in this list from now. It can still march this turn, and it costs no turn. Its token in the tray takes it back." % int(mg.fighters))
		gb.pressed.connect(func(): merge_chosen.emit(army, into))
		box.add_child(gb)
	for lt in actions.get("later", []):  # an army marching in (or the one this army marches to): no merge this turn, and why
		var lb := Button.new()
		lb.name = "MergeLater_%s" % String(lt.id).validate_node_name()
		lb.text = "Merge into %s: %s" % [short_name(String(lt.name)), MERGE_LATER]
		lb.disabled = true
		lb.focus_mode = Control.FOCUS_NONE
		lb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		lb.clip_text = true
		lb.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
		lb.tooltip_text = TooltipText.plain("Not this turn", "Armies merge only where both stand when the turn begins, and a merge is done before any march. These two are together only after this turn's march: merge them next turn, at once and for no turn.")
		box.add_child(lb)
	_add_split(box, army, actions.get("kinds", []))
	var ruler: Dictionary = actions.get("ruler", {})
	if not ruler.is_empty():  # playtest note 4: joining and leaving the ruler, in words (ArmyView._ruler_actions)
		var said := _label("RulerLine", String(ruler.get("text", "")), UiPalette.TYPE_SMALL, UiPalette.GILT)
		box.add_child(said)
		for rb in ruler.get("buttons", []):
			var jb := Button.new()
			jb.name = "Ruler_%d" % box.get_child_count()
			jb.text = String(rb.label)
			jb.focus_mode = Control.FOCUS_NONE
			jb.alignment = HORIZONTAL_ALIGNMENT_LEFT
			jb.clip_text = true
			jb.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
			jb.tooltip_text = TooltipText.wrap_text(String(rb.get("tip", "")))
			var who := String(rb.army)
			var to := String(rb.get("to", ""))
			if to.is_empty():
				jb.pressed.connect(func(): army_chosen.emit(who))
			else:
				jb.pressed.connect(func(): march_chosen.emit(who, to))
			box.add_child(jb)
	for o in actions.get("orders", []):
		var index := int(o.index)
		var cb := Button.new()
		cb.name = "Cancel_%d" % index
		cb.text = "× %s" % String(o.text)
		cb.focus_mode = Control.FOCUS_NONE
		cb.alignment = HORIZONTAL_ALIGNMENT_LEFT
		cb.clip_text = true
		cb.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
		cb.tooltip_text = TooltipText.plain("Cancel this order", "%s. Press to cancel it, as its tray token's cross does." % String(o.get("tip", o.text)))
		cb.pressed.connect(func(): cancel_chosen.emit(index))
		box.add_child(cb)
	var more := _label("More", "Split, merge, cast and siege: on its card, at the left.", UiPalette.TYPE_SMALL, UiPalette.TEXT_DISABLED)
	box.add_child(more)
	return box


func _rival_row(r: Dictionary) -> Button:
	var b := Button.new()
	b.name = "Rival_%s" % String(r.id).validate_node_name()
	b.focus_mode = Control.FOCUS_NONE
	b.alignment = HORIZONTAL_ALIGNMENT_LEFT
	b.clip_text = true
	b.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
	b.text = "%s · %s · %s" % [String(r.name), String(r.province), String(r.size)]
	b.tooltip_text = TooltipText.plain(String(r.name), "At %s: %s, as its plate on the map says. Click to go there and open its card." % [String(r.province), String(r.size)])
	if _rival_seats.has(String(r.owner)):
		b.add_theme_color_override("font_color", UiPalette.seat_color(int(_rival_seats[String(r.owner)])).lightened(0.35))
	var id := String(r.id)
	b.pressed.connect(func(): rival_chosen.emit(id))
	return b


func _label(node_name: String, words: String, font_size: int, colour: Color) -> Label:
	var l := Label.new()
	l.name = node_name
	l.text = words
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", maxi(font_size, UiPalette.TYPE_FLOOR))
	l.add_theme_color_override("font_color", colour)
	return l


## The order pip, the same mark as on an army's plate on the board (BoardOverlay): a gilt ring for no orders yet, a gilt disc with a
## dark tick for an army that has its orders.
class OrderPip extends Control:
	var idle := true

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		draw_pip(self, size * 0.5, minf(size.x, size.y) * 0.5 - 1.0, idle)

	static func draw_pip(ci: CanvasItem, at: Vector2, r: float, is_idle: bool) -> void:
		ci.draw_circle(at, r + 1.5, UiPalette.KEYLINE_INK)
		if is_idle:
			ci.draw_circle(at, r, UiPalette.PANEL_BG)
			ci.draw_arc(at, r - 1.0, 0.0, TAU, 24, UiPalette.GILT, 2.0, true)
		else:
			ci.draw_circle(at, r, UiPalette.GILT)
			ci.draw_polyline(PackedVector2Array([at + Vector2(-0.5, 0.05) * r, at + Vector2(-0.12, 0.42) * r, at + Vector2(0.52, -0.38) * r]),
				UiPalette.KEYLINE_INK, maxf(r * 0.3, 1.6), true)


## "the 4th" for "the Candlewake's 4th": every army this list merges is yours, and the whole name ran off its button (players, round 2).
static func short_name(name: String) -> String:
	var at := maxi(name.find("'s "), name.find("s' "))
	return "the " + name.substr(at + 3) if name.begins_with("the ") and at > 0 else name
