extends "res://tests/test_case.gd"
## Three seats (the owner's 12-09 ask, card ASC-3WAY-1209; docs/cloud-run-1209.md "12-09 (evening)", bar lines 8 and 11): a map with
## three capitals (Noonfork) seats up to three players, the old map exactly two (FactionData.max_seats); a faction whose capital
## another holds at the end of a turn is out (EliminationRules: its armies leave, its land stands empty, its seat is skipped); the last
## one standing wins and the last two falling together is a draw (VictoryCheck); saves and replays carry it; the warnings, the
## Chronicle, the codex and the victory screen say it; and the computer leaves a faction that is out alone.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const NOON := "noonfork"
const THREE := [CROWN, CLANS, WAKE]
const SEED := 4242
## The Clans and the Candlewake are the computer's seats here (the session never runs it: the test ends their turns), so no
## handoff cover comes between the seats.
const COMPUTERS := {CLANS: "normal", WAKE: "normal"}


## A three-seat game on Noonfork with no systems (or `flags`), seated `players`.
func _state(players: Array = THREE, flags: Dictionary = {}) -> GameState:
	var errors := []
	var s := GameState.create(SEED, players, flags, {}, errors, NOON)
	assert_eq(errors, [], "the game is created")
	return s


## `taker` holds `victim`'s capital with nobody in it: `victim`'s armies there are gone.
func _take_capital(s: GameState, victim: String, taker: String) -> String:
	var cap := s.find_faction(victim).capital
	var kept: Array[Army] = []
	for a in s.armies:
		if not (a.location == cap and a.owner == victim):
			kept.append(a)
		elif a.ruler != null:  # its ruler fell with it: dead, no successor due (a living ruler is always on the board)
			s.find_faction(victim).ruler_status = RulerRules.DEAD
			s.find_faction(victim).successor_turn = 0
	s.armies = kept
	s.find_province(cap).owner = taker
	var entry = s.marks.get(cap)
	if entry is Dictionary:  # the staged capture lifts the land's mark, as a real one turns it to a scar
		entry.erase("mark")
		if entry.is_empty():
			s.marks.erase(cap)
	return cap


func _resolve(s: GameState) -> Dictionary:
	return TurnResolver.resolve(s, {}, 77, StubBattleResolver.new())


# --- seats ----------------------------------------------------------------------------------------

func test_seats_come_from_the_map() -> void:
	assert_eq(FactionData.max_seats(""), 2, "the old map seats exactly two")
	assert_eq(FactionData.max_seats(NOON), 3, "Noonfork seats up to three")
	assert_eq(GameState.seating_problems(THREE, {}, {}, NOON), [], "three on Noonfork")
	assert_eq(GameState.seating_problems([CROWN, CLANS], {}, {}, NOON), [], "two on Noonfork, as before")
	var old := GameState.seating_problems(THREE, {}, {}, "")
	assert_eq(old.size(), 1, "three on the old map is refused")
	assert_true(String(old[0]).contains("two players"), "in the old words: %s" % str(old))
	assert_true(String(GameState.seating_problems([CROWN], {}, {}, NOON)[0]).contains("two to 3 players"), "one is too few on Noonfork")
	var s := _state()
	assert_eq(s.factions.size(), 3)
	var caps := {}
	for f in s.factions:
		caps[f.id] = f.capital
	assert_eq(caps, {CROWN: "crownkeep", CLANS: "fangridge", WAKE: "vigilmere"}, "each faction on its own capital")
	var session := GameSession.new(s, THREE, SEED)
	assert_eq(session.setup_errors(), [], "the session takes three seats on Noonfork")
	var two := GameSession.new(GameState.create(SEED, [CROWN, CLANS], {}, {}, [], ""), THREE, SEED)
	assert_eq(two.phase(), GameSession.Phase.INVALID, "and refuses three on the old map")


