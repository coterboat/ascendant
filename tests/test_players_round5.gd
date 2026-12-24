extends "res://tests/test_case.gd"
## What round 5's fresh players met (docs/cloud-run-1223-players.md): a long game of three, a siege game, a default game.

const Fx := preload("res://tests/siege_fixtures.gd")
const CROWN := "kingdom"


## The Crown, turn 11: "The Ever-Regent is here, leading the Crown's 10th: the first army here without a commander", and the 3rd stood there too.
func test_a_ruler_leads_the_first_army_by_number_not_by_spelling() -> void:
	var s := GameState.create(5, [CROWN, "beasts"], {"rulers": true, "officers": true})
	var ruler := RulerRules.ruler_army(s, CROWN)
	assert_true(ruler != null and OfficerRules.in_play(s), "fixture: a ruler, in a game with hired commanders")
	for a in s.armies.duplicate():
		if a.owner == CROWN and a.ruler == null:
			s.armies.erase(a)
	for id in ["kingdom-10", "kingdom-3", "kingdom-9"]:
		s.armies.append(Fx.army(s, [id, CROWN, ruler.location, Fx.units("knights", 3)]))
	for a in s.armies:
		if a.owner == CROWN and a.ruler == null:
			a.commander = null
	assert_eq(OfficerRules.ruler_led(s, CROWN).id, "kingdom-3")


func test_the_plan_says_which_army_marches() -> void:
	var s := Fx.state([["kingdom-2", CROWN, "westwatch", Fx.units("knights", 9)], ["kingdom-3", CROWN, "westwatch", Fx.units("knights", 2)]],
		{"westwatch": CROWN, "stonegate": CROWN})
	var c := OrdersController.new(s, CROWN)
	assert_eq(c.queue_move("kingdom-2", "stonegate"), "")
	assert_eq(c.queue_move("kingdom-3", "stonegate"), "")
	var heads := [PlanModel.sentence(c, 0).head, PlanModel.sentence(c, 1).head]
	assert_true(String(heads[0]).begins_with("2nd → Stonegate"), str(heads))
	assert_true(String(heads[1]).begins_with("3rd → Stonegate"), str(heads))
