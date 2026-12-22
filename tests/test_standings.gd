extends "res://tests/test_case.gd"
## Newcomer round 6 (a game of three on Noonfork): no standings, no idea who was winning, nothing showed the two computers at war with each
## other ("it felt like 2 against 1"). The opponent plaque has a Standings chip in a game of three: each faction's land, its gold and the
## fighters the viewer sees of it, who has the most land, the battles between the viewer's two rivals it saw or heard of, and how a game of
## three is won (Standings, GameSession.rival_battles). Within fog: it reads the viewer's view and the battles its own report showed.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const NOON := "noonfork"
const GAME_SCENE := "res://ui/game_screen.tscn"


func _session(config: Dictionary) -> GameSession:
	var errors := []
	var start := GameScreen.starting_state(config, errors)
	assert_eq(errors, [], "the config starts")
	return GameSession.new(start, config.players, config.seed, AutoBattleResolver.new(), config.get("ai", {}))


func _battle(factions: Array, pid: String, winner: String) -> Dictionary:
	return {"type": "battle", "factions": factions, "provinces": [pid], "armies": [], "numbers": {"winner": winner}}


func test_rows_count_each_factions_land_and_its_gold() -> void:
	var session := _session({"players": [WAKE, CROWN, CLANS], "seed": 3, "map": NOON})
	var view := session.state_for(WAKE)
	var rows := Standings.rows(view, WAKE, session.players())
	assert_eq(rows.size(), 3)
	for r in rows:
		var land := 0
		var gold := 0
		for p in view.provinces:
			if p.owner == String(r.faction):
				land += 1
				gold += p.income
		assert_eq(int(r.provinces), land, "%s: its provinces" % r.faction)
		assert_eq(int(r.land_income), gold, "%s: what its land pays" % r.faction)
		assert_eq(bool(r.you), String(r.faction) == WAKE)
	# A rival that pulls ahead leads the list and is named.
	for pid in ["midfold", "threeways", "hollowcross"]:
		view.find_province(pid).owner = CLANS
	var text := Standings.text(view, WAKE, session.players(), {})
	assert_eq(String(Standings.rows(view, WAKE, session.players())[0].faction), CLANS)
	assert_true(text.contains("Most land: Thornmane Clans."), text)
	assert_true(text.contains(Standings.HOW_TO_WIN), "how a game of three is won")
	assert_true(text.contains("last faction standing wins"), text)
	assert_true(text.contains("You have not seen or heard of a battle between"), "says when the rivals have not been seen fighting: %s" % text)


func test_a_faction_that_is_out_is_last_and_says_so() -> void:
	var session := _session({"players": [WAKE, CROWN, CLANS], "seed": 3, "map": NOON})
	var view := session.state_for(WAKE)
	view.find_faction(CROWN).out_turn = 14
	var rows := Standings.rows(view, WAKE, session.players())
	assert_eq(String(rows[-1].faction), CROWN, "out, so last")
	assert_eq(Standings.short(rows[-1]), "out on turn 14")


func test_only_battles_between_the_two_rivals_count() -> void:
	var session := _session({"players": [WAKE, CROWN, CLANS], "seed": 3, "map": NOON})
	session._note_rival_battles(WAKE, [_battle([CLANS, CROWN], "hollowcross", CLANS)], 18)
	session._note_rival_battles(WAKE, [_battle([CLANS, WAKE], "redfallow", CLANS)], 19)  # the viewer's own battle
	session._note_rival_battles(WAKE, [_battle([CROWN, IndependentData.FACTION_ID], "larkhill", CROWN)], 19)  # a Free Holds garrison
	session._note_rival_battles(WAKE, [_battle([CROWN, CLANS], "oakenshaw", CROWN)], 21)
	var b := session.rival_battles(WAKE)
	assert_eq(b.keys(), ["beasts|kingdom"])
	assert_eq(b["beasts|kingdom"], {"turn": 21, "province": "oakenshaw", "winner": CROWN, "count": 2}, "the latest, and how many")
	assert_eq(session.rival_battles(CROWN), {}, "per viewer: the Crown was told nothing here")
	var lines := Standings.rival_lines(session.state_for(WAKE), WAKE, b)
	assert_eq(lines, ["The Clans and the Crown last fought on turn 21 at Oakenshaw: the Crown won (2 battles seen)."])


