class_name ArmySetup
extends Control
## 12-30, the owner, in game: "I have too many units in this army, and I need to move it into either the garrison or another army. And
## there's no easy way to do that ... copy the Dominion's interface, how they do army merging, and just make it better." The army setup
## screen: every fighter you have in one province, on one page. A row for each leader (his portrait at the left, his troops as portraits
## in the middle, how many he commands and what too many costs at the right) and a Garrison row for the fighters nobody leads.
##
## Click fighters to pick them (Shift-click, or a click on the kind's name, picks every one of that kind), then press Move here on the
## row they should go to, or click its leader; or drag them there. A leader is dragged like a fighter: onto fighters without a leader he
## leads them, onto another leader the two swap. While fighters are picked every row says what it would command with them, so too many is
## seen before it is ordered. Everything happens at once and costs no turn, and Undo takes the last change back.
##
## It has no rules of its own: ArmySetupRows says who stands where, every change is a MusterOrder through MapScreen.queue_muster, so it is
## checked, listed and cancelled like any other, and a refusal is the order book's own sentence. The army card's "Armies here" does the
## same for one army at a time.
##
##   open(province_id = "")   that province, or the selected army's, or the first where you have an army
##   close(), is_open(), follow() (the map has a new state), handle_key(event) -> bool (T)

const KEY := KEY_T
const PANEL_SIZE := Vector2(1480, 800)
const FACE := Vector2(74, 74)
const FACE_SMALL := Vector2(56, 56)  # once a province holds more than MANY fighters
const MANY := 44
const LEADER := Vector2(104, 122)
const LEADER_SMALL := Vector2(72, 84)  # once there are more than ROOMY rows: four of them fit without scrolling
const ROOMY := 3
const LEADER_COL := 196.0
const SIDE_COL := 236.0
const TOOLTIP := "Every fighter you have in this province, by leader: move them between your leaders and the garrison, with what each one commands. It happens at once and costs no turn."
const HINT := "Click fighters to pick them (a click on a kind's name picks all of that kind), then press Move here, or drag them. Drag a leader onto another to swap them."

var map: Control  # the MapScreen
var place := ""
var picks := {}  # army id -> {unit index: true}
var leader_pick := ""  # the army whose commander is picked, or ""
var row_nodes := []  # [RowBox], in the order shown
var title: Label
var place_label: Label
var list: VBoxContainer
var message: Label
var undo_button: Button
var close_button: Button
var prev_button: Button
var next_button: Button
var _viewer := ""
var _turn := -1
var _queued := false


static func attach(host: Control) -> ArmySetup:
	var s := ArmySetup.new()
	s.map = host
	s._build()
	host.add_child(s)
	host.orders_changed.connect(s.refresh)
	host.ui_cancel.register("modal", s.is_open, s.close, 25)
	return s


# --- open and close ------------------------------------------------------------------------------------------

func is_open() -> bool:
	return visible


func open(province_id: String = "") -> void:
	if map.orders == null or map.orders.state == null:
		return
	var places := ArmySetupRows.places(map.board_state(), _fid())
	if places.is_empty():
		return
	var want := province_id
	if want.is_empty():
		var army: Army = map.board_army(String(map.selected_army_id))
		want = army.location if army != null and army.owner == _fid() else String(map.selected_province_id)
	place = want if places.has(want) else String(places[0])
	_viewer = _fid()
	_turn = map.orders.state.current_turn
	_forget_picks()
	visible = true
	map.move_child(self, map.get_child_count() - 1)
	_say(HINT)
	refresh_now()


func close() -> void:
	visible = false
	_forget_picks()


## The map shows a new state: a new seat, session or turn closes the screen, so a seat never sees the one before's.
func follow() -> void:
	if not visible:
		return
	if map.orders == null or map.orders.state == null or _fid() != _viewer or map.orders.state.current_turn != _turn:
		close()
	else:
		refresh()


