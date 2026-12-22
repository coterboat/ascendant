extends "res://tests/test_case.gd"
## M3c S-6 (#104) acceptance, tests/test_ai_sieges.gd: the computer in a game with forts and sieges (design/M3C_SIEGES.md
## §8). A 30-turn human-vs-computer session with no refused computer order; constructed positions for each rule of
## §8.2-§8.4; a stand-off that becomes a siege and then a battle at a fort; determinism, and the computer never reading a
## rival's queued orders. The thresholds come from AISieges, the odds from Forecast (the real battle rules).

const F := preload("res://tests/siege_fixtures.gd")
const CROWN := "kingdom"
const CLANS := "beasts"
const SEED := 4242


func _plan(s: GameState, fid: String, rng_seed: int = 7, level: String = "normal") -> Array:
	return AIPlayer.new().plan_orders(s, fid, SeededRNG.new(rng_seed), level)


func _of(orders: Array, kind) -> Array:
	return orders.filter(func(o): return is_instance_of(o, kind))


func _moves_of(orders: Array, army_id: String) -> Array:
	return orders.filter(func(o): return o is MoveOrder and o.army_id == army_id)


func _storms(orders: Array, pid: String) -> Array:
	return orders.filter(func(o): return o is SiegeOrder and o.is_storm() and o.province == pid)


func _sallies(orders: Array) -> Array:
	return orders.filter(func(o): return o is SiegeOrder and o.is_sally())


## Every order is accepted by OrderBook, in the order given.
func _assert_legal(s: GameState, fid: String, orders: Array, what: String) -> void:
	var book := OrderBook.new()
	for o in orders:
		assert_eq(book.submit(s, fid, o), "", "%s: %s is legal" % [what, o.describe()])


# --- a whole session ------------------------------------------------------------------------------

func test_thirty_turns_against_a_scripted_human_with_no_refused_computer_order() -> void:
	for level in AIPlayer.DIFFICULTIES:
		var session := GameSession.new(GameState.with_sieges(SEED), [CROWN, CLANS], SEED, AutoBattleResolver.new(), {CLANS: level})
		var computer := AISeat.new(session, SEED)
		computer.play(session)
		var at_forts := 0  # sieges begun and battles at forts
		for t in 30:
			if session.is_over():
				break
			_human_turn(session)
			assert_eq(session.end_turn(), "")
			computer.play(session)
			for e in session.turn_report().events:
				if e.type == "siege_started" or (e.type == "battle" and e.numbers.has("siege")):
					at_forts += 1
		assert_true(session.turns_played() >= 5, "%s: the game ran (%d turns)" % [level, session.turns_played()])
		assert_eq(computer.rejections(), [], "%s: the session refused none of the computer's orders" % level)
		assert_true(at_forts > 0, "%s: the computer besieged or stormed (%d)" % [level, at_forts])


## The scripted human, as the Crown: its biggest army marches up the northern road to the Clans' capital, and it
## recruits a mix at home every turn. Orders the rules refuse are skipped.
func _human_turn(session: GameSession) -> void:
	var s := session.state()
	var road := ["westwatch", "stonegate", "blackwood", "ebonpeak", "fangridge"]
	for id in ["crossbowmen", "spearmen", "knights", "spearmen"]:
		session.queue_order(RecruitOrder.new(id))
	var t := session.turn_number()
	var lead := ""
	for a in TurnResolver._sorted_armies(s):
		if a.owner == CROWN and a.ruler == null and (lead.is_empty() or a.units.size() > s.find_army(lead).units.size()):
			lead = a.id
	if t <= road.size() and not lead.is_empty():
		session.queue_order(MoveOrder.new(lead, road[t - 1]))


# --- §8.2 besieging and storming ------------------------------------------------------------------

## Turn 6: the Clans (the computer) have besieged the Crown's Stonegate since turn 4 with `clans` units; the Crown's
## other armies are far away.
func _clans_besieging(clans: Array, garrison: Array) -> GameState:
	var s := F.state([
		["kingdom-1", CROWN, "stonegate", garrison],
		["kingdom-2", CROWN, "rivermarch", ["spearmen"]],
		["beasts-1", CLANS, "stonegate", clans],
		["beasts-2", CLANS, "fangridge", F.units("tuskers", 3)],
	], {"stonegate": CROWN, "rivermarch": CROWN, "blackwood": CLANS, "ebonpeak": CLANS})
	s.current_turn = 5
	s.find_province("stonegate").siege_since = 4
	return s


