extends "res://tests/test_case.gd"
## Ticket 15 (docs/tickets-1210/15-arriving-alone-outside-walls.md), the owner's ruling of 2026-12-11: "an arriving stack fights with
## the garrison". When the owner's armies arrive at their own fort with its walls standing and a garrison inside, and an enemy is there
## or arrives too, the open battle outside the walls (SiegeRules.next_battle) has the whole garrison beside the arrivals: the garrison
## from inside with its +2 cover, the arrivals with none, exactly as a relief with every garrison army sallying. Both sides of the rule:
## an empty fort, an enemy fort, a garrison with no arrival, a storm and the breach are unchanged. Outcomes are steered with
## StubBattleResolver (the stronger side wins); the cover is read from the real AutoBattleResolver's log.

const F := preload("res://tests/siege_fixtures.gd")
const CROWN := "kingdom"
const CLANS := "beasts"


## Turn 6 is being ordered. The Crown holds Stonegate (a keep) with kingdom-1 and kingdom-2 inside, and kingdom-3 at Westwatch, one
## step away. `besieged`: the Clans' beasts-4 has besieged Stonegate since turn 4; otherwise it waits at Blackwood, next door. `walls`
## -1 keeps them full. `strong` names the armies that get a big force.
func _state(besieged: bool, walls: int = -1, strong: Array = [], extra: Array = []) -> GameState:
	var specs := [
		["kingdom-1", CROWN, "stonegate", F.units("spearmen", 6) if strong.has("kingdom-1") else ["spearmen"]],
		["kingdom-2", CROWN, "stonegate", F.units("knights", 6) if strong.has("kingdom-2") else ["crossbowmen"]],
		["kingdom-3", CROWN, "westwatch", F.units("knights", 6) if strong.has("kingdom-3") else ["spearmen"]],
		["beasts-4", CLANS, "stonegate" if besieged else "blackwood",
			F.units("war_bear", 6) if strong.has("beasts-4") else F.units("tuskers", 2), 1],
	]
	specs.append_array(extra)
	var s := F.state(specs, {"stonegate": CROWN, "westwatch": CROWN, "blackwood": CLANS})
	s.current_turn = 5
	var p := s.find_province("stonegate")
	if besieged:
		p.siege_since = 4
	if walls >= 0:
		p.walls = walls
	return s


func _resolve(s: GameState, orders: Dictionary, real: bool = false) -> Dictionary:
	var r := F.resolve(s, orders, real)
	assert_true(r.new_state != null, ", ".join(r.get("errors", [])))
	return r


func _battles_at(events: Array, pid: String) -> Array:
	return events.filter(func(e): return e.type == "battle" and e.provinces == [pid])


func _sorted(list: Array) -> Array:
	var out := list.duplicate()
	out.sort()
	return out


## The one battle at Stonegate, checked: [kind, why, from_inside, every army in it].
func _one_battle(what: String, events: Array, kind: String, why: String, from_inside: Array, armies: Array) -> Dictionary:
	var battles := _battles_at(events, "stonegate")
	assert_eq(battles.size(), 1, "%s: one battle at Stonegate" % what)
	if battles.size() != 1:
		return {}
	var b: Dictionary = battles[0]
	var siege: Dictionary = b.numbers.get("siege", {})
	assert_eq(String(siege.get("kind", "")), kind, "%s: kind" % what)
	assert_eq(String(siege.get("why", "")), why, "%s: why" % what)
	assert_eq(String(b.numbers.defender), "", "%s: nobody defends in the open" % what)
	assert_eq(_sorted(Array(siege.get("from_inside", []))), _sorted(from_inside), "%s: who fights from inside" % what)
	assert_eq(_sorted(Array(b.armies)), _sorted(armies), "%s: who fought" % what)
	return b


# --- the new rule --------------------------------------------------------------------------------------------

func test_an_arrival_with_an_enemy_arriving_too_fights_beside_the_whole_garrison() -> void:
	# Not besieged at the start of the turn (round 11's case): the Clans and the Crown's kingdom-3 arrive together.
	var r := _resolve(_state(false), {CROWN: [MoveOrder.new("kingdom-3", "stonegate")], CLANS: [MoveOrder.new("beasts-4", "stonegate")]})
	var b := _one_battle("arriving together", r.events, "open", "relief_sally", ["kingdom-1", "kingdom-2"],
		["kingdom-1", "kingdom-2", "kingdom-3", "beasts-4"])
	if not b.is_empty():
		assert_eq(int(b.numbers.siege.cover_defense), FortData.COVER_DEFENSE, "the garrison's cover")
		assert_eq(int(b.numbers.siege.walls_defense), 0, "no walls in the open")
		assert_true(String(b.text).contains("came out to fight beside its army as it arrived"), b.text)
		assert_true(TurnReportText.siege_where(b).contains("the garrison came out to fight beside it"), TurnReportText.siege_where(b))


