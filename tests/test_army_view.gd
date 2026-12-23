extends "res://tests/test_case.gd"
## Playtest note 1 (12-22, the owner): "an army view ... at a glance see where all my armies are, without clicking on individual
## provinces. And I should be able to control, select them, and do everything from there." The list (ArmyRoster), the panel
## (ArmyPanel), its button and keys (ArmyView), its place on the Table (TableLayout's "armies") and the order pips on the board's
## plates (BoardOverlay). Expected values are read from the states and the rules, never hardcoded.

const MAP_SCENE := "res://ui/map_screen.tscn"
const Overlay := preload("res://world3d/board_overlay.gd")
const SEATS := ["kingdom", "beasts", "candlewake"]


func _open(state: GameState, faction_id: String) -> MapScreen:
	var screen: MapScreen = load(MAP_SCENE).instantiate()
	screen.set_state(state, faction_id)
	(Engine.get_main_loop() as SceneTree).root.add_child(screen)
	return screen


func _close(screen: MapScreen) -> void:
	screen.get_parent().remove_child(screen)
	screen.free()


## A game of three on Noonfork with a second army for each seat, in the first province next to its capital.
func _three() -> GameState:
	var s := GameState.create(7, SEATS, {}, {}, null, "noonfork")
	for fid in SEATS:
		var f := s.find_faction(fid)
		var first: Army = s.armies.filter(func(a): return a.owner == fid and a.ruler == null)[0]
		var second := Army.new()
		second.id = "%s-%d" % [fid, 40]
		second.owner = fid
		second.location = String(s.find_province(f.capital).neighbors[0])
		second.units.append(Unit.new(first.units[0].type, fid))
		s.find_province(second.location).owner = fid
		s.armies.append(second)
	return s


func _mine(s: GameState, fid: String) -> Array:
	return s.armies.filter(func(a): return a.owner == fid)


func _key(code: Key, shift: bool = false) -> InputEventKey:
	var k := InputEventKey.new()
	k.keycode = code
	k.physical_keycode = code
	k.shift_pressed = shift
	k.pressed = true
	return k


# --- the list -------------------------------------------------------------------------------------

func test_the_roster_lists_every_army_of_the_viewer_and_nobody_elses() -> void:
	var s := _three()
	for fid in SEATS:
		var rows := ArmyRoster.rows(s, fid, OrdersController.new(s, fid))
		var mine := _mine(s, fid)
		assert_eq(rows.size(), mine.size(), "%s: a row for each of its armies" % fid)
		for r in rows:
			var a := s.find_army(String(r.id))
			assert_eq(a.owner, fid, "%s: only its own armies" % fid)
			assert_eq(String(r.province), s.find_province(a.location).name, "where it stands")
			assert_eq(int(r.fighters), Forecast.fighters_of(a), "its fighters, as its plate counts them")
			assert_eq(int(r.strength), StubBattleResolver.army_strength(a), "its rough strength, as its card says")
			assert_eq(String(r.name), RulerRules._cap(TurnReportText.army_name(s, a.id, a.owner)), "the name the turn report gives it")
			assert_true(bool(r.idle) and String(r.order_text) == ArmyRoster.NO_ORDERS, "no orders yet")
			assert_true(not String(r.leader).is_empty(), "who leads it")
		assert_eq(ArmyRoster.summary(rows), "%d armies · %d without orders" % [mine.size(), mine.size()], "the summary counts them")


func test_an_order_shows_on_its_row_and_the_rows_keep_their_places() -> void:
	var s := _three()
	var c := OrdersController.new(s, "kingdom")
	var before: Array = ArmyRoster.rows(s, "kingdom", c).map(func(r): return String(r.id))
	var army: Army = s.find_army("kingdom-40")
	var to := String(s.find_province(army.location).neighbors[0])
	assert_eq(c.queue_move(army.id, to), "", "the march is legal")
	var rows := ArmyRoster.rows(s, "kingdom", c)
	assert_eq(rows.map(func(r): return String(r.id)), before, "an order never moves a row (no row slides under the pointer)")
	for r in rows:
		if String(r.id) == army.id:
			assert_false(bool(r.idle), "the army has its order")
			assert_eq(String(r.order_text), OrderGlance.line(c, int(r.orders[0])), "in the one glance line the card, the tray and the Plan use")
			assert_true(String(r.order_text).begins_with("→ %s" % s.find_province(to).name), "which starts with where it goes: %s" % String(r.order_text))
			assert_eq(r.orders, ArmyRoster.order_indexes(c, army.id), "and its index in the orders")
		else:
			assert_true(bool(r.idle), "the others still have none")
	assert_true(ArmyRoster.has_orders(c, army.id) and not ArmyRoster.has_orders(c, String(before[0])), "has_orders says the same")
	# another seat's controller is never read for this viewer
	for r in ArmyRoster.rows(s, "beasts", c):
		assert_true(bool(r.idle), "the Crown's orders say nothing about the Clans' armies")