func test_fighters_are_what_the_viewer_sees_and_never_more() -> void:
	var session := _session({"players": [WAKE, CROWN, CLANS], "seed": 3, "map": NOON, "fog": true})
	var truth := session.state()
	var view := session.state_for(WAKE)
	var rows := Standings.rows(view, WAKE, session.players())
	for r in rows:
		var n := 0
		for a in view.armies:
			if a.owner == String(r.faction):
				n += a.units.size() + (1 if a.commander != null else 0) + (1 if a.ruler != null else 0)
		assert_eq(int(r.fighters) + int(r.remembered), n, "%s: only the armies in the viewer's view" % r.faction)
		assert_eq(bool(r.seen_all), String(r.faction) == WAKE, "a rival's fighters are as seen")
	# A rival army out of sight changes nothing on the viewer's standings.
	var sight := FogRules.sight(truth, WAKE)
	var hidden := ""
	for p in truth.provinces:
		if String(sight.get(p.id, FogRules.VEILED)) == FogRules.VEILED:
			hidden = p.id
	assert_false(hidden.is_empty(), "fixture: somewhere the Candlewake can't see")
	var a := Army.new()
	a.id = truth.new_army_id(CLANS)
	a.owner = CLANS
	a.location = hidden
	for i in 30:
		a.units.append(Unit.new(truth.find_faction(CLANS).unit_types[0], CLANS))
	truth.armies.append(a)
	var view2 := FogRules.view_state(truth, WAKE, session.memory(WAKE), session.intel(WAKE))
	assert_eq(Standings.text(view2, WAKE, session.players(), {}), Standings.text(view, WAKE, session.players(), {}),
		"the hidden army is not counted")
	assert_true(Standings.text(view, WAKE, session.players(), {}).contains("there may be more"), "and it says so")


func test_rival_battles_come_back_with_a_loaded_game() -> void:
	var config := {"players": [WAKE, CROWN, CLANS], "seed": 21, "map": NOON, "sieges": true, "ai": {WAKE: "normal", CROWN: "normal", CLANS: "normal"}}
	var session := _session(config)
	var computer := AISeat.new(session, config.seed)
	for i in 14:
		if session.is_over():
			break
		computer.play(session)
	var save: Dictionary = JSON.parse_string(JSON.stringify(SaveGame.make(session, SaveGame.computer_snapshot(computer, session), SaveGame.MANUAL, "Noon", 1)))
	var loaded := SaveGame.restore(save, AutoBattleResolver.new())
	assert_eq(loaded.errors, [], "the save loads")
	for fid in config.players:
		assert_eq(loaded.session.rival_battles(fid), session.rival_battles(fid), "%s: the same battles heard of after a load" % fid)
	print("    rival battles heard of after 14 turns: %s" % [config.players.map(func(f): return session.rival_battles(f).size())])


func test_the_plaque_has_standings_only_in_a_game_of_three() -> void:
	# A game of two first, on the default map (its board starts no bake). Then Noonfork's land, baked here on the main thread: a board
	# would bake it on a worker thread that the run can't wait out at its end.
	var two := load(GAME_SCENE).instantiate() as GameScreen
	two.autosave_enabled = false
	two.start_game({"players": [CROWN, CLANS], "seed": 3, "ai": {CLANS: "normal"}})
	assert_true(two.opponent_box.get_node_or_null("StandingsChip") == null, "not in a game of two")
	two.free()
	var was_map := Board3D.active_map
	var was_land: RefCounted = Board3D._terrain
	Board3D.active_map = NOON
	Board3D._terrain = null
	Board3D.terrain_now()
	var game := load(GAME_SCENE).instantiate() as GameScreen
	game.autosave_enabled = false
	game.start_game({"players": [WAKE, CROWN, CLANS], "seed": 3, "map": NOON, "ai": {CROWN: "normal", CLANS: "normal"}})
	var chip := game.opponent_box.get_node_or_null("StandingsChip") as Button
	assert_true(chip != null, "a Standings chip on the plaque")
	if chip != null:
		assert_true(chip.text.begins_with("Standings"), chip.text)  # LandWin: with the race for land under it
		assert_true(chip.tooltip_text.contains("Candlewake (you):"), chip.tooltip_text)
		assert_true(chip.tooltip_text.contains("last faction standing wins"), chip.tooltip_text)
	var names := game.opponent_box.find_children("OpponentName", "Label", true, false)
	assert_eq(names.size(), 2)
	for n in names:
		assert_true((n as Label).tooltip_text.contains("Standing: "), "each rival's hover has its own line: %s" % (n as Label).tooltip_text)
	game.free()
	Board3D.active_map = was_map  # the board's land as the other tests had it (no bake started)
	Board3D._terrain = was_land


func test_the_codex_explains_standings() -> void:
	assert_true(RulesCodex.ENTRIES.has("standings"))
	var text := RulesCodex.text("standings")
	assert_true(text.contains("Standings button"), text)
	assert_true(text.contains("last faction standing wins"), text)
	assert_true(RulesCodex.text("last_standing").contains("Standings"), "the game-of-three page points to it")
