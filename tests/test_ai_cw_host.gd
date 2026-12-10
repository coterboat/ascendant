extends "res://tests/test_case.gd"
## cwhost (docs/cloud-run-1209.md, the bar "the Candlewake are a core faction", line 4; ai/ai_wick.gd's cwhost rules): the
## Candlewake computer plays to win sooner, not to keep every flame lit.
##   1. One host: its armies in one province at one flame become one (a merge order the rules accept, at no flame), a small band
##      one flame hotter joins the biggest army there, and no army at flame 0 is merged with one that burns.
##   2. Pressing the win: when it fields twice the fighters it sees of its rival and holds half the land, it storms the rival
##      capital at AIWick.PRESS_STORM_WIN instead of the usual storm odds, and says so; a Crown plan never does.
##   3. A cold army does not idle: at flame 0 it goes to Mother Tallow's Vigil in reach, or (with none) leaves its harbour to march
##      with the host, instead of waiting in the harbour.
## Every threshold comes from AIWick's own constants and positions are found from the map.

const CROWN := "kingdom"
const WAKE := "candlewake"
const SEED := 23


func _game(flags: Dictionary = {}, builds: Dictionary = {}) -> GameState:
	var errors := []
	var s := GameState.create(SEED, [CROWN, WAKE], flags, builds, errors)
	assert_eq(errors, [], "the game builds")
	for a in s.armies.duplicate():
		if a.owner != IndependentData.FACTION_ID and a.ruler == null:
			s.armies.erase(a)
	return s


func _army(s: GameState, owner: String, at: String, type_id: String, n: int, flame: int = -1) -> Army:
	var f := s.find_faction(owner)
	var a := Army.new()
	a.id = s.new_army_id(owner)
	a.owner = owner
	a.location = at
	var ut := TurnResolver.recruitable_type(f, type_id)
	for i in n:
		a.units.append(Unit.new(ut, owner))
	if WickRules.carries_flame(a):
		a.flame = flame if flame >= 0 else WickRules.start_flame(s, owner)
	s.armies.append(a)
	return a


func _plan(s: GameState, fid: String) -> Dictionary:
	var ai := AIPlayer.new()
	ai.configure(SEED, 0 if fid == CROWN else 1)
	var orders := ai.plan_orders(s, fid, SeededRNG.new(SEED), "normal")
	var moves := {}
	var merges := []
	for o in orders:
		if o is MoveOrder:
			moves[o.army_id] = o.to
		elif o is MusterOrder:
			merges.append(o)
	return {"orders": orders, "moves": moves, "merges": merges, "notes": ai.last_plan_notes(), "stats": ai.last_plan_stats()}


func _has_note(notes: Array, start: String) -> bool:
	return notes.any(func(n): return String(n).begins_with(start))


func _merged(plan: Dictionary, from: Army, to: Army) -> bool:
	return plan.merges.any(func(o): return o.kind == MusterOrder.MERGE and o.from_army == from.id and o.to_army == to.id)


func _touches(plan: Dictionary, a: Army) -> bool:
	return plan.merges.any(func(o): return o.from_army == a.id or o.to_army == a.id)


func _d(s: GameState, a: String, b: String) -> int:
	return int(FogRules.distances(s, a, 99).get(b, 99))


## A province of the field next to the Candlewake's capital: no fort, nobody's, its Free Holds garrison (if any) gone. Merges
## happen in the field: our capital and forts keep their garrisons army by army.
func _field(s: GameState) -> String:
	var home := s.find_faction(WAKE).capital
	var nbrs: Array = s.find_province(home).neighbors.duplicate()
	nbrs.sort()
	for n in nbrs:
		var p := s.find_province(n)
		if p.is_capital or p.has_fort or p.fort_level > 0 or p.owner == CROWN:
			continue
		for a in s.armies.duplicate():
			if a.location == n and a.owner == IndependentData.FACTION_ID:
				s.armies.erase(a)
		p.owner = WAKE
		return n
	return ""


## Gives the Candlewake every province but the Crown's capital and its neighbours (so the Crown is small and the Wake holds the land).
func _wake_holds_most(s: GameState) -> void:
	var cap := s.find_faction(CROWN).capital
	var near: Array = s.find_province(cap).neighbors
	for p in s.provinces:
		if p.id != cap and not near.has(p.id):
			p.owner = WAKE


# --- 1. one host -------------------------------------------------------------------------------------