func test_elimination_only_where_three_play() -> void:
	assert_true(EliminationRules.in_play(_state()), "a game of three")
	assert_false(EliminationRules.in_play(_state([CROWN, CLANS])), "two on Noonfork: nobody goes out, the capture ends it")
	assert_false(EliminationRules.in_play(GameState.new(SEED)), "the old map")
	assert_false(TurnResolver.phases(GameState.new(SEED)).has(EliminationRules.PHASE), "a two-seat game's phases are as they were")
	assert_eq(TurnResolver.phases(_state()).back(), EliminationRules.PHASE, "in a game of three, elimination is the last phase")
	assert_eq(GameSession.report_phases(_state()).slice(-2), [EliminationRules.PHASE, "victory"], "then the victory event")


# --- going out ------------------------------------------------------------------------------------

func test_a_faction_whose_capital_falls_is_out() -> void:
	var s := _state()
	var clans_land := s.provinces.filter(func(p): return p.owner == CLANS).map(func(p): return p.id)
	clans_land.erase("fangridge")
	var clans_armies := s.armies.filter(func(a): return a.owner == CLANS).size()
	# a Clans army elsewhere, so "its armies leave the board" is seen
	var far := Army.new()
	far.id = s.new_army_id(CLANS)
	far.owner = CLANS
	far.location = "grimtor"
	var u := Unit.new(s.find_faction(CLANS).unit_types[0], CLANS)
	far.units.append(u)
	s.armies.append(far)
	s.find_province("grimtor").owner = CLANS
	_take_capital(s, CLANS, WAKE)
	var r := _resolve(s)
	var after: GameState = r.new_state
	assert_true(after != null, "it resolves: %s" % str(r.get("errors", [])))
	var f := after.find_faction(CLANS)
	assert_eq(f.out_turn, 1, "out at the end of turn 1")
	assert_eq(f.out_by, WAKE, "the Candlewake took it")
	assert_eq(after.armies.filter(func(a): return a.owner == CLANS).size(), 0, "its armies leave the board")
	assert_eq(after.provinces.filter(func(p): return p.owner == CLANS).size(), 0, "nothing is its any more")
	assert_eq(after.find_province("grimtor").owner, "", "its land stands empty")
	assert_eq(after.find_province("fangridge").owner, WAKE, "its capital stays with whoever took it")
	var outs: Array = r.events.filter(func(e): return e.type == EliminationRules.EVENT)
	assert_eq(outs.size(), 1, "one faction_out event")
	var e: Dictionary = outs[0]
	assert_eq(e.phase, EliminationRules.PHASE)
	assert_eq(e.factions, [CLANS, WAKE])
	assert_eq(e.armies, [], "no true army ids: it is public")
	assert_true(String(e.text).begins_with("The Thornmane Clans are out: the Candlewake took Fangridge."), e.text)
	assert_true(String(e.text).contains("1 army leave") or String(e.text).contains("armies leave"), e.text)
	assert_true(String(FogData.AUDIENCE.get(EliminationRules.EVENT, {}).get("whole", "")) == "all", "everyone is told")
	var errors := []
	assert_true(after.validate(errors), "the board is valid: %s" % str(errors))
	var check := VictoryCheck.check(after, THREE)
	assert_false(check.over, "two still stand: the game goes on")
	assert_eq(check.standing, [WAKE, CROWN], "sorted by id")
	# the next turn: its orders are dropped and every phase skips it
	var again := TurnResolver.resolve(after, {CLANS: [RecruitOrder.new(after.find_faction(CLANS).unit_types[0].id)]}, 78, StubBattleResolver.new())
	assert_true(again.new_state != null)
	for ev in again.events:
		assert_false(Array(ev.get("factions", [])).has(CLANS) and String(ev.type) != EliminationRules.EVENT, "nothing more for the Clans: %s" % ev.get("text", ""))
	assert_eq(again.events.filter(func(ev): return ev.type == EliminationRules.EVENT).size(), 0, "out once")
	assert_eq(again.new_state.find_faction(CLANS).out_turn, 1, "still out, from turn 1")