func test_a_relief_of_a_besieged_fort_fights_beside_the_whole_garrison_with_no_sally_order() -> void:
	var r := _resolve(_state(true), {CROWN: [MoveOrder.new("kingdom-3", "stonegate")]})
	_one_battle("a relief", r.events, "open", "relief_sally", ["kingdom-1", "kingdom-2"], ["kingdom-1", "kingdom-2", "kingdom-3", "beasts-4"])


func test_the_garrison_keeps_its_cover_and_the_arrivals_get_none() -> void:
	for besieged in [false, true]:
		var orders := {CROWN: [MoveOrder.new("kingdom-3", "stonegate")]}
		if not besieged:
			orders[CLANS] = [MoveOrder.new("beasts-4", "stonegate")]
		var r := _resolve(_state(besieged), orders, true)
		var battles := _battles_at(r.events, "stonegate")
		assert_eq(battles.size(), 1)
		if battles.is_empty():
			continue
		var log: Dictionary = battles[0].numbers.log
		var army_of := {}
		for f in log.fighters:
			army_of[int(f.id)] = String(f.army)
		var covered := {}
		var bare := {}
		for e in log.events:
			if String(e.t) != "attack":
				continue
			var target := String(army_of[int(e.to)])
			var parts: Dictionary = e.defense.parts
			assert_false(parts.has("walls"), "no walls part in the open")
			assert_false(parts.has("terrain") or e.attack.parts.has("terrain"), "nobody gets the hills in the open")
			if parts.has("cover"):
				assert_eq(int(parts.cover), FortData.COVER_DEFENSE)
				covered[target] = true
			else:
				bare[target] = true
		for id in covered:
			assert_true(["kingdom-1", "kingdom-2"].has(id), "besieged %s: only the garrison has cover, not %s" % [besieged, id])
		assert_false(covered.is_empty(), "besieged %s: a garrison fighter was attacked with its cover" % besieged)
		assert_false(bare.has("kingdom-1") or bare.has("kingdom-2"), "besieged %s: every garrison fighter keeps its cover" % besieged)


func test_two_arriving_stacks_both_join_the_garrison() -> void:
	var s := _state(true, -1, [], [["kingdom-5", CROWN, "westwatch", ["crossbowmen"]]])
	var r := _resolve(s, {CROWN: [MoveOrder.new("kingdom-3", "stonegate"), MoveOrder.new("kingdom-5", "stonegate")]})
	_one_battle("two arrivals", r.events, "open", "relief_sally", ["kingdom-1", "kingdom-2"],
		["kingdom-1", "kingdom-2", "kingdom-3", "kingdom-5", "beasts-4"])


func test_the_rulers_army_inside_comes_out_too() -> void:
	# The smallest reading: the whole garrison, the ruler's army included (SiegeRules.garrison counts it), comes out beside the arrival.
	var s := _state(true)
	var k1 := s.find_army("kingdom-1")
	k1.ruler = Unit.new(s.find_faction(CROWN).unit_types[0], CROWN)
	var plan := SiegeRules.next_battle(s, "stonegate", _arrive(s, "kingdom-3", "stonegate"), {"storms": {}, "sallies": {}}, [])
	assert_eq(String(plan.get("why", "")), "relief_sally")
	assert_true(Array(plan.from_inside).has("kingdom-1"), "the ruler's army comes out from inside")


func test_won_the_arrivals_are_inside_next_turn_lost_the_garrison_falls_too() -> void:
	# Won: the siege is lifted and the arrival stands in the fort, part of the garrison from the next turn (§3.6).
	var won := _resolve(_state(true, -1, ["kingdom-3"]), {CROWN: [MoveOrder.new("kingdom-3", "stonegate")]})
	assert_eq(won.new_state.find_army("beasts-4"), null, "the besiegers are beaten")
	assert_false(SiegeRules.is_besieged(won.new_state, "stonegate"), "the siege is lifted")
	var inside: Array = SiegeRules.garrison(won.new_state, "stonegate").map(func(a): return a.id)
	assert_true(inside.has("kingdom-3"), "the arrival is in the garrison next turn: %s" % [inside])
	# Lost: the garrison came out, so it is lost with the arrival, and the fort falls (the cost of the new rule).
	var lost := _resolve(_state(true, -1, ["beasts-4"]), {CROWN: [MoveOrder.new("kingdom-3", "stonegate")]})
	for id in ["kingdom-1", "kingdom-2", "kingdom-3"]:
		assert_eq(lost.new_state.find_army(id), null, "%s is lost" % id)
	assert_eq(lost.new_state.find_province("stonegate").owner, CLANS, "nobody is left inside: the fort falls")


func test_a_sally_order_tied_to_the_relief_is_accepted_and_changes_nothing() -> void:
	var with_sally := _resolve(_state(true), {CROWN: [MoveOrder.new("kingdom-3", "stonegate"), SiegeOrder.sally("kingdom-1", "kingdom-3")]})
	var without := _resolve(_state(true), {CROWN: [MoveOrder.new("kingdom-3", "stonegate")]})
	assert_true(with_sally.events.filter(func(e): return e.type == "order_rejected").is_empty(), "the sally is accepted")
	assert_eq(JSON.stringify(with_sally.new_state.to_dict()), JSON.stringify(without.new_state.to_dict()), "the same outcome either way")


