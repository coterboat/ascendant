extends "res://tests/test_case.gd"
## The Ascension (RiteRules; docs/cloud-run-1223-ending.md): the ending a game can be made with in place of the land win. Earning it, beginning it
## at a Noonmark, the count, what it costs, the Free Holds' marches, two at once, each faction's own strength, breaking it, the win, saves,
## views, the words on the screens, and the computer on both sides of it. A game made as it ships is untouched.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const HOLDS := IndependentData.FACTION_ID
const NOON := "noonfork"
const THREE := [CROWN, CLANS, WAKE]
const SEED := 4242
const FULL := {"ending": "ascension", "paths": true, "rulers": true, "independents": true}


func _state(flags: Dictionary = FULL, players: Array = THREE, map_id: String = NOON) -> GameState:
	var errors := []
	var s := GameState.create(SEED, players, flags, {}, errors, map_id)
	assert_eq(errors, [], "the game is created")
	if RiteRules.in_play(s):
		s.rites.wake = 0  # awake from the start; test_the_noonmarks_sleep_at_first has its own
	return s


## Clears `pid` of its garrison and gives it to `fid`.
func _take(s: GameState, pid: String, fid: String) -> void:
	var g := s.garrison_at(pid)
	if g != null:
		s.armies.erase(g)
	s.find_province(pid).owner = fid


func _give_land(s: GameState, fid: String, n: int) -> void:
	for p in s.provinces:
		if LandWin.land(s, fid) >= n:
			break
		if p.owner.is_empty() and not RiteRules.is_site(s, p.id):
			_take(s, p.id, fid)


## `fid` holds half the land and a Noonmark with its ruler and `extra` of its first unit standing there. Returns the Noonmark.
func _ready(s: GameState, fid: String, site: int = 0, extra: int = 40) -> String:
	var pid := String(RiteRules.sites(s)[site])
	_take(s, pid, fid)
	_give_land(s, fid, RiteRules.land_needed(s))
	RulerRules.ruler_army(s, fid).location = pid
	for a in s.armies:
		if a.owner == fid and a.ruler == null:
			a.location = pid
			for i in extra:
				a.units.append(Unit.new(s.find_faction(fid).unit_types[0], fid))
			break
	return pid


func _turn(s: GameState, orders: Dictionary = {}) -> Dictionary:
	return TurnResolver.resolve(s, orders, TurnResolver.seed_for_turn(s))


func _began(fid: String = CROWN, extra: int = 40) -> GameState:
	var s := _state()
	_ready(s, fid, 0, extra)
	s = _turn(s, {fid: [RiteOrder.new()]}).new_state
	assert_false(RiteRules.rite_of(s, fid).is_empty(), "%s begins" % fid)
	return s


func _types(r: Dictionary) -> Array:
	return r.events.map(func(e): return String(e.type))


func _event(r: Dictionary, type: String) -> Dictionary:
	for e in r.events:
		if String(e.type) == type:
			return e
	return {}


func test_a_game_as_it_ships_has_none_of_it() -> void:
	assert_eq(RiteData.DEFAULT, RiteData.LAND, "off until the owner says otherwise")
	var s := _state({"land_win": true, "rulers": true})
	assert_false(RiteRules.in_play(s))
	assert_false(s.to_dict().has("ending") or s.to_dict().has("rites"))
	assert_false(TurnResolver.phases(s).has(RiteRules.PHASE))
	assert_true(LandWin.in_play(s))
	assert_eq(RiteRules.check_begin(s, CROWN).code, "no_ascension")
	assert_eq(RiteRules.sites(s), [])
	assert_eq(RiteRules.status_line(s, CROWN), {})


func test_it_takes_the_land_wins_place_and_needs_rulers() -> void:
	var flags := FULL.duplicate()
	flags["land_win"] = true
	assert_false(LandWin.in_play(_state(flags)), "land earns it, land does not win")
	var errors := []
	assert_true(GameState.create(SEED, THREE, {"ending": "ascension"}, {}, errors, NOON) == null and String(errors[0]).contains("needs rulers"), str(errors))
	errors = []
	assert_true(GameState.create(SEED, THREE, {"ending": "tea", "rulers": true}, {}, errors, NOON) == null and errors.size() == 1)


func test_every_map_has_noonmarks_that_are_open_land() -> void:
	for row in [[NOON, THREE], ["highnoon", THREE], ["longmarch", THREE], ["broadmead", THREE], ["isle", [CROWN, CLANS]], ["", [CROWN, WAKE]],
			[MapGen.id_for(3, 77, "l"), THREE], [MapGen.id_for(2, 5), [CLANS, WAKE]]]:
		if not MapRegistry.has(row[0]):
			continue
		for set_id in ["", NeutralData.VARIED, NeutralData.LANDMARKS]:
			var flags := FULL.duplicate()
			flags["neutrals"] = set_id
			var s := _state(flags, row[1], row[0])
			var sites := RiteRules.sites(s)
			assert_true(sites.size() >= 1, "%s has a Noonmark" % row[0])
			for pid in sites:
				var p := s.find_province(pid)
				assert_false(p.is_capital or p.has_fort, "%s on %s is open land" % [pid, row[0]])


