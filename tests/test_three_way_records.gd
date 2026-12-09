extends "res://tests/test_case.gd"
## Three seats' recorded games (card ASC-3WAY-1209): tests/fixtures/three_way_records.json, written by tools/three_way_gate.gd, holds
## computer-only three-way games on Noonfork with every system on, one per seat rotation. Every starting state must give the recorded
## bytes; every recorded turn must replay to the recorded state and events from its seed and orders alone (deterministic replay);
## a save loaded just after a faction went out must stand where the game did, with that seat skipped; and the computer must play the
## first PLAYED_TURNS turns again exactly (the full games: `godot --headless --path . -s tools/three_way_gate.gd`).

const Gate := preload("res://tools/three_way_gate.gd")
const Digest := preload("res://tools/cw0_gate.gd")
const PLAYED_TURNS := 2

var _fixture := {}


func _games() -> Dictionary:
	if _fixture.is_empty():
		var data = JSON.parse_string(FileAccess.get_file_as_string(Gate.OUT))
		_fixture = data if data is Dictionary else {}
	return _fixture.get("games", {})


func _record(c: Dictionary, history: Array) -> Dictionary:
	var start := GameScreen.starting_state(c)
	return {"start_state": start.to_dict(), "players": c.players.duplicate(), "game_seed": int(c.seed), "ai": c.ai.duplicate(),
		"temperaments": c.get("temperaments", {}).duplicate(), "history": history}


func test_every_rotation_is_recorded_and_a_faction_goes_out() -> void:
	var games := _games()
	assert_eq(games.size(), Gate.configs().size(), "one game per seat rotation")
	var outs := 0
	for c in Gate.configs():
		var g: Dictionary = games.get(String(c.name), {})
		assert_false(g.is_empty(), "%s is recorded" % c.name)
		# The computer checks its orders with the rules first. The one kind it has been seen to get refused here is a siege engine
		# recruited at a fort whose carrier marches out the same turn (ai/ai_sieges.gd, not a three-seat rule): listed, so a new
		# kind shows up.
		for why in g.get("refusals", []):
			assert_true(String(why).contains("to carry them"), "%s: only the known engine-carrier refusal: %s" % [c.name, why])
		assert_eq(int(g.get("refused", -1)), Array(g.get("refusals", [])).size(), "%s: every refusal is listed" % c.name)
		assert_eq(Array(g.get("turns", [])).size(), Array(g.get("history", [])).size(), "%s: a digest per turn" % c.name)
		outs += Array(g.get("fallen_order", [])).size()
		assert_eq(Digest.state_digest(GameScreen.starting_state(c)), String(g.start), "%s: the starting state's bytes" % c.name)
	assert_true(outs > 0, "the recorded games put at least one faction out")


func test_every_recorded_turn_replays_from_its_orders() -> void:
	for c in Gate.configs():
		var g: Dictionary = _games().get(String(c.name), {})
		var state := GameScreen.starting_state(c)
		var history: Array = g.get("history", [])
		var turns: Array = g.get("turns", [])
		for i in history.size():
			var errors := []
			var orders := OrderBook.orders_from_dict(history[i].orders, errors)
			assert_eq(errors, [], "%s turn %d: the orders read" % [c.name, i + 1])
			var r := TurnResolver.resolve(state, orders, Serial.to_int(history[i].seed))
			state = r.new_state
			var d := Digest.turn_digest(state, r.events)
			if d.state != String(turns[i].state) or d.events != String(turns[i].events):
				fail("%s: turn %d does not replay to the recorded state and events" % [c.name, i + 1])
				break
		assert_eq(Digest.state_digest(state), String(g.final), "%s: the final board" % c.name)


func test_a_save_after_a_faction_went_out_loads_where_the_game_stood() -> void:
	var checked := 0
	for c in Gate.configs():
		var g: Dictionary = _games().get(String(c.name), {})
		var order: Array = g.get("fallen_order", [])
		if order.is_empty():
			continue
		var k := int(order[0].turn)
		var history: Array = Array(g.history).slice(0, k)
		var loaded := GameSession.from_record(JSON.parse_string(JSON.stringify(_record(c, history))))
		assert_eq(loaded.errors, [], "%s: the save after turn %d loads" % [c.name, k])
		var s: GameSession = loaded.session
		assert_eq(Digest.state_digest(s.state()), String(g.turns[k - 1].state), "%s: the board of turn %d" % [c.name, k])
		var gone := String(order[0].faction)
		assert_true(s.is_out(gone), "%s: %s is out" % [c.name, gone])
		assert_ne(s.current_player(), gone, "%s: its seat is skipped" % c.name)
		assert_false(s.players().is_empty())
		checked += 1
	assert_true(checked > 0, "at least one save after an elimination was checked")


func test_the_computer_plays_the_first_turns_again_exactly() -> void:
	for c in Gate.configs():
		var g: Dictionary = _games().get(String(c.name), {})
		var got := Gate.entry(c, PLAYED_TURNS)
		assert_eq(String(got.dice), String(g.dice), "%s: the computer's dice before turn 1" % c.name)
		for t in PLAYED_TURNS:
			assert_eq(JSON.stringify(got.turns[t]), JSON.stringify(g.turns[t]), "%s: turn %d" % [c.name, t + 1])
