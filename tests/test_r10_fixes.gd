extends "res://tests/test_case.gd"
## Newcomer round 10 (docs/newcomer/round10.md): the fixes it asked for, headless.
##   - the recruit picker's other-fort rows: a unit recruits at the fort whose row was picked (t14);
##   - the two-click move ends with any other order, Esc and a new pick: a click on a province then selects it (t16);
##   - the Standings name the land one rival took from the other, per viewer, as well as their battles (t18);
##   - recruits that stand alone after the turn's marches say they form a new army, and which (T2);
##   - a storm of your fort: the fort panel and the army card's danger say their scenarios and agree where they meet (t14);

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


# --- 3. one situation, its scenario said ---------------------------------------------------------------

func test_the_fort_panel_and_the_danger_line_say_their_scenarios_and_agree() -> void:
	var FortTest := load("res://tests/test_fort_panel.gd")
	var s: GameState = FortTest.besieged_keep()
	var stonegate := s.find_province("stonegate")
	var next_door: String = Array(stonegate.neighbors).filter(func(pid): return pid != "westwatch")[0]
	s.armies.append(Fx.army(s, ["beasts-9", "beasts", next_door, Fx.units("tuskers", 12)]))
	var ds := Forecast.dangers(s, CROWN, "stonegate")
	assert_eq(ds.size(), 1, "fixture: one danger, %s" % str(ds))
	var d: Dictionary = ds[0]
	assert_eq(String(d.kind), "storm")
	assert_true((d.from as Array).has(next_door) and (d.from as Array).has("stonegate"), "those next door and those at the walls: %s" % str(d.from))
	assert_true(String(d.text).begins_with("Danger, if they attack you here: "), d.text)
	assert_true(String(d.text).contains("this turn together."), d.text)
	var map := _map(s, CROWN)
	map.select_province("stonegate")
	var hold := _node(map.details, "HoldOdds") as Label
	assert_true(hold.text.begins_with("If only the Thornmane Clans already at Stonegate storm this turn"), hold.text)
	var joined := _node(map.details, "HoldOddsJoined") as Label
	assert_true(joined.text.begins_with("If they attack you here, "), joined.text)
	assert_true(joined.text.contains(Forecast.odds_text(d.odds)), "the danger's own odds: %s" % joined.text)
	map.select_army("kingdom-3")
	var card := map.cards.holder.get_child(0) as ArmyCard
	assert_true(card.danger_line != null and card.danger_line.text.contains(Forecast.odds_short(d.odds)), "the army card's danger has the same verdict")
	map.free()


func test_a_storm_from_the_walls_alone_keeps_its_one_line() -> void:
	var FortTest := load("res://tests/test_fort_panel.gd")
	var s: GameState = FortTest.besieged_keep()
	var map := _map(s, CROWN)
	map.select_province("stonegate")
	assert_true((_node(map.details, "HoldOdds") as Label).text.begins_with("If they storm this turn, your odds of holding: "))
	assert_true(map.details.find_children("HoldOddsJoined*", "", true, false).is_empty(), "nobody next door: no second line")
	map.free()


# --- 4. the rivals' war: land taken from each other ----------------------------------------------------

const CLANS := "beasts"
const WAKE := "candlewake"


func _three() -> GameSession:
	var config := {"players": [CROWN, CLANS, WAKE], "seed": 3, "map": "noonfork", "fog": true}
	var errors := []
	var start := GameScreen.starting_state(config, errors)
	assert_eq(errors, [], "the config starts")
	return GameSession.new(start, config.players, config.seed, AutoBattleResolver.new(), {})


func test_provinces_taken_between_rivals_count_without_a_battle() -> void:
	var session := _three()
	var before := GameState.from_dict(session.state().to_dict())
	var free: Array = before.provinces.filter(func(p): return p.owner.is_empty()).map(func(p): return p.id)
	assert_true(free.size() >= 4, "fixture: land nobody holds yet")
	for i in 3:
		before.find_province(free[i]).owner = WAKE
	before.find_province(free[3]).owner = CROWN
	var after := GameState.from_dict(before.to_dict())
	for i in 4:
		after.find_province(free[i]).owner = CLANS  # three of the Candlewake's, and one of the viewer's own (not a rivals' war)
	for fid in session.players():
		session._note_rival_captures(fid, before, after, 18)
	var c := session.rival_captures(CROWN)
	assert_eq(c.keys(), ["%s|%s" % [CLANS, WAKE]], "only the two rivals: %s" % str(c))
	assert_eq(int(c["%s|%s" % [CLANS, WAKE]].count), 3)
	assert_eq(int(c["%s|%s" % [CLANS, WAKE]].turn), 18)
	assert_eq(session.rival_captures(CLANS), {}, "per viewer: the taker's own land is not a rivals' war to it")
	assert_eq((session.rival_captures(WAKE) as Dictionary).keys(), ["%s|%s" % [CLANS, CROWN]], "the Candlewake sees the Clans take the Crown's")
	var view := session.state_for(CROWN)
	var lines := Standings.capture_lines(view, CROWN, c)
	assert_eq(lines.size(), 1)
	assert_true(String(lines[0]).begins_with("The Clans took 3 provinces from the Candlewake (last on turn 18, "), lines[0])
	var text := Standings.text(view, CROWN, session.players(), session.rival_battles(CROWN), c)
	assert_false(text.contains("You have not seen or heard of a battle"), text)
	assert_true(text.contains(String(lines[0])), text)



# --- 6. recruits that form a new army say so ------------------------------------------------------------

func test_recruits_with_no_army_to_join_say_they_form_a_new_army() -> void:
	var s := _two_forts()
	s.armies.clear()
	var cap := s.find_province(s.find_faction(CROWN).capital)
	var n := int(s.next_army_ids.get(CROWN, 1))
	while s.find_army("%s-%d" % [CROWN, n]) != null:
		n += 1
	var map := _map(s, CROWN)
	assert_eq(map.queue_recruits("spearmen", "", 3), 3)
	var want := "Recruits ordered: 3 Spearmen form a new army, the Crown's %s, at %s." % [TurnReportText.ordinal(n), cap.name]
	assert_eq(map.status_text, want)
	# it fits the card's two status lines
	var l := Label.new()
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.add_theme_font_size_override("font_size", CardBase.STATUS_FONT)
	l.size = Vector2(360, 60)
	CardBase.fit_status(l, want)
	assert_eq(l.text, want, "whole")
	assert_true(CardBase.status_lines(l, l.text) <= CardBase.STATUS_LINES, "in two lines")
	l.free()
	# the resolution agrees: the turn's recruits stand as that army
	var after := TurnResolver.resolve(s, {CROWN: map.orders.orders()}, 7, AutoBattleResolver.new()).new_state as GameState
	var formed := after.find_army("%s-%d" % [CROWN, n])
	assert_true(formed != null and formed.location == cap.id and formed.units.size() == 3, "the Crown's %s stands at %s" % [TurnReportText.ordinal(n), cap.name])
	# a recruit at a fort elsewhere, with one forming at the capital already: its number can't be told yet
	assert_eq(map.queue_recruit_at("spearmen", "stonegate"), "")
	assert_eq(map.status_text, "Recruit ordered: it forms a new army at Stonegate.")
	map.free()


func test_recruits_that_join_an_army_say_so() -> void:
	var s := _armies_at_capital()
	var map := _map(s, CROWN)
	assert_eq(map.queue_recruits("spearmen", "", 2), 2)
	assert_true(map.status_text.contains("join you at"), map.status_text)
	assert_eq(map.new_army_from_recruit("spearmen", ""), "")
	map.free()