func test_no_walls_on_a_noonmark() -> void:
	var flags := FULL.duplicate()
	flags["sieges"] = true
	var s := _state(flags)
	var pid := String(RiteRules.sites(s)[0])
	_take(s, pid, CROWN)
	assert_eq(SiegeRules.check_fortify(s, CROWN, pid).code, "fortify_noonmark")
	flags.erase("ending")
	var t := _state(flags)
	_take(t, pid, CROWN)
	assert_eq(SiegeRules.check_fortify(t, CROWN, pid), {}, "any other game builds there as always")


func test_who_may_begin_and_why_not() -> void:
	var s := _state()
	assert_eq(RiteRules.land_needed(s), 9, "half of 18")
	assert_eq(RiteRules.check_begin(s, CROWN).code, "not_earned")
	_give_land(s, CROWN, 9)
	assert_eq(RiteRules.check_begin(s, CROWN).code, "not_at_site")
	var pid := String(RiteRules.sites(s)[0])
	s.armies.erase(s.garrison_at(pid))
	RulerRules.ruler_army(s, CROWN).location = pid
	assert_eq(RiteRules.check_begin(s, CROWN).code, "site_not_yours")
	s.find_province(pid).owner = CROWN
	assert_eq(RiteRules.check_begin(s, CROWN), {})
	assert_eq(RiteRules.earned(s, CROWN).by, "land")
	s.rites.rest[CROWN] = 5
	assert_eq(RiteRules.check_begin(s, CROWN).code, "rite_rest")
	# the other road: the path finished, with hardly any land
	var t := _state()
	assert_false(RiteRules.earned(t, CLANS).earned)
	var done := []
	for guard in 12:
		for nid in AscensionRules.available_nodes(t, CLANS):
			AscensionRules.apply_node(t, CLANS, nid, 1)
			done.append(nid)
			break
	assert_true(AscensionRules.path_complete(t, CLANS), "researched %s" % [done])
	assert_eq(RiteRules.earned(t, CLANS).by, "path")


func test_the_noonmarks_sleep_at_first() -> void:
	var s := GameState.create(SEED, THREE, FULL, {}, [], NOON)
	assert_eq(int(s.rites.wake), RiteData.WAKE_SMALL)
	assert_eq(int(GameState.create(SEED, THREE, FULL, {}, [], "highnoon").rites.wake), RiteData.WAKE_LARGE, "later on a larger map")
	assert_eq(RiteRules.status_line(s, CLANS), {}, "far off: nothing on the screen yet")
	_ready(s, CROWN)
	assert_eq(RiteRules.check_begin(s, CROWN).code, "noonmarks_asleep")
	assert_true(String(RiteRules.check_begin(s, CROWN).reason).contains("until turn %d" % RiteData.WAKE_SMALL))
	assert_true(RiteRules.rule_text(s).contains("from turn %d on" % RiteData.WAKE_SMALL))
	assert_eq(RiteRules.status_line(s, CROWN).text, "You may ascend from turn %d" % RiteData.WAKE_SMALL)
	assert_false(AIPlayer.new().plan_orders(s, CROWN, SeededRNG.new(5)).any(func(o): return o is RiteOrder), "the computer waits too")
	var told := _event(_turn(s), RiteRules.EARNED)
	assert_eq(int(told.numbers.wake), RiteData.WAKE_SMALL)
	assert_true(String(Herald.build({"turn": 1, "events": [told]}, s, CROWN)[0].lines[1]).contains("from turn %d on" % RiteData.WAKE_SMALL))
	assert_true(String(Herald.build({"turn": 1, "events": [told]}, s, CROWN)[0].lines[1]).begins_with("Your ruler stands at "))
	assert_true(String(Herald.build({"turn": 1, "events": [told]}, s, CLANS)[0].lines[0]).ends_with("It takes %d turns." % RiteRules.turns_needed(s)))
	RulerRules.ruler_army(s, CROWN).location = s.find_faction(CROWN).capital
	assert_true(String(Herald.build({"turn": 1, "events": [told]}, s, CROWN)[0].lines[1]).begins_with("Bring your ruler to "), "only the ones you hold")
	_ready(s, CROWN)
	s.current_turn = RiteData.WAKE_SMALL - 1 - RiteData.WAKE_NOTICE
	assert_eq(RiteRules.status_line(s, CLANS).text, "The Noonmarks wake on turn %d" % RiteData.WAKE_SMALL, "said ahead to everyone")
	s.current_turn = RiteData.WAKE_SMALL - 2
	var r := _turn(s, {CROWN: [RiteOrder.new()]})
	assert_false(_types(r).has(RiteRules.BEGAN), "one turn too soon")
	assert_true(_types(r).has(RiteRules.WOKE))
	assert_eq(Herald.build({"turn": 1, "events": [_event(r, RiteRules.WOKE)]}, r.new_state, CLANS)[0].title, "The Noonmarks wake")
	assert_eq(RiteRules.check_begin(r.new_state, CROWN), {}, "awake")
	var back := GameState.from_dict(r.new_state.to_dict())
	assert_eq(int(back.rites.wake), RiteData.WAKE_SMALL, "a save keeps it")