## T on the map opens it for the selected army or province.
func handle_key(k: InputEventKey) -> bool:
	if k == null or not k.pressed or k.echo or k.ctrl_pressed or k.alt_pressed or k.meta_pressed or k.shift_pressed or k.keycode != KEY:
		return false
	open()
	return visible


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if visible and k != null and k.pressed and not k.echo and k.keycode == KEY and not k.ctrl_pressed and not k.alt_pressed and not k.meta_pressed:
		close()
		get_viewport().set_input_as_handled()


func _fid() -> String:
	return String(map.viewing_faction_id)


# --- what is picked --------------------------------------------------------------------------------------------

func _forget_picks() -> void:
	picks = {}
	leader_pick = ""


## How many fighters are picked, the leader included.
func picked_count() -> int:
	var n := 0 if leader_pick.is_empty() else 1
	for id in picks:
		n += picks[id].size()
	return n


func _is_picked(army_id: String, index: int) -> bool:
	return picks.has(army_id) and picks[army_id].has(index)


func _set_pick(army_id: String, index: int, on: bool) -> void:
	if on:
		if not picks.has(army_id):
			picks[army_id] = {}
		picks[army_id][index] = true
	elif picks.has(army_id):
		picks[army_id].erase(index)
		if picks[army_id].is_empty():
			picks.erase(army_id)


## A click on a fighter's portrait; with Shift, every fighter of its kind in that army follows it.
func _toggle(chip: UnitStrip.Chip) -> void:
	var on := not chip.picked
	var i := int(chip.get_meta("index"))
	if Input.is_key_pressed(KEY_SHIFT):
		pick_kind(chip.army_id, chip.unit_ref.type.id, on)
		return
	_set_pick(chip.army_id, i, on)
	_show_picks()


## Picks (or lets go) every fighter of one kind in an army.
func pick_kind(army_id: String, type_id: String, on: bool = true) -> void:
	var army: Army = map.board_army(army_id)
	if army == null:
		return
	for i in army.units.size():
		if army.units[i].type.id == type_id:
			_set_pick(army_id, i, on)
	_show_picks()


## Picks every fighter of an army, or lets them all go when all are picked.
func pick_all(army_id: String) -> void:
	var army: Army = map.board_army(army_id)
	if army == null:
		return
	var on: bool = not picks.has(army_id) or picks[army_id].size() < army.units.size()
	for i in army.units.size():
		_set_pick(army_id, i, on)
	_show_picks()


## A click on a leader's portrait: with fighters of other rows picked they go to him; otherwise he is picked himself.
func click_leader(row: Dictionary) -> void:
	if ArmySetupRows.moving_into(row, picks, leader_pick) > 0:
		move_to(row)
	elif row.leader != null and not bool(row.ruler):
		leader_pick = "" if leader_pick == String(row.army_id) else String(row.army_id)
		_show_picks()


# --- giving the orders -------------------------------------------------------------------------------------------

## Sends everybody picked in other rows to `row`. Returns "" or the reason it was refused (also shown at the foot).
func move_to(row: Dictionary) -> String:
	return _send(row, picks, leader_pick)


func _send(row: Dictionary, from: Dictionary, leader_of: String) -> String:
	var plan := ArmySetupRows.orders_for(map.board_state(), row, from, leader_of)
	if not String(plan.reason).is_empty():
		_say(String(plan.reason), true)
		return String(plan.reason)
	if plan.orders.is_empty():
		return ""
	_forget_picks()
	var into := String(row.army_id)
	for o: MusterOrder in plan.orders:
		if o.to_army.is_empty() and not into.is_empty():
			o = MusterOrder.transfer(o.from_army, into, o.units, o.commander, o.engines)  # the army the first of them formed
		var reason := String(map.queue_muster(o))
		if not reason.is_empty():
			_say(reason, true)
			refresh()
			return reason
		if into.is_empty():
			into = String(map.orders.muster_forms(map.orders.orders().size() - 1))
	_say(String(map.status_text).replace("Cancel muster undoes it.", "Undo takes it back."))  # the button is called Undo here
	refresh()
	return ""


