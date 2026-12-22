class_name PlaytestProbe
extends RefCounted
## What Playtest Notes asks of this game, and the only part of it that knows the game: which screen is up, a small fingerprint of what
## is on it (did a click do anything?), what the player has ordered, and the save a note carries. It only reads: no call here queues an
## order, resolves anything, draws dice or writes a file. PlaytestNotes calls watch() a few times a second and gets lines for the log.

var _game: GameScreen = null
var _orders := PackedStringArray()
var _turns := -1
var _over := false
var _left := {}  # the unfinished game on screen: {"turn", "orders"} ({} when there is none), kept so quitting can still name it


## The screen's name in plain words: "Title", "Title: New game", "Game: orders", "Game: Turn report" ...
static func screen_name(scene: Node) -> String:
	if scene is TitleScreen:
		var title := scene as TitleScreen
		if _shows(title.codex):
			return "Title: Codex"
		if _shows(title.settings_panel):
			return "Title: Settings"
		if _shows(title.load_screen):
			return "Title: Load game"
		if _shows(title.new_game_screen):
			return "Title: Build your ruler" if title.new_game_screen.build_screen_open() else "Title: New game"
		return "Title"
	if scene is GameScreen:
		var game := scene as GameScreen
		if game.session == null or game.overlays == null:
			return "Game: starting"
		if game.handoff != null and game.handoff.visible:
			return "Game: handoff"
		var top := game._top_overlay()
		if top != null:
			return "Game: " + String(top.name).capitalize()
		if _shows(game.map.ruler_panel):
			return "Game: Ruler panel"
		if _shows(game.map.cast_dialog):
			return "Game: Cast dialog"
		if _shows(game.map.sacrifice_dialog):
			return "Game: Sacrifice dialog"
		if _playing(game):
			return "Game: turn playing out"
		if game.chronicle_hud != null and game.chronicle_hud.is_open():
			return "Game: Chronicle, " + ("Plan" if game.chronicle_hud.column.current_tab() == "plan" else "Read")
		if game.notice_panel != null and game.notice_panel.visible:
			return "Game: notice, " + game.notice_title.text
		return "Game: map"
	return String(scene.name) if scene != null else "none"


## Whether the player is in a game (where a long pause means something).
static func in_play(scene: Node) -> bool:
	return scene is GameScreen and (scene as GameScreen).session != null and not (scene as GameScreen).session.is_over()


## A text that changes when a click on the current screen did something: the screen, the selection, the orders, the texts of the hint.
static func fingerprint(scene: Node) -> String:
	var parts := [screen_name(scene)]
	if scene is GameScreen and (scene as GameScreen).session != null:
		var game := scene as GameScreen
		var map := game.map
		parts.append_array([map.selected_province_id, map.selected_army_id, map._move_armed, map.status_text, "|".join(_order_texts(game)),
			game.session.turns_played(), game.session.current_player(), map.hint_label.text if map.hint_label != null else "",
			map.cards.visible if map.cards != null else false, map.lens_host.active_id()])
	return str(parts)


## Lines for the session log since the last call: [[event, data], ...]; `did` gets the player's own steps, in words.
func watch(scene: Node, did: Callable) -> Array:
	var out := []
	if not scene is GameScreen or (scene as GameScreen).session == null:
		if not _left.is_empty():
			out.append(["left_game", _left])
		_left = {}
		_game = null
		return out
	var game := scene as GameScreen
	var session := game.session
	if game != _game or session.turns_played() < _turns:
		_game = game
		_turns = session.turns_played()
		_orders = _order_texts(game)
		_over = session.is_over()
		out.append(["game_started", {"turn": session.turn_number(), "players": session.players(), "computer": session.computer_seats(),
			"loaded": not game.loaded_header.is_empty()}])
		_connect(game, did)
	var now := _order_texts(game)
	if session.turns_played() != _turns:
		_turns = session.turns_played()
		did.call("ended turn %d" % _turns)
		out.append(["turn_resolved", _turn_row(game)])
	elif now != _orders:
		for text in now:
			if not _orders.has(text):
				did.call("ordered: " + text)
		for text in _orders:
			if not now.has(text):
				did.call("cancelled: " + text)
	_orders = now
	if session.is_over() and not _over:
		_over = true
		out.append(["game_over", {"turn": session.turns_played(), "winner": session.winner(), "won": _won(session)}])
	_left = {} if session.is_over() else {"turn": session.turn_number(), "orders": now.size()}
	return out


## What a note carries about the game: {} outside one; else the turn, who plays, this turn's orders, and the game's own save as it stood
## at the start of the turn (SaveGame: put it in user://saves to load it).
static func game_state(scene: Node) -> Dictionary:
	if not scene is GameScreen or (scene as GameScreen).session == null or (scene as GameScreen).session.phase() == GameSession.Phase.INVALID:
		return {}
	var game := scene as GameScreen
	var session := game.session
	var out := {"turn": session.turn_number(), "player": session.current_player(), "over": session.is_over(),
		"selected_province": game.map.selected_province_id, "selected_army": game.map.selected_army_id,
		"orders": Array(_order_texts(game))}
	if game.battle_host != null and game.battle_host.visible:
		out["battle"] = game.battle_host.index
	out["save"] = SaveGame.make(session, game._snapshot, SaveGame.MANUAL, "Playtest note, turn %d" % session.turn_number(),
		int(Time.get_unix_time_from_system()))
	return out


## An unfinished game being left: {} when there is none.
func leaving() -> Dictionary:
	return _left


static func _shows(node: Variant) -> bool:
	return node != null and is_instance_valid(node) and (node as Control).is_visible_in_tree()


static func _playing(game: GameScreen) -> bool:
	return game.map.board != null and game.map.board.has_method("is_playing") and game.map.board.is_playing()


static func _order_texts(game: GameScreen) -> PackedStringArray:
	if game.session.phase() != GameSession.Phase.ORDERS or game.session.is_computer(game.session.current_player()):
		return PackedStringArray()
	return PackedStringArray(game.session.current_order_texts())


static func _won(session: GameSession) -> bool:
	return not session.winner().is_empty() and not session.is_computer(session.winner())


func _connect(game: GameScreen, did: Callable) -> void:
	var on_province := func(id: String): if not id.is_empty(): did.call("selected " + TurnResolver._province_name(game.map.state, id))
	var on_army := func(id: String):
		var army := game.map.state.find_army(id) if game.map.state != null else null
		if army != null:
			did.call("selected an army at " + TurnResolver._province_name(game.map.state, army.location))
	game.map.province_selected.connect(on_province)
	game.map.army_selected.connect(on_army)


## What the resolved turn did to the people playing: their battles, rulers and capitals lost, by the report they are shown.
func _turn_row(game: GameScreen) -> Dictionary:
	var session := game.session
	var row := {"turn": session.turns_played(), "battles": 0, "rulers_died": [], "factions_out": session.fallen_order()}
	var viewer := game.viewer()
	if viewer.is_empty():
		return row
	for e in session.turn_report_for(viewer).get("events", []):
		if GameSession.BATTLE_TYPES.has(e.type):
			row.battles += 1
		elif e.type == "ruler_died" and not Array(e.get("factions", [])).is_empty():
			row.rulers_died.append(String(e.factions[0]))
	return row