func test_a_turn_that_counted_twice_says_so_and_so_does_the_end() -> void:
	var s := _began(CLANS)
	var pid := String(RiteRules.rite_of(s, CLANS).province)
	var won := {"type": "battle", "phase": "battles", "provinces": [pid], "factions": [CLANS, CROWN],
		"numbers": {"winner": CLANS, "report": {"sides": [{"faction": CROWN, "fighters_start": 31}, {"faction": CLANS, "fighters_start": 42}]}}}
	assert_false(RiteRules.could_end_now(s, CLANS))
	var t := s.deep_copy()
	var events := [won]
	RiteRules.step(t, [], events)
	var count: Dictionary = events.filter(func(e): return e.type == RiteRules.COUNT)[0]
	assert_true(String(count.text).contains("beat 31 fighters of the Aurel Crown") and String(count.text).contains("counted twice"), count.text)
	var panel: Dictionary = Herald.build({"turn": 2, "events": [count]}, t, CLANS)[0]
	assert_eq(panel.title, "The turn counted twice")
	assert_true(String(panel.lines[0]).begins_with("You beat 31 fighters"), str(panel.lines))
	assert_true(String(Herald.build({"turn": 2, "events": [count]}, t, CROWN)[0].title).contains("gains a turn"))
	# two turns left: the line warns that a win now ends it, and it does, with the reason
	t = s.deep_copy()
	t.rites.running[CLANS].done = 2 * RiteRules.turns_of(t, CLANS) - 4
	assert_true(RiteRules.could_end_now(t, CLANS))
	assert_true(String(RiteRules.countdown(t, CLANS).text).contains("it is done now"))
	assert_true(String(RiteRules.countdown(t, CROWN).text).contains("If they beat a rival's host"))
	events = [won]
	RiteRules.step(t, [], events)
	assert_eq(RiteRules.winner(t), CLANS)
	assert_true(String(t.rites.log[-1].note).ends_with("so the turn counted twice"), str(t.rites.log))
	assert_true(String(RiteRules.log_lines(t)[0]).contains("counted twice"))
	var last := Herald.finale(t, CLANS, CLANS)
	assert_eq(last.title, "The Long Hunt is done")
	assert_true(String(last.lines[1]).contains("beat 31 fighters"), str(last.lines))
	assert_eq(Herald.finale(t, CLANS, CROWN), {}, "only for who ascended")
	# the last turn as the count said: no reason needed
	t = s.deep_copy()
	t.rites.running[CLANS].done = 2 * RiteRules.turns_of(t, CLANS) - 2
	RiteRules.step(t, [], [won])
	assert_eq(String(t.rites.log[-1].note), "")
	assert_true(String(Herald.finale(t, CLANS, CLANS).lines[1]).begins_with("You held"))


func test_what_is_left_of_the_path_is_named() -> void:
	var s := _state()
	assert_true(RiteRules.path_left_text(s, CROWN).contains("every step of it"))
	assert_eq(AscensionRules.steps_left(s, CROWN).is_empty(), AscensionRules.path_complete(s, CROWN))
	assert_true(String(RiteRules.check_begin(s, CROWN).reason).contains("finish your path"))


func test_a_rival_on_a_noonmark_says_how_near_they_are() -> void:
	var s := _state()
	var pid := String(RiteRules.sites(s)[0])
	_take(s, pid, WAKE)
	assert_true(RiteRules.threat_text(s, WAKE, pid).contains("they hold %d of the %d" % [LandWin.land(s, WAKE), RiteRules.land_needed(s)]))
	_give_land(s, WAKE, RiteRules.land_needed(s))
	assert_true(RiteRules.threat_text(s, WAKE, pid).contains("they hold half the land"))
	assert_eq(RiteRules.threat_text(s, WAKE, s.find_faction(WAKE).capital), "")
	# a rival's path is news once told, and stays finished
	s = _state()
	assert_eq(RiteRules.status_line(s, CROWN), {})
	s.rites.told[WAKE] = "path"
	assert_eq(RiteRules.status_line(s, CROWN).text, "Candlewake have earned the Ascension")
	assert_true(RiteRules.threat_text(s, WAKE, pid).contains("finished their path"))
	assert_eq(String(GameState.from_dict(s.to_dict()).rites.told[WAKE]), "path")


func test_the_mark_is_on_both_maps() -> void:
	var s := _state()
	assert_true(RiteMark.make(s, s.find_faction(CROWN).capital, CROWN) == null)
	var mark := RiteMark.make(s, String(RiteRules.sites(s)[0]), CROWN)
	assert_true(mark != null and mark.left == 0)
	mark.free()
	s = _began(CROWN)
	mark = RiteMark.make(s, String(RiteRules.rite_of(s, CROWN).province), CLANS)
	assert_eq(mark.left, RiteRules.turns_left(s, CROWN))
	mark.free()
	assert_true(FileAccess.get_file_as_string("res://ui/province_region.gd").contains("RiteMark.make(") \
		and FileAccess.get_file_as_string("res://world3d/board_overlay.gd").contains("RiteMark.make("))