## Takes back the last change made to your armies.
func undo() -> void:
	var i := _last_muster()
	if i < 0:
		return
	_forget_picks()
	map.cancel_order(i)
	_say(String(map.status_text))
	refresh()


func _last_muster() -> int:
	var all: Array = map.orders.orders() if map.orders != null else []
	for i in range(all.size() - 1, -1, -1):
		if all[i] is MusterOrder:
			return i
	return -1


func _drag(chip: UnitStrip.Chip) -> Variant:
	if chip.is_ruler:
		return null
	if chip.is_commander:
		return {"kind": "army_setup", "units": {}, "leader": chip.army_id}
	if chip.picked:
		return {"kind": "army_setup", "units": picks.duplicate(true), "leader": leader_pick}
	return {"kind": "army_setup", "units": {chip.army_id: {int(chip.get_meta("index")): true}}, "leader": ""}


static func _drag_words(data: Dictionary) -> String:
	var n := 0 if String(data.leader).is_empty() else 1
	for id in data.units:
		n += data.units[id].size()
	return TooltipText.count(n, "fighter")


func _can_take(data: Variant, row: Dictionary) -> bool:
	if not (data is Dictionary) or String(data.get("kind", "")) != "army_setup":
		return false
	var plan := ArmySetupRows.orders_for(map.board_state(), row, data.units, String(data.leader))
	if not String(plan.reason).is_empty():
		_say(String(plan.reason), true)
	return not plan.orders.is_empty()


func _take(data: Variant, row: Dictionary) -> void:
	if data is Dictionary and String(data.get("kind", "")) == "army_setup":
		_send(row, data.units, String(data.leader))


# --- drawing ---------------------------------------------------------------------------------------------------------

func _build() -> void:
	name = "ArmySetup"
	visible = false
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var dim := ColorRect.new()
	dim.name = "Dim"
	dim.color = Color(0, 0, 0, 0.6)
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(dim)
	var center := CenterContainer.new()
	center.name = "Center"
	center.mouse_filter = Control.MOUSE_FILTER_IGNORE
	center.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(center)
	var panel := PanelContainer.new()
	panel.name = "Panel"
	panel.custom_minimum_size = PANEL_SIZE
	panel.add_theme_stylebox_override("panel", UiPalette.panel_style(20))
	center.add_child(panel)
	PanelFit.attach(panel, center)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	panel.add_child(box)
	var head := HBoxContainer.new()
	head.name = "Head"
	head.add_theme_constant_override("separation", 10)
	box.add_child(head)
	title = _label("Army setup", 28, UiPalette.GILT)
	head.add_child(title)
	CodexLink.attach(title, MusterRules.CODEX, map.request_codex)
	prev_button = _button("PrevPlace", "‹", "The province before, where you have an army.", _step.bind(-1))
	head.add_child(prev_button)
	place_label = _label("", 22, UiPalette.TEXT_PRIMARY)
	place_label.name = "Place"
	head.add_child(place_label)
	next_button = _button("NextPlace", "›", "The next province where you have an army.", _step.bind(1))
	head.add_child(next_button)
	var gap := Control.new()
	gap.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	head.add_child(gap)
	undo_button = _button("UndoButton", "Undo", "Take back the last change to your armies.", undo)
	head.add_child(undo_button)
	close_button = _button("CloseButton", "Done", "Back to the map (Esc or T).", close)
	head.add_child(close_button)
	var scroll := ScrollContainer.new()
	scroll.name = "Scroll"
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	scroll.size_flags_vertical = Control.SIZE_EXPAND_FILL
	box.add_child(scroll)
	list = VBoxContainer.new()
	list.name = "Rows"
	list.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	list.add_theme_constant_override("separation", 10)
	scroll.add_child(list)
	message = _label("", UiPalette.TYPE_BODY, UiPalette.TEXT_SECONDARY)
	message.name = "Message"
	message.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	message.custom_minimum_size = Vector2(0, 46)
	message.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(message)


static func _label(text: String, px: int, colour: Color) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", px)
	l.add_theme_color_override("font_color", colour)
	return l


