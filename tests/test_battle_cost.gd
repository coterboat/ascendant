extends "res://tests/test_case.gd"
## Newcomer round 4: a storm at "likely win · won 24 of 24" cost about 40% of the army's hit points, with no hint. The same test battles
## that give the odds now measure what winning costs (AutoBattleResolver.win_cost / add_cost: the average of the won ones, as each left
## the army), and the one odds format says it: the paragraphs and order lines (Forecast.odds_text: "...; if you win, you lose about 45% of
## your hit points (about 9 of your 37 fighters fall)"), the fight glance's odds line (Forecast.odds_line) and the besiege glance's storm
## line in the strip's 40 characters (Forecast.odds_tight: "Storm: likely win 24/24 · lose ~45% hp"). Not for a likely loss.
## Checked on the round's own turn-12 save (tests/fixtures/newcomer4_turn12_save.json) against the storm it then fought.

const SAVE := "res://tests/fixtures/newcomer4_turn12_save.json"
const Watch := preload("res://ui/battle/battle_watch.gd")
const CLANS := "beasts"
const CROWN := "kingdom"
const STRIP_MAX := 40


func _session() -> GameSession:
	var save = JSON.parse_string(FileAccess.get_file_as_string(SAVE))
	var r := SaveGame.restore(save, AutoBattleResolver.new())
	assert_eq(r.errors, [], "the save loads")
	return r.session


func test_the_storm_of_crownkeep_says_what_it_costs_and_the_real_storm_cost_about_that() -> void:
	var session := _session()
	var s := session.state()
	var moves := [MoveOrder.new("beasts-5", "crownkeep"), MoveOrder.new("beasts-2", "crownkeep")]
	var odds := Forecast.storm_odds(s, CLANS, "crownkeep", moves)
	assert_eq([String(odds.label), int(odds.wins)], ["likely win", 24], "the forecast the newcomer saw: likely win, 24 of 24")
	assert_true(odds.has("cost"), "and now what winning costs")
	var c: Dictionary = odds.cost
	assert_eq(int(c.fighters), 37, "the 37 fighters the storm brings")
	assert_eq(int(c.battles), 24, "the average of the 24 won test battles")
	# The real storm (the recorded battle) cost 710 -> 369 hp (48%) and 9 fighters.
	var real: Dictionary = Watch.load_fixture("newcomer4_storm").report.sides[0]
	var real_pct := roundi(100.0 * (int(real.hp_start) - int(real.hp_end)) / float(real.hp_start))
	assert_true(absi(int(c.hp_pct) - real_pct) <= 12, "the forecast's %d%% is about the real %d%%" % [int(c.hp_pct), real_pct])
	assert_true(absi(int(c.fell) - int(real.fighters_lost)) <= 4, "and its %d fallen about the real %d" % [int(c.fell), int(real.fighters_lost)])
	var text := Forecast.odds_text(odds)
	assert_true(text.begins_with("likely win · won 24 of 24 test battles; if you win, about %d of your 37 fighters fall (you lose about %d%% of your hit points)"
		% [int(c.fell), int(c.hp_pct)]), text)


func test_the_glance_and_the_order_line_say_it_within_their_lines() -> void:
	var session := _session()
	var o := OrdersController.new(session.state(), CLANS, session)
	assert_eq(o.queue_move("beasts-2", "crownkeep"), "", "the ruler's army marches first")
	var g := MoveGlance.build(o, "beasts-5", "crownkeep")
	assert_eq(String(g.kind), "besiege")
	assert_true((g.lines as Array).size() <= ForecastGlance.MAX_LINES, "three short lines: %s" % [g.lines])
	var march := o.march_odds("beasts-5", "crownkeep")
	assert_eq(g.lines[2], "Storm: %s" % Forecast.odds_tight(march.odds), "the storm line is the one odds function's")
	assert_true(String(g.lines[2]).begins_with("Storm: likely win 24/24 · ~%d of %d fall" % [int(march.odds.cost.fell), int(march.odds.cost.fighters)]), g.lines[2])
	for line in g.lines:
		assert_true(String(line).length() <= STRIP_MAX, "fits the march strip: %s" % line)
	assert_true(String(g.full).contains(Forecast.cost_words(march.odds)), "the \"i\" says it in full: %s" % g.full)
	# Ordered, with Storm now ticked: the order's paragraph says it too.
	assert_eq(o.queue_move("beasts-5", "crownkeep"), "")
	assert_eq(o.set_storm("crownkeep", true), "")
	var storm := FortView.siege_odds("storm", o.view_state(), CLANS, "crownkeep", o.orders())
	assert_true(FortView.odds_text(storm).contains("if you win, about") and FortView.odds_text(storm).contains("of your hit points"), FortView.odds_text(storm))