func test_a_storm_at_the_threshold_and_not_below() -> void:
	var shipped := AIPlayer.guard  # the capital guard would call this army home (its own test: test_ai_guard.gd); here its own rule alone is measured
	AIPlayer.guard = ""
	var seen := {"storm": 0, "wait": 0}
	for clans in [F.units("war_bear", 2), F.units("war_bear", 4), F.units("war_bear", 7), F.units("war_bear", 10)]:
		var s := _clans_besieging(clans, F.units("spearmen", 4) + ["knight_captain"])
		var odds := Forecast.storm_odds(s, CLANS, "stonegate")
		var orders := _plan(s, CLANS)
		var stormed := not _storms(orders, "stonegate").is_empty()
		assert_eq(stormed, float(odds.win_rate) >= AISieges.STORM_WIN,
			"%d War Bears: storm odds %.2f against the threshold %.2f" % [clans.size(), odds.win_rate, AISieges.STORM_WIN])
		seen["storm" if stormed else "wait"] += 1
		_assert_legal(s, CLANS, orders, "%d War Bears" % clans.size())
	assert_true(seen.storm > 0 and seen.wait > 0, "both sides of the threshold were tried: %s" % str(seen))
	AIPlayer.guard = shipped


func test_a_relief_stepping_back_does_not_draw_the_computer_into_a_losing_siege() -> void:
	var shipped := AIPlayer.guard  # the capital guard would call this army home (its own test: test_ai_guard.gd); here its own rule alone is measured
	AIPlayer.guard = ""
	# The Clans' army at Blackwood could besiege Stonegate: it would lose a storm, but it beats the garrison in the
	# open. A strong Crown army stands 1, 2 or 3 moves away; it is a reason not to besiege while it is within REACH moves.
	for spot in [["westwatch", false], ["crownkeep", false], ["rivermarch", true]]:
		spot[1] = _dist(F.state([]), spot[0], "stonegate") > AISieges.REACH
		var s := F.state([
			["kingdom-1", CROWN, "stonegate", F.units("spearmen", 6) + F.units("crossbowmen", 3) + ["knight_captain"]],
			["kingdom-2", CROWN, spot[0], F.units("knights", 8) + ["knight_captain"]],
			["beasts-1", CLANS, "blackwood", F.units("tuskers", 12)],
			["beasts-2", CLANS, "fangridge", F.units("tuskers", 3)],
		], {"stonegate": CROWN, "westwatch": CROWN, "rivermarch": CROWN, "blackwood": CLANS})
		s.current_turn = 5
		assert_true(float(Forecast.storm_odds(s, CLANS, "stonegate", [MoveOrder.new("beasts-1", "stonegate")]).win_rate) < AISieges.STORM_WIN,
			"a storm from the march isn't on")
		var orders := _plan(s, CLANS)
		assert_true(_storms(orders, "stonegate").is_empty())
		var into := _moves_of(orders, "beasts-1").filter(func(o): return o.to == "stonegate")
		assert_eq(not into.is_empty(), spot[1], "a relief army at %s (%d moves away): %s" % [spot[0],
			_dist(s, spot[0], "stonegate"), "besiege" if spot[1] else "don't besiege"])
		_assert_legal(s, CLANS, orders, spot[0])
	AIPlayer.guard = shipped


func _dist(s: GameState, a: String, b: String) -> int:
	var seen := {a: 0}
	var queue := [a]
	while not queue.is_empty():
		var at: String = queue.pop_front()
		for n in s.find_province(at).neighbors:
			if not seen.has(n):
				seen[n] = int(seen[at]) + 1
				queue.append(n)
	return int(seen.get(b, 99))