func test_a_two_seat_game_on_noonfork_ends_on_the_capture() -> void:
	var s := _state([CROWN, CLANS])
	_take_capital(s, CLANS, CROWN)
	var r := _resolve(s)
	assert_eq(r.events.filter(func(e): return e.type == EliminationRules.EVENT).size(), 0, "nobody goes out in a game of two")
	assert_eq(r.new_state.find_faction(CLANS).out_turn, 0)
	var check := VictoryCheck.check(r.new_state, [CROWN, CLANS])
	assert_true(check.over and check.winner == CROWN, "the capture wins, as always")
	assert_false(check.fallen[0].has("turn"), "the two-seat result keeps its keys")
	assert_false(JSON.stringify(r.new_state.to_dict()).contains("\"out\""), "and saves no new key")


func test_the_last_one_standing_wins_and_the_victory_names_the_order() -> void:
	var s := _state()
	_take_capital(s, CLANS, WAKE)
	var session := GameSession.new(s, THREE, SEED, StubBattleResolver.new(), COMPUTERS)
	for i in 3:
		assert_eq(session.end_turn(), "")
	assert_true(session.is_out(CLANS), "the Clans are out after turn 1")
	assert_eq(session.standing_players(), [CROWN, WAKE])
	assert_eq(session.current_player(), CROWN, "seat 1 orders")
	assert_eq(session.end_turn(), "")
	assert_eq(session.current_player(), WAKE, "the Clans' seat is skipped")
	assert_eq(session.end_turn(), "", "the Candlewake's end resolves turn 2")
	assert_eq(session.turns_played(), 2)
	assert_eq(session.history()[1].orders.get(CLANS, []), [], "no orders for the Clans")
	# turn 3: the Crown takes Vigilmere
	var record := session.record()
	var st := GameState.from_dict(record.start_state)
	var loaded := GameSession.from_record(JSON.parse_string(JSON.stringify(record)), StubBattleResolver.new())
	assert_eq(loaded.errors, [], "a save after an elimination loads")
	var ls: GameSession = loaded.session
	assert_true(ls.is_out(CLANS) and ls.current_player() == CROWN, "with the Clans out and the Crown to order")
	assert_eq(JSON.stringify(ls.state().to_dict()), JSON.stringify(session.state().to_dict()), "the same board")
	assert_true(st != null)
	var replay := GameSession.replay(JSON.parse_string(JSON.stringify(record)), StubBattleResolver.new())
	assert_eq(replay.errors, [])
	assert_eq(JSON.stringify(replay.state.to_dict()), JSON.stringify(session.state().to_dict()), "replays to the same board")
	# the Crown walks into an empty Vigilmere
	var board := session.state()
	var wake_cap := board.find_faction(WAKE).capital
	var crown: Army = board.armies.filter(func(a): return a.owner == CROWN)[0]
	var at := _session_with(board, wake_cap, crown.id)
	at.end_turn()
	at.end_turn()
	assert_true(at.is_over(), "the last one standing wins")
	var v := at.victory()
	assert_eq(v.winner, CROWN)
	assert_false(v.draw)
	assert_eq(v.fallen_order.map(func(o): return o.faction), [CLANS, WAKE], "the order they fell")
	assert_true(String(v.text).contains("The order they fell: the Thornmane Clans on turn"), v.text)
	assert_eq(v.event.codex, "last_standing")
	assert_true(RulesCodex.ENTRIES.has("last_standing") and RulesCodex.ENTRIES.has("faction_out"), "both codex entries exist")


## A session on `board` (Clans out) where the Crown's army `army_id` is moved onto `cap` and the Candlewake's armies there are gone.
func _session_with(board: GameState, cap: String, army_id: String) -> GameSession:
	var kept: Array[Army] = []
	for a in board.armies:
		if not (a.owner == WAKE and a.location == cap):
			kept.append(a)
	board.armies = kept
	board.find_army(army_id).location = cap
	var s := GameSession.new(board, THREE, SEED, StubBattleResolver.new(), COMPUTERS)
	assert_eq(s.setup_errors(), [], "a mid-game board seats")
	assert_eq(s.current_player(), CROWN, "the Clans' seat is skipped from the start")
	return s