func test_the_mark_reaches_zero_when_it_is_done() -> void:
	var s := _began(CROWN)
	s.rites.running[CROWN].done = 2 * RiteRules.turns_of(s, CROWN) - 2
	RiteRules.step(s, [], [])
	assert_eq(RiteRules.winner(s), CROWN)
	var mark := RiteMark.make(s, String(RiteRules.rite_of(s, CROWN).province), CROWN)
	assert_true(mark.done and mark.left == 0)
	assert_eq(RiteRules.countdown(s, CROWN), {}, "nothing counts any more")
	assert_true(Standings.text(s, CROWN, THREE, {}).contains("Ascension"))
	var map: MapScreen = load("res://ui/map_screen.tscn").instantiate()  # the final map opens this card by itself
	map.set_state(s, CROWN)
	map.select_province(String(RiteRules.rite_of(s, CROWN).province))
	var line := map.find_children("RiteLabel", "", true, false)
	assert_eq(line.size(), 1)
	assert_true(line[0].text.contains("ascended here"), line[0].text)
	map.free()
	assert_eq(mark.custom_minimum_size.x, 46.0, "still the large mark")
	mark.free()


func test_the_standings_say_how_far_you_are() -> void:
	var s := _state()
	assert_true(RiteRules.progress_text(s, CROWN).contains("of the %d provinces it takes; or the" % RiteRules.land_needed(s)), RiteRules.progress_text(s, CROWN))
	assert_true(Standings.text(s, CROWN, THREE, {}).contains(RiteRules.progress_text(s, CROWN)))
	_give_land(s, CROWN, RiteRules.land_needed(s))
	assert_true(RiteRules.progress_text(s, CROWN).begins_with("You have earned it"))
	assert_eq(RiteRules.progress_text(_began(CROWN), CROWN), "")


func test_being_knocked_out_is_told_in_the_middle_with_its_battle() -> void:
	var s := _state()
	var cap := s.find_faction(CLANS).capital
	var fight := {"type": "battle", "provinces": [cap], "factions": [CROWN, CLANS], "numbers": {"winner": CROWN, "report": {"sides": []}}}
	var p := Herald.knocked_out(s, CLANS, "The Crown took it.", "the first of them to ascend wins", [fight])
	assert_eq([p.title, p.action, p.battle], ["You are out of the game", "battle", fight])
	assert_eq(Herald.knocked_out(s, CLANS, "x", "y", []).action, "", "nothing to show, no button")


func test_the_order_and_the_rulers_march_exclude_each_other() -> void:
	var s := _state()
	var pid := _ready(s, CROWN)
	var book := OrderBook.new()
	assert_eq(book.submit(s, CROWN, RiteOrder.new()), "")
	assert_true(book.submit(s, CROWN, RiteOrder.new()).contains("already"))
	var ruler := RulerRules.ruler_army(s, CROWN)
	assert_eq(book.submit(s, CROWN, MoveOrder.new(ruler.id, s.find_province(pid).neighbors[0])), "")
	assert_false(book.orders_for(CROWN).any(func(o): return o is RiteOrder), "the march took its place")
	assert_true(String(book.last_dropped()[0].text).contains("your ruler marches instead"), str(book.last_dropped()))
	assert_true(book.submit(s, CROWN, RiteOrder.new()).contains("ordered to march"))
	var back = OrderBook.orders_from_dict({CROWN: [RiteOrder.new().to_dict()]})
	assert_true(back[CROWN][0] is RiteOrder, "a replay reads it")


func test_it_begins_counts_and_wins() -> void:
	var s := _state()
	var pid := _ready(s, CROWN)
	var r := _turn(s, {CROWN: [RiteOrder.new()]})
	var began := _event(r, RiteRules.BEGAN)
	assert_eq([began.provinces, began.numbers.turns, began.numbers.ends_turn], [[pid], 6, 7], str(began))
	assert_true(String(began.text).contains("kill the ruler who stands there"), began.text)
	s = r.new_state
	for k in range(5, 0, -1):
		r = _turn(s)
		s = r.new_state
		assert_eq(RiteRules.turns_left(s, CROWN), k)
		assert_eq(RiteRules.ends_turn(s, CROWN), 7, "the date does not move")
		assert_false(VictoryCheck.check(s, THREE).over)
	r = _turn(s)
	var check := VictoryCheck.check(r.new_state, THREE)
	assert_true(check.over and check.winner == CROWN and check.get("rite", false), str(check))
	var v := VictoryCheck.summary(r.new_state, THREE, check, 7, 7, 3)
	assert_eq([v.event.cause, v.get("rite", false), v.event.codex], ["ascension", true, RiteRules.CODEX])
	assert_true(String(v.text).contains("ascended on turn 7") and String(v.text).contains("the Oath of Noon"), v.text)
	assert_eq(RiteRules.log_lines(r.new_state).size(), 1)


func test_a_larger_map_takes_longer_and_two_seats_can_end_on_it() -> void:
	assert_eq(RiteRules.turns_needed(_state(FULL, THREE, "highnoon")), 8)
	var s := _state(FULL, [CROWN, CLANS], "isle")
	_ready(s, CLANS, 0, 60)
	s = _turn(s, {CLANS: [RiteOrder.new()]}).new_state
	for k in 6:
		s = _turn(s).new_state
	var check := VictoryCheck.check(s, [CROWN, CLANS])
	assert_true(check.over and check.winner == CLANS, str(check))
	assert_true(String(VictoryCheck.summary(s, [CROWN, CLANS], check, 7, 7, 3).text).contains("the Long Hunt"))


