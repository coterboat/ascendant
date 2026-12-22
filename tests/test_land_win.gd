extends "res://tests/test_case.gd"
## The land win (the owner's yes of 12-22; docs/cloud-run-1222-landwin.md; LandWin, LandWinData): in a game of three, a faction that
## holds two thirds of the map at the end of two turns running wins. The share and the hold are data and are copied into each game;
## games of two and older saves are untouched; the count, the break, the win and its words; saves, replays, fog and hotseat; the
## warnings (the Chronicle, the notice, the Standings chip), the codex and the victory screen.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const NOON := "noonfork"
const THREE := [CROWN, CLANS, WAKE]
const SEED := 4242
const COMPUTERS := {CLANS: "normal", WAKE: "normal"}
const ALL := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true, "land_win": true}
const GAME_SCENE := "res://ui/game_screen.tscn"


func _state(flags: Dictionary = {"land_win": true}, players: Array = THREE) -> GameState:
	var errors := []
	var s := GameState.create(SEED, players, flags, {}, errors, NOON)
	assert_eq(errors, [], "the game is created")
	return s


## Hands `fid` land until it owns `n` provinces, neutral land first, never a capital that isn't its own; land of its own beyond
## `n` goes neutral. Garrisons on it leave.
func _give(s: GameState, fid: String, n: int) -> void:
	var cap := s.find_faction(fid).capital
	for p in s.provinces:
		if p.owner == fid and p.id != cap and LandWin.land_of(s, fid) > n:
			p.owner = ""
	for neutral in [true, false]:
		for p in s.provinces:
			if LandWin.land_of(s, fid) >= n:
				break
			if p.owner == fid or p.is_capital or p.owner.is_empty() != neutral:
				continue
			p.owner = fid
			var kept: Array[Army] = []
			for a in s.armies:
				if a.location != p.id or a.owner == fid:
					kept.append(a)
			s.armies = kept
	assert_eq(LandWin.land_of(s, fid), n, "%s holds %d" % [fid, n])


func _resolve(s: GameState) -> Dictionary:
	var r := TurnResolver.resolve(s, {}, 77, StubBattleResolver.new())
	assert_true(r.new_state != null, "it resolves: %s" % str(r.get("errors", [])))
	return r


func _race(r: Dictionary) -> Array:
	return r.events.filter(func(e): return e.type == LandWin.EVENT)


func _session(s: GameState, computers: Dictionary = COMPUTERS) -> GameSession:
	var out := GameSession.new(s, THREE, SEED, StubBattleResolver.new(), computers)
	assert_eq(out.setup_errors(), [])
	return out


## Every seat passes.
func _pass_turn(session: GameSession) -> void:
	for _i in 3:
		if session.is_over():
			return
		session.acknowledge_handoff()
		assert_eq(session.end_turn(), "")


# --- where it applies -----------------------------------------------------------------------------

func test_the_share_is_two_thirds_of_any_map_rounded_up() -> void:
	assert_eq(LandWin.need_for(18), 12, "Noonfork")
	assert_eq(LandWin.need_for(15), 10)
	assert_eq(LandWin.need_for(16), 11, "rounded up")
	assert_eq(LandWin.need_for(20), 14)
	for n in range(3, 60):
		assert_true(LandWin.need_for(n) * 2 > n, "two factions can never both hold it (%d)" % n)
	assert_eq(_state().land_win, {"need": 12, "hold": 2, "near": 10, "by": "", "since": 0})


func test_only_games_of_three_are_won_by_land() -> void:
	assert_true(LandWin.in_play(_state()))
	assert_false(LandWin.in_play(_state({"land_win": true}, [CROWN, CLANS])), "two on Noonfork")
	assert_false(LandWin.in_play(_state({})), "and only when the game asks for it")
	var two := GameScreen.starting_state({"players": [CROWN, CLANS], "seed": 7})
	assert_false(two.to_dict().has("land_win"), "a game of two saves as it always did")
	var config := {"players": THREE, "seed": 7, "map": NOON}
	assert_eq(LandWin.in_play(GameScreen.starting_state(config)), LandWinData.ON, "a new game of three follows the switch")
	config["land_win"] = false
	assert_false(GameScreen.starting_state(config).to_dict().has("land_win"), "and a config can leave it out")
	# a game of two with 17 of the 18 provinces in one hand goes on
	var s := _state({"land_win": true}, [CROWN, CLANS])
	_give(s, CROWN, 16)
	var r := _resolve(_resolve(s).new_state)
	assert_false(VictoryCheck.check(r.new_state, [CROWN, CLANS]).over)
	assert_eq(_race(r).size(), 0)