func test_next_idle_goes_round_the_armies_without_orders() -> void:
	var s := _three()
	var c := OrdersController.new(s, "kingdom")
	var rows := ArmyRoster.rows(s, "kingdom", c)
	var idle := ArmyRoster.idle_ids(rows)
	assert_true(idle.size() >= 2, "the fixture has at least two idle armies")
	assert_eq(ArmyRoster.next_idle(rows, ""), String(idle[0]), "from nothing: the first")
	assert_eq(ArmyRoster.next_idle(rows, String(idle[0])), String(idle[1]), "then the next")
	assert_eq(ArmyRoster.next_idle(rows, String(idle[idle.size() - 1])), String(idle[0]), "and round again")
	assert_eq(ArmyRoster.next_idle(rows, String(idle[0]), -1), String(idle[idle.size() - 1]), "backwards too")
	for id in idle:
		var a := s.find_army(String(id))
		c.queue_move(a.id, String(s.find_province(a.location).neighbors[0]))
	rows = ArmyRoster.rows(s, "kingdom", c)
	if ArmyRoster.idle_ids(rows).is_empty():
		assert_eq(ArmyRoster.next_idle(rows, ""), "", "none left: nothing to select")
		assert_true(ArmyRoster.summary(rows).ends_with("all have orders"), "and the summary says so")


func test_the_army_card_and_the_roster_read_the_same_orders() -> void:
	var s := _three()
	var map := _open(s, "kingdom")
	var army: Army = s.find_army("kingdom-40")
	map.queue_move(army.id, String(s.find_province(army.location).neighbors[0]))
	map.select_army(army.id)
	var card := map.cards.find_children("*", "ArmyCard", true, false)
	assert_true(not card.is_empty(), "the army's card is open")
	if not card.is_empty():
		assert_eq((card[0] as ArmyCard).order_indexes(army), ArmyRoster.order_indexes(map.orders, army.id), "one list of an army's orders")
	_close(map)


# --- the panel, its button and its keys --------------------------------------------------------------

func test_the_button_and_r_open_the_panel_with_a_row_for_each_army() -> void:
	var s := _three()
	for fid in SEATS:
		var map := _open(s, fid)
		var view: ArmyView = map.army_view
		assert_true(map.hud.system_button("armies") == view.button, "%s: the Armies button is in the system row" % fid)
		assert_true(view.button.tooltip_text.contains("R") and view.button.tooltip_text.contains("N"), "its hover names the keys")
		assert_false(view.is_open(), "closed until asked for")
		view.button.pressed.emit()
		assert_true(view.is_open(), "the button opens it")
		for a in _mine(s, fid):
			assert_true(view.panel.row_of(a.id) != null, "%s: a row for %s" % [fid, a.id])
		for a in s.armies:
			if a.owner != fid:
				assert_true(view.panel.row_of(a.id) == null, "%s: no row for a rival's %s" % [fid, a.id])
		assert_true(view.handle_key(_key(KEY_R)), "R is the panel's key")
		assert_false(view.is_open(), "R closes it")
		view.handle_key(_key(KEY_R))
		assert_true(view.is_open(), "and opens it")
		_close(map)


func test_a_row_selects_its_army_as_its_plate_does() -> void:
	var s := _three()
	var map := _open(s, "kingdom")
	var view: ArmyView = map.army_view
	view.open()
	var army: Army = s.find_army("kingdom-40")
	view.panel.row_of(army.id).pressed.emit()
	assert_eq(map.selected_army_id, army.id, "the army is selected")
	assert_eq(map.selected_province_id, army.location, "with its province")
	assert_true(map.move_armed(), "and its march is armed, as after a click on its plate: the next click on a province marches it")
	assert_true(view.panel.row_of(army.id).button_pressed, "its row is the one lit")
	assert_true(view.is_open(), "the panel stays open")
	_close(map)


func test_a_march_and_its_cancel_are_given_from_the_row() -> void:
	var s := _three()
	var map := _open(s, "kingdom")
	var view: ArmyView = map.army_view
	view.open()
	var army: Army = s.find_army("kingdom-40")
	view.choose(army.id)
	var here := s.find_province(army.location)
	for pid in here.neighbors:
		assert_true(view.panel.march_button(String(pid)) != null, "a march button for %s" % pid)
	var to := String(here.neighbors[0])
	view.panel.march_button(to).mouse_entered.emit()
	assert_true(map.hover_panel != null and map.hover_panel.visible, "hovering it shows the march forecast, as hovering the province does")
	view.panel.march_button(to).pressed.emit()
	var moves: Array = map.orders.orders().filter(func(o): return o is MoveOrder and o.army_id == army.id)
	assert_eq(moves.size(), 1, "the march is queued through the map screen's own order")
	assert_eq(String(moves[0].to), to, "to the province pressed")
	assert_eq(map.selected_army_id, army.id, "the army stays selected")
	assert_true(view.panel.text().contains("→ %s" % s.find_province(to).name), "its row says so")
	var index: int = ArmyRoster.order_indexes(map.orders, army.id)[0]
	var cross := view.panel.list.find_child("Cancel_%d" % index, true, false) as Button
	assert_true(cross != null, "and offers its cancel")
	if cross != null:
		cross.pressed.emit()
		assert_false(ArmyRoster.has_orders(map.orders, army.id), "the cross cancels it")
	_close(map)