func test_every_broken_rite_makes_the_next_shorter() -> void:
	var s := _began()
	assert_eq(RiteRules.turns_left(s, CROWN), 6)
	for n in 5:
		s.rites.log.append({"faction": CLANS, "province": "", "began": 1, "ended": 2, "by": CROWN, "why": "ruler_died"})
		assert_eq(RiteRules.turns_needed(s), maxi(RiteData.TURNS_LEAST, 5 - n))
	assert_eq(RiteRules.turns_left(s, CROWN), 6, "one that runs keeps its own date")
	assert_true(RulesCodex.text(RiteRules.CODEX).contains("a turn shorter, down to %d" % RiteData.TURNS_LEAST))


func test_half_the_gold_goes_into_the_ground() -> void:
	var s := _state()
	_ready(s, CROWN)
	var before: Dictionary = TurnResolver.income_of(s, CROWN)
	s = _turn(s, {CROWN: [RiteOrder.new()]}).new_state
	var now: Dictionary = TurnResolver.income_of(s, CROWN)
	assert_eq(int(now.total), int(before.total) - int(before.total) / 2)
	assert_eq(int(now.modifiers[RiteRules.INCOME_KEY]), -(int(before.total) / 2))
	assert_true(TurnResolver.income_modifiers_text(s, CROWN, now).contains("The Ascension takes"))
	assert_true(Breakdown.gold(s, CROWN).lines.any(func(l): return l.label == "The Ascension"))


func test_the_free_holds_march_as_announced() -> void:
	var s := _state()
	_ready(s, CROWN, 0, 60)
	var r := _turn(s, {CROWN: [RiteOrder.new()]})
	var began := _event(r, RiteRules.BEGAN)
	assert_eq(int(began.numbers.march_turn), 3, "the second turn of the rite")
	s = r.new_state
	r = _turn(s)
	assert_false(_types(r).has(RiteRules.MARCH))
	s = r.new_state
	var told := int(RiteRules.rite_of(s, CROWN).march)
	assert_eq(told, RiteRules.march_size(RiteRules.fighters_of(s, CROWN), 0), "counted a turn ahead")
	r = _turn(s)
	var march := _event(r, RiteRules.MARCH)
	assert_eq([int(march.numbers.fighters), march.numbers.held], [told, true])
	var fought := _event(r, "battle")
	assert_true(Array(fought.factions).has(HOLDS) and Array(fought.factions).has(CROWN))
	assert_true(r.new_state.garrison_at(String(march.provinces[0])) == null, "nobody of theirs stays")
	assert_true(int(RiteRules.rite_of(r.new_state, CROWN).march) > told, "the next host is bigger")
	assert_eq(RiteRules.march_size(100, 0), 10)
	assert_eq(RiteRules.march_size(100, 9), 25, "the last share again")


func test_a_host_that_wins_breaks_it_and_leaves_the_place_nobodys() -> void:
	var s := _began(CROWN, 0)
	var pid := String(RiteRules.rite_of(s, CROWN).province)
	s.rites.running[CROWN].march_turn = s.current_turn + 1
	s.rites.running[CROWN].march = 60
	var r := _turn(s)
	var broken := _event(r, RiteRules.BROKEN)
	assert_eq([broken.numbers.why, broken.numbers.by], ["ruler_died", HOLDS], str(broken))
	assert_eq(r.new_state.find_province(pid).owner, "")
	assert_false(RulerRules.ruler_alive(r.new_state, CROWN))
	assert_eq(int(r.new_state.find_faction(CROWN).out_turn), 0, "not the end of the game for them")
	assert_true(r.new_state.validate(), "the board is a legal one")
	assert_eq(RiteRules.rests_until(r.new_state, CROWN), int(broken.numbers.rest_until))


func test_the_guard_meets_the_host_and_the_ruler_stays_out_of_it() -> void:
	var s := _began(CROWN, 60)
	s = _turn(s).new_state
	RulerRules.ruler_army(s, CROWN).ruler.current_hp = 1
	var r := _turn(s)
	assert_true(bool(_event(r, RiteRules.MARCH).numbers.held))
	assert_true(RulerRules.ruler_alive(r.new_state, CROWN), "a ruler with one hit point left is safe behind a guard that holds")
	assert_false(_types(r).has(RiteRules.BROKEN))