static func _button(node_name: String, text: String, tip: String, pressed: Callable) -> Button:
	var b := Button.new()
	b.name = node_name
	b.text = text
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(40, 38)
	b.add_theme_font_size_override("font_size", 17)
	b.tooltip_text = TooltipText.plain(text if text.length() > 1 else "Provinces", tip)
	b.pressed.connect(pressed)
	return b


func _step(by: int) -> void:
	var places := ArmySetupRows.places(map.board_state(), _fid())
	if places.is_empty():
		return
	place = String(places[posmod(places.find(place) + by, places.size())])
	_forget_picks()
	_say(HINT)
	refresh()


func _say(text: String, refused: bool = false) -> void:
	message.text = text
	message.add_theme_color_override("font_color", UiPalette.NEGATIVE.lightened(0.25) if refused else UiPalette.TEXT_SECONDARY)


## Draws the rows again once the mouse event that changed them is over (CRASH-1, #249: never free the control under the pointer inside it).
func refresh() -> void:
	if not visible or _queued:
		return
	if not is_inside_tree():
		refresh_now()
		return
	_queued = true
	_refresh_later.call_deferred()


func _refresh_later() -> void:
	_queued = false
	if visible:
		refresh_now()


func refresh_now() -> void:
	var board: GameState = map.board_state()
	var places := ArmySetupRows.places(board, _fid())
	if places.is_empty():
		close()
		return
	if not places.has(place):
		place = String(places[0])
	place_label.text = board.find_province(place).name
	prev_button.visible = places.size() > 1
	next_button.visible = places.size() > 1
	for c in list.get_children():
		list.remove_child(c)
		c.queue_free()
	row_nodes = []
	var rows := ArmySetupRows.rows(board, _fid(), place)
	var total := 0
	for r in rows:
		total += r.units.size()
	for r in rows:
		var box := RowBox.new()
		box.setup(self, r, board, FACE_SMALL if total > MANY else FACE, rows.size() > ROOMY)
		row_nodes.append(box)
		list.add_child(box)
	_show_picks()


## The gilt frames, and what every row would command with the fighters picked.
func _show_picks() -> void:
	for box: RowBox in row_nodes:
		box.show_picks()
	undo_button.disabled = _last_muster() < 0


## The selected row's army on the map, ready for its orders: the next click on a province is its march.
func _to_map(army_id: String) -> void:
	close()
	map.select_army(army_id)
	# Played from a clean copy, 12-30: a click on Highcrag's defenders opened their card. An army's plate is a place to march to only while
	# the pick is on, so this begins it, as the army card's own March does.
	if map.cards != null:
		map.cards.begin_march()


# --- one row ---------------------------------------------------------------------------------------------------------------

