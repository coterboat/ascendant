extends "res://tests/test_case.gd"
## The land win (LandWin; ticket 11, docs/cloud-run-1221.md): two thirds of the provinces at the end of two turns in a row wins a game of
## three made with it. The count, its breaking, the win, saves and views; a game without it is untouched; the countdown, the report, the
## Chronicle and the Standings say it; and the computer turns on a rival about to win.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const NOON := "noonfork"
const THREE := [CROWN, CLANS, WAKE]
const SEED := 4242


func _state(flags: Dictionary = {"land_win": true}, players: Array = THREE) -> GameState:
	var errors := []
	var s := GameState.create(SEED, players, flags, {}, errors, NOON)
	assert_eq(errors, [], "the game is created")
	return s


## Gives `fid` neutral provinces until it holds `n`.
func _give(s: GameState, fid: String, n: int) -> void:
	for p in s.provinces:
		if LandWin.land(s, fid) >= n:
			break
		if p.owner.is_empty():
			p.owner = fid
	assert_eq(LandWin.land(s, fid), n)


func _resolve(s: GameState) -> Dictionary:
	return TurnResolver.resolve(s, {}, 77, StubBattleResolver.new())


func _types(r: Dictionary) -> Array:
	return r.events.map(func(e): return e.type)


func test_only_where_it_was_chosen_and_three_play() -> void:
	assert_true(LandWin.in_play(_state()))
	assert_eq(LandWin.need(_state()), 12, "two thirds of Noonfork's 18")
	var off := _state({})
	assert_false(LandWin.in_play(off))
	assert_false(off.to_dict().has("land_win") or off.to_dict().has("land_held"), "a game without it saves as before")
	assert_false(TurnResolver.phases(off).has(LandWin.PHASE))
	assert_false(LandWin.in_play(_state({"land_win": true}, [CROWN, CLANS])), "two seats: nothing, even when asked for")
	_give(off, CROWN, 14)
	off = _resolve(_resolve(off).new_state).new_state
	assert_false(VictoryCheck.check(off, THREE).over, "and all that land wins nothing there")


func test_two_turn_ends_in_a_row_win() -> void:
	var s := _state()
	_give(s, CROWN, 12)
	var one := _resolve(s)
	assert_eq(LandWin.held(one.new_state, CROWN), 1)
	assert_false(VictoryCheck.check(one.new_state, THREE).over, "one turn end is only the warning")
	var lead: Dictionary = one.events.filter(func(e): return e.type == LandWin.LEAD)[0]
	assert_true(String(lead.text).contains("hold 12 of the 18 provinces") and String(lead.text).contains("when turn 2 ends"), lead.text)
	assert_eq(lead.phase, one.events.back().phase, "the last thing in the turn")
	var two := _resolve(one.new_state)
	var check := VictoryCheck.check(two.new_state, THREE)
	assert_true(check.over and check.winner == CROWN and check.get("land", false), str(check))
	assert_false(_types(two).has(LandWin.LEAD), "no countdown on the turn it is won")
	var v := VictoryCheck.summary(two.new_state, THREE, check, 2, 2, 0)
	assert_eq(v.event.cause, "land")
	assert_true(String(v.text).contains("win by land on turn 2"), v.text)
	assert_true(RulesCodex.ENTRIES.has(v.event.codex))


func test_eleven_is_not_enough_and_a_break_starts_again() -> void:
	var s := _state()
	_give(s, CROWN, 11)
	assert_eq(_resolve(s).new_state.land_held, {}, "one short")
	_give(s, CROWN, 12)
	s = _resolve(s).new_state
	for p in s.provinces:
		if p.owner == CROWN and not p.is_capital:
			p.owner = CLANS
			break
	var r := _resolve(s)
	assert_eq(r.new_state.land_held, {})
	assert_true(_types(r).has(LandWin.BROKEN), "everyone is told the count is broken")
	_give(r.new_state, CROWN, 12)
	assert_eq(LandWin.held(_resolve(r.new_state).new_state, CROWN), 1, "from one again")