func test_the_computer_fights_through_whoever_bars_the_road() -> void:
	var s := _began(CROWN)
	var pid := String(RiteRules.rite_of(s, CROWN).province)
	s.rites.running[CROWN].done = 6  # three turns left
	var by_d := FogRules.distances(s, pid, 9)
	var host: Army = s.armies.filter(func(a): return a.owner == CLANS and a.ruler == null)[0]
	var from := ""
	for q in by_d:
		if int(by_d[q]) == 2 and s.armies.all(func(a): return a.location != q or a.owner == HOLDS):
			from = String(q)
			break
	host.location = from
	for i in 90:
		host.units.append(Unit.new(s.find_faction(CLANS).unit_types[2], CLANS))
	if s.garrison_at(from) != null:
		s.armies.erase(s.garrison_at(from))
	for n in s.find_province(from).neighbors:
		if int(by_d[n]) == 1:  # every road on is held by an army of the ascender's
			_take(s, n, CROWN)
			var bar := Army.new()
			bar.id = s.new_army_id(CROWN)
			bar.owner = CROWN
			bar.location = n
			for i in 12:
				bar.units.append(Unit.new(s.find_faction(CROWN).unit_types[0], CROWN))
			s.armies.append(bar)
	var orders: Array = AIPlayer.new().plan_orders(s, CLANS, SeededRNG.new(5))
	var march := orders.filter(func(o): return o is MoveOrder and o.army_id == host.id)
	assert_true(march.size() == 1 and int(by_d[march[0].to]) == 1, "it goes in, not around: %s" % [march.map(func(o): return o.to)])


func test_a_rival_takes_the_place_or_the_ruler_leaves() -> void:
	var s := _began(CROWN, 0)
	var pid := String(RiteRules.rite_of(s, CROWN).province)
	var next := String(s.find_province(pid).neighbors[0])
	for a in s.armies:
		if a.owner == CLANS and a.ruler == null:
			a.location = next
			for i in 80:
				a.units.append(Unit.new(s.find_faction(CLANS).unit_types[2], CLANS))
			var r := _turn(s, {CLANS: [MoveOrder.new(a.id, pid)]})
			var broken := _event(r, RiteRules.BROKEN)
			assert_eq([broken.numbers.by, broken.factions], [CLANS, [CROWN, CLANS]], str(broken))
			assert_eq(r.new_state.find_province(pid).owner, CLANS)
			assert_true(String(broken.text).contains("to the Thornmane Clans"), broken.text)
			break
	var t := _began()
	var ruler := RulerRules.ruler_army(t, CROWN)
	var to := MoveOrder.new(ruler.id, _own_neighbour(t, ruler.location))
	assert_true(String(Forecast.move(t, CROWN, to).text).begins_with("This breaks the Oath of Noon"), "the march says what it costs")
	assert_eq(_event(_turn(t, {CROWN: [to]}), RiteRules.BROKEN).numbers.why, "ruler_left")


func _own_neighbour(s: GameState, pid: String) -> String:
	var n := String(s.find_province(pid).neighbors[0])
	_take(s, n, CROWN)
	return n


func test_two_at_once_go_at_half_speed() -> void:
	var s := _state()
	_ready(s, CROWN, 0, 60)
	s = _turn(s, {CROWN: [RiteOrder.new()]}).new_state
	assert_eq(RiteRules.turns_left(s, CROWN), 6)
	var pid := String(RiteRules.sites(s)[1])
	_take(s, pid, WAKE)
	RulerRules.ruler_army(s, WAKE).location = pid
	for nid in AscensionRules.node_ids(WAKE):
		if AscensionRules.check_research(s, WAKE, nid).is_empty():
			AscensionRules.apply_node(s, WAKE, nid, 1)
	for guard in 12:
		for nid in AscensionRules.available_nodes(s, WAKE):
			AscensionRules.apply_node(s, WAKE, nid, 1)
			break
	var r := _turn(s, {WAKE: [RiteOrder.new()]})
	s = r.new_state
	assert_true(RiteRules.slowed(s), str(r.events.filter(func(e): return e.type == "order_rejected")))
	assert_eq([RiteRules.turns_left(s, CROWN), RiteRules.turns_left(s, WAKE)], [10, 12])
	assert_eq(RiteRules.order(s), [CROWN, WAKE])


func test_each_faction_leans_on_its_own_strength() -> void:
	var s := _began(CROWN)
	var r := _turn(s)
	assert_eq(int(_event(r, RiteRules.SWORN).numbers.count), 2, "the Crown's sworn come")
	assert_eq(_event(r, RiteRules.SWORN).numbers.unit, "spearmen")
	var w := _began(WAKE)
	var pid := String(RiteRules.rite_of(w, WAKE).province)
	for k in 3:
		w = _turn(w).new_state
	for a in w.armies:
		if a.owner == WAKE and a.location == pid and WickRules.carries_flame(a):
			assert_eq(a.flame, WickRules.base_cap(WAKE), "the Vigil's flames stay full")
	var c := _began(CLANS)
	assert_eq(RiteRules.turns_left(c, CLANS), 6)
	var win := func(loser: String, n: int) -> Dictionary: return {"type": "battle", "factions": [CLANS, loser], "numbers": {"winner": CLANS,
		"report": {"sides": [{"faction": CLANS, "fighters_start": 30}, {"faction": loser, "fighters_start": n}]}}}
	var won: Dictionary = win.call(CROWN, RiteData.HUNT_LEAST)
	assert_eq(int(RiteRules.beaten_host([won], CLANS).get("fighters", 0)), RiteData.HUNT_LEAST)
	assert_eq(RiteRules.beaten_host([win.call(CROWN, RiteData.HUNT_LEAST - 1)], CLANS), {}, "a straggler feeds no hunt")
	assert_eq(RiteRules.beaten_host([win.call(HOLDS, 40)], CLANS), {}, "the Free Holds are no rival")
	assert_true(RulesCodex.text("rite_beasts").contains("%d fighters" % RiteData.HUNT_LEAST))
	RiteRules.step(c, [], [won, won, won])
	assert_eq(int(c.rites.running[CLANS].done), 4, "the hunt counts double, once however many battles")