func test_n_steps_through_the_armies_without_orders() -> void:
	var s := _three()
	var map := _open(s, "kingdom")
	var view: ArmyView = map.army_view
	var idle := ArmyRoster.idle_ids(view.rows())
	assert_true(view.handle_key(_key(KEY_N)), "N is taken with the panel closed too")
	assert_eq(map.selected_army_id, String(idle[0]), "the first army without orders")
	view.handle_key(_key(KEY_N))
	assert_eq(map.selected_army_id, String(idle[1]), "then the next")
	view.handle_key(_key(KEY_N, true))
	assert_eq(map.selected_army_id, String(idle[0]), "Shift+N: the one before")
	var a := s.find_army(String(idle[0]))
	map.queue_move(a.id, String(s.find_province(a.location).neighbors[0]))
	view.handle_key(_key(KEY_N))
	assert_ne(map.selected_army_id, a.id, "an army with its orders is passed over")
	for id in ArmyRoster.idle_ids(view.rows()):
		var b := s.find_army(String(id))
		map.queue_move(b.id, String(s.find_province(b.location).neighbors[0]))
	if ArmyRoster.idle_ids(view.rows()).is_empty():
		var kept := String(map.selected_army_id)
		assert_eq(view.next_idle(), "", "nobody left")
		assert_eq(map.selected_army_id, kept, "the selection stays")
		assert_eq(map.hint_label.text, ArmyView.ALL_ORDERED, "and the tray's line says every army has its orders")
	assert_false(view.handle_key(_key(KEY_A)), "another key is not the view's")
	_close(map)


func test_the_keys_wait_under_the_handoff_cover() -> void:
	var s := _three()
	var map := _open(s, "kingdom")
	var covered := [true]
	map.cover_check = func(): return covered[0]
	map._unhandled_key_input(_key(KEY_R))
	map._unhandled_key_input(_key(KEY_N))
	assert_false(map.army_view.is_open(), "under the cover R opens nothing")
	assert_eq(map.selected_army_id, "", "and N selects nothing")
	covered[0] = false
	map._unhandled_key_input(_key(KEY_R))
	assert_true(map.army_view.is_open(), "uncovered, R opens the panel through the map's own key handler")
	map._unhandled_key_input(_key(KEY_N))
	assert_ne(map.selected_army_id, "", "and N selects an army")
	_close(map)


func test_esc_closes_the_card_first_and_then_the_panel() -> void:
	var s := _three()
	var map := _open(s, "kingdom")
	var view: ArmyView = map.army_view
	view.open()
	view.choose("kingdom-40")
	map.disarm_move()
	assert_eq(map.ui_cancel.topmost(), "card", "the selection card is on top")
	map.ui_cancel.cancel()
	assert_true(view.is_open(), "the panel is still open")
	assert_eq(map.ui_cancel.cancel(), "lens", "the next Esc closes it")
	assert_false(view.is_open(), "closed")
	_close(map)


# --- fog and hot seat -----------------------------------------------------------------------------

func test_the_next_seat_starts_with_the_panel_closed_and_its_own_list() -> void:
	var s := _three()
	var map := _open(s, "kingdom")
	var view: ArmyView = map.army_view
	view.open()
	view.panel.rivals_check.button_pressed = true
	view.choose("kingdom-40")
	map.queue_move("kingdom-40", String(s.find_province(s.find_army("kingdom-40").location).neighbors[0]))
	map.set_state(s, "beasts")
	assert_false(view.is_open(), "another seat: the panel is closed")
	assert_false(view.panel.show_rivals, "and its rivals section is off again")
	view.open()
	var text := view.panel.text()
	for a in _mine(s, "kingdom"):
		assert_true(view.panel.row_of(a.id) == null, "no row of the seat before")
	assert_false(text.contains("March to"), "and none of its orders: %s" % text.left(200))
	for r in view.rows():
		assert_eq(s.find_army(String(r.id)).owner, "beasts", "the new seat's own armies")
	_close(map)


func test_the_rivals_section_is_off_until_asked_and_shows_only_the_seats_view() -> void:
	var truth := GameState.with_sieges(9001, {}, {"rulers": true})
	truth.setup_fog([])
	var hidden := Army.new()  # a Clans army deep in its own land, out of the Crown's sight
	hidden.id = "beasts-77"
	hidden.owner = "beasts"
	hidden.location = truth.find_faction("beasts").capital
	hidden.units.append(Unit.new(truth.armies.filter(func(a): return a.owner == "beasts" and not a.units.is_empty())[0].units[0].type, "beasts"))
	truth.armies.append(hidden)
	var view_state := FogRules.view_state(truth, "kingdom")
	var map := _open(view_state, "kingdom")
	var view: ArmyView = map.army_view
	view.open()
	assert_true(view.panel.list.find_children("Rival_*", "Button", true, false).is_empty(), "no rival row until asked for")
	view.panel.rivals_check.button_pressed = true
	var shown := view.panel.list.find_children("Rival_*", "Button", true, false)
	var on_view: Array = view_state.armies.filter(func(a): return a.owner != "kingdom")
	assert_eq(shown.size(), on_view.size(), "a row for each rival army on this seat's view, no more")
	assert_true(view_state.find_army("beasts-77") == null, "the hidden army is not on the Crown's view")
	assert_false(view.panel.text().contains("beasts-77"), "and nothing of it is in the panel")
	for r in ArmyRoster.rival_rows(view_state, "kingdom"):
		var a := view_state.find_army(String(r.id))
		if FogView.is_stand_in(a) and a.ruler == null and not a.units.is_empty() and String(a.seen.get("level", "")) != FogRules.CLEAR:
			assert_eq(String(r.size), FogView.badge_text(view_state, a), "a glimpse or a memory in its plate's words, never the true count")
	_close(map)