func test_bands_at_one_flame_become_one_host_and_flame_zero_never_joins_a_burning_army() -> void:
	var s := _game()
	var home := _field(s)
	assert_true(not home.is_empty(), "a field province next to the capital")
	_army(s, CROWN, s.find_faction(CROWN).capital, "spearmen", 4)
	var host := _army(s, WAKE, home, "wickwardens", 5, 1)
	var band := _army(s, WAKE, home, "wickwardens", 2, 1)
	var cold_big := _army(s, WAKE, home, "wickwardens", 4, 0)
	var cold_small := _army(s, WAKE, home, "wickwardens", 1, 0)
	var plan := _plan(s, WAKE)
	assert_true(_merged(plan, band, host), "the band at the host's flame joins it: %s" % [plan.merges.map(func(o): return o.to_dict())])
	assert_true(_merged(plan, cold_small, cold_big), "two armies at flame 0 become one")
	assert_false(plan.merges.any(func(o): return (o.from_army == cold_big.id or o.from_army == cold_small.id) and o.to_army == host.id),
		"no army at flame 0 joins one that burns")
	assert_false(plan.merges.any(func(o): return o.from_army == host.id), "the host is never merged away")
	assert_true(_has_note(plan.notes, "Gathering the host"), "a note says why: %s" % [plan.notes])
	assert_true(int(plan.stats.get("merges", 0)) >= 2, "it counts the merges")
	# The rules accept every order, and the turn resolves with the bands gone and the host's flame kept.
	var r := TurnResolver.resolve(s, {WAKE: plan.orders, CROWN: []}, SEED, StubBattleResolver.new())
	assert_true(r.new_state != null, "the turn resolves")
	assert_true(r.new_state.find_army(band.id) == null and r.new_state.find_army(cold_small.id) == null, "the bands merged away")
	var h: Army = r.new_state.find_army(host.id)
	assert_true(h != null and h.units.size() >= 7, "the host holds the band's units")
	var merged: Army = MusterRules.project(s, WAKE, plan.merges).find_army(host.id)
	assert_eq(merged.flame, 1, "merging at one flame cost the host nothing")


func test_a_small_band_one_flame_hotter_joins_the_host_but_a_much_hotter_one_keeps_its_flame() -> void:
	var s := _game()
	_wake_holds_most(s)  # plenty of land: the army cap doesn't apply
	var home := _field(s)
	assert_true(not home.is_empty(), "a field province next to the capital")
	_army(s, CROWN, s.find_faction(CROWN).capital, "spearmen", 4)
	var host := _army(s, WAKE, home, "wickwardens", 6, 1)
	var warm := _army(s, WAKE, home, "wickwardens", 2, 2)
	var plan := _plan(s, WAKE)
	assert_true(_merged(plan, warm, host), "a band of %d one flame hotter joins a host of %d" % [warm.units.size(), host.units.size()])
	warm.flame = 3
	plan = _plan(s, WAKE)
	assert_false(_touches(plan, warm), "a band two flames hotter, with the armies under the cap, keeps its flame")
	var big := _army(s, WAKE, home, "wickwardens", 5, 2)
	plan = _plan(s, WAKE)
	assert_false(_merged(plan, big, host), "a band nearly the host's size one flame hotter keeps its flame")


func test_with_too_many_armies_for_its_land_any_hotter_band_joins_the_host() -> void:
	var s := _game()
	var home := _field(s)
	assert_true(not home.is_empty(), "a field province next to the capital")
	_army(s, CROWN, s.find_faction(CROWN).capital, "spearmen", 4)
	var held := s.provinces.filter(func(p): return p.owner == WAKE).size()
	var host := _army(s, WAKE, home, "wickwardens", 6, 1)
	var hot := _army(s, WAKE, home, "wickwardens", 2, 3)
	assert_true(2.0 > AIWick.ARMIES_PER_LAND * held, "two armies is over the cap for %d provinces" % held)
	var plan := _plan(s, WAKE)
	assert_true(_merged(plan, hot, host), "over the cap, a band two flames hotter joins the host")


# --- 2. pressing the win ----------------------------------------------------------------------------

