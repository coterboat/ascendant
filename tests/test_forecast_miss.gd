extends "res://tests/test_case.gd"
## Newcomer round 16 (t18): "likely win 19/24" was lost 38 to 58 and nothing said what the forecast had not counted. ForecastMiss says
## it, from the reader's own view and orders, in the turn report and the battle report.

const CROWN := "kingdom"
const CLANS := "beasts"
const Fx := preload("res://tests/siege_fixtures.gd")


## The Crown marches kingdom-1 to Westwatch; `clans` as [[id, place, units]], `moves` the Clans' orders. The session after the turn.
func _play(clans: Array, moves: Array, fog: bool = false, crown_extra: Array = [], rulers: bool = false) -> GameSession:
	var s := GameState.new(5)
	for spec in clans:
		s.armies.append(Fx.army(s, [spec[0], CLANS, spec[1], spec[2]]))
	for spec in crown_extra:
		s.armies.append(Fx.army(s, [spec[0], CROWN, spec[1], spec[2]]))
	if rulers:
		assert_true(s.setup_rulers(), "fixture: both rulers")
	if fog:
		s.setup_fog([])
	var g := GameSession.new(s, [CROWN, CLANS], 21)
	assert_eq(g.queue_order(MoveOrder.new("kingdom-1", "westwatch")), "")
	assert_eq(g.end_turn(), "")
	assert_eq(g.begin_turn(), "")
	for m in moves:
		assert_eq(g.queue_order(MoveOrder.new(m[0], m[1])), "")
	assert_eq(g.end_turn(), "")
	return g


func _battle(g: GameSession, viewer: String) -> Dictionary:
	for e in g.turn_report_for(viewer).events:
		if String(e.type) == "battle":
			return e
	return {}


func test_a_likely_win_lost_to_an_arrival_names_who_came() -> void:
	var g := _play([["beasts-8", "westwatch", Fx.units("tuskers", 1)], ["beasts-9", "stonegate", Fx.units("tuskers", 20)]], [["beasts-9", "westwatch"]])
	var e := _battle(g, CROWN)
	assert_eq(String(e.numbers.winner), CLANS, "fixture: the arrival won it")
	var t := ForecastMiss.for_session(g, e, CROWN)
	assert_true(t.begins_with("Your forecast said likely win ("), t)
	assert_true(t.contains("It counted the 1 you could see there, and 21 fought you. The Clans' army from Stonegate marched in the same turn."), t)
	assert_eq(ForecastMiss.for_session(g, e, CLANS), "", "the winner has nothing to explain")


func test_an_empty_province_lost_to_an_arrival() -> void:
	var g := _play([["beasts-9", "stonegate", Fx.units("tuskers", 20)]], [["beasts-9", "westwatch"]])
	var t := ForecastMiss.for_session(g, _battle(g, CROWN), CROWN)
	assert_true(t.begins_with("Westwatch was empty when you ordered this march. 20 fought you. The Clans' army from Stonegate marched"), t)


func test_a_battle_the_forecast_called_a_loss_is_not_explained() -> void:
	var g := _play([["beasts-8", "westwatch", Fx.units("tuskers", 20)]], [])
	assert_eq(ForecastMiss.for_session(g, _battle(g, CROWN), CROWN), "")


func test_the_same_forces_say_the_odds_went_the_other_way() -> void:
	var g := _play([["beasts-8", "westwatch", Fx.units("tuskers", 1)]], [])
	var e := _battle(g, CROWN).duplicate(true)
	e.numbers.winner = CLANS  # the same battle, lost
	var t := ForecastMiss.for_session(g, e, CROWN)
	assert_true(t.contains("The same forces met"), t)


## Players, round 3 (Clans, t9): "The same forces met", and the enemy had fought with a mandate the reader never saw.
func test_a_hidden_mandate_is_owned_up_to() -> void:
	var g := _play([["beasts-8", "westwatch", Fx.units("tuskers", 1)]], [], true, [], true)
	var e := _battle(g, CROWN).duplicate(true)
	e.numbers.winner = CLANS
	for side in e.numbers.report.sides:
		if String(side.faction) == CLANS:
			side["mandates"] = [{"id": "iron_discipline", "name": "Iron Discipline"}]
	var t := ForecastMiss.for_session(g, e, CROWN)
	assert_true(t.contains("hey fought with Iron Discipline, a mandate you hadn't seen, so it wasn't counted"), t)
	assert_false(t.contains("The same forces met"), t)


func test_under_fog_it_says_no_more_than_the_report() -> void:
	var g := _play([["beasts-8", "westwatch", Fx.units("tuskers", 1)], ["beasts-9", "stonegate", Fx.units("tuskers", 20)]], [["beasts-9", "westwatch"]], true)
	var e := _battle(g, CROWN)
	var t := ForecastMiss.for_session(g, e, CROWN)
	assert_true(t.contains("21 fought you"), "the battle's own report has the number: %s" % t)


func test_the_turn_report_and_the_battle_report_show_it() -> void:
	var g := _play([["beasts-8", "westwatch", Fx.units("tuskers", 1)], ["beasts-9", "stonegate", Fx.units("tuskers", 20)]], [["beasts-9", "westwatch"]])
	var panel := load("res://ui/turn_report_panel.tscn").instantiate() as TurnReportPanel
	panel.show_report(g, [], CROWN)
	var label := panel.find_child("ForecastMissedText", true, false) as Label
	assert_true(label != null, "a line under the battle")
	if label != null:
		assert_true(label.text.begins_with("Your forecast said likely win"), label.text)
	panel.free()
	var e := _battle(g, CROWN)
	var viewer := load("res://ui/battle_report_viewer.tscn").instantiate() as BattleReportViewer
	viewer.show_event(e, g.state(), g.players(), ForecastMiss.for_session(g, e, CROWN))
	assert_true(viewer.find_child("ForecastMissedLabel", true, false) != null, "and under the battle report's why")
	viewer.show_event(e, g.state(), g.players())
	assert_true(viewer.find_child("ForecastMissedLabel", true, false) == null, "never kept for the next battle")
	viewer.free()
