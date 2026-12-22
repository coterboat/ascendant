extends "res://tests/test_case.gd"
## What the land win's notice adds to the count (docs/cloud-run-1222-landwin.md; the newcomer of round 18): being close is said, once per
## approach; the count names where to act, a rival's land your armies reach or your own land a rival you can see could march on; and How to
## play knows both ways to win.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const NOON := "noonfork"
const THREE := [CROWN, CLANS, WAKE]
const SEED := 4242
const GAME_SCENE := "res://ui/game_screen.tscn"
const ALL := {"rulers": true, "paths": true, "magic": true, "sieges": true, "independents": true, "fog": true, "land_win": true}


func _state(flags: Dictionary = {"land_win": true}) -> GameState:
	var errors := []
	var s := GameState.create(SEED, THREE, flags, {}, errors, NOON)
	assert_eq(errors, [])
	return s


## Hands `fid` neutral land until it holds `n`; garrisons on it leave.
func _give(s: GameState, fid: String, n: int) -> void:
	for p in s.provinces:
		if LandWin.land(s, fid) >= n:
			break
		if p.owner.is_empty():
			p.owner = fid
			var kept: Array[Army] = []
			for a in s.armies:
				if a.location != p.id:
					kept.append(a)
			s.armies = kept
	assert_eq(LandWin.land(s, fid), n)


func test_close_comes_before_the_count() -> void:
	var s := _state()
	_give(s, CLANS, 9)
	assert_eq(Forecast.land_alert(s, CROWN), {}, "9 is not close")
	_give(s, CLANS, 10)
	var a := Forecast.land_alert(s, CROWN)
	assert_eq([a.stage, a.title, a.mine], ["close", "The Thornmane Clans are close to a win by land", false])
	assert_true(String(a.text).contains("They hold 10 of the 18 provinces. If they hold 12 at the end of 2 turns in a row"), a.text)
	var own := Forecast.land_alert(s, CLANS)
	assert_true(own.mine and String(own.text).contains("A rival who gets there first wins the same way"), own.text)
	assert_eq(Forecast.land_alert(_state({}), CROWN), {}, "nothing in a game without the rule")


func test_the_count_says_where_to_act() -> void:
	var s := _state()
	_give(s, CLANS, 13)
	s.land_held = {CLANS: 1}
	var crown: Army = s.armies.filter(func(a): return a.owner == CROWN)[0]
	crown.location = "midfold"
	var stop := Forecast.land_alert(s, CROWN)
	assert_eq(stop.stage, "count")
	assert_true(String(stop.text).contains("Take 2 provinces") and String(stop.text).contains("Your armies can reach"), stop.text)
	var hold := Forecast.land_alert(s, CLANS)
	assert_true(String(hold.text).contains("could march on") and String(hold.text).contains("(the Crown)"), hold.text)
	crown.seen = {"level": FogData.MEMORY, "turn": 1}
	assert_false(Forecast.land_threats_text(s, CLANS).contains("(the Crown)"), "a remembered army is no threat now")


func test_the_screen_says_close_once_and_the_count_with_the_horn() -> void:
	var was_map := Board3D.active_map
	var was_land: RefCounted = Board3D._terrain
	Board3D.active_map = NOON
	Board3D._terrain = null
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	var s := _state(ALL)
	_give(s, CLANS, 10)
	var session := GameSession.new(s, THREE, SEED, StubBattleResolver.new(), {CLANS: "normal", WAKE: "normal"})
	assert_eq(game.load_game(SaveGame.make(session, SaveGame.computer_snapshot(AISeat.new(session, SEED), session), SaveGame.MANUAL, "Land", 0)), "")
	game._land_noticed.clear()
	game._land_close.clear()
	assert_true(game.announce_land().contains("If they hold 12"), "close, said")
	game._land_noticed.clear()  # as on the next turn
	assert_eq(game.announce_land(), "", "and not again while it stays so")
	_give(game.session._state, CLANS, 11)
	game.session._fog_cache = {}
	game.map.state = game.session.state_for(CROWN)
	assert_true(game.announce_land().contains("They hold 11"), "one province short: said")
	game._land_noticed.clear()
	assert_true(game.announce_land().contains("They hold 11"), "and said again each turn it stays so")
	game._land_noticed.clear()
	_give(game.session._state, CLANS, 12)
	game.session._state.land_held = {CLANS: 1}
	game.session._fog_cache = {}
	game._horn_turn = ""
	var horns := game.horn_plays
	assert_true(game.announce_land().contains("Take a province from them"), "then the count")
	assert_eq(game.horn_plays, horns + 1, "with the war horn")
	# the plaque keeps to two rows, so it never comes down over the system row
	var hud := game.map.table()
	game._refresh_opponents()
	assert_true(hud.land_label.visible, "the line shows")
	var tags := hud.opponent_slot.find_children("Under", "HBoxContainer", true, false)
	assert_eq(tags.size(), 2)
	assert_true(tags.all(func(t): return not t.visible), "the tags give the line their row")
	hud.land_label.visible = false
	hud.fit_opponents()
	assert_true(tags.all(func(t): return t.visible), "and come back when the line goes")
	game.free()
	Board3D.active_map = was_map
	Board3D._terrain = was_land


func test_losing_land_does_not_wipe_the_warning() -> void:
	# Newcomer round 20: a rival stood one province short, a province was lost the same turn, and only the loss was on screen.
	var was_map := Board3D.active_map
	var was_land: RefCounted = Board3D._terrain
	Board3D.active_map = NOON
	Board3D._terrain = null
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	var s := _state()
	_give(s, CLANS, 12)
	s.land_held = {CLANS: 1}
	var session := GameSession.new(s, THREE, SEED, StubBattleResolver.new(), {CLANS: "normal", WAKE: "normal"})
	assert_eq(game.load_game(SaveGame.make(session, SaveGame.computer_snapshot(AISeat.new(session, SEED), session), SaveGame.MANUAL, "Land", 0)), "")
	game.session._report_turn = 1
	game.session._report = [{"type": "captured", "phase": "capture", "provinces": ["goldmead"], "factions": [CLANS, CROWN], "armies": [], "cause": "",
		"numbers": {"income": 9, "is_capital": false}, "text": "The Thornmane Clans captured Goldmead from the Aurel Crown.", "codex": "capture"}]
	game._on_notice_ok()
	game._land_noticed.clear()
	game._losses_noticed.clear()
	game.announce_turn_start()
	assert_true(game.notice_title.text.contains("unless they lose land") and game.notice_title.text.contains("Province lost"), game.notice_title.text)
	assert_true(game.notice_label.text.contains("Take a province from them"), game.notice_label.text)
	game.free()
	Board3D.active_map = was_map
	Board3D._terrain = was_land


func test_the_results_headline_says_by_land() -> void:
	var s := _state()
	_give(s, CLANS, 12)
	s.land_held = {CLANS: 2}
	var v := VictoryCheck.summary(s, THREE, VictoryCheck.check(s, THREE), 2, 2, 0)
	var screen := VictoryScreen.new()
	screen.show_victory(v, s, THREE)
	assert_eq(screen.headline_label.text, "Thornmane Clans wins by land")
	screen.free()


func test_how_to_play_knows_both_ways_to_win() -> void:
	var text := RulesCodex.text("how_to_play")
	assert_true(text.contains("In a game of two") and text.contains("two thirds of the provinces"), text)