func test_it_presses_the_win_when_it_clearly_outnumbers_the_rival_and_storms_at_lower_odds() -> void:
	var s := _game({"sieges": true})
	_wake_holds_most(s)
	s.current_turn = AIWick.PRESS_TURN
	var cap := s.find_faction(CROWN).capital
	_army(s, CROWN, cap, "spearmen", 4)
	var next := ""
	for n in s.find_province(cap).neighbors:
		if next.is_empty():
			next = n
	s.find_province(next).owner = WAKE
	_army(s, WAKE, next, "wickwardens", 24, 2)
	var ai := AIPlayer.new()
	ai.configure(SEED, 1)
	ai._begin(s, WAKE, SeededRNG.new(SEED), "normal")
	assert_true(ai._wick.pressing(), "24 against 4 seen, with most of the land: it presses the win")
	assert_true(ai._wick.press_words().contains("our 24 fighters are"), "and says why: %s" % ai._wick.press_words())
	assert_true(absf(float(ai._sieges._storm_need(cap, [])) - AIWick.PRESS_STORM_WIN) < 0.0001, "it storms the capital at the press odds")
	assert_true(AIWick.PRESS_STORM_WIN < AISieges.CAPITAL_STORM_WIN, "lower than the usual capital storm")
	var plan := _plan(s, WAKE)
	assert_true(plan.notes.any(func(n): return String(n).contains("we press the win")) or plan.moves.values().has(cap),
		"the host goes for the capital: %s" % [plan.notes])
	# Not before PRESS_TURN, nor without the numbers.
	s.current_turn = AIWick.PRESS_TURN - 1
	ai._begin(s, WAKE, SeededRNG.new(SEED), "normal")
	assert_false(ai._wick.pressing(), "too early: the lead is only the opening's")
	s.current_turn = AIWick.PRESS_TURN
	_army(s, CROWN, cap, "spearmen", 30)
	ai._begin(s, WAKE, SeededRNG.new(SEED), "normal")
	assert_false(ai._wick.pressing(), "24 against 34 is no clear lead")
	# The Crown's computer never presses: its storms need what they did.
	var crown := AIPlayer.new()
	crown.configure(SEED, 0)
	crown._begin(s, CROWN, SeededRNG.new(SEED), "normal")
	assert_false(crown._wick.pressing(), "a faction with no flame never presses")
	assert_true(absf(float(crown._sieges._storm_need(s.find_faction(WAKE).capital, [])) - AISieges.CAPITAL_STORM_WIN) < 0.0001,
		"the Crown storms a capital at the usual odds")


func test_pressing_the_win_marches_a_band_out_of_its_harbour_toward_the_host() -> void:
	var s := _game({"sieges": true})
	_wake_holds_most(s)
	s.current_turn = AIWick.PRESS_TURN
	var home := s.find_faction(WAKE).capital
	var cap := s.find_faction(CROWN).capital
	_army(s, CROWN, cap, "spearmen", 3)
	var band := _army(s, WAKE, home, "wickwardens", 4, 1)
	_army(s, WAKE, home, "wickwardens", 2, 3)  # keeps the capital: the band is free (it is hotter, so it doesn't merge in... unless crowded)
	var plan := _plan(s, WAKE)
	var to := String(plan.moves.get(band.id, home))
	assert_true(_d(s, to, cap) < _d(s, home, cap) or _touches(plan, band),
		"pressing, the band leaves its harbour toward the rival capital (went to %s): %s" % [to, plan.notes])


# --- 3. a cold army doesn't idle ------------------------------------------------------------------------

func test_an_army_at_flame_zero_leaves_its_harbour_to_march_with_the_host() -> void:
	var s := _game()  # no sieges: the fort below keeps no garrison of its own (AISieges.keep_garrisons)
	var home := s.find_faction(WAKE).capital
	var cap := s.find_faction(CROWN).capital
	_army(s, CROWN, cap, "spearmen", 3)
	# A fort of ours two or more moves from the capital (a harbour), the host in the capital, the cold band in the fort.
	var fort := ""
	for p in s.provinces:
		if fort.is_empty() and p.id != home and p.id != cap and _d(s, p.id, home) >= 2 and _d(s, p.id, cap) >= 2:
			fort = p.id
	assert_true(not fort.is_empty(), "a province away from both capitals")
	var p := s.find_province(fort)
	p.owner = WAKE
	p.has_fort = true
	assert_true(WickRules.harbour(s, WAKE, fort), "the fort is a harbour")
	for a in s.armies.duplicate():
		if a.location == fort and a.owner == IndependentData.FACTION_ID:
			s.armies.erase(a)
	var host := _army(s, WAKE, home, "wickwardens", 10, 2)
	var cold := _army(s, WAKE, fort, "wickwardens", 3, 0)
	var plan := _plan(s, WAKE)
	var host_to := String(plan.moves.get(host.id, home))
	var to := String(plan.moves.get(cold.id, fort))
	assert_true(to != fort, "the band at flame 0 doesn't wait in the harbour, where it gutters all the same: %s" % [plan.notes])
	assert_true(_d(s, to, host_to) < _d(s, fort, host_to), "it steps toward the host (%s -> %s, host at %s)" % [fort, to, host_to])