func test_the_land_is_counted_last() -> void:
	assert_eq(TurnResolver.phases(_state()).slice(-2), [EliminationRules.PHASE, LandWin.PHASE])
	assert_false(TurnResolver.phases(_state({})).has(LandWin.PHASE))
	assert_eq(GameSession.report_phases(_state()).slice(-2), [LandWin.PHASE, "victory"])


# --- the count ------------------------------------------------------------------------------------

func test_two_turn_ends_running_win() -> void:
	var s := _state()
	_give(s, CLANS, 12)
	var r := _resolve(s)
	assert_eq(LandWin.holder(r.new_state), CLANS)
	assert_eq(LandWin.held(r.new_state), 1)
	assert_eq(LandWin.win_turn(r.new_state), 2)
	assert_false(VictoryCheck.check(r.new_state, THREE).over, "once is not enough")
	var e: Dictionary = _race(r)[0]
	assert_eq([e.cause, e.factions, int(e.numbers.land), int(e.numbers.win_turn), int(e.numbers.to_break)], [LandWin.HOLDING, [CLANS], 12, 2, 1])
	assert_true(String(e.text).contains("If they still hold 12 when turn 2 ends, they win the game."), e.text)
	r = _resolve(r.new_state)
	var check := VictoryCheck.check(r.new_state, THREE)
	assert_true(check.over and check.winner == CLANS and check.by_land and not check.draw)
	assert_eq(check.standing.size(), 3, "with all three still standing")
	assert_eq(_race(r).size(), 0, "the victory event says it")


func test_eleven_never_wins_and_a_break_starts_the_count_again() -> void:
	var s := _state()
	_give(s, CLANS, 11)
	s = _resolve(_resolve(_resolve(s).new_state).new_state).new_state
	assert_false(VictoryCheck.check(s, THREE).over, "11 is one short, however long")
	_give(s, CLANS, 13)
	s = _resolve(s).new_state
	assert_eq(LandWin.to_break(s, CLANS), 2, "13 held: two must fall")
	_give(s, CLANS, 11)
	var r := _resolve(s)
	assert_eq(_race(r).map(func(e): return e.cause), [LandWin.BROKEN], "broken, and not 'close' as well")
	assert_eq(LandWin.holder(r.new_state), "")
	s = r.new_state
	_give(s, CLANS, 12)
	s = _resolve(s).new_state
	assert_eq(LandWin.held(s), 1, "from one again")
	assert_false(VictoryCheck.check(s, THREE).over)


func test_being_close_is_said_once_on_the_way_up() -> void:
	var s := _state()
	_give(s, WAKE, 9)
	assert_eq(_race(_resolve(s)).size(), 0, "9 is not close yet")
	var before := s
	var now := s.deep_copy()
	_give(now, WAKE, 10)
	var events := []
	LandWin.step(now, events, before)
	assert_eq(events.map(func(e): return e.cause), [LandWin.NEAR])
	assert_true(String(events[0].text).contains("10 of the 18"), events[0].text)
	assert_eq(_race(_resolve(now)).size(), 0, "holding steady is no news")


func test_a_faction_put_out_leaves_the_race() -> void:
	var s := _state()
	_give(s, CLANS, 12)
	s = _resolve(s).new_state
	var cap := s.find_faction(CLANS).capital
	var kept: Array[Army] = []
	for a in s.armies:
		if a.location != cap:
			kept.append(a)
	s.armies = kept
	s.find_province(cap).owner = CROWN
	var r := _resolve(s)
	assert_true(r.new_state.find_faction(CLANS).out_turn > 0, "their capital fell the turn they would have won")
	assert_eq(LandWin.holder(r.new_state), "")
	assert_false(VictoryCheck.check(r.new_state, THREE).over, "the other two play on")
	assert_eq(_race(r).size(), 0, "being out is their news")