func test_engines_are_recruited_into_an_army_at_the_forward_keep_and_marched_to_the_siege() -> void:
	var s := F.state([
		["kingdom-1", CROWN, "stonegate", F.units("spearmen", 6) + F.units("crossbowmen", 3) + ["knight_captain"]],
		["kingdom-2", CROWN, "rivermarch", ["spearmen"]],
		["beasts-1", CLANS, "stonegate", F.units("tuskers", 12)],
		["beasts-2", CLANS, "blackwood", F.units("tuskers", 3)],
		["beasts-3", CLANS, "fangridge", F.units("tuskers", 3)],
	], {"stonegate": CROWN, "rivermarch": CROWN, "blackwood": CLANS, "ebonpeak": CLANS})
	s.current_turn = 5
	s.find_province("stonegate").siege_since = 4
	F.rich(s, CLANS, 200)
	var engine := String(FortData.engine_for(CLANS).id)
	var orders := _plan(s, CLANS)
	assert_true(_storms(orders, "stonegate").is_empty(), "not a storm this turn: the engines are for a siege that goes on")
	var bought := orders.filter(func(o): return o is RecruitOrder and o.unit_type_id == engine)
	assert_false(bought.is_empty(), "Wallbreakers are bought")
	for o in bought:
		assert_eq(o.at, "blackwood", "at the forward keep next to the siege")
	var troops := SiegeRules.troops([s.find_army("beasts-1"), s.find_army("beasts-2")])
	assert_true(bought.size() <= troops / int(FortData.SIEGE.troops_per_engine), "never beyond 1 for every 5 troops")
	assert_true(bought.size() <= AISieges.ENGINES_AT_KEEP)
	_assert_legal(s, CLANS, orders, "engines")
	# Resolved, the engines ride with the army at Blackwood, which marches to the siege next turn.
	var r := F.resolve(s, {CLANS: orders}, true)
	var carrier: Army = r.new_state.find_army("beasts-2")
	assert_true(carrier != null and carrier.engines == bought.size(), "the army at Blackwood carries them")
	var next := _plan(r.new_state, CLANS)
	assert_false(_moves_of(next, "beasts-2").filter(func(o): return o.to == "stonegate").is_empty(), "and marches them to the siege")
	_assert_legal(r.new_state, CLANS, next, "the march")


# --- §8.3 defending forts -------------------------------------------------------------------------

func test_relief_and_sally_go_together_and_the_ruler_stays_inside() -> void:
	var s := GameState.with_sieges(SEED, {}, {"rulers": true})
	var king := RulerRules.ruler_army(s, CROWN)
	var beast := RulerRules.ruler_army(s, CLANS)
	s.armies.clear()
	king.location = "stonegate"
	s.armies.append(king)
	s.armies.append(beast)
	s.armies.append(F.army(s, ["kingdom-11", CROWN, "stonegate", F.units("spearmen", 3)]))
	s.armies.append(F.army(s, ["kingdom-12", CROWN, "westwatch", F.units("knights", 6) + ["knight_captain"]]))
	s.armies.append(F.army(s, ["beasts-11", CLANS, "stonegate", F.units("tuskers", 5)]))
	for pid in ["stonegate", "westwatch"]:
		s.find_province(pid).owner = CROWN
	s.current_turn = 5
	s.find_province("stonegate").siege_since = 4
	var garrison := ["kingdom-11"]
	var odds := Forecast.relief_odds(s, CROWN, MoveOrder.new("kingdom-12", "stonegate"), garrison)
	assert_true(float(odds.win_rate) >= AISieges.RELIEF_WIN, "the position is one to relieve: %s" % odds.text)
	var orders := _plan(s, CROWN)
	assert_false(_moves_of(orders, "kingdom-12").filter(func(o): return o.to == "stonegate").is_empty(), "the relief marches in")
	var sallies := _sallies(orders)
	assert_eq(sallies.size(), 1, "one sally")
	assert_eq(sallies[0].army_id, "kingdom-11")
	assert_eq(sallies[0].with_army, "kingdom-12", "tied to the relief")
	assert_true(_moves_of(orders, king.id).is_empty() and sallies.filter(func(o): return o.army_id == king.id).is_empty(),
		"the ruler stays inside")
	_assert_legal(s, CROWN, orders, "relief and sally")


func test_a_hopeless_keep_is_abandoned_the_turn_before_its_breach() -> void:
	# The Crown's other army is at Rivermarch, 3 moves from Stonegate: no relief can come within REACH turns.
	var s := F.state([
		["kingdom-1", CROWN, "stonegate", ["spearmen"]],
		["kingdom-2", CROWN, "rivermarch", ["spearmen"]],
		["beasts-1", CLANS, "stonegate", F.units("tuskers", 20)],
		["beasts-2", CLANS, "fangridge", F.units("tuskers", 3)],
	], {"stonegate": CROWN, "westwatch": CROWN, "rivermarch": CROWN, "blackwood": CLANS})
	s.current_turn = 5
	var p := s.find_province("stonegate")
	p.siege_since = 4
	p.walls = 2  # 20 troops drop them by 3: breached at the end of this turn
	assert_true(Forecast.breach_odds(s, CROWN, "stonegate").win_rate < AISieges.ABANDON_ODDS, "hopeless in the open")
	var orders := _plan(s, CROWN)
	assert_true(_dist(s, "rivermarch", "stonegate") > AISieges.REACH, "out of the relief horizon")
	var out := _moves_of(orders, "kingdom-1")
	assert_eq(out.size(), 1, "the garrison leaves")
	assert_true(_sallies(orders).is_empty())
	_assert_legal(s, CROWN, orders, "abandon")
	# With a relief within REACH moves (Westwatch, or Crownkeep through it) it holds instead.
	var near: String = ["westwatch", "crownkeep"].filter(func(id): return _dist(s, id, "stonegate") == AISieges.REACH)[0]
	s.find_army("kingdom-2").location = near
	orders = _plan(s, CROWN)
	assert_true(_moves_of(orders, "kingdom-1").is_empty(), "a relief could come: hold")