func test_the_last_two_falling_together_is_a_draw() -> void:
	var s := _state()
	_take_capital(s, CLANS, WAKE)
	var r := _resolve(s)
	var board: GameState = r.new_state
	# the Crown and the Candlewake take each other's capital in one turn
	_take_capital(board, CROWN, WAKE)
	_take_capital(board, WAKE, CROWN)
	var session := GameSession.new(board, THREE, SEED, StubBattleResolver.new(), COMPUTERS)
	session.end_turn()
	session.end_turn()
	assert_true(session.is_over())
	var v := session.victory()
	assert_true(v.draw, "the last two fell together")
	assert_eq(v.winner, "")
	assert_true(String(v.text).contains("fell in the same turn"), v.text)
	assert_eq(v.fallen_order.size(), 3, "all three in the order")
	assert_eq(session.state().find_province("crownkeep").owner, "", "a capital its taker held stands empty when the taker goes out")


func test_three_seat_saves_round_trip_the_out_key() -> void:
	var s := _state([CROWN, CLANS, WAKE], {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true})
	_take_capital(s, WAKE, CLANS)
	var r := _resolve(s)
	var after: GameState = r.new_state
	assert_true(after != null, str(r.get("errors", [])))
	var errors := []
	assert_true(after.validate(errors), "every system on: valid after a faction goes out: %s" % str(errors))
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(after.to_dict())), errors)
	assert_true(back != null, str(errors))
	assert_eq(back.find_faction(WAKE).out_turn, 1)
	assert_eq(back.find_faction(WAKE).out_by, CLANS)
	var view := FogRules.view_state(after, CROWN, FogRules.new_memory(after, CROWN), FogRules.new_intel(after, CROWN))
	assert_eq(view.find_faction(WAKE).out_turn, 1, "being out is public under fog")


# --- words ----------------------------------------------------------------------------------------

func test_the_warnings_say_out_of_the_game_with_three() -> void:
	assert_eq(Forecast.capital_stake_text(_state(), CROWN), "If Crownkeep falls, you are out of the game.")
	assert_eq(Forecast.capital_stake_text(GameState.new(SEED), CROWN), "If Crownkeep falls, you lose the game.", "two seats: as before")
	assert_true(VictoryScreen.fallen_line(1, {"faction": CLANS, "turn": 9, "by": WAKE, "capital": "fangridge"}, _state())
		.begins_with("1. The Thornmane Clans, out on turn 9: the Candlewake took Fangridge"))


func test_the_chronicle_and_report_tell_everyone() -> void:
	var s := _state()
	_take_capital(s, CLANS, WAKE)
	var r := _resolve(s)
	var report := {"turn": 1, "events": r.events}
	for viewer in THREE:
		var items := ChronicleModel.build(report, r.new_state, viewer)
		var outs := items.filter(func(i): return String(i.type) == EliminationRules.EVENT)
		assert_eq(outs.size(), 1, "%s reads it" % viewer)
		var want := {CLANS: "You are out of the game", WAKE: "Clans are out: you took Fangridge", CROWN: "Clans are out of the game"}
		assert_true(String(outs[0].headline).contains(String(want[viewer])), "%s: %s" % [viewer, outs[0].headline])
		assert_true(bool(outs[0].important), "it is important news")
		assert_eq(String(outs[0].codex), "faction_out")
	assert_eq(TurnReportPanel.PHASE_TITLES.get(EliminationRules.PHASE, ""), "Out of the game")


# --- the computer ---------------------------------------------------------------------------------

func test_the_computer_spends_nothing_on_a_faction_that_is_out() -> void:
	var s := _state()
	_take_capital(s, CLANS, WAKE)
	var after: GameState = _resolve(s).new_state
	var ai := AIPlayer.new()
	for fid in [CROWN, WAKE]:
		ai.plan_orders(after, fid, SeededRNG.new(5), "normal")
		ai._begin(after, fid, SeededRNG.new(5), "normal")
		assert_false(ai._sorted_factions().any(func(f): return f.id == CLANS), "%s: the Clans are not a rival any more" % fid)
		assert_false(ai._is_enemy_capital("fangridge"), "%s: Fangridge is only a province now" % fid)