# --- the win --------------------------------------------------------------------------------------

func test_the_session_ends_and_the_summary_says_why() -> void:
	var s := _state()
	_give(s, CROWN, 12)
	var session := _session(s)
	_pass_turn(session)
	assert_false(session.is_over())
	_pass_turn(session)
	assert_true(session.is_over())
	assert_eq(session.winner(), CROWN)
	var v := session.victory()
	assert_eq(v.event.cause, "land_held")
	assert_eq(v.event.codex, LandWin.CODEX)
	assert_eq(int(v.land.need), 12)
	assert_true(String(v.text).begins_with("The Aurel Crown win on turn 2 by land: they held 12 or more of the 18 provinces at the end of two turns running (turns 1 to 2; 12 now)."), v.text)
	assert_eq(v.fallen_order, [])
	var screen := VictoryScreen.new()
	assert_true(screen.show_for(session))
	assert_eq(screen.headline_label.text, "Aurel Crown wins by land")
	assert_true(screen.seat_label.text.contains("Held 12 of the 18 provinces, two turns running."), screen.seat_label.text)
	assert_true(screen.headline_label.tooltip_text.contains("Winning by land"), screen.headline_label.tooltip_text)
	assert_false(screen.captures_heading.visible, "nobody fell")
	screen.free()


# --- saves, replays, fog --------------------------------------------------------------------------

func test_a_save_keeps_the_race_and_replays_to_the_same_win() -> void:
	var s := _state(ALL)
	_give(s, CLANS, 12)
	var session := _session(s)
	_pass_turn(session)
	var record = JSON.parse_string(JSON.stringify(session.record()))
	var loaded := GameSession.from_record(record, StubBattleResolver.new())
	assert_eq(loaded.errors, [])
	var ls: GameSession = loaded.session
	assert_eq(ls.state().land_win, session.state().land_win, "the count comes back")
	assert_eq(LandWin.holder(ls.state()), CLANS)
	_pass_turn(session)
	_pass_turn(ls)
	assert_true(session.is_over() and ls.is_over(), "and both end on the next turn")
	assert_eq(JSON.stringify(ls.state().to_dict()), JSON.stringify(session.state().to_dict()))
	var replay := GameSession.replay(JSON.parse_string(JSON.stringify(session.record())), StubBattleResolver.new())
	assert_eq(replay.errors, [])
	assert_eq(JSON.stringify(replay.state.to_dict()), JSON.stringify(session.state().to_dict()))


func test_an_older_save_of_three_plays_on_by_its_own_rules() -> void:
	var s := _state({"sieges": true})
	assert_false(s.to_dict().has("land_win"), "a save from before the rule has no such key")
	_give(s, CLANS, 14)
	var session := _session(s)
	for _i in 3:
		_pass_turn(session)
	assert_false(session.is_over(), "nobody wins by land in it")
	var loaded := GameSession.from_record(JSON.parse_string(JSON.stringify(session.record())), StubBattleResolver.new())
	assert_eq(loaded.errors, [], "and it loads")


func test_a_save_keeps_the_numbers_it_began_with() -> void:
	var s := _state()
	s.land_win.need = 14
	s.land_win.hold = 3
	_give(s, CLANS, 14)
	var back := GameState.from_dict(JSON.parse_string(JSON.stringify(s.to_dict())))
	assert_eq(int(back.land_win.need), 14)
	var r := _resolve(back)
	assert_true(String(_race(r)[0].text).contains("when turn 3 ends"), "three turns: %s" % _race(r)[0].text)
	r = _resolve(r.new_state)
	assert_eq(_race(r).size(), 1, "said again on the second")
	assert_false(VictoryCheck.check(r.new_state, THREE).over)
	assert_true(VictoryCheck.check(_resolve(r.new_state).new_state, THREE).over)