func test_a_garrison_stays_in_a_keep_an_enemy_can_reach() -> void:
	var s := F.state([
		["kingdom-1", CROWN, "stonegate", F.units("knights", 4)],
		["kingdom-2", CROWN, "crownkeep", F.units("spearmen", 6)],
		["beasts-1", CLANS, "blackwood", F.units("tuskers", 3)],
		["beasts-2", CLANS, "blackwood", F.units("tuskers", 3)],
		["beasts-3", CLANS, "fangridge", F.units("war_bear", 6)],
	], {"stonegate": CROWN, "blackwood": CLANS, "ebonpeak": CLANS})
	s.current_turn = 5
	var orders := _plan(s, CLANS)
	var staying := ["beasts-1", "beasts-2"].filter(func(id): return _moves_of(orders, id).is_empty())
	assert_false(staying.is_empty(), "at least one army stays in Blackwood, which the Crown can reach")
	_assert_legal(s, CLANS, orders, "garrison")


# --- newcomer round 3: the capital is kept within reach -------------------------------------------

## Turn 15 of newcomer round 3's game, cut down: the Clans' main army at Blackwood (two moves from Fangridge, through Ebonpeak), a
## small garrison at home, and the Crown's army at Wildmoor, two moves from Fangridge through Ironspike. Attacking Wildmoor is a
## likely win, but if the Crown marches to Ironspike instead, the main army ends the turn at Wildmoor, two moves from home, and
## next turn the Crown walks past it into Fangridge (t16: "take the empty citadel"). `clans_at_ironspike` puts a Clans army on
## the Crown's road instead.
func _turn_15(clans_at_ironspike: Array = []) -> GameState:
	var specs := [
		["beasts-1", CLANS, "blackwood", F.units("war_bear", 8) + F.units("tuskers", 8) + ["warchief"]],
		["beasts-2", CLANS, "fangridge", F.units("fangthrowers", 2)],
		["kingdom-1", CROWN, "wildmoor", F.units("knights", 6) + F.units("spearmen", 6) + ["knight_captain"]],
		["kingdom-2", CROWN, "crownkeep", F.units("spearmen", 3)],
	]
	if not clans_at_ironspike.is_empty():
		specs.append(["beasts-3", CLANS, "ironspike", clans_at_ironspike])
	var s := F.state(specs, {"blackwood": CLANS, "ebonpeak": CLANS, "ironspike": CLANS, "bloodfen": CLANS, "wildmoor": CROWN})
	s.current_turn = 14
	return s


func _covering(ai: AIPlayer) -> Array:
	return ai.last_plan_notes().filter(func(n): return String(n).begins_with("Covering Fangridge:") or String(n).begins_with("Guarding Fangridge:"))


func test_the_main_army_comes_back_within_reach_of_an_open_capital() -> void:
	var s := _turn_15()
	assert_eq(_dist(s, "wildmoor", "fangridge"), 2, "the Crown is two moves from Fangridge")
	assert_eq(_dist(s, "blackwood", "fangridge"), 2, "and so is the main army")
	var ai := AIPlayer.new()
	var orders := ai.plan_orders(s, CLANS, SeededRNG.new(7), "normal")
	var main := _moves_of(orders, "beasts-1")
	assert_eq(main.size(), 1, "the main army moves: %s" % [orders.map(func(o): return o.describe())])
	assert_eq(String(main[0].to), "ebonpeak", "it ends the turn next to Fangridge, where a recall reaches it next turn")
	assert_true(_moves_of(orders, "beasts-2").is_empty(), "the garrison stays home")
	for o in _of(orders, RecruitOrder):
		assert_true(String(o.at).is_empty() or String(o.at) == "fangridge", "this turn's recruits stay at the capital: %s" % o.describe())
	var why := _covering(ai)
	assert_eq(why.size(), 1, "the note says why: %s" % [ai.last_plan_notes()])
	assert_true(String(why[0]).contains("Wildmoor") and String(why[0]).contains("Ebonpeak") and String(why[0]).contains("calling off the attack on Wildmoor"),
		String(why[0]))
	assert_false(ai.last_plan_notes().any(func(n): return String(n).begins_with("Attacking the enemy at Wildmoor ")), "no note for the attack it called off")
	assert_eq(int(ai.last_plan_stats().get("covers", 0)), 1)
	_assert_legal(s, CLANS, orders, "cover")
	# The same view and dice give the same orders: no draw is made for it.
	var again := AIPlayer.new().plan_orders(_turn_15(), CLANS, SeededRNG.new(7), "normal")
	assert_eq(again.map(func(o): return o.describe()), orders.map(func(o): return o.describe()), "deterministic")