# --- the Table ------------------------------------------------------------------------------------

func test_the_panel_has_its_place_on_the_table_at_both_sizes() -> void:
	for vp in [Vector2(1600, 900), Vector2(1280, 720)]:
		for chronicle in [false, true]:
			var safe := TableLayout.safe_area(vp, chronicle)
			var pieces := {"card": Vector2(TableLayout.CARD_W, 500), "armies": Vector2(TableLayout.ARMIES_W, 400)}
			var out := TableLayout.arrange(vp, pieces, chronicle)
			var r: Rect2 = out.rects["armies"]
			assert_true(out.overflow.is_empty(), "%s chronicle %s: everything finds room" % [vp, chronicle])
			assert_true(safe.grow(0.5).encloses(r), "%s: the panel is inside the safe area" % vp)
			assert_false(TableLayout.overlaps(r, out.rects["card"]), "%s: clear of the selection card" % vp)
			assert_true(is_equal_approx(r.end.x, safe.end.x - TableLayout.GAP), "%s: at the right of the safe area" % vp)


func test_a_long_list_scrolls_inside_the_small_window() -> void:
	var s := _three()
	var first: Army = s.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	for i in 14:
		var a := Army.new()
		a.id = "kingdom-%d" % (50 + i)
		a.owner = "kingdom"
		a.location = first.location
		a.units.append(Unit.new(first.units[0].type, "kingdom"))
		s.armies.append(a)
	var map := _open(s, "kingdom")
	map.hud.viewport_override = Vector2(1280, 720)
	var view: ArmyView = map.army_view
	view.open()
	map.hud.relayout()
	var safe: Rect2 = map.hud.safe_area()
	var placed: Rect2 = map.hud.placed().get("armies", Rect2())
	assert_true(placed.has_area(), "the Table placed the panel")
	assert_true(view.panel.get_combined_minimum_size().y <= safe.size.y - 2.0 * TableLayout.GAP + 0.5,
		"16 armies at 1280x720: the panel is no taller than the safe area (%s of %s)" % [view.panel.get_combined_minimum_size().y, safe.size.y])
	assert_true(view.panel.list.get_combined_minimum_size().y > view.panel.scroll.custom_minimum_size.y, "the list scrolls inside it")
	assert_false(map.hud.overflowed().has("armies"), "and it found its room")
	assert_true(map.hud.pieces().has(view.panel), "the panel is a piece of the Table: it takes its own clicks")
	_close(map)


func test_the_help_and_the_legend_explain_it() -> void:
	var help := ControlsHelp.text()
	assert_true(help.contains("R, or the Armies button") and help.contains("N, Shift+N"), "the ? list has the panel's keys")
	assert_true(Overlay.LEGEND.contains("a ring while the army has no orders this turn"), "the board's legend explains the pips")
	assert_true(Overlay.IDLE_TIP.contains("No orders this turn"), "and an idle plate's hover says it in words")


# --- the board's plates ---------------------------------------------------------------------------

func test_own_plates_wear_the_order_pip_and_rivals_none() -> void:
	var s := _three()
	var map := load(MAP_SCENE).instantiate() as MapScreen
	map.set_state(s, "kingdom")
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = Vector2(1200, 836)
	b.build_now()
	var ov: Control = b.overlay
	ov.refresh()
	var army: Army = s.find_army("kingdom-40")
	assert_true(ov.is_own(army), "the viewer's army is its own")
	assert_true(ov.plate_idle(army.id), "no orders: its plate wears the ring")
	var plate: Control = ov._army_plates[army.id]
	assert_true(String(plate.tooltip_text).contains(Overlay.IDLE_TIP), "and its hover says so, after its fighters")
	var own_bg: Color = (plate.get_theme_stylebox("panel") as StyleBoxFlat).bg_color
	for a in s.armies:
		if a.owner != "kingdom":
			assert_false(ov.is_own(a), "a rival's army is not")
			var theirs: Control = ov._army_plates[a.id]
			assert_false(theirs.has_meta("idle"), "its plate has no pip: your orders say nothing of it")
			assert_ne((theirs.get_theme_stylebox("panel") as StyleBoxFlat).bg_color, own_bg, "and keeps the dark plate")
	var size_before := plate.get_combined_minimum_size()
	map.queue_move(army.id, String(s.find_province(army.location).neighbors[0]))
	ov.refresh()
	assert_false(ov.plate_idle(army.id), "ordered to march: the tick")
	var after: Control = ov._army_plates[army.id]
	assert_true(String(after.tooltip_text).contains(Overlay.ORDERED_TIP), "its hover says it has its orders")
	assert_true(after.get_combined_minimum_size().y == size_before.y, "the pip is drawn on the corner: the plate is no taller for it")
	map.free()


