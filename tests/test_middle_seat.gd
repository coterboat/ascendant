extends "res://tests/test_case.gd"
## 12-23 (docs/cloud-run-1222-play.md): a person in the middle seat of a game of three, a computer before and after. When the last
## seat's computer resolved the turn, the first seat's computer was due and nobody played it: the screen said "Watching", and the
## person's next End turn ended that computer's turn with no orders.

const CROWN := "kingdom"
const CLANS := "beasts"
const WAKE := "candlewake"
const THREE := [CROWN, CLANS, WAKE]


func _game(me: String) -> GameScreen:
	var game := load("res://ui/game_screen.tscn").instantiate() as GameScreen
	game.autosave_enabled = false
	var ai := {}
	for fid in THREE:
		if fid != me:
			ai[fid] = "normal"
	var errors := []
	var s := GameState.create(7, THREE, {"sieges": true, "independents": true}, {}, errors, "noonfork")
	assert_eq(errors, [])
	var session := GameSession.new(s, THREE, 7, StubBattleResolver.new(), ai)
	assert_eq(game.load_game(SaveGame.make(session, SaveGame.computer_snapshot(AISeat.new(session, 7), session), SaveGame.MANUAL, "Middle seat", 0)), "")
	return game


func test_the_person_in_each_seat_gets_every_turn_and_the_computers_give_their_own_orders() -> void:
	for me in THREE:
		var game := _game(me)
		for turn in [1, 2, 3]:
			assert_eq(game.session.current_player(), me, "%s, turn %d: it is the person's turn" % [me, turn])
			assert_eq(game.session.turn_number(), turn, "%s: no turn was skipped" % me)
			assert_false(game.map.faction_label.text.contains("Watching"), "%s, turn %d: the screen is the person's, not the watcher's" % [me, turn])
			assert_eq(game.end_turn(), "", "%s ends turn %d" % [me, turn])
		var history: Array = game.session.history()
		assert_eq(history.size(), 3)
		for fid in THREE:
			if fid == me:
				continue
			var given := 0  # over turns 2 and 3: a computer whose turn was ended for it gives none
			for t in [1, 2]:
				given += Array(Dictionary(Dictionary(history[t]).get("orders", {})).get(fid, [])).size()
			assert_true(given > 0, "%s gave orders of its own on turns 2 and 3 (%s at the table)" % [fid, me])
		game.free()
	# Noonfork's land is baking on a worker thread by now (Board3D.use_map). The bake reads meshes back through the RenderingServer,
	# which only answers between frames: flush it until the bake is done (as world3d/launch.gd does), or the run cannot end.
	var until := Time.get_ticks_msec() + 120000
	while Board3D._task >= 0 and not WorkerThreadPool.is_task_completed(Board3D._task) and Time.get_ticks_msec() < until:
		RenderingServer.force_sync()
		OS.delay_msec(2)
	Board3D.use_map("")
	MapLayout.use_map("")  # the tests after this one draw the first map again