func test_the_computer_guards_its_capital_against_the_second_rival() -> void:
	# The Crown could strike the Clans' empty capital, but a Candlewake army stands next to Crownkeep: the guard stays home.
	var s := _state()
	var crown_home := s.armies.filter(func(a): return a.owner == CROWN and a.location == "crownkeep")
	assert_false(crown_home.is_empty(), "the Crown starts at home")
	var wake: Army = s.armies.filter(func(a): return a.owner == WAKE)[0]
	wake.location = "larkhill"  # next to Crownkeep
	for a in crown_home:
		a.location = "crownkeep"
	var orders := AIPlayer.new().plan_orders(s, CROWN, SeededRNG.new(9), "normal")
	var left := []
	for o in orders:
		if o is MoveOrder and crown_home.any(func(a): return a.id == o.army_id):
			left.append(o)
	assert_true(left.size() < crown_home.size(), "at least one army holds Crownkeep with the Candlewake next door (moved: %d of %d)" % [
		left.size(), crown_home.size()])


# --- the new game screen --------------------------------------------------------------------------

func test_the_new_game_screen_offers_a_third_seat_on_noonfork() -> void:
	var s := NewGameScreen.new()
	assert_eq(s.seat_count(), 2, "the old map: two seats")
	assert_false(s.seat_boxes[2].visible, "no third row on the old map")
	var quick := s.config()
	assert_eq(quick.players.size(), 2)
	assert_true(s.set_map(NOON))
	assert_true(s.seat_boxes[2].visible, "a third row on Noonfork")
	assert_eq(s.seat_count(), 3)
	assert_eq(s.seat_kind(3), "computer", "the third seat is the computer by default")
	assert_eq(s.seat_level(3), "normal", "at Normal")
	assert_true(s.preview_on(), "a game of three needs the Candlewake: their box is ticked")
	assert_true(s.three_way_label.visible, "the line of how a game of three is won")
	assert_true(s.three_way_label.text.contains("last one standing"), s.three_way_label.text)
	assert_true(s.is_valid(), s.error_text())
	var c := s.config()
	assert_eq(c.players.size(), 3, "three players: %s" % str(c.players))
	assert_eq(c.map, NOON)
	assert_true(c.ai.has(String(c.players[2])), "the third seat is the computer")
	var errors := []
	assert_true(GameScreen.starting_state(c, errors) != null and errors.is_empty(), "the config starts: %s" % str(errors))
	assert_eq(GameScreen.seated_players(c), c.players, "seated as given")
	# Nobody in the third seat: a game of two on Noonfork, as before three seats
	assert_true(s.set_seat_kind(3, "open"))
	assert_eq(s.seat_count(), 2)
	assert_eq(s.config().players.size(), 2)
	assert_false(s.three_way_label.visible)
	assert_false(s.set_seat_kind(1, "open"), "only the third seat can be left to nobody")
	assert_true(s.set_seat_kind(3, "computer"))
	s.swap_seats()
	assert_eq(s.config().players, [c.players[2], c.players[0], c.players[1]], "three seats rotate")
	assert_true(s.set_map(""))
	assert_false(s.seat_boxes[2].visible, "back on the old map the third row goes")
	assert_eq(s.config().players.size(), 2)
	s.free()


func test_a_rematch_of_a_game_of_three_seats_three() -> void:
	var s := NewGameScreen.new()
	var last := {"players": [WAKE, CROWN, CLANS], "seed": 7, "ai": {CROWN: "easy", CLANS: "normal"}, "map": NOON}
	s.prefill(last)
	assert_true(s.rematch_label.visible, "the rematch seats them")
	assert_eq(s.config().players, [WAKE, CROWN, CLANS])
	assert_eq(s.seat_kind(1), "human")
	assert_eq(s.seat_level(2), "easy")
	var two := NewGameScreen.new()
	two.prefill({"players": [CROWN, CLANS], "seed": 7, "map": NOON})
	assert_true(two.rematch_label.visible)
	assert_eq(two.config().players, [CROWN, CLANS], "a game of two on Noonfork stays two")
	assert_eq(two.seat_kind(3), "open")
	s.free()
	two.free()


func test_quick_start_is_unchanged() -> void:
	var a := RandomNumberGenerator.new()
	a.seed = 11
	var c := NewGameScreen.quick_start_config(a)
	assert_eq(c.players.size(), 2)
	assert_false(c.has("map"), "Quick start plays the old map")
