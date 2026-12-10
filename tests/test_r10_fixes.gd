extends "res://tests/test_case.gd"
## Newcomer round 10 (docs/newcomer/round10.md): the fixes it asked for, headless.
##   - the recruit picker's other-fort rows: a unit recruits at the fort whose row was picked (t14);
##   - the two-click move ends with any other order, Esc and a new pick: a click on a province then selects it (t16);

const Fx := preload("res://tests/siege_fixtures.gd")
const MAP_SCENE := "res://ui/map_screen.tscn"
const CROWN := "kingdom"


func _map(s: GameState, viewer: String) -> MapScreen:
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_state(s, viewer)
	return map


func _node(root: Node, node_name: String) -> Node:
	var found := root.find_children(node_name, "", true, false)
	if found.is_empty():
		fail("found %s under %s" % [node_name, root.name])
		return null
	return found[0]


func _two_forts() -> GameState:
	var s := GameState.with_sieges(5)
	Fx.rich(s, CROWN)
	s.find_province("stonegate").owner = CROWN
	return s


func _recruit_ats(map: MapScreen) -> Array:
	return map.orders.orders().filter(func(o): return o is RecruitOrder).map(func(o): return String(o.at))


# --- 1. the recruit picker ---------------------------------------------------------------------------

func test_a_picked_forts_recruits_go_to_that_fort() -> void:
	var s := _two_forts()
	var map := _map(s, CROWN)
	map.select_province(s.find_faction(CROWN).capital)
	map.cards.open_section("recruit")
	(_node(map.details, "Recruit_spearmen") as Button).pressed.emit()
	(_node(map.details, "RecruitAt_stonegate") as Button).pressed.emit()
	assert_eq(map.selected_province_id, "stonegate", "the picker moved to Stonegate")
	(_node(map.details, "Recruit_spearmen") as Button).pressed.emit()
	assert_eq(_recruit_ats(map), ["", "stonegate"], "the second recruit is Stonegate's")
	map.free()


func test_the_picker_moves_even_with_an_army_of_yours_selected() -> void:
	var s := _two_forts()
	var cap := s.find_faction(CROWN).capital
	var mine: Array = s.armies.filter(func(a): return a.owner == CROWN and a.location == cap)
	assert_false(mine.is_empty(), "an army of yours at the capital")
	var map := _map(s, CROWN)
	map.select_army(mine[0].id)
	map.select_province(cap, false)
	map.cards.open_section("recruit")
	(_node(map.details, "RecruitAt_stonegate") as Button).pressed.emit()
	assert_eq(map.selected_province_id, "stonegate", "the picker moved to Stonegate")
	assert_true(map.orders.orders().filter(func(o): return o is MoveOrder).is_empty(), "and ordered no march")
	(_node(map.details, "Recruit_spearmen") as Button).pressed.emit()
	assert_eq(_recruit_ats(map), ["stonegate"], "recruited at Stonegate")
	map.free()


func test_the_picker_is_never_a_marchs_second_click() -> void:
	var s := _two_forts()
	var cap := s.find_faction(CROWN).capital
	var stonegate := s.find_province("stonegate")
	s.armies.append(Fx.army(s, ["kingdom-77", CROWN, stonegate.neighbors[0], Fx.units("spearmen", 3)]))
	var map := _map(s, CROWN)
	map.select_province(cap)
	map.cards.open_section("recruit")
	# as if an army of yours elsewhere were still picked for a march while the capital's card shows
	map.selected_army_id = "kingdom-77"
	map._move_armed = true
	(_node(map.details, "RecruitAt_stonegate") as Button).pressed.emit()
	assert_eq(map.selected_province_id, "stonegate", "the picker moved to Stonegate")
	assert_true(map.orders.orders().filter(func(o): return o is MoveOrder).is_empty(), "and ordered no march")
	(_node(map.details, "Recruit_spearmen") as Button).pressed.emit()
	assert_eq(_recruit_ats(map), ["stonegate"], "recruited at Stonegate")
	map.free()


# --- 2. march mode ends with any other order ---------------------------------------------------------

func _armies_at_capital() -> GameState:
	var s := _two_forts()
	s.armies.clear()
	var cap := s.find_faction(CROWN).capital
	s.armies.append(Fx.army(s, ["kingdom-1", CROWN, cap, Fx.units("spearmen", 4)]))
	s.armies.append(Fx.army(s, ["kingdom-2", CROWN, cap, Fx.units("spearmen", 3)]))
	return s


func _moves(map: MapScreen) -> Array:
	return map.orders.orders().filter(func(o): return o is MoveOrder)


func test_a_fresh_pick_still_marches_on_the_next_click() -> void:
	var s := _armies_at_capital()
	var cap := s.find_faction(CROWN).capital
	var next_door: String = s.find_province(cap).neighbors[0]
	var map := _map(s, CROWN)
	map.select_army("kingdom-1")
	assert_true(map.move_armed(), "picked: the next click marches")
	map.select_province(next_door)
	assert_eq(_moves(map).size(), 1, "the two-click move still works")
	map.free()


func test_a_merge_ends_march_mode() -> void:
	var s := _armies_at_capital()
	var cap := s.find_faction(CROWN).capital
	var next_door: String = s.find_province(cap).neighbors[0]
	var map := _map(s, CROWN)
	map.select_army("kingdom-1")
	map.orders.muster_partners["kingdom-1"] = "kingdom-2"
	assert_eq(map.queue_muster(MusterOrder.merge("kingdom-1", "kingdom-2")), "", "merge ordered")
	assert_eq(map.selected_army_id, "kingdom-2", "the selection follows the fighters")
	assert_false(map.move_armed(), "the merge ended march mode")
	assert_eq(map.preview_move(next_door), "", "no march forecast on hover")
	map.select_province(next_door)
	assert_eq(_moves(map), [], "the click selected the province, no march")
	assert_eq(map.selected_province_id, next_door)
	map.free()


func test_a_recruit_and_esc_end_march_mode() -> void:
	var s := _armies_at_capital()
	var cap := s.find_faction(CROWN).capital
	var next_door: String = s.find_province(cap).neighbors[0]
	var map := _map(s, CROWN)
	# a recruit
	map.select_army("kingdom-1")
	map.queue_recruit_at("spearmen", "")
	map.select_province(next_door)
	assert_eq(_moves(map), [], "after a recruit the click selects")
	# the March strip, then a recruit: the strip folds away
	map.select_army("kingdom-1")
	map.cards.begin_march()
	assert_true(map.cards.marching)
	map.queue_recruit_at("spearmen", "")
	assert_false(map.cards.marching, "a recruit ends the March strip")
	map.select_province(next_door)
	assert_eq(_moves(map), [], "and the click selects")
	# Esc out of the strip
	map.select_army("kingdom-1")
	map.cards.begin_march()
	map.ui_cancel.cancel()
	assert_false(map.cards.marching, "Esc ends the strip")
	assert_false(map.move_armed(), "and march mode")
	map.free()