func test_the_capital_falls_no_more_to_the_newcomers_march() -> void:
	# Both turns played: the Crown marches to Ironspike while the Clans plan turn 15, then on to Fangridge, storming from the march.
	var s := _turn_15()
	var r1 := TurnResolver.resolve(s, {CROWN: [MoveOrder.new("kingdom-1", "ironspike")], CLANS: _plan(s, CLANS)}, 11, AutoBattleResolver.new())
	var t16: GameState = r1.new_state
	assert_eq(t16.find_province("fangridge").owner, CLANS)
	assert_false(t16.armies.filter(func(a): return a.owner == CLANS and int(_dist(t16, a.location, "fangridge")) <= 1).is_empty(),
		"armies in or next to Fangridge")
	var crown := [MoveOrder.new("kingdom-1", "fangridge"), SiegeOrder.storm("fangridge")]
	var r2 := TurnResolver.resolve(t16, {CROWN: crown, CLANS: _plan(t16, CLANS, 8)}, 12, AutoBattleResolver.new())
	assert_eq(r2.new_state.find_province("fangridge").owner, CLANS, "Fangridge holds")


func test_a_road_barred_by_our_army_needs_no_cover() -> void:
	# A Clans army at Ironspike stands on the Crown's only road to Fangridge's neighbours: whatever the main army does, the Crown can't
	# reach a province next to Fangridge without meeting it, so nothing is called back.
	var ai := AIPlayer.new()
	ai.plan_orders(_turn_15(F.units("war_bear", 10) + F.units("tuskers", 6) + ["warchief"]), CLANS, SeededRNG.new(7), "normal")
	assert_eq(_covering(ai), [], "no cover: %s" % [ai.last_plan_notes()])


# --- newcomer round 4: the storm on the capital, by its own odds -----------------------------------

## Turn 12 of newcomer round 4's game, cut down: the Crown's 27 units in Crownkeep's citadel (walls 9), the Clans' `clans` units at
## Westwatch, next door.
func _turn_12(clans: int) -> GameState:
	var crown := F.units("crossbowmen", 11) + F.units("knights", 10) + F.units("spearmen", 6)
	var mix := ["war_bear", "war_bear", "tuskers"]
	var theirs := []
	for i in clans:
		theirs.append(mix[i % mix.size()])
	var s := F.state([["kingdom-1", CROWN, "crownkeep", crown.slice(0, 14)], ["kingdom-3", CROWN, "crownkeep", crown.slice(14)],
		["beasts-5", CLANS, "westwatch", theirs]], {"westwatch": CLANS, "stonegate": CLANS})
	s.current_turn = 11
	return s


func _holding_note(ai: AIPlayer) -> String:
	for n in ai.last_plan_notes():
		if String(n).begins_with("Holding Crownkeep:") or String(n).begins_with("Recalling"):
			return String(n)
	return ""


func test_the_capital_s_defence_is_judged_by_the_storm_s_own_forecast() -> void:
	for clans in [27, 35]:
		var s := _turn_12(clans)
		var st := s.deep_copy([])
		var storm := Forecast.storm_odds(st, CLANS, "crownkeep", [MoveOrder.new("beasts-5", "crownkeep")], [], CROWN)
		assert_true(storm.get("ok", false), "the storm has a forecast: %s" % storm)
		var ai := AIPlayer.new()
		ai.plan_orders(s, CROWN, SeededRNG.new(7), "normal")
		var note := _holding_note(ai)
		var words := "%s, %d%%" % [String(storm.label), roundi(float(storm.win_rate) * 100.0)]
		assert_true(note.contains("(odds as defender: %s)" % words), "%d Clans units: the note has the storm's own odds (%s): %s" % [clans, words, ai.last_plan_notes()])
	# The cliff the rough guess missed: 27 hold against 20 and fall to 35.
	var even := Forecast.storm_odds(_turn_12(20), CLANS, "crownkeep", [MoveOrder.new("beasts-5", "crownkeep")], [], CROWN)
	var outnumbered := Forecast.storm_odds(_turn_12(35), CLANS, "crownkeep", [MoveOrder.new("beasts-5", "crownkeep")], [], CROWN)
	assert_true(float(even.win_rate) > float(outnumbered.win_rate) + 0.3, "%s vs %s" % [even.win_rate, outnumbered.win_rate])