func test_a_save_and_a_view_carry_the_count() -> void:
	var s := _state({"land_win": true, "fog": true})
	_give(s, WAKE, 13)
	s = _resolve(s).new_state
	var loaded := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_true(loaded.land_win)
	assert_eq(LandWin.held(loaded, WAKE), 1)
	assert_eq(loaded.to_dict(), s.to_dict())
	var view := FogRules.view_state(s, CROWN, FogRules.new_memory(s, CROWN), FogRules.new_intel(s, CROWN))
	assert_eq(LandWin.held(view, WAKE), 1, "land is public, so is its count")
	var c := LandWin.countdown(view, CROWN)
	assert_eq([c.faction, c.mine, c.turn, c.spare], [WAKE, false, 2, 1])
	assert_true(String(c.text).contains("Take 2 provinces from them"), c.text)
	assert_true(bool(LandWin.status_line(view, CROWN).alarm))
	assert_true(String(LandWin.status_line(s, WAKE).text).begins_with("You: 13 of 18 provinces, win when this turn ends"))
	assert_true(Standings.text(view, CROWN, THREE, {}).contains("hold 12 of the 18 provinces at the end of 2 turns in a row"))
	assert_true(Standings.text(view, CROWN, THREE, {}).contains(String(c.text)))
	assert_false(Standings.text(_state({}), CROWN, THREE, {}).contains("by land"))


func test_a_session_ends_on_it() -> void:
	var s := _state()
	_give(s, CROWN, 12)
	var session := GameSession.new(s, THREE, SEED, StubBattleResolver.new(), {CLANS: "normal", WAKE: "normal"})
	assert_eq(session.setup_errors(), [])
	for turn in 2:
		assert_false(session.is_over())
		for seat in 3:
			assert_eq(session.end_turn(), "")
	assert_true(session.is_over())
	assert_eq(session.victory().winner, CROWN)
	assert_true(session.victory().get("land", false))


## A rival wins when this turn ends unless its land is taken: the computer marches into it with an army that can.
func test_the_computer_stops_a_rival_about_to_win() -> void:
	var s := _state()
	_give(s, CROWN, 12)
	s = _resolve(s).new_state
	var next_door := ""
	var from := ""
	for p in s.provinces:
		if p.owner == CROWN and not p.is_capital and s.armies.all(func(a): return a.location != p.id):
			for n in p.neighbors:
				if s.armies.all(func(a): return a.location != n) and s.find_province(n).owner != CROWN:
					next_door = p.id
					from = n
	assert_false(next_door.is_empty(), "the board has such a border")
	for a in s.armies:
		if a.owner == CLANS and a.ruler == null:
			a.location = from
			break
	var orders: Array = AIPlayer.new().plan_orders(s, CLANS, SeededRNG.new(5))
	assert_true(orders.any(func(o): return o is MoveOrder and s.find_province(o.to).owner == CROWN), "it takes Crown land: %s" % [orders.map(func(o): return o.to_dict())])


func test_the_chronicle_and_the_codex_know_it() -> void:
	for type in LandWin.EVENT_TYPES:
		assert_true(ChronicleModel.EVENT_TYPES.has(type) and ChronicleModel.TABLE.has(type), type)
		assert_true(FogData.AUDIENCE.has(type), "%s is public" % type)
	assert_true(RulesCodex.text(LandWin.CODEX).contains("two thirds"))
	assert_true(TurnReportPanel.PHASE_TITLES.has(LandWin.PHASE))


func test_the_new_game_screen_asks_only_with_three_seats() -> void:
	var screen := load("res://ui/new_game_screen.tscn").instantiate() as NewGameScreen
	screen._ready()
	assert_false(screen.config().has("land_win"), "two seats")
	assert_false(screen.land_win_toggle.visible)
	screen.set_preview(true)
	screen.set_map(NOON)
	assert_true(screen.land_win_toggle.visible, "three seats")
	screen.set_land_win(true)
	assert_true(screen.config().get("land_win", false))
	assert_true(LandWin.in_play(GameScreen.starting_state(screen.config())), "and the game it starts has the rule")
	screen.set_land_win(false)
	assert_false(screen.config().has("land_win"))
	screen.free()