func test_a_plain_fight_glance_says_its_cost_and_a_likely_loss_does_not() -> void:
	var s := GameState.new(5)
	s.find_army("beasts-1").location = "westwatch"
	var o := OrdersController.new(s, CROWN)
	var odds := Forecast.battle_odds(s, CROWN, ["kingdom-1"], "westwatch")
	var g := MoveGlance.build(o, "kingdom-1", "westwatch")
	assert_eq(String(g.kind), "fight")
	if String(odds.label) != "likely loss":
		assert_true(odds.has("cost"), "a battle it can win has a cost: %s" % odds.label)
		assert_eq(g.lines[1], Forecast.odds_line(odds))
		assert_true(String(g.lines[1]).ends_with(Forecast.cost_short(odds)), g.lines[1])
		assert_true(String(g.lines[1]).contains("fall"), "newcomer round 8: the line says how many fighters fall: %s" % g.lines[1])
		assert_true(String(g.lines[1]).length() <= 44, "fits the card's line: %s" % g.lines[1])
	# Twice as many Clans: a likely loss says the whole army goes, not a cost of winning.
	var a := s.find_army("beasts-1")
	for k in 3:
		a.units.append_array(a.units.duplicate())
	var worse := Forecast.battle_odds(s, CROWN, ["kingdom-1"], "westwatch")
	assert_eq(String(worse.label), "likely loss", "the setup")
	assert_eq(Forecast.cost_words(worse), "", "no cost of winning for a likely loss")
	# Newcomer round 5: with its main reason in place of a cost, where it fits ("likely loss · won 0 of 24 · 25 fighters to your 4").
	assert_true(Forecast.odds_line(worse).ends_with(Forecast.why_short(worse)), "its line is the odds and why: %s" % Forecast.odds_line(worse))
	assert_true(Forecast.odds_line(worse).length() <= 56, Forecast.odds_line(worse))


func test_the_cost_is_the_average_of_the_won_test_battles() -> void:
	var s := GameState.new(5)
	s.find_army("beasts-1").location = "westwatch"
	var odds := Forecast.battle_odds(s, CROWN, ["kingdom-1"], "westwatch")
	if not odds.has("cost"):
		assert_eq(int(odds.wins), 0, "only a battle never won has no cost")
		return
	# Fight the same test battles by hand.
	var sides := [{"faction": "beasts", "armies": [s.find_army("beasts-1")]}, {"faction": CROWN, "armies": [s.find_army("kingdom-1")]}]
	var ctx := {"kind": "province", "defender": "beasts", "province": s.find_province("westwatch"), "province_ids": ["westwatch"], "state": s}
	var lost := 0.0
	var fell := 0
	var won := 0
	for i in AutoBattleResolver.ODDS_SAMPLES:
		var r := AutoBattleResolver.fight(sides, ctx, SeededRNG.new(AutoBattleResolver.odds_seed(i)))
		if r.result.winner != CROWN:
			continue
		won += 1
		var hp0 := 0
		var hp1 := 0
		for side in r.sides:
			if side.faction == CROWN:
				for f in side.fighters:
					hp0 += int(f.hp0)
					hp1 += int(f.hp) if f.alive else 0
					fell += 0 if f.alive else 1
		lost += float(hp0 - hp1) / hp0
	assert_eq(won, int(odds.wins), "the same test battles")
	assert_eq(int(odds.cost.hp_pct), roundi(100.0 * lost / won), "the hp share is their average")
	assert_eq(int(odds.cost.fell), roundi(float(fell) / won), "and the fallen too")


func test_the_codex_explains_the_cost() -> void:
	var text := RulesCodex.text("battle_odds")
	assert_true(text.contains("what winning costs") and text.contains("about 9 of your 37 fighters fall"), text)