func test_a_garrison_is_thinned_only_when_the_storm_s_forecast_says_the_rest_hold() -> void:
	# 20 Clans units next door: by the rough guess (the walls at 2.9 times) the Crown's 1st alone (14 units) is plenty and the other
	# 13 could go; by the storm's forecast 14 fall to 20, so both armies stay.
	var s := _turn_12(20)
	var thin := Forecast.storm_odds(_scratch_with_only(s, "kingdom-1"), CLANS, "crownkeep", [MoveOrder.new("beasts-5", "crownkeep")], [], CROWN)
	assert_true(float(thin.win_rate) < AIPlayer.SALLY_WIN, "14 alone: %s" % thin.get("win_rate"))
	var ai := AIPlayer.new()
	var orders := ai.plan_orders(s, CROWN, SeededRNG.new(7), "normal")
	assert_true(_moves_of(orders, "kingdom-1").is_empty() and _moves_of(orders, "kingdom-3").is_empty(),
		"the whole garrison holds: %s" % [orders.map(func(o): return o.describe())])
	assert_false(ai.last_plan_notes().any(func(n): return String(n).contains("is safe without")), "%s" % [ai.last_plan_notes()])


## A computer game of round 4's doom-stack (seed 29, turn 11), cut down: 7 Spearmen in Crownkeep, five Crown armies (18 units) at
## Westwatch next door, and the Clans' 14 at Rivermarch, next door too. The computer recalled 2 armies "at 88%", counting them
## inside the walls; they met the Clans outside the walls, lost, and the 7 lost the storm.
func _recall_turn() -> GameState:
	var s := F.state([
		["kingdom-9", CROWN, "crownkeep", F.units("spearmen", 7)],
		["kingdom-1", CROWN, "westwatch", F.units("crossbowmen", 3) + F.units("spearmen", 2)],
		["kingdom-4", CROWN, "westwatch", F.units("knights", 2) + ["crossbowmen"]],
		["kingdom-6", CROWN, "westwatch", ["crossbowmen", "spearmen"]],
		["kingdom-7", CROWN, "westwatch", F.units("crossbowmen", 2) + ["knights", "spearmen"]],
		["kingdom-8", CROWN, "westwatch", F.units("knights", 2) + F.units("crossbowmen", 2)],
		["beasts-3", CLANS, "rivermarch", F.units("tuskers", 5) + ["war_bear"]],
		["beasts-1", CLANS, "rivermarch", F.units("war_bear", 4) + F.units("tuskers", 2) + ["warchief"]],
		["beasts-5", CLANS, "rivermarch", ["fangthrowers", "tuskers"]],
	], {"westwatch": CROWN, "highcrag": CROWN, "rivermarch": CLANS})
	s.current_turn = 10
	return s


func test_a_recall_is_judged_as_the_relief_battle_outside_the_walls_it_is() -> void:
	var s := _recall_turn()
	var ai := AIPlayer.new()
	var orders := ai.plan_orders(s, CROWN, SeededRNG.new(7), "normal")
	var called := orders.filter(func(o): return o is MoveOrder and o.to == "crownkeep")
	var notes := ai.last_plan_notes().filter(func(n): return String(n).begins_with("Gathering against the Thornmane Clans' "))
	assert_eq(notes.size(), 1, "the note says it gathers, in plain words: %s" % [ai.last_plan_notes()])
	assert_true(String(notes[0]).contains("outside the walls") and String(notes[0]).contains("Rivermarch"), String(notes[0]))
	# Its odds are the storm's own, the recalled armies fighting outside first: more of them come than counting them inside called for.
	var relief := called.map(func(o): return o.army_id)
	var st := s.deep_copy([])
	var odds := Forecast.storm_odds(st, CLANS, "crownkeep", [MoveOrder.new("beasts-1", "crownkeep"), MoveOrder.new("beasts-3", "crownkeep"),
		MoveOrder.new("beasts-5", "crownkeep")], relief, CROWN)
	assert_true(String(notes[0]).contains("%d%%" % roundi(float(odds.win_rate) * 100.0)), "%s vs %s" % [notes[0], odds.win_rate])
	assert_true(called.size() > 2, "more than the two the old count called: %s" % [orders.map(func(o): return o.describe())])
	_assert_legal(s, CROWN, orders, "recall")
	# Easy keeps the old count (every recalled army counted inside).
	var easy := AIPlayer.new()
	easy.plan_orders(_recall_turn(), CROWN, SeededRNG.new(7), "easy")
	assert_false(easy.last_plan_notes().any(func(n): return String(n).begins_with("Gathering against")), "%s" % [easy.last_plan_notes()])