func test_an_army_at_flame_zero_goes_to_mother_tallows_vigil_in_reach() -> void:
	var s := _game({"rulers": true}, {WAKE: {"ruler": "mother_tallow", "mandates": []}, CROWN: "warrior_king"})
	var home := s.find_faction(WAKE).capital
	var cap := s.find_faction(CROWN).capital
	var tallow := RulerRules.ruler_army(s, WAKE)
	assert_true(tallow != null and tallow.location == home, "Mother Tallow stands in the capital")
	_army(s, CROWN, cap, "spearmen", 3)
	var at := ""
	for p in s.provinces:
		if at.is_empty() and _d(s, p.id, home) == 2 and _d(s, p.id, cap) >= 2 and not s.armies.any(func(a): return a.location == p.id):
			at = p.id
	assert_true(not at.is_empty(), "a quiet province two moves from the capital")
	s.find_province(at).owner = WAKE
	var cold := _army(s, WAKE, at, "wickwardens", 3, 0)
	var plan := _plan(s, WAKE)
	var to := String(plan.moves.get(cold.id, at))
	assert_eq(_d(s, to, home), 1, "it steps toward Mother Tallow (went to %s): %s" % [to, plan.notes])
	assert_true(_has_note(plan.notes, "Going to the Vigil"), "a note says why: %s" % [plan.notes])
	# At her side it waits for her floor to relight it.
	cold.location = home
	plan = _plan(s, WAKE)
	assert_false(plan.moves.has(cold.id) and String(plan.moves[cold.id]) != home, "beside her it stays: %s" % [plan.notes])
	assert_true(_has_note(plan.notes, "Relighting at the Vigil") or _touches(plan, cold), "and says why: %s" % [plan.notes])


# --- Crown and Clans ---------------------------------------------------------------------------------

func test_the_crown_never_merges_or_presses() -> void:
	var s := _game({"sieges": true})
	var cap := s.find_faction(CROWN).capital
	_army(s, CROWN, cap, "spearmen", 3)
	_army(s, CROWN, cap, "spearmen", 3)
	var plan := _plan(s, CROWN)
	assert_eq(plan.merges, [], "the Crown's computer issues no merges")
	assert_false(int(plan.stats.get("merges", 0)) > 0, "and counts none")


func test_the_codex_says_how_the_computer_gathers_and_presses() -> void:
	var text := RulesCodex.text("computer_wick")
	for words in ["one host", "Vigil", "presses the win", "%.1f times the strength" % AIWick.PRESS_RATIO,
			"%d%% odds or better" % AIWick.PRESS_STORM_PCT]:
		assert_true(text.contains(words), "the entry says %s" % words)


func test_in_a_game_of_three_it_plays_as_before_until_a_rival_is_out() -> void:
	var errors := []
	var s := GameState.create(SEED, [CROWN, "beasts", WAKE], {}, {}, errors, "noonfork")
	assert_eq(errors, [], "a game of three on Noonfork builds")
	for a in s.armies.duplicate():
		if a.owner != IndependentData.FACTION_ID and a.ruler == null:
			s.armies.erase(a)
	var home := _field(s)
	assert_true(not home.is_empty(), "a field province next to the Long Vigil")
	var host := _army(s, WAKE, home, "wickwardens", 5, 1)
	var band := _army(s, WAKE, home, "wickwardens", 2, 1)
	var plan := _plan(s, WAKE)
	assert_eq(plan.merges, [], "two rivals in the game: no merges (the host rules wait for one rival)")
	var ai := AIPlayer.new()
	ai.configure(SEED, 2)
	ai._begin(s, WAKE, SeededRNG.new(SEED), "normal")
	assert_false(ai._wick.one_rival(), "two rivals")
	assert_false(ai._wick.pressing(), "and no pressing")
	s.find_faction("beasts").out_turn = 1
	ai._begin(s, WAKE, SeededRNG.new(SEED), "normal")
	assert_true(ai._wick.one_rival(), "with the Clans out, one rival is left")
	assert_eq(ai._wick.merges().size(), 1, "and the band joins the host: %s" % [band.id])
	assert_true(host != null)