## A leader (or the garrison), his fighters by kind, and what he commands.
class RowBox extends PanelContainer:
	var setup_screen: ArmySetup
	var row: Dictionary
	var chips := []
	var leader_chip: UnitStrip.Chip = null
	var count_label: Label
	var morale_label: Label
	var move_button: Button
	var all_button: Button
	var map_button: Button = null
	var snug := false  # many rows: smaller leaders, thinner edges

	func setup(p_screen: ArmySetup, p_row: Dictionary, board: GameState, face: Vector2, tight := false) -> void:
		setup_screen = p_screen
		snug = tight
		row = p_row
		name = "Row_%s" % String(row.key).validate_node_name()
		size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_frame(false)
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 16)
		line.mouse_filter = Control.MOUSE_FILTER_PASS
		add_child(line)
		line.add_child(_leader_column(board))
		line.add_child(_troops(board, face))
		line.add_child(_side())

	func _frame(lit: bool) -> void:
		var style := CardBase.raised_style(UiPalette.GILT if lit else UiPalette.PANEL_BORDER, 2)
		style.set_content_margin_all(12)
		if snug:
			style.content_margin_top = 5
			style.content_margin_bottom = 5
		add_theme_stylebox_override("panel", style)

	func _leader_column(board: GameState) -> Control:
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(ArmySetup.LEADER_COL, 0)
		col.add_theme_constant_override("separation", 0 if snug else 2)
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_PASS
		if row.leader != null:
			var strip := UnitStrip.new()
			strip.portrait_size = ArmySetup.LEADER_SMALL if snug else ArmySetup.LEADER
			var army: Army = board.find_army(String(row.ruler_army if bool(row.ruler) else row.army_id))
			leader_chip = strip._ruler_chip(board, army, setup_screen.map.request_codex) if bool(row.ruler) \
				else strip._unit_chip(board, army, row.leader, true, setup_screen.map.request_codex)
			strip.free()
			leader_chip.name = "Leader"
			leader_chip.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			leader_chip.pick_toggle = func(_c): setup_screen.click_leader(row)
			leader_chip.drag_data = setup_screen._drag
			leader_chip.drag_label = ArmySetup._drag_words
			leader_chip.drop_row = self
			col.add_child(leader_chip)
		for pair in [[row.title, 17, UiPalette.GILT], [row.subtitle, UiPalette.TYPE_SMALL, UiPalette.TEXT_SECONDARY]]:
			var l := ArmySetup._label(String(pair[0]), int(pair[1]), pair[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			col.add_child(l)
		return col

	## The fighters by kind, each kind under its name and count (the name picks them all).
	func _troops(board: GameState, face: Vector2) -> Control:
		var flow := HFlowContainer.new()
		flow.name = "Troops"
		flow.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		flow.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		flow.add_theme_constant_override("h_separation", 18)
		flow.add_theme_constant_override("v_separation", 8)
		flow.mouse_filter = Control.MOUSE_FILTER_PASS
		if row.units.is_empty():
			var none := ArmySetup._label(String(row.empty), UiPalette.TYPE_BODY, UiPalette.TEXT_SECONDARY)
			none.name = "Empty"
			none.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
			none.custom_minimum_size = Vector2(620, 0)
			flow.add_child(none)
			return flow
		var army: Army = board.find_army(String(row.army_id))
		var strip := UnitStrip.new()
		strip.portrait_size = face
		for group in ArmySetupRows.kinds(row.units):
			var col := VBoxContainer.new()
			col.add_theme_constant_override("separation", 3)
			col.mouse_filter = Control.MOUSE_FILTER_PASS
			var head := Button.new()
			head.name = "Kind_%s" % String(group.type).validate_node_name()
			head.flat = true
			head.focus_mode = Control.FOCUS_NONE
			head.alignment = HORIZONTAL_ALIGNMENT_LEFT
			head.text = String(group.text)
			head.add_theme_font_size_override("font_size", UiPalette.TYPE_SMALL)
			head.add_theme_color_override("font_color", UiPalette.TEXT_PRIMARY)
			head.add_theme_color_override("font_hover_color", UiPalette.GILT)
			head.tooltip_text = TooltipText.plain(String(group.text), "Pick every one of them, or let them all go.")
			head.pressed.connect(func():
				var all: bool = group.units.all(func(u): return setup_screen._is_picked(String(row.army_id), int(u.index)))
				setup_screen.pick_kind(String(row.army_id), String(group.type), not all))
			col.add_child(head)
			var faces := HFlowContainer.new()
			faces.add_theme_constant_override("h_separation", 5)
			faces.add_theme_constant_override("v_separation", 5)
			faces.mouse_filter = Control.MOUSE_FILTER_PASS
			faces.custom_minimum_size.x = mini(group.units.size(), int(900.0 / (face.x + 5.0))) * (face.x + 5.0)
			col.add_child(faces)
			for u in group.units:
				var chip := strip._unit_chip(board, army, u.unit, false, setup_screen.map.request_codex)
				chip.set_meta("index", int(u.index))
				chip.pick_toggle = setup_screen._toggle
				chip.drag_data = setup_screen._drag
				chip.drag_label = ArmySetup._drag_words
				chip.drop_row = self
				chips.append(chip)
				faces.add_child(chip)
			flow.add_child(col)
		strip.free()
		return flow

	func _side() -> Control:
		var col := VBoxContainer.new()
		col.custom_minimum_size = Vector2(ArmySetup.SIDE_COL, 0)
		col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		col.add_theme_constant_override("separation", 4)
		col.mouse_filter = Control.MOUSE_FILTER_PASS
		count_label = ArmySetup._label("", 22, UiPalette.TEXT_PRIMARY)
		count_label.name = "Count"
		count_label.tooltip_text = TooltipText.plain("Command", OfficerRules.command_rule())
		count_label.mouse_filter = Control.MOUSE_FILTER_PASS
		col.add_child(count_label)
		morale_label = ArmySetup._label("", UiPalette.TYPE_SMALL, UiPalette.TEXT_SECONDARY)
		morale_label.name = "Morale"
		morale_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		col.add_child(morale_label)
		var extra := ArmySetup._label(String(row.extra), UiPalette.TYPE_SMALL, UiPalette.TEXT_SECONDARY)
		extra.name = "Extra"
		extra.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		extra.visible = not extra.text.is_empty()
		col.add_child(extra)
		move_button = ArmySetup._button("MoveHere", "Move here", "The fighters you picked join this row, at once.", func(): setup_screen.move_to(row))
		col.add_child(move_button)
		all_button = ArmySetup._button("PickAll", "Pick all", "Pick every fighter in this row, or let them all go.", func(): setup_screen.pick_all(String(row.army_id)))
		all_button.visible = not row.units.is_empty()
		var both := HBoxContainer.new()
		both.add_theme_constant_override("separation", 6)
		both.mouse_filter = Control.MOUSE_FILTER_PASS
		col.add_child(both)
		all_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		both.add_child(all_button)
		var goes := String(row.ruler_army) if String(row.army_id).is_empty() else String(row.army_id)
		if not goes.is_empty():
			map_button = ArmySetup._button("ToMap", "March…", "Back to the map to pick where this army marches: click a province, or the army that stands in it. Esc stops choosing.", func(): setup_screen._to_map(goes))
			map_button.visible = not bool(row.garrison)
			map_button.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			both.add_child(map_button)
		return col

	func show_picks() -> void:
		var id := String(row.army_id)
		for c in chips:
			c.set_picked(setup_screen._is_picked(id, int(c.get_meta("index"))))
		if leader_chip != null:
			leader_chip.set_picked(not bool(row.ruler) and setup_screen.leader_pick == id)
		var coming := ArmySetupRows.moving_into(row, setup_screen.picks, setup_screen.leader_pick)
		var now := ArmySetupRows.command_of(row, 0)
		var then := ArmySetupRows.command_of(row, ArmySetupRows.units_into(row, setup_screen.picks), ArmySetupRows.horde_into(row, setup_screen.picks, ArmySetupRows.rows(setup_screen.map.board_state(), setup_screen._fid(), setup_screen.place)))
		var shown: Dictionary = then if coming > 0 else now
		count_label.text = String(shown.text) if coming == 0 or String(now.text) == String(then.text) else "%s  →  %s" % [now.short, then.short]
		count_label.add_theme_color_override("font_color", UiPalette.NEGATIVE if int(shown.over) > 0 else UiPalette.TEXT_PRIMARY)
		morale_label.text = String(shown.effect)
		morale_label.visible = not morale_label.text.is_empty()
		morale_label.add_theme_color_override("font_color", UiPalette.NEGATIVE.lightened(0.2) if int(shown.morale) < 0 else UiPalette.TEXT_SECONDARY)
		move_button.visible = coming > 0
		move_button.text = "Move %d here" % coming
		all_button.visible = not row.units.is_empty() and coming == 0
		if map_button != null:
			map_button.visible = coming == 0 and not bool(row.garrison)
		_frame(coming > 0)

	func _can_drop_data(_at: Vector2, data: Variant) -> bool:
		return setup_screen._can_take(data, row)

	func _drop_data(_at: Vector2, data: Variant) -> void:
		setup_screen._take(data, row)