func test_a_folded_stack_of_your_own_wears_the_ring_and_keeps_its_size() -> void:
	var s := _three()
	var first: Army = s.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	for i in 3:
		var a := Army.new()
		a.id = "kingdom-%d" % (60 + i)
		a.owner = "kingdom"
		a.location = first.location
		a.units.append(Unit.new(first.units[0].type, "kingdom"))
		s.armies.append(a)
	var map := load(MAP_SCENE).instantiate() as MapScreen
	map.set_state(s, "kingdom")
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = Vector2(1200, 836)
	b.build_now()
	var ov: Control = b.overlay
	ov.refresh()
	var key := "%s|kingdom" % first.location
	var chip: Control = ov._stack_chips.get(key)
	assert_true(chip != null, "four or more armies of yours in one province fold behind a chip")
	if chip != null:
		var members: Array = s.armies.filter(func(a): return a.owner == "kingdom" and a.location == first.location).map(func(a): return [a.id, Vector2.ZERO])
		var line: String = ov._fold_facts(chip, members)
		var folded := 0
		for m in members.slice(1):
			folded += Forecast.fighters_of(s.find_army(String(m[0])))
		assert_true(bool(chip.get_meta("idle", false)), "nobody has orders: the chip wears the ring")
		assert_eq(int(chip.get_meta("fighters", -1)), folded, "it knows the fighters folded behind it")
		assert_true(line.contains("%d fighters" % folded), "and its hover says so: %s" % line.strip_edges())
		assert_eq((chip.find_child("Count", true, false) as Label).text, Overlay.stack_chip_text(members.size()), "the chip's words are the same as anyone's: it is no wider")
		assert_true(chip.find_child("Total", true, false) == null, "no number is added to it")
		for theirs_key in ov._stack_chips:
			if not String(theirs_key).ends_with("|kingdom"):
				assert_eq(ov._fold_facts(ov._stack_chips[theirs_key], []), "", "a rival's chip says nothing more")
	map.free()


# --- joining and leaving the ruler (playtest note 4, on the commanders lane's OfficerRules) -----------------

func _officers() -> GameState:
	var s := GameState.create(4, ["kingdom", "beasts"], {"sieges": true, "rulers": true, "officers": true})
	assert_true(OfficerRules.in_play(s), "the fixture is a game with hired commanders")
	return s


func test_join_and_leave_the_ruler_are_said_in_words_and_are_marches() -> void:
	var s := _officers()
	var ruler: Army = RulerRules.ruler_army(s, "kingdom")
	var army: Army = s.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	army.commander = null  # an army without a commander
	var next_door := String(s.find_province(ruler.location).neighbors[0])
	s.find_province(next_door).owner = "kingdom"
	army.location = next_door
	var map := _open(s, "kingdom")
	var view: ArmyView = map.army_view
	view.open()
	# the unled army, next door to the ruler: Join is a march to the ruler
	view.choose(army.id)
	var acts: Dictionary = view._actions(map.board_state(), "kingdom").get("ruler", {})
	var who := RulerRules._cap(RulerRules.current_name(s, "kingdom"))
	assert_eq((acts.buttons as Array).size(), 1, "one way to join: %s" % [acts])
	assert_eq(String(acts.buttons[0].label), "Join %s at %s" % [who, s.find_province(ruler.location).name], "in words, with where")
	var join := view.panel.list.find_children("Ruler_*", "Button", true, false)
	assert_eq(join.size(), 1, "the button is in the army's row")
	(join[0] as Button).pressed.emit()
	var moves: Array = map.orders.orders().filter(func(o): return o is MoveOrder and o.army_id == army.id)
	assert_true(moves.size() == 1 and String(moves[0].to) == ruler.location, "pressing it orders the march to the ruler's province, through the map's own order")
	map.cancel_order(0)
	# standing together: the ruler leads it, and Leave selects the ruler to march alone
	army.location = ruler.location
	map.set_state(s, "kingdom")
	view.open()
	assert_eq(OfficerRules.ruler_led(s, "kingdom").id, army.id, "the rules: the ruler leads the army it stands with")
	view.choose(army.id)
	acts = view._actions(map.board_state(), "kingdom").get("ruler", {})
	assert_true(String(acts.text).begins_with("Led by %s" % who), "the led army's row says who leads it: %s" % String(acts.text))
	assert_eq(String(acts.buttons[0].label), "Leave: select %s" % who, "and how they part")
	(view.panel.list.find_children("Ruler_*", "Button", true, false)[0] as Button).pressed.emit()
	assert_eq(map.selected_army_id, ruler.id, "Leave selects the ruler, whose own march parts them")
	acts = view._actions(map.board_state(), "kingdom").get("ruler", {})
	assert_true(String(acts.text).contains("leads %s" % TurnReportText.army_name(s, army.id, "kingdom")), "the ruler's row says which army it leads: %s" % String(acts.text))
	_close(map)


