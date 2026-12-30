extends "res://tests/test_case.gd"
## 12-30: the army setup screen (ui/army_setup.gd, ui/army_setup_rows.gd): a row for each leader and one for the garrison; fighters picked
## in one row and moved to another, by the real orders; what each leader commands before it is ordered; leaders swapped; Undo.

const Kit := preload("res://tests/muster_test_kit.gd")
const CROWN := Kit.CROWN


func _state() -> GameState:
	var s: GameState = Kit.game("rulers")
	s.officers = true
	var a := Kit.crown(s)
	a.commander.given_name = "Ser Aldric Vane"
	for i in 6:
		a.units.append(Unit.new(s.find_faction(CROWN).unit_types[0], CROWN))
	return s


func _map(s: GameState) -> MapScreen:
	var map: MapScreen = load("res://ui/map_screen.tscn").instantiate()
	map.set_state(s, CROWN)
	return map


func _row(rows: Array, title: String) -> Dictionary:
	for r in rows:
		if String(r.title).contains(title):
			return r
	return {}


func test_a_row_for_each_leader_and_one_for_the_garrison() -> void:
	var s := _state()
	var home := Kit.crown(s).location
	RulerRules.ruler_army(s, CROWN).location = "westwatch"
	var rows := ArmySetupRows.rows(s, CROWN, home)
	assert_eq(rows.map(func(r): return r.title), ["Ser Aldric Vane", "Garrison"], "the commander, then the garrison")
	assert_eq(rows[0].units.size(), 9)
	assert_eq(rows[0].command, OfficerRules.command_of(Kit.crown(s).commander))
	assert_eq(String(rows[1].army_id), "", "nobody in the garrison yet: a move there forms it")
	var loose := Kit.army(s, CROWN, home, ["spearmen", "knights"])
	rows = ArmySetupRows.rows(s, CROWN, home)
	assert_eq(String(rows[1].army_id), loose.id, "fighters nobody leads are the garrison")
	assert_true(bool(rows[1].garrison) and rows[1].leader == null)


func test_the_ruler_leads_the_first_without_a_commander() -> void:
	var s := _state()
	var home := Kit.crown(s).location
	RulerRules.ruler_army(s, CROWN).location = home
	var rows := ArmySetupRows.rows(s, CROWN, home)
	assert_true(bool(rows[0].ruler) and rows[0].units.is_empty(), "the ruler first, alone")
	assert_true(String(rows[0].empty).contains("garrison"), "and the row says when one can be left: %s" % rows[0].empty)
	assert_true(_row(rows, "Garrison").is_empty(), "whoever is left without a leader is the ruler's, so no garrison is offered: %s" % [rows.map(func(r): return r.title)])
	var plan := ArmySetupRows.orders_for(s, rows[0], {Kit.crown(s).id: {0: true, 1: true}})
	assert_eq(plan.reason, "")
	assert_eq(plan.orders.size(), 1)
	assert_eq(plan.orders[0].to_army, "", "fighters moved to a ruler who leads nobody form his army")
	assert_true(MusterRules.apply(s, CROWN, plan.orders[0]).ok)
	rows = ArmySetupRows.rows(s, CROWN, home)
	assert_eq(rows[0].units.size(), 2, "and he leads them")
	assert_false(_row(rows, "Garrison").is_empty(), "now there can be a garrison beside him")


func test_what_a_leader_commands_with_more() -> void:
	var s := _state()
	var row: Dictionary = ArmySetupRows.rows(s, CROWN, Kit.crown(s).location).filter(func(r): return String(r.title).begins_with("Ser"))[0]
	var now := ArmySetupRows.command_of(row, 0)
	assert_eq(now.text, "%d of %d" % [9, row.command])
	var more := ArmySetupRows.command_of(row, 40)
	assert_true(int(more.morale) < 0 and String(more.effect).contains("morale"), "too many costs morale, and it says so: %s" % [more])
	assert_eq(int(more.morale), OfficerRules.overstretch_of(49, int(row.command)), "the rules' own number")