func test_a_save_and_a_view_carry_it_and_fog_does_not_hide_the_place() -> void:
	var flags := FULL.duplicate()
	flags["fog"] = true
	var s := _state(flags)
	var pid := _ready(s, WAKE)
	s = _turn(s, {WAKE: [RiteOrder.new()]}).new_state
	var loaded := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(loaded.to_dict(), s.to_dict())
	var view := FogRules.view_state(s, CROWN, FogRules.new_memory(s, CROWN), FogRules.new_intel(s, CROWN))
	assert_eq(RiteRules.rite_of(view, WAKE), RiteRules.rite_of(s, WAKE))
	assert_eq(FogRules.sight(s, CROWN)[pid], FogRules.CLEAR, "everyone sees the light")
	assert_true(view.armies.any(func(a): return a.location == pid and a.owner == WAKE))


func test_the_words_on_the_screens() -> void:
	var s := _state()
	_ready(s, CROWN)
	var r := _turn(s, {CROWN: [RiteOrder.new()]})
	s = r.new_state
	var report := {"turn": 1, "events": r.events}
	for viewer in [CROWN, CLANS]:
		var items := Herald.build(report, s, viewer).filter(func(i): return String(i.key).begins_with("rite_"))
		assert_true(items.any(func(i): return i.key == "rite_began"), "%s is told" % viewer)
		for item in items:
			assert_true(String(item.title).length() < 60, item.title)
			for l in item.lines:
				assert_false(String(l).contains("{"), l)
				assert_true(String(l).length() <= Herald.MAX_LINE, "%d: %s" % [String(l).length(), l])
	assert_true(bool(RiteRules.status_line(s, CLANS).alarm))
	assert_true(String(RiteRules.status_line(s, CROWN).text).begins_with("You ascend at"))
	assert_true(Standings.text(s, CLANS, THREE, {}).contains("Take ") and Standings.text(s, CLANS, THREE, {}).contains("Or by the Ascension"))
	assert_true(RulesCodex.ENTRIES.has(RiteRules.CODEX))
	var text := RulesCodex.text(RiteRules.CODEX)
	for bit in ["takes %d turns, %d on a map of more than %d" % [RiteData.TURNS_SMALL, RiteData.TURNS_LARGE, RiteData.SMALL_MAP],
			"%d of theirs for every 100 fighters you have, then %d, %d and %d" % RiteData.MARCH_PERCENT, "again after %d turns" % RiteData.REST]:
		assert_true(text.contains(bit), "the Codex says: %s" % bit)
	assert_eq(RiteData.GOLD_PERCENT, 50, "\"half\" in every text")
	assert_eq(RiteData.MARCH_EVERY, 2, "\"every second turn\" in the Codex")


func test_you_broke_it_only_when_your_army_did() -> void:
	var s := _began(WAKE)
	var pid := String(RiteRules.rite_of(s, WAKE).province)
	for row in [[WAKE, true, "rival"], [CROWN, false, "by_you"], [CLANS, false, "rival"]]:
		var t := s.deep_copy()
		t.armies.erase(RulerRules.ruler_army(t, WAKE))
		RulerRules.record_death(t, WAKE, t.current_turn + 1)
		var events := [{"type": "battle", "phase": "battles", "provinces": [pid], "factions": [CLANS, WAKE, CROWN], "numbers": {"winner": row[0]}}]
		RiteRules.step(t, [], events)
		var broken: Dictionary = events.filter(func(e): return e.type == RiteRules.BROKEN)[0]
		assert_eq(bool(broken.numbers.own_win), row[1])
		assert_eq(Herald.variant(broken, {"viewer": CROWN, "state": t}), row[2], "won by %s" % row[0])
		if row[1]:
			assert_true(String(broken.text).contains("the ruler fell at") and String(broken.text).contains("in a battle they won"), broken.text)
			var panel: Dictionary = Herald.build({"turn": 2, "events": [broken]}, t, CROWN).filter(func(i): return i.key == "rite_broken")[0]
			assert_true(String(panel.title).contains("is broken") and String(panel.lines[0]).contains("in a battle they won"), str(panel))


func test_the_panel_says_how_far_your_nearest_army_is() -> void:
	var s := _state()
	var pid := _ready(s, CROWN)
	var r := _turn(s, {CROWN: [RiteOrder.new()]})
	var n := RiteRules.nearest_army(r.new_state, CLANS, pid)
	assert_true(n > 0)
	var panel: Dictionary = Herald.build({"turn": 1, "events": r.events}, r.new_state, CLANS).filter(func(i): return i.key == "rite_began")[0]
	assert_true(String(panel.lines[1]).begins_with("Your nearest army: %d move" % n), str(panel.lines))


