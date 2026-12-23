extends SceneTree
## 12-23 (docs/cloud-run-1222-commanders-casters.md): caster commanders on the real screens. Staged, never a game as played.
##   xvfb-run godot --path . --rendering-driver opengl3 -s res://tools/shots/caster_shots.gd -- --out=DIR
## Writes DIR/c1_hire_row.png (four kinds to hire, the Sunstone Magister among them), c2_army_card.png ("Casts Sunlance · Mastery 1")
## and c3_battle_bolt.png (a battle the Magister's army fights, in the battle viewer at round 1).
const THREE := ["kingdom", "beasts", "candlewake"]
const ME := "kingdom"

var out := ""
var game: GameScreen


func _initialize() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			out = a.trim_prefix("--out=")
	DirAccess.make_dir_recursive_absolute(out)
	GameSettings.default_path = out.path_join("settings.cfg")
	if FileAccess.file_exists(GameSettings.default_path):
		DirAccess.remove_absolute(GameSettings.default_path)
	for h in [WickPrimer.HINT, GameSettings.HINT_FIRST_GAME, "fog"]:
		GameSettings.mark_hint_seen(h)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_run()


func _shot(name: String, wait: float = 2.5) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("shot ", name)


func _run() -> void:
	await process_frame
	ChronicleSettings.default_auto_open = "never"
	game = load("res://ui/game_screen.tscn").instantiate()
	root.add_child(game)
	game.start_game({"players": THREE, "seed": 7, "map": "noonfork", "ai": {"beasts": "normal", "candlewake": "normal"}, "rulers": true,
		"paths": true, "magic": true, "sieges": true, "independents": true, "fog": true, "officers": true, "casters": true, "builds": {}})
	while not BattleStage3D.land_ready():
		await process_frame
	Board3D.terrain_now()
	await create_timer(1.0).timeout
	var s: GameState = game.map.state
	var f := s.find_faction(ME)
	f.gold = 120
	f.researched.append({"node": "sunlance", "turn": 0})
	game.map.set_state(s, ME)
	game.map.select_province(f.capital)
	await create_timer(0.5).timeout
	for b in root.find_children("RecruitButton", "Button", true, false):
		if b.is_visible_in_tree():
			b.button_pressed = true
	await _shot("c1_hire_row")
	var mine: Army = s.armies.filter(func(a): return a.owner == ME and a.ruler == null)[0]
	mine.commander = Unit.new(OfficerRules.kind(f, "sunstone_magister"), ME)
	mine.commander.given_name = OfficerRules.next_name(s, f, mine.commander.type)
	game.map.set_state(s, ME)
	game.map.select_army(mine.id)
	await _shot("c2_army_card")
	# a battle the Magister's army fights: a Clans army marches in, with the ruler away so the bolt is the Magister's
	var t := GameState.create(7, ["kingdom", "beasts"], {"rulers": true, "paths": true, "magic": true, "officers": true, "casters": true})
	var tf := t.find_faction(ME)
	tf.researched.append({"node": "sunlance", "turn": 0})
	var home: Army = t.armies.filter(func(a): return a.owner == ME and a.ruler == null)[0]
	home.commander = Unit.new(OfficerRules.kind(tf, "sunstone_magister"), ME)
	home.commander.given_name = "Magister Emeline Rooke"
	for i in 3:
		home.units.append(Unit.new(tf.unit_types[0], ME))
	var foe: Army = t.armies.filter(func(a): return a.owner == "beasts" and a.ruler == null)[0]
	foe.location = t.find_province(home.location).neighbors[0]
	RulerRules.ruler_army(t, ME).location = t.find_province(home.location).neighbors[1]
	var r := TurnResolver.resolve(t, {"beasts": [MoveOrder.new(foe.id, home.location)]}, TurnResolver.seed_for_turn(t))
	var battles: Array = r.events.filter(func(e): return String(e.type) == "battle")
	if battles.is_empty():
		print("no battle to show")
		quit()
		return
	var host := BattleHost.new()
	root.add_child(host)
	await process_frame
	var why := host.open(battles, 0)
	if not why.is_empty():
		print("battle host: ", why)
		quit()
		return
	await create_timer(4.0).timeout
	if host.view != null and host.view.get("player") != null:
		host.view.player.seek_round(1)
		host.view.player.play()
	# the cast step opens the round: a few frames across its first seconds, to catch the bolt in the air
	for k in 5:
		await _shot("c3_battle_bolt_%d" % k, 0.45)
	quit()
