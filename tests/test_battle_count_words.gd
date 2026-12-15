extends "res://tests/test_case.gd"
## Ticket 17 item 5 (newcomer round 14, turn 28): the turn report's "Battle of the turn" said "Aurel Crown lost 18 of 39 fighters",
## but all 39 were gone from the map: the other 21 were lost when the side broke (the side that loses a battle loses every army it
## had there; there are no retreats). Words only: a losing side's line says how many fell in the fight and how many were lost when
## it broke (or, when it lost without breaking, with its army), from the numbers the battle result already holds. The same lines
## are the Watch marker's hover and the Chronicle's highlight (BattleOfTheTurn.highlight).

const CROWN := "kingdom"
const CLANS := "beasts"
const WICK := "candlewake"


## A battle event with a report: `sides` [[faction, name, fighters_start, fighters_lost, routed]].
static func _event(pid: String, sides: Array, winner: String) -> Dictionary:
	var srs := []
	var factions := []
	for s in sides:
		factions.append(s[0])
		srs.append({"faction": s[0], "name": s[1], "fighters_start": s[2], "fighters_lost": s[3], "routed": s[4], "armies": ["%s-1" % s[0]]})
	return {"type": "battle", "phase": "battles", "provinces": [pid], "factions": factions, "armies": [], "text": "A battle.",
		"numbers": {"winner": winner, "report": {"sides": srs, "place": "of %s (plains)" % pid}}}


func _state(specs: Array) -> GameState:
	var s := GameState.new(99)
	s.armies.clear()
	for spec in specs:
		var a := Army.new()
		a.id = spec[0]
		a.owner = spec[1]
		a.location = spec[2]
		var f := s.find_faction(a.owner)
		for type_id in spec[3]:
			var ut := TurnResolver.recruitable_type(f, type_id)
			if ut.is_commander:
				a.commander = Unit.new(ut, f.id)
			else:
				a.units.append(Unit.new(ut, f.id))
		s.armies.append(a)
	return s


func test_round_14s_ashgate_says_all_39_were_lost_and_how() -> void:
	var st := GameState.new(7)
	var e := _event("westwatch", [[WICK, "Candlewake", 76, 18, false], [CROWN, "Aurel Crown", 39, 18, true]], WICK)
	var h := BattleOfTheTurn.highlight(BattleOfTheTurn.pick([e], CROWN, st), CROWN, st)
	assert_eq(h.losses, ["Candlewake lost 18 of 76 fighters.", "Aurel Crown lost all 39 fighters: 18 fell in the fight, 21 when the army broke."],
		"the winner's line as it was; the loser's says where the other 21 went")
	assert_true(String(h.tooltip).contains("Aurel Crown lost all 39 fighters: 18 fell in the fight, 21 when the army broke."), h.tooltip)
	var marker := BattleOfTheTurn.marker_text(e, CROWN, st)
	assert_true(String(marker.tooltip).contains("21 when the army broke"), "the Watch marker's hover says it too: %s" % marker.tooltip)
	# A side that lost without breaking (the round cap), and one whose every fighter fell, and a lone fighter.
	var cap := _event("westwatch", [[CROWN, "Aurel Crown", 10, 2, false], [CLANS, "Thornmane Clans", 6, 1, false]], CROWN)
	var hc := BattleOfTheTurn.highlight(BattleOfTheTurn.pick([cap], CROWN, st), CROWN, st)
	assert_eq(hc.losses[1], "Thornmane Clans lost all 6 fighters: 1 fell in the fight, 5 with the army when it lost the battle.")
	var wiped := _event("westwatch", [[CROWN, "Aurel Crown", 10, 2, false], [CLANS, "Thornmane Clans", 6, 6, false]], CROWN)
	assert_eq(BattleOfTheTurn.highlight(BattleOfTheTurn.pick([wiped], CROWN, st), CROWN, st).losses[1], "Thornmane Clans lost 6 of 6 fighters.",
		"every fighter fell in the fight: nothing more to say")
	var lone := _event("westwatch", [[CROWN, "Aurel Crown", 10, 2, false], [CLANS, "Thornmane Clans", 1, 0, true]], CROWN)
	assert_eq(BattleOfTheTurn.highlight(BattleOfTheTurn.pick([lone], CROWN, st), CROWN, st).losses[1],
		"Thornmane Clans lost its only fighter when the army broke.")


## The same words from a battle the real rules fought: the numbers are the battle result's own, and every fighter of the side
## that broke is gone from the map.
func test_a_real_rout_reports_the_fallen_and_the_rest_lost_when_it_broke() -> void:
	for sd in range(1, 60):
		var s := _state([
			["kingdom-1", CROWN, "rivermarch", ["crossbowmen", "crossbowmen", "crossbowmen", "crossbowmen", "crossbowmen", "crossbowmen"]],
			["beasts-2", CLANS, "greenglade", ["war_bear", "war_bear", "war_bear", "warchief"]],
		])
		var result := TurnResolver.resolve(s, {CLANS: [MoveOrder.new("beasts-2", "rivermarch")], CROWN: []}, sd, AutoBattleResolver.new())
		var battles: Array = result.events.filter(func(ev): return GameSession.BATTLE_TYPES.has(ev.type))
		if battles.size() != 1:
			continue
		var e: Dictionary = battles[0]
		var crown := {}
		for sr in e.numbers.report.sides:
			if sr.faction == CROWN:
				crown = sr
		var lost := int(crown.get("fighters_lost", 0))
		var start := int(crown.get("fighters_start", 0))
		if String(e.numbers.winner) != CLANS or not bool(crown.get("routed", false)) or lost <= 0 or lost >= start:
			continue
		assert_true(Array(e.numbers.destroyed).has("kingdom-1"), "the side that broke lost its army")
		var st: GameState = result.new_state
		assert_eq(st.armies.filter(func(a): return a.owner == CROWN).size(), 0, "none of its %d fighters is left on the map" % start)
		var h := BattleOfTheTurn.highlight(BattleOfTheTurn.pick([e], CROWN, st), CROWN, st)
		var want := "Aurel Crown lost all %d fighters: %d fell in the fight, %d when the army broke." % [start, lost, start - lost]
		assert_true(h.losses.has(want), "%s in %s" % [want, h.losses])
		return
	fail("no seed made the crossbowmen break with some of them standing")