func _scratch_with_only(s: GameState, army_id: String) -> GameState:
	var c := s.deep_copy([])
	c.armies = c.armies.filter(func(a): return a.owner != CROWN or a.id == army_id)
	return c


# --- §8.4 recruiting and building -----------------------------------------------------------------

func test_the_palisade_site_is_the_one_nearest_the_enemy_capital() -> void:
	var owners := {"westwatch": CROWN, "highcrag": CROWN, "rivermarch": CROWN, "greenglade": CROWN, "thornvale": CROWN}
	var s := F.state([["kingdom-1", CROWN, "crownkeep", F.units("spearmen", 6)], ["beasts-1", CLANS, "fangridge", F.units("tuskers", 6)]], owners)
	F.rich(s, CROWN, 120)
	s.current_turn = AISieges.FORTIFY_TURN - 1
	var orders := _plan(s, CROWN)
	var fortify := _of(orders, FortifyOrder)
	# Greenglade and Thornvale are both two moves from Crownkeep and three from Fangridge: the richer one, Greenglade.
	assert_eq(fortify.size(), 1, "a palisade is ordered from turn %d" % AISieges.FORTIFY_TURN)
	assert_eq(fortify[0].province, "greenglade")
	_assert_legal(s, CROWN, orders, "fortify")
	# An enemy army next to Greenglade: Thornvale instead.
	s.armies.append(F.army(s, ["beasts-2", CLANS, "deepwood", ["tuskers"]]))
	assert_eq(_of(_plan(s, CROWN), FortifyOrder)[0].province, "thornvale")
	# Not before the turn.
	s.current_turn = AISieges.FORTIFY_TURN - 2
	assert_true(_of(_plan(s, CROWN), FortifyOrder).is_empty(), "not before turn %d" % AISieges.FORTIFY_TURN)


func test_recruits_go_to_the_forward_fort_when_the_capital_is_safe() -> void:
	var s := F.state([["kingdom-1", CROWN, "crownkeep", F.units("spearmen", 6)], ["kingdom-2", CROWN, "stonegate", F.units("spearmen", 2)],
		["beasts-1", CLANS, "fangridge", F.units("tuskers", 6)]], {"stonegate": CROWN, "westwatch": CROWN})
	F.rich(s, CROWN, 150)
	s.current_turn = 2
	var orders := _plan(s, CROWN)
	var at_gate := orders.filter(func(o): return o is RecruitOrder and o.at == "stonegate")
	assert_false(at_gate.is_empty(), "the forward keep musters recruits")
	assert_true(at_gate.size() <= SiegeRules.recruit_limit(2), "within its limit")
	_assert_legal(s, CROWN, orders, "recruits at forts")


# --- §8.4 stand-offs ------------------------------------------------------------------------------

func test_a_stand_off_becomes_a_siege_within_6_turns_and_a_battle_at_a_fort_within_12() -> void:
	# Both capitals stacked, as in the games #94 broke up. Each faction's pile is 20 turns of its income or more
	# (the Crown's largely gold, the Clans' in units on a small realm), and the Crown's army is the stronger.
	var s := GameState.with_sieges(SEED)
	s.armies.clear()
	s.armies.append(F.army(s, ["kingdom-1", CROWN, "crownkeep", F.units("spearmen", 14) + F.units("crossbowmen", 10) + F.units("knights", 12) + ["knight_captain"]]))
	s.armies.append(F.army(s, ["beasts-1", CLANS, "fangridge", F.units("tuskers", 10) + F.units("fangthrowers", 10) + F.units("war_bear", 4) + ["warchief"]]))
	for pid in ["westwatch", "stonegate", "highcrag", "rivermarch"]:
		s.find_province(pid).owner = CROWN
	s.find_province("blackwood").owner = CLANS
	s.find_faction(CROWN).gold = 450
	s.find_faction(CLANS).gold = 100
	assert_false(AIPlayer.standoff_info(s, CROWN).is_empty(), "the Crown is in a stand-off")
	assert_false(AIPlayer.standoff_info(s, CLANS).is_empty(), "so are the Clans")
	var session := GameSession.new(s, [CROWN, CLANS], SEED, AutoBattleResolver.new(), {CROWN: "normal", CLANS: "normal"})
	var computer := AISeat.new(session, SEED)
	var first_siege := 0
	var first_battle := 0
	for t in 12:
		if session.is_over():
			break
		computer.play(session)
		for e in session.turn_report().events:
			if e.type == "siege_started" and first_siege == 0:
				first_siege = session.turns_played()
			if e.type == "battle" and e.numbers.has("siege") and first_battle == 0:
				first_battle = session.turns_played()
	assert_eq(computer.rejections(), [])
	assert_true(first_siege > 0 and first_siege <= 6, "a siege by turn 6 (turn %d)" % first_siege)
	assert_true(first_battle > 0 and first_battle <= 12, "a battle at a fort by turn 12 (turn %d)" % first_battle)