# --- both sides of the rule: unchanged ------------------------------------------------------------------------

func test_arriving_at_your_own_empty_fort_is_unchanged() -> void:
	var s := _state(false)
	s.armies = s.armies.filter(func(a): return not ["kingdom-1", "kingdom-2"].has(a.id))
	var r := _resolve(s, {CROWN: [MoveOrder.new("kingdom-3", "stonegate")], CLANS: [MoveOrder.new("beasts-4", "stonegate")]})
	_one_battle("empty fort", r.events, "open", "empty", [], ["kingdom-3", "beasts-4"])
	# With no enemy, the arrival just goes in.
	var quiet := _resolve(_state(false), {CROWN: [MoveOrder.new("kingdom-3", "stonegate")]})
	assert_true(_battles_at(quiet.events, "stonegate").is_empty(), "no enemy, no battle")
	assert_eq(quiet.new_state.find_army("kingdom-3").location, "stonegate")


func test_arriving_at_an_enemy_fort_is_unchanged() -> void:
	# The Clans hold Blackwood as a keep with beasts-4 inside; kingdom-3, marched to Stonegate first, besieges it.
	var s := _state(false)
	F.set_fort(s, "blackwood", 2)
	s.find_army("kingdom-3").location = "stonegate"
	var r := _resolve(s, {CROWN: [MoveOrder.new("kingdom-3", "blackwood")]})
	assert_true(_battles_at(r.events, "blackwood").is_empty(), "no battle")
	assert_true(r.events.any(func(e): return e.type == "siege_started"), "a siege starts")
	assert_eq(SiegeRules.next_battle(s, "blackwood", _arrive(s, "kingdom-3", "blackwood"), {"storms": {}, "sallies": {}}, []), {},
		"no battle in the plan")


func test_a_garrison_with_no_arrival_is_unchanged() -> void:
	var r := _resolve(_state(true), {})
	assert_true(_battles_at(r.events, "stonegate").is_empty(), "the besiegers wait, the garrison holds: no battle")
	r = _resolve(_state(true), {CROWN: [SiegeOrder.sally("kingdom-1")]})
	_one_battle("a sally on its own", r.events, "open", "sally", ["kingdom-1"], ["kingdom-1", "beasts-4"])
	r = _resolve(_state(false), {CLANS: [MoveOrder.new("beasts-4", "stonegate")]})
	assert_true(_battles_at(r.events, "stonegate").is_empty(), "an enemy arrives with no storm: a siege, no battle")


func test_a_storm_with_no_arrival_is_unchanged() -> void:
	var r := _resolve(_state(true), {CLANS: [SiegeOrder.storm("stonegate")]})
	var battles := _battles_at(r.events, "stonegate")
	assert_eq(battles.size(), 1)
	if battles.size() == 1:
		assert_eq(String(battles[0].numbers.siege.kind), "storm")
		assert_eq(String(battles[0].numbers.defender), CROWN, "the garrison defends the walls")
		assert_eq(_sorted(Array(battles[0].numbers.siege.from_inside)), ["kingdom-1", "kingdom-2"])


func test_the_breach_row_is_unchanged() -> void:
	var r := _resolve(_state(true, 0), {})
	_one_battle("the breach", r.events, "breach", "breach", ["kingdom-1", "kingdom-2"], ["kingdom-1", "kingdom-2", "beasts-4"])
	r = _resolve(_state(true, 0), {CROWN: [MoveOrder.new("kingdom-3", "stonegate")]})
	_one_battle("the breach with a relief", r.events, "breach", "breach", ["kingdom-1", "kingdom-2"],
		["kingdom-1", "kingdom-2", "kingdom-3", "beasts-4"])


# --- determinism -----------------------------------------------------------------------------------------------

func test_the_same_seed_and_orders_give_the_same_bytes() -> void:
	var orders := {CROWN: [MoveOrder.new("kingdom-3", "stonegate")], CLANS: [MoveOrder.new("beasts-4", "stonegate")]}
	var a := TurnResolver.resolve(_state(false, -1, ["beasts-4"]), orders, 77, AutoBattleResolver.new())
	var b := TurnResolver.resolve(_state(false, -1, ["beasts-4"]), orders, 77, AutoBattleResolver.new())
	assert_eq(JSON.stringify(a.new_state.to_dict()), JSON.stringify(b.new_state.to_dict()))
	assert_eq(JSON.stringify(a.events), JSON.stringify(b.events))
	assert_eq(_battles_at(a.events, "stonegate").size(), 1)


## `army_id` moved to `to` on a copy-free state (the plan reads locations): the `moved` set next_battle takes.
func _arrive(s: GameState, army_id: String, to: String) -> Dictionary:
	s.find_army(army_id).location = to
	return {army_id: true}
