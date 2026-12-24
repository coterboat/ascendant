extends "res://tests/test_case.gd"
## What round 6's fresh players met (docs/cloud-run-1223-players.md): a capital under siege, with a relief army two moves away; a long game.

const Fx := preload("res://tests/siege_fixtures.gd")
const CROWN := "kingdom"
const CLANS := "beasts"


## Stonegate, the Crown's, besieged by the Clans: two armies inside, `outside` of three Knights each at Westwatch, next door.
func _besieged(outside: int) -> GameState:
	var specs := [["kingdom-1", CROWN, "stonegate", Fx.units("knights", 3)], ["kingdom-2", CROWN, "stonegate", Fx.units("knights", 2)],
		["beasts-1", CLANS, "stonegate", Fx.units("tuskers", 12)]]
	for i in outside:
		specs.append(["kingdom-%d" % (3 + i), CROWN, "westwatch", Fx.units("knights", 3)])
	var s := Fx.state(specs, {"stonegate": CROWN, "westwatch": CROWN})
	Fx.set_fort(s, "stonegate", 2)
	s.current_turn = 6
	s.find_province("stonegate").siege_since = 6
	return s


## Turn 7: "likely win" on the march, "likely loss, won 0 of 24" on the three sallies tied to it, "won 14 of 24" in the fort panel: one battle.
func test_a_relief_and_its_sallies_have_one_forecast() -> void:
	var s := _besieged(3)
	var c := OrdersController.new(s, CROWN)
	assert_eq(c.queue_move("kingdom-3", "stonegate"), "")
	assert_eq(c.queue_move("kingdom-4", "stonegate"), "")
	assert_eq(c.queue_move("kingdom-5", "stonegate"), "")
	var fc := FortView.siege_forecast(c.view_state(), CROWN, "stonegate", c.orders())
	var march: Dictionary = c.march_odds("kingdom-3", "stonegate").odds
	assert_eq(int(fc.relief_ordered), 3)
	assert_eq(int(fc.relief_odds.wins), int(march.wins), "the fort panel fights the march's own battle, all three armies in it")
	assert_eq(String(fc.relief_words), "Your relief, 3 armies, with the garrison")
	var sallies := 0
	for i in c.orders().size():
		if c.orders()[i] is SiegeOrder:
			sallies += 1
			var line := OrderGlance.line(c, i)
			assert_true(line.ends_with("with the relief") and not line.contains("likely"), line)
	assert_eq(sallies, 2, "both armies inside come out")


func test_before_it_is_ordered_the_relief_says_it_is_one_army_of_several() -> void:
	assert_eq(String(Forecast.siege(_besieged(1), CROWN, "stonegate", [], true).relief_words), "Relief from Westwatch with that sally")
	assert_eq(String(Forecast.siege(_besieged(3), CROWN, "stonegate", [], true).relief_words),
		"Relief by one of your 3 armies next door, from Westwatch, with that sally")


## The computer asks the same function with no orders of its own: its answer is the one it had.
func test_without_orders_the_siege_forecast_is_as_it_was() -> void:
	var s := _besieged(1)
	var fc := Forecast.siege(s, CROWN, "stonegate", [], true)
	assert_eq(int(fc.relief_ordered), 0)
	assert_eq(fc.relief_odds, Forecast.relief_odds(s, CROWN, MoveOrder.new("kingdom-3", "stonegate"), ["kingdom-1", "kingdom-2"]))