func test_picking_and_moving_on_the_screen() -> void:
	var s := _state()
	var home := Kit.crown(s).location
	RulerRules.ruler_army(s, CROWN).location = "westwatch"
	var id := Kit.crown(s).id
	var map := _map(s)
	var screen := map.army_setup
	screen.open(home)
	assert_true(screen.is_open() and map.ui_cancel.is_open("modal"), "it is a modal: Esc closes it")
	assert_eq(screen.row_nodes.size(), 2)
	screen.pick_kind(id, "spearmen")
	var spears: int = Kit.crown(s).units.filter(func(u): return u.type.id == "spearmen").size()
	assert_eq(screen.picked_count(), spears, "a kind's name picks all of that kind")
	var garrison: ArmySetup.RowBox = screen.row_nodes[1]
	assert_true(garrison.move_button.visible and garrison.move_button.text == "Move %d here" % spears, garrison.move_button.text)
	assert_true(garrison.count_label.text.contains("→"), "and what it would command: %s" % garrison.count_label.text)
	assert_false(screen.row_nodes[0].move_button.visible, "not on the row they stand in")
	garrison.move_button.pressed.emit()
	assert_eq(map.orders.orders().size(), 1, "one order")
	assert_true(screen.message.text.contains("Undo takes it back") and not screen.message.text.contains("Cancel muster"), "the foot names this screen's own button: %s" % screen.message.text)
	assert_eq(screen.picked_count(), 0)
	screen.refresh_now()
	assert_eq(screen.row_nodes[1].row.units.size(), spears, "they are the garrison at once")
	assert_eq(screen.row_nodes[0].row.units.size(), 9 - spears)
	# more follow into the same garrison, not into a second one
	screen.pick_all(id)
	screen.move_to(screen.row_nodes[1].row)
	screen.refresh_now()
	assert_eq(screen.row_nodes.size(), 2, "still one garrison")
	assert_eq(screen.row_nodes[1].row.units.size(), 9)
	screen.undo()
	screen.undo()
	screen.refresh_now()
	assert_eq(screen.row_nodes[0].row.units.size(), 9, "Undo takes them back, one at a time")
	assert_true(map.orders.orders().is_empty() and screen.undo_button.disabled)
	map.free()


func test_leaders_swap_and_lead_the_leaderless() -> void:
	var s := _state()
	var home := Kit.crown(s).location
	RulerRules.ruler_army(s, CROWN).location = "westwatch"
	var a := Kit.crown(s)
	var b := Kit.army(s, CROWN, home, ["knights"], a.commander.type.id)
	b.commander.given_name = "Dame Ysolde"
	var rows := ArmySetupRows.rows(s, CROWN, home)
	var plan := ArmySetupRows.orders_for(s, _row(rows, "Ysolde"), {}, a.id)
	assert_eq(plan.orders[0].kind, MusterOrder.SWAP, "a leader onto a leader: they swap")
	plan = ArmySetupRows.orders_for(s, _row(rows, "Ysolde"), {a.id: {0: true}}, a.id)
	assert_true(plan.orders.is_empty() and String(plan.reason).contains("already leads"), "not with fighters in the same move, and it says why: %s" % plan.reason)
	var loose := Kit.army(s, CROWN, home, ["spearmen"])
	rows = ArmySetupRows.rows(s, CROWN, home)
	plan = ArmySetupRows.orders_for(s, _row(rows, "Garrison"), {}, a.id)
	assert_eq(plan.reason, "")
	assert_true(plan.orders[0].commander and plan.orders[0].to_army == loose.id, "a leader onto fighters without one leads them")


func test_an_emptied_army_sends_its_engines_along() -> void:
	var s: GameState = Kit.game("fog_sieges")
	s.officers = true
	var home := Kit.crown(s).location
	var to := Kit.crown(s)
	var from := Kit.army(s, CROWN, home, ["spearmen", "spearmen"], "", 1)
	var rows := ArmySetupRows.rows(s, CROWN, home).filter(func(r): return String(r.army_id) == to.id)
	assert_eq(ArmySetupRows.orders_for(s, rows[0], {from.id: {0: true}}).orders[0].engines, 0, "a few leave: the engines stay")
	assert_eq(ArmySetupRows.orders_for(s, rows[0], {from.id: {0: true, 1: true}}).orders[0].engines, 1, "all leave: the engines go with them")


func test_the_way_in() -> void:
	var s := _state()
	var map := _map(s)
	map.select_army(Kit.crown(s).id)
	var button := map.details.find_child("ArmySetupButton", true, false) as Button
	assert_true(button != null, "on the army's card")
	button.pressed.emit()
	assert_true(map.army_setup.is_open())
	assert_eq(map.army_setup.place, Kit.crown(s).location)
	map.ui_cancel.cancel()
	assert_false(map.army_setup.is_open(), "Esc closes it")
	map.select_province(Kit.crown(s).location)
	assert_true(map.details.find_child("ArmySetupButton", true, false) != null, "and on the province's")
	var t := InputEventKey.new()
	t.keycode = KEY_T
	t.pressed = true
	assert_true(map.army_setup.handle_key(t) and map.army_setup.is_open(), "T opens it")
	map.free()


func test_march_begins_the_pick_on_the_map() -> void:
	var s := _state()
	var map := _map(s)
	var a: Army = s.armies.filter(func(x): return x.owner == map.viewing_faction_id and x.commander != null)[0]
	map.army_setup.open(a.location)
	map.army_setup._to_map(a.id)
	assert_false(map.army_setup.is_open(), "back on the map")
	assert_true(map.selected_army_id == a.id and map.cards.marching, "and the pick is on")
	var there: Province = null
	for id in s.find_province(a.location).neighbors:
		if s.find_province(String(id)).owner != map.viewing_faction_id:
			there = s.find_province(String(id))
	var foe: Army = s.armies.filter(func(x): return x.owner != map.viewing_faction_id)[0]
	foe.location = there.id
	map.click_army_plate(foe.id)
	assert_eq(map.orders.march_target(a.id), there.id, "a click on whoever stands there marches on them")