func test_a_damaged_race_is_refused_in_words() -> void:
	for bad in [{"need": 5, "hold": 2, "near": 3, "by": "", "since": 0}, {"need": 12, "hold": 2, "near": 10, "by": "nobody", "since": 1}]:
		var d := _state().to_dict()
		d["land_win"] = bad
		var errors := []
		assert_true(GameState.from_dict(d, errors) == null)
		assert_true(str(errors).contains("land win"), str(errors))


func test_the_race_is_public_under_fog() -> void:
	var s := _state(ALL)
	_give(s, CLANS, 12)
	var after: GameState = _resolve(s).new_state
	for viewer in THREE:
		var view := FogRules.view_state(after, viewer, FogRules.new_memory(after, viewer), FogRules.new_intel(after, viewer))
		assert_eq(view.land_win, after.land_win, "%s reads the same race" % viewer)
		assert_eq(LandWin.land_of(view, CLANS), 12)
	assert_eq(String(FogData.AUDIENCE[LandWin.EVENT].whole), "all")


# --- what the player is told ----------------------------------------------------------------------

func test_the_alert_says_what_to_do() -> void:
	var s := _state()
	assert_eq(LandWin.alert(s, CROWN), {}, "nobody is close")
	_give(s, CLANS, 10)
	var near := LandWin.alert(s, CROWN)
	assert_eq(near.stage, LandWin.NEAR)
	assert_eq(near.title, "The Clans are close to a win by land")
	assert_true(LandWin.alert(s, CLANS).title == "You are close to a win by land")
	_give(s, CLANS, 13)
	s = _resolve(s).new_state
	var last := LandWin.alert(s, CROWN)
	assert_eq(last.title, "Stop the Clans now")
	assert_true(String(last.text).contains("Take 2 provinces from them this turn to stop it"), last.text)
	var own := LandWin.alert(s, CLANS)
	assert_eq(own.title, "Hold on and you win")
	assert_true(String(own.text).contains("You can lose 1 province and still win"), own.text)
	# where the holder's own land is exposed, and to whom; an army only remembered under fog doesn't count
	assert_eq(Forecast.land_threats_text(s, WAKE), "", "nobody stands near the Candlewake")
	var foe: Army = s.armies.filter(func(a): return a.owner == CROWN)[0]
	var was := foe.location
	foe.location = "midfold"
	var exposed := Forecast.land_threats_text(s, CLANS)
	assert_true(exposed.contains("(the Crown)") and Forecast.land_alert(s, CLANS).text.ends_with(exposed), exposed)
	foe.seen = {"level": FogData.MEMORY, "turn": 1}
	assert_false(Forecast.land_threats_text(s, CLANS).contains("(the Crown)"), Forecast.land_threats_text(s, CLANS))
	foe.seen = {}
	foe.location = was
	# where to start: the Clans' land next to the Crown's armies, by name
	var crown_at: String = s.armies.filter(func(a): return a.owner == CROWN)[0].location
	var beside: Array = s.find_province(crown_at).neighbors
	s.find_province(beside[0]).owner = CLANS
	assert_true(LandWin.reach_text(s, CROWN, CLANS).contains(s.find_province(beside[0]).name), LandWin.reach_text(s, CROWN, CLANS))


func test_the_chronicle_tells_every_seat_and_waits_on_the_last_turn() -> void:
	var s := _state()
	_give(s, CLANS, 12)
	var r := _resolve(s)
	for viewer in THREE:
		var needs := ChronicleModel.needs(r.new_state, viewer, 1)
		var items := ChronicleModel.build({"turn": 1, "events": r.events}, r.new_state, viewer, {"needs": needs})
		var cards := items.filter(func(i): return String(i.type) == LandWin.EVENT)
		assert_eq(cards.size(), 1, "%s has the card" % viewer)
		assert_eq(String(cards[0].headline), "You hold 12 of 18: hold on and you win" if viewer == CLANS else "The Clans are winning by land")
		assert_true(bool(cards[0].important))
		assert_eq(String(cards[0].codex), LandWin.CODEX)
		var land := items.filter(func(i): return String(i.type) == "need" and String(i.variant) == "land")
		assert_eq(land.size(), 1, "%s: it needs you" % viewer)
		assert_eq(String(land[0].headline), "Hold on and you win" if viewer == CLANS else "Stop the Clans now")
	var opened := ChronicleModel.auto_open(ChronicleModel.build({"turn": 1, "events": r.events}, r.new_state, CROWN), "setbacks")
	assert_true(opened.open, "a rival winning opens the Chronicle on a fresh install")