func test_no_ruler_lines_in_a_game_without_hired_commanders() -> void:
	var s := _three()
	var map := _open(s, "kingdom")
	var view: ArmyView = map.army_view
	view.open()
	view.choose("kingdom-40")
	assert_true((view._actions(map.board_state(), "kingdom").get("ruler", {}) as Dictionary).is_empty(), "the rule is off: nothing about joining a ruler")
	assert_true(view.panel.list.find_children("Ruler_*", "Button", true, false).is_empty() and view.panel.list.find_child("RulerLine", true, false) == null, "and no line for it")
	_close(map)


# --- merging is at once (playtest notes 4 and 10) ------------------------------------------------------

func test_a_merge_from_the_list_is_one_army_at_once_and_it_marches_the_same_turn() -> void:
	var s := GameState.create(4, ["kingdom", "beasts"], {"sieges": true, "rulers": true})
	var first: Army = s.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	var second := Army.new()
	second.id = s.new_army_id("kingdom")
	second.owner = "kingdom"
	second.location = first.location
	for u in first.units:
		second.units.append(Unit.new(u.type, "kingdom"))
	s.armies.append(second)
	var together := Forecast.fighters_of(first) + Forecast.fighters_of(second)
	var map := load(MAP_SCENE).instantiate() as MapScreen
	map.set_state(s, "kingdom")
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = Vector2(1200, 836)
	b.build_now()
	b.sync()
	var view: ArmyView = map.army_view
	view.open()
	view.choose(second.id)
	var button := view.panel.list.find_child("Merge_%s" % first.id.validate_node_name(), true, false) as Button
	assert_true(button != null, "the selected army's row offers the merge, in words")
	assert_true(button.text.begins_with("Merge into ") and button.text.contains("%d together" % together), "with what they come to: %s" % button.text)
	button.pressed.emit()
	# at once, everywhere
	assert_true(view.panel.row_of(second.id) == null and view.panel.row_of(first.id) != null, "the list has one row for them")
	assert_true(view.panel.text().contains(TooltipText.count(together, "fighter")), "with the fighters of both")
	assert_false(b.overlay._army_plates.has(second.id), "the board has one plate: the merged army's own is gone")
	assert_eq(b.overlay.plate_text(map.board_state(), map.board_state().find_army(first.id)), str(together), "and it counts everyone")
	assert_false(b.armies.armies.has(second.id), "one formation stands there")
	assert_eq(map.selected_army_id, first.id, "the selection follows to the army they became")
	# and it marches this turn
	var to := String(s.find_province(first.location).neighbors[0])
	assert_eq(map.queue_move(first.id, to), "", "the merged army takes its march in the same turn")
	# undo splits them back
	map.cancel_order(1)
	map.cancel_order(0)
	assert_true(b.overlay._army_plates.has(second.id) and b.armies.armies.has(second.id), "cancelling the merge stands the two armies again, plate and figures")
	assert_true(view.panel.row_of(second.id) != null, "and the list has two rows")
	map.get_parent().remove_child(map)
	map.free()


