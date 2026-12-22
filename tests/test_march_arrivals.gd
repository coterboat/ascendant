extends "res://tests/test_case.gd"
## Newcomer round 6 (t29, t23): "Redfallow: undefended, capture it, +9 gold a turn if no enemy arrives too" while the Clans' ruler and
## six armies stood next door, in sight; the army of 56 died that turn. A march forecast now names the rival armies one step from where it
## goes, with their rough size, and fights them as if they all came (Forecast.arrivals, Forecast.arrival_odds), in the one odds format.
## "Undefended" is never the headline then. Forecast only: resolution never reads it; under fog it counts only what the viewer sees.

const CROWN := "kingdom"
const CLANS := "beasts"
const Fx := preload("res://tests/siege_fixtures.gd")


## The Twin Isle without sieges: the Crown's start army at Crownkeep; `clans` = [[id, location, [unit types]], ...] for the Clans.
func _state(clans: Array) -> GameState:
	var s := GameState.new(5)
	for spec in clans:
		s.armies.append(Fx.army(s, [spec[0], CLANS, spec[1], spec[2]]))
	return s


func test_an_empty_province_with_a_rival_stack_next_door_is_not_undefended() -> void:
	var s := _state([["beasts-9", "stonegate", Fx.units("tuskers", 20)]])
	var o := OrdersController.new(s, CROWN)
	var g := MoveGlance.build(o, "kingdom-1", "westwatch")
	assert_eq(String(g.kind), "capture")
	var lines: Array = g.lines
	assert_false(String(lines[0]).contains("undefended"), "not the headline: %s" % [lines])
	# Newcomer round 16: the worst case leads, in red; where it is and what it pays come after it.
	assert_true(String(lines[0]).begins_with("Likely loss "), "the worst case first: %s" % [lines])
	assert_true(String(lines[0]).ends_with("/24 if the Clans' army (~20) comes"), lines[0])
	assert_true(bool(g.alarm), "drawn as a warning")
	assert_eq(String(lines[1]), "Westwatch: empty now, but not safe")
	assert_eq(String(lines[2]), "+%d gold a turn if no one comes" % s.find_province("westwatch").income)
	for l in lines:
		assert_true(String(l).length() <= 52, "short enough to wrap once at most: %s" % l)
	assert_true(String(g.full).begins_with("Next door, "), "the paragraph leads with it too: %s" % g.full)
	var full := String(g.full)
	assert_true(full.contains("Next door, an army of the Thornmane Clans at Stonegate (about 20 fighters) could march into Westwatch this turn too."), full)
	assert_true(full.contains("If they all came, you would fight them there: likely loss"), full)
	assert_true(full.contains(Forecast.LOSS_WARNING), "and what a loss costs")
	assert_false(full.contains("undefended"), "nor does the paragraph call it undefended: %s" % full)
	assert_true(full.contains("Nobody holds Westwatch now: if no enemy army arrives too"), full)


func test_the_odds_are_the_test_battles_of_them_all_arriving() -> void:
	var s := _state([["beasts-9", "stonegate", Fx.units("tuskers", 20)]])
	var o := OrdersController.new(s, CROWN)
	var odds := o.arrival_odds("kingdom-1", "westwatch")
	assert_eq(odds.arrivals, ["beasts-9"])
	assert_eq(int(odds.samples), AutoBattleResolver.ODDS_SAMPLES)
	assert_eq(String(odds.label), "likely loss")
	# The same battle by hand: both arrive, nobody defends.
	var sides := [{"faction": CLANS, "armies": [s.find_army("beasts-9")]}, {"faction": CROWN, "armies": [s.find_army("kingdom-1")]}]
	var ctx := {"kind": "province", "defender": "", "province": s.find_province("westwatch"), "province_ids": ["westwatch"], "state": s}
	var direct := AutoBattleResolver.estimate(sides, ctx, CROWN)
	assert_eq(int(odds.wins), int(direct.wins), "the forecast is that battle's")
	# Cached: asked again, the same dictionary.
	assert_true(is_same(o.arrival_odds("kingdom-1", "westwatch"), odds))


func test_nobody_next_door_keeps_the_capture_lines() -> void:
	var s := _state([["beasts-9", "wildmoor", Fx.units("tuskers", 20)]])
	var o := OrdersController.new(s, CROWN)
	assert_eq(o.arrival_odds("kingdom-1", "westwatch"), {})
	var g := MoveGlance.build(o, "kingdom-1", "westwatch")
	assert_eq(String(g.lines[0]), "Westwatch: undefended, capture it")
	assert_false(String(g.full).contains("Next door"))


func test_a_small_stack_next_door_is_named_but_far_outweighed() -> void:
	var s := _state([["beasts-9", "stonegate", ["tuskers"]]])
	var o := OrdersController.new(s, CROWN)
	var g := MoveGlance.build(o, "kingdom-1", "westwatch")
	assert_eq(String(g.lines[0]), "Westwatch: empty now, but not safe")
	assert_eq(String(g.lines[2]), "if it comes: you far outnumber it")
	assert_false(bool(g.get("alarm", false)), "nothing to raise an alarm about")
	assert_true(String(g.full).begins_with("Click to order this move."), g.full)
	assert_true(String(g.full).contains("what you bring is far stronger"), g.full)