func test_the_standings_carry_the_race() -> void:
	var s := _state()
	assert_eq(Standings.race_line(_state({}), CROWN).text, "", "no race in a game without the rule")
	assert_eq(Standings.race_line(s, CROWN).text, "You: 1 of 12", "nobody is ahead of you")
	_give(s, CLANS, 7)
	assert_eq(Standings.race_line(s, CROWN).text, "Clans 7, you 1 of 12", "who leads, and your own count")
	assert_eq(Standings.race_line(s, CLANS).text, "You: 7 of 12")
	_give(s, CLANS, 10)
	assert_eq(Standings.race_line(s, CROWN), {"text": "Clans: 10 of 12", "stage": LandWin.NEAR})
	assert_eq(Standings.race_line(s, CLANS).text, "You: 10 of 12")
	_give(s, CLANS, 12)
	s = _resolve(s).new_state
	assert_eq(Standings.race_line(s, CROWN), {"text": "Clans: last turn", "stage": LandWin.HOLDING})
	var text := Standings.text(s, CROWN, THREE, {})
	assert_true(text.contains("The Clans win at the end of this turn, unless 1 province is taken from them.") and text.contains("Or win by land: hold 12 of the map's 18 provinces at the end of two turns running."), text)


func test_the_game_screen_warns_the_person() -> void:
	var was_map := Board3D.active_map
	var was_land: RefCounted = Board3D._terrain
	Board3D.active_map = NOON
	Board3D._terrain = null
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	var s := _state(ALL)
	_give(s, CLANS, 12)
	var session := _session(s)
	_pass_turn(session)
	var computer := AISeat.new(session, SEED)
	assert_eq(game.load_game(SaveGame.make(session, SaveGame.computer_snapshot(computer, session), SaveGame.MANUAL, "Land", 0)), "")
	game._land_noticed.clear()
	game.notice_panel.visible = false
	var horns := game.horn_plays
	game._horn_turn = ""
	var text := game.announce_land_race()
	assert_true(text.contains("Take 1 province from them this turn"), text)
	assert_true(game.notice_title.text.contains("Stop the Clans now"), game.notice_title.text)
	assert_eq(game.horn_plays, horns + 1, "with the war horn")
	assert_eq(game.announce_land_race(), "", "once a turn")
	var chip := game.opponent_box.get_node_or_null("StandingsChip") as Button
	assert_true(chip != null and chip.text == "Standings\nClans: last turn", chip.text if chip != null else "no chip")
	game.free()
	Board3D.active_map = was_map
	Board3D._terrain = was_land


func test_the_words_follow_the_numbers() -> void:
	assert_true(str(RulesCodex.ENTRIES.values()).contains("by land: two thirds of the map, held at the end of two turns running"), "How to play names it too")
	var page := RulesCodex.text(LandWin.CODEX)
	assert_eq([LandWinData.SHARE, LandWinData.HOLD, LandWinData.NEAR], [[2, 3], 2, 2], "the codex page and the new game line say these: change them together")
	assert_true(page.contains("two thirds") and page.contains("two turns running") and page.contains("within two provinces") and page.contains("12 of the 18"), page)
	assert_true(FirstGameGuide.goal_text(_state(), CROWN).contains("Stand last to win. Or win by land: hold 12"), FirstGameGuide.goal_text(_state(), CROWN))
	assert_eq(TurnReportPanel.PHASE_TITLES.get(LandWin.PHASE, ""), "The race for land")