## The director (12-23): "the two ways in that a player will try first": a plate dragged onto another of yours in the province merges
## them; the same muster, the same undo. A drag that ends anywhere else orders nothing; a press and release without moving is a click.
func test_dragging_a_plate_onto_another_of_yours_merges_them_and_a_drop_elsewhere_does_nothing() -> void:
	var s := GameState.create(4, ["kingdom", "beasts"], {"sieges": true, "rulers": true})
	var first: Army = s.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	var second := Army.new()
	second.id = s.new_army_id("kingdom")
	second.owner = "kingdom"
	# the two stand a province from the capital: with the ruler's army they would be three, folded behind a "+2" chip
	first.location = String(s.find_province(first.location).neighbors[0])
	second.location = first.location
	for u in first.units:
		second.units.append(Unit.new(u.type, "kingdom"))
	s.armies.append(second)
	var map := load(MAP_SCENE).instantiate() as MapScreen
	map.set_state(s, "kingdom")
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = Vector2(1200, 836)
	b.build_now()
	b.sync()
	var o = b.overlay
	o._process(0.0)
	assert_true(o.merge_targets(second.id).has(first.id), "the first army is one the second can be dropped on")
	var rival: Army = s.armies.filter(func(a): return a.owner != "kingdom")[0]
	assert_eq(o.merge_targets(rival.id), [], "a rival's plate is not yours to drag")
	assert_true(String((o._army_plates[second.id] as Control).tooltip_text).replace("\n", " ").contains("Drag it onto another of your armies here to merge them"), "the plate's hover says so")
	# the plates are laid out over frames; here they are stood side by side by hand
	for pair in [[first.id, Vector2(300, 200)], [second.id, Vector2(360, 200)]]:
		var plate := o._army_plates[pair[0]] as Control
		plate.visible = true
		plate.position = pair[1]
		plate.size = Vector2(44, 26)
	var from: Vector2 = (o._army_plates[second.id] as Control).get_global_rect().get_center()
	var onto: Vector2 = (o._army_plates[first.id] as Control).get_global_rect().get_center()
	# a press and a release in place: a click, nothing ordered
	o.plate_drag_press(second.id, from)
	assert_eq(o.plate_drag_release(from), "")
	assert_eq(map.orders.orders().size(), 0, "a click orders nothing")
	# dragged off into the open and let go: nothing
	o.plate_drag_press(second.id, from)
	o.plate_drag_move(from + Vector2(0, 300))
	assert_true(o._dragging, "past the threshold it is a drag")
	assert_eq(o.plate_drag_over(from + Vector2(0, 300)), "")
	assert_eq(o.plate_drag_release(from + Vector2(0, 300)), "")
	assert_eq(map.orders.orders().size(), 0, "dropped on nothing, nothing is ordered")
	# onto the other plate
	o.plate_drag_press(second.id, from)
	o.plate_drag_move(onto)
	assert_eq(o.plate_drag_over(onto), first.id, "over the other plate")
	assert_eq(o.plate_drag_release(onto), first.id)
	assert_eq(map.orders.orders().size(), 1, "one order")
	var order := map.orders.orders()[0] as MusterOrder
	assert_true(order != null and order.kind == MusterOrder.MERGE and order.from_army == second.id and order.to_army == first.id, "the same merge the card orders")
	assert_false(o._army_plates.has(second.id), "at once the board has one plate")
	assert_eq(map.selected_army_id, first.id, "and the army they became is selected, ready for its march")
	map.cancel_order(0)
	assert_true(o._army_plates.has(second.id), "the same undo")
	map.get_parent().remove_child(map)
	map.free()


## The director (12-23): Split from the Armies panel with a fighter picker. Pick by kind, one button says what a press does, and the new
## army stands at once: its own plate, its own row, selected, with its marches. Cancelling the muster puts them back.
func test_split_from_the_list_picks_fighters_by_kind_and_the_new_army_stands_at_once() -> void:
	var s := GameState.create(4, ["kingdom", "beasts"], {"sieges": true, "rulers": true})
	var first: Army = s.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	var before := first.units.size()
	assert_true(before >= 3, "the starting army has fighters to split (%d)" % before)
	var map := load(MAP_SCENE).instantiate() as MapScreen
	map.set_state(s, "kingdom")
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	var b := Board3D.new()
	map.set_board(b)
	b.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT)
	b.size = Vector2(1200, 836)
	b.build_now()
	b.sync()
	var view: ArmyView = map.army_view
	view.open()
	view.choose(first.id)
	var open := view.panel.list.find_child("Split", true, false) as Button
	assert_true(open != null, "the selected army's row offers Split")
	var picker := view.panel.list.find_child("SplitPicker", true, false) as Control
	assert_false(picker.visible, "the picker is folded until asked for")
	open.button_pressed = true
	assert_true(picker.visible)
	var go := picker.find_child("SplitGo", true, false) as Button
	assert_true(go.disabled and go.text == "Pick who goes", "nothing picked, nothing to press: %s" % go.text)
	var kind := picker.get_child(0)
	(kind.find_child("More", true, false) as Button).pressed.emit()
	assert_eq((kind.find_child("Count", true, false) as Label).text.get_slice(" ", 0), "1")
	assert_eq(go.text, "Split off 1 as a new army · %d %s" % [before - 1, "stays" if before - 1 == 1 else "stay"])
	assert_false(go.disabled)
	# everyone picked: someone must stay
	for line in picker.get_children():
		var more := line.find_child("More", true, false) as Button
		for i in 12:
			if more != null:
				more.pressed.emit()
	assert_true(go.disabled and go.text == "Someone must stay", go.text)
	(kind.find_child("Less", true, false) as Button).pressed.emit()
	assert_false(go.disabled)
	var going := int(go.text.get_slice(" ", 2))
	go.pressed.emit()
	assert_eq(map.orders.orders().size(), 1, "one muster order")
	var order := map.orders.orders()[0] as MusterOrder
	assert_true(order != null and order.is_new_army() and order.units.size() == going, "the card's own split: %d fighters to a new army" % going)
	var formed := String(map.orders.muster_forms(0))
	assert_true(not formed.is_empty() and b.overlay._army_plates.has(formed), "the new army has its plate at once")
	assert_true(view.panel.row_of(formed) != null, "and its row")
	assert_eq(map.selected_army_id, formed, "and is selected, with its marches under its row")
	assert_true(view.panel.list.find_children("March_*", "Button", true, false).size() > 0)
	assert_eq(map.board_state().find_army(first.id).units.size(), before - going, "the rest stay")
	map.cancel_order(0)
	assert_false(b.overlay._army_plates.has(formed), "cancelling the muster takes the new army away again")
	map.get_parent().remove_child(map)
	map.free()


