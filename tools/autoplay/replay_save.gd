extends SceneTree
## Replays a saved game turn by turn with the person's recorded orders and the computer planning live (AISeat), and prints,
## for each turn: every army (owner, place, units, hit points), the provinces held and the computer's notes ("What the
## computer was thinking"). With the computer unchanged since the save was made, its orders match the recorded ones (the
## tool says so per turn); with a changed computer, it shows what the new computer would have done against the same person's
## orders (an order the rules now refuse is skipped and counted).
##
##   godot --headless --path . --script res://tools/autoplay/replay_save.gd -- --save=/path/auto_000012.json [--turns=N]
##        [--computer=FACTION: for a game doom_check.gd recorded, the faction the computer ("ai") played]

func _init() -> void:
	var path := ""
	var turns := 999
	var seat_ai := ""  # a game the autoplay recorded (doom_check.gd --save-dir) names no computer seat: this faction is the computer
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--save="):
			path = a.substr(7)
		elif a.begins_with("--turns="):
			turns = int(a.substr(8))
		elif a.begins_with("--computer="):
			seat_ai = a.substr(11)
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		print("cannot read ", path)
		quit(1)
		return
	var save = JSON.parse_string(f.get_as_text())
	var record: Dictionary = save.record
	var history: Array = record.history
	var start := record.duplicate(true)
	start.history = []
	if not seat_ai.is_empty():
		start["ai"] = {seat_ai: "normal"}
	var loaded := GameSession.from_record(start, AutoBattleResolver.new())
	var session: GameSession = loaded.session
	var game_seed := Serial.to_int(record.game_seed)
	var computer := AISeat.new(session, game_seed)
	var players := session.players()
	computer.play(session)
	for t in mini(history.size(), turns):
		if session.is_over():
			break
		_print_state(session.state(), session.turn_number())
		var errs := []
		var recorded := OrderBook.orders_from_dict(history[t].orders, errs)
		var refused := 0
		for fid in players:
			if computer.is_computer(fid):
				continue
		# The person's orders, in seat order, queued when it is their seat's turn.
		var guard := 8
		var before := session.turns_played()
		while session.turns_played() == before and guard > 0:
			guard -= 1
			var fid := session.current_player()
			if computer.is_computer(fid):
				computer.play(session)
				continue
			for o in recorded.get(fid, []):
				if not session.queue_order(o).is_empty():
					refused += 1
			session.end_turn()
		var played: Dictionary = session.history()[session.history().size() - 1].orders
		var same := {}
		for fid in players:
			if computer.is_computer(fid):
				same[fid] = JSON.stringify(played.get(fid, [])) == JSON.stringify(history[t].orders.get(fid, []))
		print("  person's orders refused: %d; computer's orders as recorded: %s" % [refused, same])
		for fid in computer.factions():
			print("  thinking (%s):" % fid)
			for n in computer._notes.get(t + 1, {}).get(fid, []):
				print("    - ", n)
		for e in session.turn_report().events:
			if e.type in ["battle", "border_battle", "captured", "siege_started", "game_over"]:
				print("  event: ", e.type, " ", String(e.get("text", e.get("province", ""))).substr(0, 200))
	_print_state(session.state(), session.turn_number())
	print("over: ", session.is_over(), " winner: ", session.winner(), " turns: ", session.turns_played())
	# The next turn the computer would plan from here (its notes), without resolving it.
	for fid in computer.factions():
		var brain := AIPlayer.new()
		brain.configure(game_seed, players.find(fid))
		var planned := brain.plan_orders(session.view_state(fid), fid, SeededRNG.new(1), computer.level(fid))
		print("  next turn, %s would think:" % fid)
		for n in brain.last_plan_notes():
			print("    - ", n)
		print("  and order: ", planned.map(func(o): return o.describe()))
	quit()


func _print_state(s: GameState, turn: int) -> void:
	print("=== start of turn %d ===" % turn)
	var held := {}
	for p in s.provinces:
		held[p.owner] = held.get(p.owner, 0) + 1
	print("  provinces: ", held, "  gold: ", s.factions.map(func(fc): return "%s %d" % [fc.id, fc.gold]))
	for a in TurnResolver._sorted_armies(s):
		var hp := 0
		for u in a.units:
			hp += u.current_hp
		var kinds := {}
		for u in a.units:
			kinds[u.type.id] = kinds.get(u.type.id, 0) + 1
		print("  %-12s %-8s at %-12s %2d units %4d hp%s %s" % [a.id, a.owner, a.location, a.units.size(), hp,
			" +ruler" if a.ruler != null else "", kinds])
