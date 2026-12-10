extends "res://tests/test_case.gd"
## Newcomer round 8 (docs/newcomer/round8.md): the Candlewake on Noonfork, out on turn 16. The fixes the round asked for, one test each.

const MAP_SCENE := "res://ui/map_screen.tscn"
const CROWN := "kingdom"
const CLANS := "beasts"


func _map(s: GameState, viewer: String = CROWN) -> MapScreen:
	var map: MapScreen = load(MAP_SCENE).instantiate()
	map.set_state(s, viewer)
	return map


func _node(root: Node, node_name: String) -> Node:
	var found := root.find_children(node_name, "", true, false)
	if found.is_empty():
		fail("found %s under %s" % [node_name, root.name])
		return null
	return found[0]


# --- 1. forecasts say how many fighters fall, and the counts agree ------------------------------------------

func test_the_short_line_says_how_many_fighters_fall_and_the_hover_the_hit_points() -> void:
	var odds := {"label": "likely win", "wins": 24, "samples": 24, "cost": {"hp_pct": 45, "fell": 4, "fighters": 5, "battles": 24}}
	assert_eq(Forecast.cost_short(odds), "about 4 of your 5 fighters fall")
	assert_eq(Forecast.odds_line(odds), "likely win · won 24 of 24 · about 4 of your 5 fighters fall")
	assert_true(Forecast.odds_line(odds).length() <= Forecast.GLANCE_CHARS, Forecast.odds_line(odds))
	assert_false(Forecast.odds_line(odds).contains("hp"), "the hit points are in the hover, not the line")
	assert_eq(Forecast.cost_words(odds), "if you win, about 4 of your 5 fighters fall (you lose about 45% of your hit points)")
	assert_eq(Forecast.odds_tight(odds), "likely win 24/24 · ~4 of 5 fall")
	var big := {"label": "likely win", "wins": 20, "samples": 24, "cost": {"hp_pct": 30, "fell": 14, "fighters": 22, "battles": 20}}
	assert_true(Forecast.odds_line(big).length() <= Forecast.GLANCE_CHARS, "a long one shortens its odds: %s" % Forecast.odds_line(big))
	assert_true(Forecast.odds_line(big).ends_with("about 14 of your 22 fighters fall"), Forecast.odds_line(big))
	assert_true(("Storm: " + Forecast.odds_tight(big)).length() <= 40, Forecast.odds_tight(big))
	var none := {"label": "likely win", "wins": 24, "samples": 24, "cost": {"hp_pct": 9, "fell": 0, "fighters": 9, "battles": 24}}
	assert_eq(Forecast.cost_short(none), "no fighter falls")
	assert_true(Forecast.cost_words(none).contains("about 9% of your hit points"), Forecast.cost_words(none))
	var one := {"label": "likely win", "wins": 24, "samples": 24, "cost": {"hp_pct": 9, "fell": 1, "fighters": 8, "battles": 24}}
	assert_eq(Forecast.cost_short(one), "about 1 of your 8 fighters falls")


func test_the_card_counts_fighters_as_the_forecast_does() -> void:
	var s := GameState.new(5)
	var a := s.find_army("kingdom-1")
	assert_true(a.commander != null, "the setup: the starting army has a commander")
	var map := _map(s)
	map.select_army("kingdom-1")
	var label := _node(map.details, "UnitsLabel") as Label
	assert_eq(label.text, "Fighters: %d" % (a.units.size() + 1), "units and the commander")
	assert_eq(label.text, "Fighters: %d" % Forecast.fighters_of(a), "the forecasts' own count")
	assert_true(label.tooltip_text.contains("Fighters are everyone who fights"), "the definition is stated: %s" % label.tooltip_text)
	assert_true(label.tooltip_text.contains(a.commander.type.name), label.tooltip_text)
	# A real forecast's fighters are the same number.
	s.find_army("beasts-1").location = "westwatch"
	var odds := Forecast.battle_odds(s, CROWN, ["kingdom-1"], "westwatch")
	if odds.has("cost"):
		assert_eq(int(odds.cost.fighters), Forecast.fighters_of(a), "the forecast's 'of your N fighters' is the card's N")
	map.free()


func test_a_lone_commander_is_one_fighter_not_zero() -> void:
	var s := GameState.new(5)
	var a := s.find_army("kingdom-1")
	a.units.clear()
	var b := ArmyCard.fighters_breakdown(s, a)
	assert_eq(int(b.total), 1, "the Lamplighter alone is one fighter")
	assert_true(TooltipText.from_breakdown(b).contains("= Fighters: 1"), TooltipText.from_breakdown(b))