func test_a_ruler_and_several_armies_are_summed_up_short() -> void:
	var s := _state([])
	var clans := s.find_faction(CLANS)
	s.armies.append(Fx.army(s, ["beasts-7", CLANS, "stonegate", Fx.units("tuskers", 5)]))
	s.armies.append(Fx.army(s, ["beasts-8", CLANS, "stonegate", Fx.units("tuskers", 9)]))
	var rivals := Forecast.arrivals(s, CROWN, "westwatch")
	assert_eq(rivals.map(func(a): return a.id), ["beasts-7", "beasts-8"])
	assert_true(Forecast.arrivals_short(s, rivals).ends_with("in 2 armies"), "newcomer round 9: the total and how many armies: %s" % Forecast.arrivals_short(s, rivals))
	rivals[0].ruler = Unit.new(clans.unit_types[0], CLANS)
	assert_true(Forecast.arrivals_short(s, rivals).begins_with("the Clans' ~"), "one faction's total, never hidden behind its ruler: %s" % Forecast.arrivals_short(s, rivals))
	assert_false(Forecast.arrivals(s, CLANS, "westwatch").any(func(a): return a.owner == CLANS), "your own armies are not rivals")


func test_a_battle_that_rivals_next_door_would_turn_says_so() -> void:
	# Two Tuskers hold Westwatch (a likely win for the Crown's start army); twenty more stand next door at Stonegate.
	var s := _state([["beasts-8", "westwatch", Fx.units("tuskers", 1)], ["beasts-9", "stonegate", Fx.units("tuskers", 20)]])
	var o := OrdersController.new(s, CROWN)
	var march := o.march_odds("kingdom-1", "westwatch")
	assert_eq(String(march.odds.label), "likely win", "fixture: the battle there alone")
	var g := MoveGlance.build(o, "kingdom-1", "westwatch")
	assert_eq(String(g.kind), "fight")
	# Newcomer round 16 (t6): "likely win 24/24" was read first and the loss under it was not; the army was lost. The worst case leads.
	assert_true(String(g.lines[0]).begins_with("Likely loss "), "%s" % [g.lines])
	assert_true(String(g.lines[0]).ends_with(" if the Clans' ~20 come too"), "the first line says who could turn it: %s" % [g.lines])
	assert_true(String(g.lines[1]).begins_with("If you march to Westwatch: fight "), "%s" % [g.lines])
	assert_true(String(g.lines[2]).begins_with("if no one else comes: likely win"), "newcomer round 9: the battle there alone, named so: %s" % [g.lines])
	assert_true(bool(g.alarm))
	var panel := ForecastGlance.new()
	panel.show_glance(g)
	var first: Label = panel._lines_box.get_child(0)
	assert_eq(first.get_theme_color("font_color"), UiPalette.NEGATIVE.lightened(0.25), "in red")
	panel.free()
	assert_true(String(g.full).contains("Next door, an army of the Thornmane Clans at Stonegate"), g.full)


func test_under_fog_only_what_the_viewer_sees_counts() -> void:
	var s := GameState.new(5)
	s.setup_fog([])
	var sight := FogRules.sight(s, CROWN)
	# A province in the Crown's sight with a neighbour it can't see.
	var target := ""
	var hidden := ""
	for p in s.provinces:
		if String(sight.get(p.id, FogRules.VEILED)) == FogRules.VEILED:
			continue
		for n in p.neighbors:
			if String(sight.get(n, FogRules.VEILED)) == FogRules.VEILED:
				target = p.id
				hidden = n
	assert_false(target.is_empty(), "fixture: a seen province next to an unseen one")
	s.armies.append(Fx.army(s, ["beasts-9", CLANS, hidden, Fx.units("tuskers", 20)]))
	assert_true(Forecast.arrivals(s, CROWN, target).any(func(a): return a.id == "beasts-9"), "in truth it could come")
	var view := FogRules.view_state(s, CROWN, FogRules.new_memory(s, CROWN), FogRules.new_intel(s, CROWN))
	assert_false(Forecast.arrivals(view, CROWN, target).any(func(a): return a.location == hidden),
		"the viewer's forecast never names an army it can't see")


func test_the_codex_says_empty_now_is_not_safe() -> void:
	var text := RulesCodex.text("undefended")
	assert_true(text.contains("Empty now is not safe"), text)
	assert_true(text.contains("next to it"), text)


func test_a_march_refused_as_not_next_to_names_the_neighbours() -> void:
	# Newcomer round 6 (t26): two provinces that looked side by side were not neighbours; the hover now says where the army can go.
	var s := _state([])
	var o := OrdersController.new(s, CROWN)
	var g := MoveGlance.build(o, "kingdom-1", "wildmoor")
	assert_false(bool(g.ok))
	assert_eq(g.lines, ["Wildmoor: can't be ordered", "Crownkeep borders only Westwatch, Highcrag and Rivermarch."])
	assert_true(String(g.full).contains("Wildmoor is not next to Crownkeep. Armies move one neighboring province per turn."), "the rules' words in the paragraph")
	assert_true(String(g.full).contains("Crownkeep borders only Westwatch, Highcrag and Rivermarch"), g.full)