# --- determinism and privacy ----------------------------------------------------------------------

func test_the_same_seed_gives_the_same_orders_and_a_rivals_orders_are_never_read() -> void:
	var s := _clans_besieging(F.units("war_bear", 4), F.units("spearmen", 4) + ["knight_captain"])
	var a := _plan(s, CLANS, 11).map(func(o): return o.to_dict())
	var b := _plan(s, CLANS, 11).map(func(o): return o.to_dict())
	assert_eq(a, b, "the same state and seed give the same orders")
	# A session where the human (the Crown, seat 1) queues different orders: the computer's are the same.
	var plans := []
	for human in [[], [SiegeOrder.sally("kingdom-1"), RecruitOrder.new("spearmen")]]:
		var session := GameSession.new(s, [CROWN, CLANS], SEED, AutoBattleResolver.new(), {CLANS: "normal"})
		for o in human:
			session.queue_order(o)
		assert_eq(session.end_turn(), "")
		var computer := AISeat.new(session, SEED)
		computer.play(session)
		plans.append(session.history().back().orders.get(CLANS, []))
	assert_eq(plans[0], plans[1], "the computer's orders don't depend on the human's queued orders")


## Ticket 03 (the computer overrated walls with a small garrison: "likely win, 92%", then lost the storm): a besieged capital's
## defence is judged by the storm's own forecast at the walls as they stand, not the walls-only rough guess, and the note says it.
func _capital_besieged(garrison: int, clans: int) -> GameState:
	var crown := F.units("crossbowmen", 11) + F.units("knights", 10) + F.units("spearmen", 6)
	var mix := ["war_bear", "tuskers", "tuskers"]
	var theirs := []
	for i in clans:
		theirs.append(mix[i % mix.size()])
	var s := F.state([["kingdom-1", CROWN, "crownkeep", crown.slice(0, garrison)], ["beasts-5", CLANS, "crownkeep", theirs],
		["beasts-2", CLANS, "fangridge", F.units("tuskers", 3)]], {"westwatch": CLANS})
	s.current_turn = 11
	s.find_province("crownkeep").siege_since = 10
	return s


func test_a_besieged_capital_is_judged_by_the_storm_s_forecast_not_the_walls_alone() -> void:
	for spec in [[6, 40], [20, 30], [27, 35], [27, 20]]:
		var s := _capital_besieged(spec[0], spec[1])
		var storm := Forecast.storm_odds(s.deep_copy([]), CLANS, "crownkeep", [], [], CROWN)
		assert_true(storm.get("ok", false), "%s: the storm has a forecast: %s" % [spec, storm])
		var ai := AIPlayer.new()
		ai.plan_orders(s, CROWN, SeededRNG.new(7), "normal")
		var sallied := ai.last_plan_notes().any(func(n): return String(n).begins_with("Sallying out of Crownkeep"))
		if sallied:
			continue  # a garrison strong enough to sally is judged by its sally's odds
		assert_true(absf(float(ai._home_rate) - float(storm.win_rate)) < 0.001, "%s: the defence is the storm's own odds" % [spec])
		var holding := ai.last_plan_notes().filter(func(n): return String(n).begins_with("Holding Crownkeep against the siege"))
		assert_eq(holding.size(), 1, "%s: %s" % [spec, ai.last_plan_notes()])
		assert_true(String(holding[0]).contains("If they storm it now, our odds as defender: %s" % AIPlayer._odds_words(float(storm.win_rate))),
			String(holding[0]))
	# The ticket's case: 6 behind full citadel walls against a 40-strong siege is not a likely win.
	var small := AIPlayer.new()
	small.plan_orders(_capital_besieged(6, 40), CROWN, SeededRNG.new(7), "normal")
	assert_true(float(small._home_rate) < 0.5, "6 against 40: %s" % small._home_rate)
	# 20 against 30: the walls-only guess said close to even; the storm's forecast says a likely loss.
	var mid := AIPlayer.new()
	mid.plan_orders(_capital_besieged(20, 30), CROWN, SeededRNG.new(7), "normal")
	assert_true(float(mid._home_rate) < 0.25, "20 against 30: %s" % mid._home_rate)