func test_the_computer_begins_it_and_holds_the_place() -> void:
	var s := _state()
	var pid := _ready(s, CROWN)
	var orders: Array = AIPlayer.new().plan_orders(s, CROWN, SeededRNG.new(5))
	assert_true(orders.any(func(o): return o is RiteOrder), "it has earned it and stands there strong")
	s = _turn(s, {CROWN: orders}).new_state
	orders = AIPlayer.new().plan_orders(s, CROWN, SeededRNG.new(6))
	assert_false(OrderBook.ruler_marches(s, CROWN, orders), "the ruler stays")
	var there := s.armies.filter(func(a): return a.owner == CROWN and a.location == pid and a.ruler == null and not a.units.is_empty())
	assert_true(there.any(func(a): return not orders.any(func(o): return o is MoveOrder and o.army_id == a.id)), "and a guard with it")


func test_the_capitals_cover_leaves_the_guard_where_it_stands() -> void:
	var s := _began(CROWN, 10)
	var pid := String(RiteRules.rite_of(s, CROWN).province)
	var cap := String(s.find_faction(CROWN).capital)
	var from_cap := FogRules.distances(s, cap, 9)
	for a in s.armies:  # a rival host two moves from the capital: every army that near is called back to cover it
		if a.owner == CLANS and a.ruler == null:
			for q in from_cap:
				if int(from_cap[q]) == 2 and s.find_province(q).owner != CROWN and s.garrison_at(q) == null or int(from_cap[q]) == 2 and q != pid:
					if s.garrison_at(q) != null:
						s.armies.erase(s.garrison_at(q))
					a.location = String(q)
					break
			for i in 25:
				a.units.append(Unit.new(s.find_faction(CLANS).unit_types[0], CLANS))
			break
	var orders: Array = AIPlayer.new().plan_orders(s, CROWN, SeededRNG.new(6))
	var guard: Army = s.armies.filter(func(a): return a.owner == CROWN and a.location == pid and a.ruler == null and a.units.size() >= 10)[0]
	assert_false(orders.any(func(o): return o is MoveOrder and o.army_id == guard.id), "the guard stays with the ruler")


func test_the_computer_marches_on_a_rivals_last_turn_whatever_the_odds() -> void:
	var s := _began(CROWN)
	var pid := String(RiteRules.rite_of(s, CROWN).province)
	s.rites.running[CROWN].done = 10
	assert_eq(RiteRules.turns_left(s, CROWN), 1)
	for a in s.armies:
		if a.owner == CLANS and a.ruler == null:
			a.location = String(s.find_province(pid).neighbors[0])
			var g := s.garrison_at(a.location)
			if g != null:
				s.armies.erase(g)
			var orders: Array = AIPlayer.new().plan_orders(s, CLANS, SeededRNG.new(5))
			assert_true(orders.any(func(o): return o is MoveOrder and o.army_id == a.id and o.to == pid), "it goes in")
			break


## A fresh player: the same army came to the border three times and went home, with nothing near it.
func test_an_army_that_came_close_does_not_wander_home() -> void:
	var s := _began(CROWN, 60)
	var pid := String(RiteRules.rite_of(s, CROWN).province)
	var far := FogRules.distances(s, pid, 99)
	var mine: Army = s.armies.filter(func(a): return a.owner == CLANS and a.ruler == null)[0]
	for p in s.provinces:
		if int(far.get(p.id, 99)) == 2 and p.owner != CROWN and not p.is_capital:
			_take(s, p.id, CLANS)
			mine.location = p.id
			break
	assert_eq(int(far[mine.location]), 2)
	for i in 10:
		mine.units.append(Unit.new(s.find_faction(CLANS).unit_types[0], CLANS))
	var ai := AIPlayer.new()
	ai._begin(AIFog.trusted_view(s), CLANS, SeededRNG.new(5), "normal")
	assert_eq(ai._step_toward(mine.location, pid, [ai._state.find_army(mine.id)]), "", "no safe step nearer: 60 stand there")
	assert_true(RiteRules.turns_left(s, CROWN) > 4, "and time to spare")
	assert_eq(ai._rite._step(ai._state.find_army(mine.id), [ai._state.find_army(mine.id)]), mine.location, "so it stands where it is")


func test_the_new_game_screen_asks_for_it_only_when_picked() -> void:
	var ng = load("res://ui/new_game_screen.tscn").instantiate()
	ng.set_rulers(true) if ng.has_method("set_rulers") else null
	assert_eq(ng.ending(), RiteData.LAND)
	assert_false(ng.config().has("ending"))
	ng.set_ending(RiteData.ASCENSION)
	for n in [RiteData.WAKE_SMALL, RiteData.WAKE_LARGE, RiteData.TURNS_SMALL, RiteData.TURNS_LARGE]:
		assert_true(NewGameScreen.ASCENSION_LINE.contains(str(n)), "the line under the picker says %d" % n)
		assert_true(RulesCodex.text(RiteRules.CODEX).contains(str(n)), "and so does the Codex")
	assert_eq(ng.config().get("ending", ""), RiteData.ASCENSION)
	assert_false(ng.config().has("land_win"))
	ng.free()