func test_a_ruler_and_a_lone_fighter_are_not_offered_a_split() -> void:
	var s := GameState.create(4, ["kingdom", "beasts"], {"sieges": true, "rulers": true})
	var first: Army = s.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	while first.units.size() > 1:
		first.units.pop_back()
	var map := load(MAP_SCENE).instantiate() as MapScreen
	map.set_state(s, "kingdom")
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	var view: ArmyView = map.army_view
	view.open()
	view.choose(first.id)
	assert_true(view.panel.list.find_child("Split", true, false) == null, "one fighter can't be split")
	view.choose(RulerRules.ruler_army(s, "kingdom").id)
	assert_true(view.panel.list.find_child("Split", true, false) == null, "nor a ruler's own army")
	map.get_parent().remove_child(map)
	map.free()


## The 2D map (no 3D board): its army badges follow the queued musters too. A merge is one badge with everyone, a split two, a cancel back.
func test_the_2d_maps_badges_show_a_merge_and_a_split_at_once() -> void:
	var s := GameState.create(4, ["kingdom", "beasts"], {"sieges": true, "rulers": true})
	var first: Army = s.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	var second := Army.new()
	second.id = s.new_army_id("kingdom")
	second.owner = "kingdom"
	second.location = first.location
	for u in first.units:
		second.units.append(Unit.new(u.type, "kingdom"))
	s.armies.append(second)
	var each := first.units.size()
	var map := load(MAP_SCENE).instantiate() as MapScreen
	map.set_state(s, "kingdom")
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	var region := map.regions[first.location] as ProvinceRegion
	var own := func() -> Array:
		return region.army_box.get_children().filter(func(c): return bool(c.get_meta("own", false)) and not c.is_queued_for_deletion()).map(func(c): return String(c.name))
	var badge := func(id: String) -> Button:
		return region.army_box.get_node_or_null("Army_%s" % id.validate_node_name()) as Button
	assert_eq(own.call().size(), 3, "the ruler's and the two armies: %s" % str(own.call()))
	assert_eq(map.queue_muster(MusterOrder.merge(second.id, first.id)), "")
	assert_eq(own.call().size(), 2, "merged: one badge fewer, at once")
	assert_true(badge.call(second.id) == null, "the merged army's badge is gone")
	assert_eq(badge.call(first.id).text, TooltipText.count(2 * each, "unit"), "and the other counts everyone")
	map.select_army("")
	badge.call(first.id).pressed.emit()
	assert_eq(map.selected_army_id, first.id, "the new badge selects its army")
	map.cancel_order(0)
	assert_eq(own.call().size(), 3, "cancelled: both badges back")
	assert_eq(badge.call(first.id).text, TooltipText.count(each, "unit"))
	assert_eq(map.queue_muster(MusterOrder.transfer(first.id, "", [0])), "")
	assert_eq(own.call().size(), 4, "a split's new army has its badge at once")
	# rivals' badges are never touched
	for rid in map.regions:
		for c in (map.regions[rid] as ProvinceRegion).army_box.get_children():
			if not bool(c.get_meta("own", false)):
				assert_false(c.is_queued_for_deletion(), "a rival's badge stays")
	map.get_parent().remove_child(map)
	map.free()


## The commanders lane, from the director (12-23): a merge with an army that marches in this turn waits a turn (musters come before
## marches). The row says so, greyed, in the agreed words, instead of offering nothing.
func test_an_army_marching_in_is_shown_as_a_merge_for_next_turn() -> void:
	var s := GameState.create(4, ["kingdom", "beasts"], {"sieges": true, "rulers": true})
	var first: Army = s.armies.filter(func(a): return a.owner == "kingdom" and a.ruler == null)[0]
	var next_door := String(s.find_province(first.location).neighbors[0])
	var second := Army.new()
	second.id = s.new_army_id("kingdom")
	second.owner = "kingdom"
	second.location = next_door
	for u in first.units:
		second.units.append(Unit.new(u.type, "kingdom"))
	s.armies.append(second)
	var map := load(MAP_SCENE).instantiate() as MapScreen
	map.set_state(s, "kingdom")
	(Engine.get_main_loop() as SceneTree).root.add_child(map)
	var view: ArmyView = map.army_view
	view.open()
	view.choose(first.id)
	assert_true(view.panel.list.find_children("MergeLater_*", "Button", true, false).is_empty(), "nothing marches in yet")
	assert_eq(map.queue_move(second.id, first.location), "")
	view.choose(first.id)
	var later := view.panel.list.find_child("MergeLater_%s" % second.id.validate_node_name(), true, false) as Button
	assert_true(later != null and later.disabled, "the army marching in is named, greyed")
	assert_true(later.text.ends_with("joins when it arrives · next turn"), later.text)
	assert_true(view.panel.list.find_child("Merge_%s" % second.id.validate_node_name(), true, false) == null, "and no merge is offered now")
	# seen from the marching army: the one it marches to
	view.choose(second.id)
	assert_true(view.panel.list.find_child("MergeLater_%s" % first.id.validate_node_name(), true, false) != null, "the marching army's row says it too")
	map.get_parent().remove_child(map)
	map.free()
