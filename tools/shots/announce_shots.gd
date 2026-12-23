extends SceneTree
## 12-22 (docs/cloud-run-1222-announce.md): the research queue and the announcement panels on the real game screen. One game against
## the computer, played through the screen's own End turn. STAGED for the pictures: the Crown starts with a full research pool, so the
## Oath of the Forge is sworn on turn 3 instead of about turn 9; nothing else is touched. The last picture's four panels are built
## from made-up events (a capital, a ruler, a fort, research in one turn) to show "n of m". Dev tool only.
##   xvfb-run -a -s "-screen 0 1600x900x24" godot --path . --rendering-driver opengl3 -s res://tools/shots/announce_shots.gd -- --out=DIR
const CROWN := "kingdom"
const CLANS := "beasts"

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
	for h in [WickPrimer.HINT, GameSettings.HINT_FIRST_GAME, "fog", GameScreen.FIRST_WATCH_HINT]:
		GameSettings.mark_hint_seen(h)
	var gs := GameSettings.load_from()
	gs.playback_speed = 4
	gs.save()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_run()


func _shot(name: String, wait: float = 1.2) -> void:
	await create_timer(wait).timeout
	await RenderingServer.frame_post_draw
	root.get_texture().get_image().save_png(out.path_join(name + ".png"))
	print("shot ", name)


## End turn, then wait for the turn's playback on the board to end and the panels (if any) to come up.
func _end_turn() -> void:
	game.end_turn()
	await create_timer(0.5).timeout
	var waited := 0.0
	while game.map.board != null and game.map.board.is_playing() and waited < 60.0:
		await create_timer(0.25).timeout
		waited += 0.25
	await create_timer(0.6).timeout


func _run() -> void:
	await process_frame
	ChronicleSettings.default_auto_open = "never"
	HeraldSettings.default_mode = "all"
	game = load("res://ui/game_screen.tscn").instantiate()
	root.add_child(game)
	game.start_game({"players": [CROWN, CLANS], "seed": 7, "ai": {CLANS: "easy"}, "rulers": true, "paths": true, "sieges": true,
		"independents": true, "magic": true})
	while not BattleStage3D.land_ready():
		await process_frame
	Board3D.terrain_now()
	await create_timer(1.0).timeout
	game.session._state.find_faction(CROWN).research_points = 500  # staged: see the header
	game.session._fog_cache = {}
	game.map.state = game.session.state_for(CROWN)
	game.dismiss_turn_start()
	# the queue: Research this on Drillyard, then Queue on three more
	var hud := game.research_hud
	hud.open_panel()
	hud.panel.buttons["crown_drillyard"].pressed.emit()
	for nid in ["crown_charters", "crown_oath_forge", "crown_arbalests"]:
		hud.panel.queue_buttons[nid].pressed.emit()
	await _shot("1_queue_panel")
	hud.close_all()
	await _shot("2_top_bar_then")
	await _end_turn()
	await _shot("3_research_done")
	game.herald_hud.panel.advance()
	await _end_turn()
	if game.herald_hud.is_up():
		game.herald_hud.panel.skip_rest()
	await _end_turn()
	await _shot("4_oath_of_the_forge")
	if game.herald_hud.is_up():
		game.herald_hud.panel.skip_rest()
	await _end_turn()
	await _shot("5_living_iron")
	if game.herald_hud.is_up():
		game.herald_hud.panel.skip_rest()
	# staged: several in one turn
	var s := game.session.state_for(CROWN)
	var cap := String(s.find_faction(CLANS).capital)
	var events := [
		{"type": "research_done", "factions": [CROWN], "provinces": [], "numbers": {"node": "crown_arbalests"}},
		{"type": "captured", "factions": [CROWN, CLANS], "provinces": ["rivermarch"], "numbers": {"fort_level": 1, "recruit_from": 8}},
		{"type": "ruler_died", "factions": [CLANS], "provinces": [cap], "numbers": {"ruler": "fang_chieftain", "name": "Chief Gorrak", "successor_turn": 8}},
		{"type": "captured", "factions": [CROWN, CLANS], "provinces": [cap], "numbers": {"is_capital": true}},
	]
	game.herald_hud._ensure_panel()
	game.herald_hud._seat = CROWN
	game.herald_hud.panel.present(Herald.build({"turn": 5, "events": events}, s, CROWN))
	await _shot("6_several_capital")
	game.herald_hud.panel.advance()
	await _shot("7_several_ruler")
	quit()
